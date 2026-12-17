# Cluster access and Key Vault

Seeded from team workspace notes (December 2026). Copilot has no Azure or Kubernetes access in any environment for now (see "No Azure, Kubernetes or monitoring access" in [AGENTS.md](../../AGENTS.md)). The commands here are for you to run yourself.

## Clusters

- `s189t01-tsc-test-aks`: test cluster.
- `s189t01-tsc-platform-test-aks`
- `s189d01-tsc-cluster1-aks`
- `s189p01-tsc-production-aks`

Check `kubectl config current-context` before any command.

## Access

Get credentials from the root of this repo. The target runs `az account set`, then `az aks get-credentials --overwrite-existing` and `kubelogin convert-kubeconfig`. Run `az login` first, because the Makefile does not log in.

```shell
make test get-cluster-credentials CONFIRM_TEST=yes
make platform-test get-cluster-credentials CONFIRM_PLATFORM_TEST=yes
make production get-cluster-credentials CONFIRM_PRODUCTION=yes
make development get-cluster-credentials ENVIRONMENT=cluster1
make test clone get-cluster-credentials CONFIRM_TEST=yes   # only while a clone cluster exists
```

This overwrites your local kube context, so check it afterwards and switch back when you are done.

PIM activation may be required to access production (see [developer onboarding](../../documentation/developer-onboarding.md#how-to-request-pim)).

## Key Vault

The infrastructure Key Vault is `<AZURE_RESOURCE_PREFIX>-<service_short>-<config_short>-inf-kv`. Values are in the service repo's `config/global_config/<env>.sh` (the templates in this repo ship `.env` files). The production prefix is `s189p01` and most non-production is `s189t01`, including a service's `development` config. `s189d01` is used only by this repo's development cluster config (`cluster/config/development.sh`).

Check secrets exist before planning (for you to run, not Copilot):

```shell
az keyvault secret list --vault-name <kv> --subscription <sub>
```
