# Pipelines, modules and versions

Source: local scan of service repos' `origin/main` (`origin/master` for some) refs, December 2026. Refs were not fetched first, so they reflect the last fetch. Spot-checked with `git grep` on a sample; unchecked items say so.

## terraform-modules tags

- `testing` and `origin/main` both pointed at `34e3320` (`v0.93.0`). `stable` pointed at `6364e1a` (`v0.92.0`).
- Pattern seen in most scanned services (not checked for every one): review `main`, staging/test/QA `testing`, production `stable`.
- Confirmed exception: register-early-career-teachers-public production uses `main` (`config/global_config/production.sh`).
- Reported by the scan but not re-checked: check-childrens-barred-list test uses `main`; Find-Teachers-For-Research development uses `testing`; CPD preproduction uses `stable`.
- Never assume a service follows the convention. Read its config.

## Shared GitHub Actions

- Most services call `DFE-Digital/github-actions/*` at `@master`.
- Confirmed pinned: register-trainee-teachers pins `validate-infra@660149b0…`.
- Reported, not re-checked: check-childrens-barred-list pins `maintenance`; GIAP and register-early-career-teachers-public pin `sonarscan-dotnet`.
- `deploy-to-aks` takes `healthcheck` (a path, run against the deployed URL) and `smoke-test` (default false).

## Review-app labels and deploy order

- Reported as the usual PR label for a review app: `deploy` (not re-checked). Exceptions: refer-serious-misconduct uses `deploy-aks` (confirmed); apply-for-teacher-training uses `deploy_v2` (reported).
- Reported, not re-checked: most services deploy to production on push to main. Exceptions: Find-Teachers-For-Research is manual (`workflow_dispatch`).
- claim-additional-payments-for-teaching runs on `master`, and its test deploy `needs` production (confirmed in `build_and_deploy.yml`).

## Terraform version

`1.14.5` was reported everywhere, but the operator differs (`= 1.14.5`, `1.14.5`, `~> 1.14.5`).
