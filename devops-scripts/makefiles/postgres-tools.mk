##############################################################################
# Postgres tools variable definitions
##############################################################################
# AZURE_RESOURCE_PREFIX ?= $(RESOURCE_NAME_PREFIX), for some services RESOURCE_NAME_PREFIX is used in place of AZURE_RESOURCE_PREFIX, we want to flush out any doing so and change so not using this workaround.

# NAMESPACE and DEPLOYMENT_NAME are never globally defined in standard services (until here), they are always derived in each recipe from the Terraform configuration for the specific environment.
NAMESPACE ?= $(shell jq -r '.namespace' terraform/application/config/$(CONFIG).tfvars.json)
ifdef PR_NUMBER
    DEPLOYMENT_NAME ?= $(SERVICE_NAME)-pr-$(PR_NUMBER)
else
    DEPLOYMENT_NAME ?= $(SERVICE_NAME)-$(CONFIG)
endif
DB_TOOLS_POD_NAME ?= ${DEPLOYMENT_NAME}-postgres-db-tools-pod
BACKUP_STORAGE_ACCOUNT_NAME ?= ${AZURE_RESOURCE_PREFIX}${SERVICE_SHORT}dbbkp${CONFIG_SHORT}sa
DEVOPS_TOOLS_SCRIPTS_DIR = $(DEVOPS_TOOLS_CACHE_DIR)/devops-tools/scripts
POSTGRES_TOOLS_TEMPLATE_FILE = $(DEVOPS_TOOLS_CACHE_DIR)/devops-scripts/templates/manifests/db-pod.yaml.tpl
export DEVOPS_TOOLS_REF DEVOPS_TOOLS_REPOSITORY DEVOPS_TOOLS_CACHE_DIR DEVOPS_TOOLS_SCRIPTS_DIR

##############################################################################


##############################################################################
# DB pod related tasks for backup and restore, start
##############################################################################

RESTORE_SAS_PERMISSIONS=r
INTERACTIVE_SAS_PERMISSIONS=rl
BACKUP_SAS_PERMISSIONS=cw

.PHONY: postgres-tools-fetch
postgres-tools-fetch:
	rm -rf $(DEVOPS_TOOLS_CACHE_DIR)
	git -c advice.detachedHead=false clone \
		--depth=1 \
		--single-branch \
		--branch $(DEVOPS_TOOLS_REF) \
		--filter=blob:none \
		--sparse \
		$(DEVOPS_TOOLS_REPOSITORY) \
		$(DEVOPS_TOOLS_CACHE_DIR)
	git -C $(DEVOPS_TOOLS_CACHE_DIR) sparse-checkout set $(DEVOPS_TOOLS_REMOTE_FOLDER)

.PHONY: \
	aks_db_job_backup \
	aks_db_job_list_backups \
	aks_db_job_restore \
	aks_db_job_restore_custom \
	aks_db_job_interactive_new \
	aks_db_job_interactive_join \
	aks_db_job_cleanup

.NOTPARALLEL: aks_db_job_backup aks_db_job_list_backups aks_db_job_restore aks_db_job_restore_custom aks_db_job_interactive_new

aks_db_job_backup: aks_db_job_check_single_pod aks_db_job_prepare_backup aks_db_job_create_pod ## Back up the configured PostgreSQL database
	@NAMESPACE="$(NAMESPACE)" \
	DB_TOOLS_POD_NAME="$(DB_TOOLS_POD_NAME)" \
	BACKUP_FILENAME="$(JOB_NAME).gz" \
	CLEANUP_DB_TOOLS_POD=true \
	bash "$(DEVOPS_TOOLS_SCRIPTS_DIR)/db-backup.sh"

aks_db_job_list_backups: aks_db_job_check_single_pod aks_db_job_prepare_interactive aks_db_job_create_pod ## List available PostgreSQL backups
	@NAMESPACE="$(NAMESPACE)" \
	DB_TOOLS_POD_NAME="$(DB_TOOLS_POD_NAME)" \
	CLEANUP_DB_TOOLS_POD=true \
	bash "$(DEVOPS_TOOLS_SCRIPTS_DIR)/db-list-backups.sh"

