# Pipelines, modules and versions

Source: local scan of service repos' `origin/main` (`origin/master` for some) refs, December 2026. Refs were not fetched first, so they reflect the last fetch. Spot-checked with `git grep` on a sample; unchecked items say so.

## terraform-modules tags

- Usual pattern: review `main`, staging/test/QA `testing`, production `stable`.
- Never assume a service follows the convention. Read its config. Tags move, so do not record which commit a tag points at.

## Shared GitHub Actions

- Most services call `DFE-Digital/github-actions/*` at `@master`.
- Some services pin an action to a ref instead. Read the service's workflow.
- `deploy-to-aks` takes `healthcheck` (a path, run against the deployed URL) and `smoke-test` (default false).

## Review-app labels and deploy order

- Reported as the usual PR label for a review app: `deploy` (not re-checked). Exceptions: refer-serious-misconduct uses `deploy-aks` (confirmed); apply-for-teacher-training uses `deploy_v2` (reported).
- Reported, not re-checked: most services deploy to production on push to main. Exceptions: Find-Teachers-For-Research is manual (`workflow_dispatch`).
- claim-additional-payments-for-teaching runs on `master`, and its test deploy `needs` production (confirmed in `build_and_deploy.yml`).
