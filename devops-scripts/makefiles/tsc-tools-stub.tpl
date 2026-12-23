##############################################################################
# start tsc-tools-stub.tpl
# Do not edit this section directly; it is a stub for including the postgres-tools makefile.
##############################################################################

DEVOPS_TOOLS_REF ?= 3186-pod-based-backup-scripts
DEVOPS_TOOLS_REPOSITORY ?= https://github.com/DFE-Digital/teacher-services-cloud.git
DEVOPS_TOOLS_CACHE_DIR ?= $(CURDIR)/tmp/infra
POSTGRES_TOOLS_MAKEFILE = $(DEVOPS_TOOLS_CACHE_DIR)/devops-scripts/makefiles/postgres-tools.mk
DEVOPS_TOOLS_REMOTE_FOLDER = devops-scripts

# Only fetch when a postgres tools goal is requested, otherwise use the cached copy if present
ifneq ($(filter aks_db_job_% postgres-tools-%,$(MAKECMDGOALS)),)
$(POSTGRES_TOOLS_MAKEFILE):
	rm -rf $(DEVOPS_TOOLS_CACHE_DIR)
	# git -c advice.detachedHead=false clone --depth=1 --single-branch --branch $(DEVOPS_TOOLS_REF) $(DEVOPS_TOOLS_REPOSITORY) $(DEVOPS_TOOLS_CACHE_DIR)

	git -c advice.detachedHead=false clone \
		--depth=1 \
		--single-branch \
		--branch $(DEVOPS_TOOLS_REF) \
		--filter=blob:none \
		--sparse \
		$(DEVOPS_TOOLS_REPOSITORY) \
		$(DEVOPS_TOOLS_CACHE_DIR)
	git -C $(DEVOPS_TOOLS_CACHE_DIR) sparse-checkout set $(DEVOPS_TOOLS_REMOTE_FOLDER)
endif

# Additional includes to be added here as they are created, don't forget to alter the filter above also
##############################################################################
# Postgres tools (backup, restore, interactive), shared recipes from DFE-Digital/github-actions, start
# This stub file sets up the necessary environment and fetches the postgres-tools makefile from the specified repository and branch.
# It is intended to be included in a Makefile to provide the necessary targets and recipes for PostgreSQL operations.

-include $(POSTGRES_TOOLS_MAKEFILE)
##############################################################################
# end tsc-tools-stub.tpl
##############################################################################