aks_db_job_restore: aks_db_job_check_single_pod aks_db_job_prepare_restore aks_db_job_create_pod ## Restore a backup to the configured PostgreSQL database
	@NAMESPACE="$(NAMESPACE)" \
	DB_TOOLS_POD_NAME="$(DB_TOOLS_POD_NAME)" \
	CLEANUP_DB_TOOLS_POD=true \
	bash "$(DEVOPS_TOOLS_SCRIPTS_DIR)/db-restore.sh"

aks_db_job_restore_custom: aks_db_job_check_single_pod aks_db_job_prepare_restore aks_db_job_create_pod ## Restore a backup to a custom PostgreSQL database
	@NAMESPACE="$(NAMESPACE)" \
	DB_TOOLS_POD_NAME="$(DB_TOOLS_POD_NAME)" \
	DESTINATION_SERVER="$(DESTINATION_SERVER)" \
	DESTINATION_DATABASE="$(DESTINATION_DATABASE)" \
	CLEANUP_DB_TOOLS_POD=true \
	bash "$(DEVOPS_TOOLS_SCRIPTS_DIR)/db-restore-custom-target.sh"

aks_db_job_interactive_new: \
	aks_db_job_check_single_pod \
	aks_db_job_prepare_interactive \
	aks_db_job_create_pod \
	aks_db_job_interactive_join

aks_db_job_interactive_join:
	kubectl exec -it \
		-n $(NAMESPACE) \
		$(DB_TOOLS_POD_NAME) \
		-- /bin/bash

aks_db_job_cleanup: postgres-tools-fetch
	@NAMESPACE="$(NAMESPACE)" \
	DB_TOOLS_POD_NAME="$(DB_TOOLS_POD_NAME)" \
	bash "$(DEVOPS_TOOLS_SCRIPTS_DIR)/cleanup-db-tools-pod.sh"

##############################################################################
# Common configuration
# Notes
# date function differs mac to linux, so using python3 to get UTC time in ISO format
##############################################################################

aks_db_job_set_common_vars: get-cluster-credentials postgres-tools-fetch
	$(eval DSUFFIX=$(if $(PR_NUMBER),-pr-$(PR_NUMBER),-$(CONFIG)))
	$(eval STORAGE_ACCOUNT_NAME=${AZURE_RESOURCE_PREFIX}${SERVICE_SHORT}dbbkp${CONFIG_SHORT}sa)
	$(eval CONTAINER_NAME=database-backup)
	$(eval SAS_VALID_HOURS=2)
	$(eval TODAY=$(shell date +"%F_%H%M%S"))
	$(eval EXPIRY=$(shell python3 -c 'from datetime import datetime,timedelta,timezone; print((datetime.now(timezone.utc)+timedelta(hours=$(SAS_VALID_HOURS))).strftime("%Y-%m-%dT%H:%MZ"))'))

	$(call debug,Namespace: $(NAMESPACE))
	$(call debug,Deployment: $(DEPLOYMENT_NAME))
	$(call debug,Storage Account: $(STORAGE_ACCOUNT_NAME))
	$(call debug,Container: $(CONTAINER_NAME))

##############################################################################
# Backup
##############################################################################

