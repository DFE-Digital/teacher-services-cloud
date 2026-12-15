# Runtime, health probes and database

Source: service repos' default branches (`origin/main` or `origin/master`), fetched and re-checked in December 2026. Items marked "confirmed" were checked with `git grep`/`git show`.

## Health endpoints

- The path a probe or `healthcheck:` uses must exist in the app. Read both before changing either.
- teaching-record-system: `/health` (a static "OK") and `/status` (`UseHealthChecks`) both exist. Deploys and probes use `/health` (confirmed).
- get-information-about-pupils: both `/health` (`HealthController`) and `/status` exist. Deploys and probes use `/health` (confirmed).
- teaching-school-hub-finder: `/healthcheck` returns `head :ok`, with no dependency checks (confirmed).
- StatusCake is disabled for get-information-about-pupils (its `statuscake.tf` is commented out). It is active in get-into-teaching-app and register-early-career-teachers-public (`enable_monitoring: true`) (confirmed).

## Postgres

- Versions differ per service. Confirmed: refer-serious-misconduct and access-your-teaching-qualifications use 18; teacher-success uses 16. Always read the service's tfvars.
- The variable name differs per service (`postgres_version`, `server_version`, `postgres_server_version`), as does the maintenance window variable. Check the service's `variables.tf`.

## Containers

- Ruby and .NET versions differ widely across services. Do not assume a shared base.

## Maintenance pages

Confirmed against each default branch: most services have a `maintenance_page/` directory with `maintenance-image-push`, `maintenance-fail-over`, `enable-maintenance` and `disable-maintenance` Make targets. teaching-record-system and get-information-about-schools have none.
