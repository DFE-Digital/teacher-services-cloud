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

`PR_NUMBER` in most repos. `PULL_REQUEST_NUMBER` in early-careers-framework, npq-registration and register-early-career-teachers-public. `pr_id` in teaching-vacancies. `APP_NAME` (for example `pr-<n>`) in register-trainee-teachers and teaching-record-system.

## Production confirmation

- `CONFIRM_PRODUCTION=yes` is the norm.
- teaching-vacancies needs `CONFIRM_PRODUCTION=YES`.
- teaching-record-system uses `CONFIRM_DEPLOY`.
- find-a-lost-trn's production target needs no confirmation. It checks `CONFIRM_DEPLOY` only in `deploy-azure-resources`.
- apply-for-qualified-teacher-status has no production confirmation check (`CONFIRM_PRODUCTION=true` appears only in its `ci` target).
- refer-serious-misconduct, access-your-teaching-qualifications, check-childrens-barred-list, get-into-teaching-app and schools-experience have no confirmation variable.
- teacher-services-cloud (this repo) uses `CONFIRM_TEST=yes`, `CONFIRM_PLATFORM_TEST=yes` and `CONFIRM_PRODUCTION=yes`. The `development` target needs `ENVIRONMENT=<name>` instead.

## Image variable

| Repo | Variable | Example |
|---|---|---|
| access-your-teaching-qualifications, check-performance-data, claim-additional-payments-for-teaching, education-provider-registry-public-API, get-information-about-pupils, register-early-career-teachers-public, teacher-success, teacher-training-entitlement | `DOCKER_IMAGE_TAG` | `DOCKER_IMAGE_TAG=<sha>` |
| apply-for-teacher-training, register-trainee-teachers, check-childrens-barred-list | `IMAGE_TAG` | `IMAGE_TAG=<sha>` |
| teaching-vacancies | `tag` | `tag=main-<full sha>` (never override `DOCKER_REPOSITORY`) |
| schools-experience | `IMAGE_TAG` (do not pass the prefix: `IMAGE_TAG_PREFIX` comes from `global_config`) | `IMAGE_TAG=<short sha>` |
| get-into-teaching-app | `DOCKER_IMAGE_TAG` | `DOCKER_IMAGE_TAG=sha-<short sha>` |
| find-a-lost-trn | `DOCKER_IMAGE` (full image) | `DOCKER_IMAGE=ghcr.io/dfe-digital/find-a-lost-trn:<full sha>` |
| apply-for-qualified-teacher-status, early-careers-framework, npq-registration | `DOCKER_IMAGE` (full image) | `DOCKER_IMAGE=<repo>:<sha>` |
| teaching-record-system | `IMAGE` (required, `dv_review` only) | `IMAGE=<image>` |

The tag defaults to the default branch (`main` or `master`) in some repos, which can differ from what is deployed. Pass the deployed SHA to avoid a spurious image diff. check-performance-data can also take `WORKER_DOCKER_IMAGE_TAG=<sha>`, which is optional.

## Other targets

`make <env> aks-console | aks-ssh | konduit` exist only in early-careers-framework, npq-registration, register-early-career-teachers-public and teacher-training-entitlement. `aks-runner` exists only in npq-registration and teacher-training-entitlement. `show-service` exists in many repos, so check the Makefile.

## Terraform directories and modules

- The Terraform directory varies per repo. Check the Makefile's `-chdir`. Most use `terraform/application`. Others use `terraform/aks`, `terraform/$(PLATFORM)`, `terraform/app` or `config/terraform/application`.
- tfvars are in `<tf dir>/config/<env>.tfvars.json`. Copy the type the service already uses for flags (JSON booleans or strings).
- Services do not use a local `terraform-modules` checkout. `make vendor-modules` clones `DFE-Digital/terraform-modules` at `TERRAFORM_MODULES_TAG` into `<tf dir>/vendor/modules/aks` (apply-for-qualified-teacher-status uses `vendor/modules/dfe-terraform-modules`). The tag is usually `main` for review, `testing` for staging, and `stable` for production. A module change reaches an environment only after it is merged and the tag is moved.
