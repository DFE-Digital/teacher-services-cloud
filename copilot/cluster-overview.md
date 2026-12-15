# Cluster overview

`teacher-services-cloud` is the cluster layer for Teacher Services on Azure AKS. It holds the AKS clusters, everything installed into them (ingress, monitoring, logging, the Airbyte server), the cluster DNS zones, and platform alerting. Services deploy on top of it from their own repos. `templates/` holds the scaffold for onboarding a new service.

## Terraform roots

Six independent roots, each with its own state file. State is in storage account `<RESOURCE_PREFIX>tsctfstate<CONFIG_SHORT>`. Domains use `<RESOURCE_PREFIX>tscdomainstf` (container `tscdomains-tfstate`). `RESOURCE_PREFIX` comes from the env target you run, for example `make development domains-infra-plan` uses the development prefix. The `AZURE_*` variables in `cluster/config/domains.sh` are not used by the Makefile.

| Root | State key | Make prefix | Notes |
|---|---|---|---|
| `cluster/terraform_aks_cluster` | `<env>.tfstate` | `terraform-aks-cluster-*` | AKS cluster, node pools, network, Log Analytics, Azure metric alerts. |
| `cluster/terraform_kubernetes` | `<env>_kubernetes.tfstate` | `terraform-kubernetes-*` | Helm and Kubernetes resources: ingress-nginx and Traefik, Prometheus, Thanos, Grafana, Alertmanager, filebeat and logstash, StatusCake, namespaces, workload identity, welcome app. Needs the cluster to exist. Supporting files are in `config/`. |
| `airbyte/terraform` | `<env>_airbyte.tfstate` | `airbyte-*` | One Airbyte server per namespace in `airbyte_namespaces`. Configs: development, test, production. See `airbyte/README.md`. |
| `custom_domains/terraform/infrastructure` | `tscdomains.tfstate` | `domains-infra-*` | Cluster DNS zones. Configs: development, test, production. The production zone `teacherservices.cloud` holds the A records for all permanent clusters. |
| `alerting/terraform_logic_app` | `<env>_alerting_la.tfstate` | `alerting-la-*` | Logic App that routes alerts to Teams. See `alerting/README.md`. |
| `alerting/terraform_action_groups` | `<env>_alerting_ag.tfstate` | `alerting-ag-*` | Action groups. |

Each root has its own `config/<CONFIG>.tfvars.json`. Make-level environment settings for the cluster roots are in `cluster/config/<env>.sh`.

**Modules and versions**

- `cluster/terraform_kubernetes`, `airbyte/terraform` and `custom_domains/...` use modules from `DFE-Digital/terraform-modules`. The `*-init` make target clones it at `TERRAFORM_MODULES_TAG` into `<root>/vendor/modules/` (gitignored). The tag is `main` for development, `testing` for test and platform-test, and `stable` for production. The `domains-infra-*` targets always use `stable`, whatever environment target is given.
- The Terraform version is pinned in each `terraform.tf`. `deploy-cluster.yml` (update-domains job) and `deploy-alerting.yml` hard-code it too, so a version bump must edit those as well. `.tool-versions` is out of date, so do not use it.

## Environments

| Env | Confirm flag | Subscription | Prefix | Short |
|---|---|---|---|---|
| `development` | `ENVIRONMENT=<name>` must be set (convention: `cluster<n>`) | s189-teacher-services-cloud-development | s189d01 | dv |
| `platform-test` | `CONFIRM_PLATFORM_TEST=yes` | s189-teacher-services-cloud-test | s189t01 | pt |
| `test` | `CONFIRM_TEST=yes` | s189-teacher-services-cloud-test | s189t01 | ts |
| `production` | `CONFIRM_PRODUCTION=yes` | s189-teacher-services-cloud-production | s189p01 | pd |

- Resource group: `<prefix>-tsc-<short>-rg`. Key Vault: `<prefix>-tsc-<short>-kv`. Cluster: `<prefix>-tsc-<environment>-aks`.
- Setting `clone_cluster: true` in the tfvars temporarily adds a second cluster, `<prefix>-tsc-<environment>-clone-aks`, for zero-downtime rebuilds (see `rebuild-cluster.md`). Add `clone` before the action to use it, for example `make test clone get-cluster-credentials CONFIRM_TEST=yes`.
- The Makefile does not log in. Run `az login` first; it only runs `az account set`.
- `make ci <env> ...` sets `AUTO_APPROVE=-auto-approve` and skips the confirm flag. CI uses it. The `development` target still needs `ENVIRONMENT`.

## Commands

Put the environment target before the action.

```shell
make test terraform-plan CONFIRM_TEST=yes                     # aks_cluster then kubernetes
make development terraform-plan ENVIRONMENT=cluster1
make production terraform-kubernetes-plan CONFIRM_PRODUCTION=yes   # one root only
make test airbyte-plan CONFIRM_TEST=yes
make test alerting-plan CONFIRM_TEST=yes
make development alerting-plan ENVIRONMENT=development        # alerting state key uses ENVIRONMENT
make development domains-infra-plan ENVIRONMENT=dummy         # ENVIRONMENT is required but unused here
make test get-cluster-credentials CONFIRM_TEST=yes
make test validate-azure-resources CONFIRM_TEST=yes           # ARM what-if for RG, Key Vault, state storage
```

- `make production domains-infra-*` changes the production `teacherservices.cloud` zone. The env target picks the zone.
- `terraform-plan` runs `check-cluster-exists` between the two cluster roots. On a brand-new cluster, plan and apply `terraform-aks-cluster-*` first.
- Node pool operations: `disable-cluster-node-autoscaler`, `cordon-node-pool`, `drain-node-pool`, `uncordon-node-pool`, all with `NODE_POOL=<name>`.

Local validation (what CI runs per root):

```shell
terraform -chdir=<root> fmt -check -diff
terraform -chdir=<root> init -backend=false && terraform -chdir=<root> validate   # clone vendor modules first
tflint --chdir=<root>
```

## CI/CD

- **`deploy-cluster.yml`:** on a PR, validates the cluster, kubernetes and domains roots and the `templates/new_service` domains roots. **Merging to `main` deploys to production automatically**: an ARM deploy and `terraform-apply` for both cluster roots to platform-test, then test, then production, one after another through GitHub environments, each followed by smoke tests. It then applies the domains root to development, then production, one at a time. It ignores changes under `airbyte/`, `alerting/`, `documentation/`, `scripts/`, `templates/`, `AGENTS.md` and `copilot/` (pull requests also ignore `images/`).
- **`deploy-alerting.yml`:** on a push to `main` that touches `alerting/**`, applies development, test and production. A manual run applies one environment.
- **Airbyte has no deploy workflow.** Apply it by hand with `make <env> airbyte-apply`.
- **Scheduled:** `destroy-dev-clusters.yml` (Fridays 18:00 UTC), `cluster_access_test.yml` (every 5 minutes), `afd-domain-renewal.yml` and `konduit-app-reconcile.yml` (daily), `build-postgres-backup-image.yml` and `ghcr-cache-repo.yml` (weekly).
- **Manual only:** `fix-airbyte-lsn.yml`.

## Runbooks

`documentation/` holds the runbooks: AKS upgrade, node pool migration, cluster rebuild, ingress controller upgrade, Traefik migration, disaster recovery, Postgres FAQ, monitoring, and onboarding a service. Read the relevant one before an operational change.
