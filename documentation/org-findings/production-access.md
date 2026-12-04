# Production access and secrets

Seeded from team workspace notes (December 2026). Production is read-only for Copilot: see [copilot-rules.md](../copilot-rules.md).

## Kube contexts

- `s189t01-tsc-test-aks`: test cluster. Review apps run here.
- `s189t01-tsc-platform-test-aks`
- `s189d01-tsc-cluster1-aks`
- `s189p01-tsc-production-aks`

The current context is often production. Pass `--context` or check `kubectl config current-context` before any command.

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

A production plan needs PIM-activated cluster RBAC. Check first with `kubectl get pods -n <namespace>`. If it is forbidden, activate PIM, then run the production command above again. Terraform is not the cause.

## Key Vault

The infrastructure Key Vault is `<AZURE_RESOURCE_PREFIX>-<service_short>-<config_short>-inf-kv`. Values are in `global_config/<env>.sh`. The production prefix is `s189p01`, most non-production is `s189t01`, and development environments such as `dv_review` or `development` use `s189d01`.

Check secrets exist before planning:

```shell
az keyvault secret list --vault-name <kv> --subscription <sub>
```
