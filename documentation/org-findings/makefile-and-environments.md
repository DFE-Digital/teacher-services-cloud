# Makefile and environments across services

Seeded from team workspace notes (December 2026). Re-check against the service's Makefile before relying on a value.

Services share one Makefile pattern. Environment config is in `global_config/<env>.sh`, and the set of environments varies per repo (typically `review`, `staging`, `sandbox`, `production`, `domains`). Put the environment target before the action.

```shell
make review terraform-plan PR_NUMBER=<n> DOCKER_IMAGE_TAG=<sha>
make review terraform-destroy PR_NUMBER=<n> AUTO_APPROVE=-auto-approve   # there is no `make review delete`
make staging terraform-plan DOCKER_IMAGE_TAG=<sha>
make production terraform-plan CONFIRM_PRODUCTION=yes DOCKER_IMAGE_TAG=<sha>
```

## Review variable

`PR_NUMBER` in most repos. `PULL_REQUEST_NUMBER` in early-careers-framework, npq-registration and register-early-career-teachers-public. `pr_id` in teaching-vacancies.

## Production confirmation

- `CONFIRM_PRODUCTION=yes` is the norm.
- teaching-vacancies needs `CONFIRM_PRODUCTION=YES`.
- teaching-record-system uses `CONFIRM_DEPLOY`.
- find-a-lost-trn's production target needs no confirmation. It checks `CONFIRM_DEPLOY` only in `deploy-azure-resources`.
- refer-serious-misconduct has no production confirmation variable.
- teacher-services-cloud uses `CONFIRM_TEST=yes` and `CONFIRM_PLATFORM_TEST=yes`.

## Image variable

| Repo | Variable | Example |
|---|---|---|
| most (checked in Makefiles, Dec 2026) | `DOCKER_IMAGE_TAG` | `DOCKER_IMAGE_TAG=<sha>` |
| apply-for-teacher-training, register-trainee-teachers | `IMAGE_TAG` | `IMAGE_TAG=<sha>` |
| teaching-vacancies | `tag` | `tag=main-<full sha>` (never override `DOCKER_REPOSITORY`) |
| schools-experience | `IMAGE_TAG` (do not pass the prefix: `IMAGE_TAG_PREFIX` comes from `global_config`) | `IMAGE_TAG=<short sha>` |
| get-into-teaching-app | `DOCKER_IMAGE_TAG` | `DOCKER_IMAGE_TAG=sha-<short sha>` |
| find-a-lost-trn | `DOCKER_IMAGE` (full image) | `DOCKER_IMAGE=ghcr.io/dfe-digital/find-a-lost-trn:<full sha>` |

The tag defaults to the default branch (`main` or `master`), which can differ from what is deployed. Pass the deployed SHA to avoid a spurious image diff. check-performance-data also needs `WORKER_DOCKER_IMAGE_TAG=<sha>`.

## Other targets

`make <env> aks-console | aks-ssh | aks-runner | konduit | show-service` exist only in early-careers-framework, npq-registration, register-early-career-teachers-public and teacher-training-entitlement.

## Terraform directories and modules

- The Terraform directory varies per repo. Check the Makefile's `-chdir`. Most use `terraform/application`. Others use `terraform/aks`, `terraform/$(PLATFORM)`, `terraform/app` or `config/terraform/application`.
- tfvars are in `<tf dir>/config/<env>.tfvars.json`. Use JSON booleans.
- Services do not use a local `terraform-modules` checkout. `make vendor-modules` clones `DFE-Digital/terraform-modules` at `TERRAFORM_MODULES_TAG` into `<tf dir>/vendor/modules/aks`. The tag is usually `main` for review, `testing` for staging, and `stable` for production. A module change reaches an environment only after it is merged and the tag is moved.