aks_db_job_prepare_backup: aks_db_job_set_common_vars
	$(eval JOB_NAME=postgres-backup-$(TODAY))
	$(eval BLOB_URL=https://$(STORAGE_ACCOUNT_NAME).blob.core.windows.net/$(CONTAINER_NAME)/$(JOB_NAME).gz)

	@STORAGE_ACCOUNT_NAME="$(STORAGE_ACCOUNT_NAME)" \
	CONTAINER_NAME="$(CONTAINER_NAME)" \
	NAMESPACE="$(NAMESPACE)" \
	EXPIRY="$(EXPIRY)" \
	BLOB_URL="$(BLOB_URL)" \
	SAS_PERMISSIONS="$(BACKUP_SAS_PERMISSIONS)" \
	bash "$(DEVOPS_TOOLS_SCRIPTS_DIR)/create-backup-secret.sh"

##############################################################################
# Restore
##############################################################################

aks_db_job_prepare_restore: aks_db_job_set_common_vars

	$(if $(RESTORE_FILE),,$(error Missing RESTORE_FILE))

	$(eval BLOB_URL=https://$(STORAGE_ACCOUNT_NAME).blob.core.windows.net/$(CONTAINER_NAME)/$(RESTORE_FILE))

	@STORAGE_ACCOUNT_NAME="$(STORAGE_ACCOUNT_NAME)" \
	CONTAINER_NAME="$(CONTAINER_NAME)" \
	NAMESPACE="$(NAMESPACE)" \
	EXPIRY="$(EXPIRY)" \
	BLOB_URL="$(BLOB_URL)" \
	SAS_PERMISSIONS="$(RESTORE_SAS_PERMISSIONS)" \
	bash "$(DEVOPS_TOOLS_SCRIPTS_DIR)/create-backup-secret.sh"

##############################################################################
# Interactive
##############################################################################

aks_db_job_prepare_interactive: aks_db_job_set_common_vars
	$(eval BLOB_URL=https://$(STORAGE_ACCOUNT_NAME).blob.core.windows.net/$(CONTAINER_NAME))

	@STORAGE_ACCOUNT_NAME="$(STORAGE_ACCOUNT_NAME)" \
	CONTAINER_NAME="$(CONTAINER_NAME)" \
	NAMESPACE="$(NAMESPACE)" \
	EXPIRY="$(EXPIRY)" \
	BLOB_URL="$(BLOB_URL)" \
	SAS_PERMISSIONS="$(INTERACTIVE_SAS_PERMISSIONS)" \
	bash "$(DEVOPS_TOOLS_SCRIPTS_DIR)/create-backup-secret.sh"

##############################################################################
# Pod creation
##############################################################################

aks_db_job_create_pod: SHELL := /bin/bash
aks_db_job_create_pod: postgres-tools-fetch
	$(if $(DB_TOOLS_POD_NAME),,$(error Missing DB_TOOLS_POD_NAME))

	@set -euo pipefail; \
	secret_ref_name=$$(kubectl get deployment "$(DEPLOYMENT_NAME)" -n "$(NAMESPACE)" -o json | jq -er '.spec.template.spec.containers[].envFrom[]?.secretRef?.name // empty' | head -1); \
	if [ -z "$$secret_ref_name" ]; then echo "Unable to determine SECRET_REF_NAME for $(DEPLOYMENT_NAME)" >&2; exit 1; fi; \
	SECRET_REF_NAME="$$secret_ref_name" \
	NAMESPACE="$(NAMESPACE)" \
	DB_TOOLS_POD_NAME="$(DB_TOOLS_POD_NAME)" \
	TEMPLATE_FILE="$(POSTGRES_TOOLS_TEMPLATE_FILE)" \
	bash "$(DEVOPS_TOOLS_SCRIPTS_DIR)/create-db-tools-pod.sh"

##############################################################################
# Safety checks
##############################################################################

aks_db_job_check_single_pod:
	@if kubectl get pod $(DB_TOOLS_POD_NAME) -n $(NAMESPACE) >/dev/null 2>&1; then \
		echo "DB tools pod already exists."; \
		echo "Either:"; \
		echo "  make aks_db_job_interactive_join"; \
		echo "or"; \
		echo "  make aks_db_job_cleanup"; \
		exit 1; \
	fi

##############################################################################
# Export parameters to be used by Postgres tools actions
##############################################################################

.PHONY: postgres-tools-action-inputs
postgres-tools-action-inputs: ## Print resource names for the PostgreSQL tools action
	@set -eu; \
	printf 'cluster_name=%s\n' "${CLUSTER_NAME}"; \
	printf 'cluster_rg=%s\n' "${CLUSTER_RESOURCE_GROUP_NAME}"; \
	printf 'namespace=%s\n' "${NAMESPACE}"; \
	printf 'storage_account_name=%s\n' "${BACKUP_STORAGE_ACCOUNT_NAME}"; \
	printf 'deployment_name=%s\n' "${DEPLOYMENT_NAME}"; \
	printf 'db_tools_pod_name=%s\n' "${DB_TOOLS_POD_NAME}"; \
	printf 'container_name=database-backup\n'

##############################################################################
# DB pod related tasks for backup and restore, end
##############################################################################