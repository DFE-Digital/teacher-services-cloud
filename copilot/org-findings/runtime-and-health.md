# Runtime, health probes and database

Source: local scan of service repos' `origin/*` refs, December 2026 (refs not fetched first). Items marked "confirmed" were re-checked with `git grep`/`git show`.

## Health endpoints

- The path a probe or `healthcheck:` uses must exist in the app. Read both before changing either.
- teaching-record-system: `/health` is a static response; `/status` is registered with `UseHealthChecks` (confirmed). Which one deploys use is not confirmed.
- get-information-about-pupils: the app maps `/status` only; the deploy workflow passes `healthcheck: health` (confirmed). Check what that resolves to before relying on it.
- teaching-school-hub-finder: `/healthcheck` returns `head :ok`, with no dependency checks (confirmed).
- Reported, not re-checked: StatusCake is disabled for get-into-teaching-app, GIAP and register-early-career-teachers-public.

## Postgres

- Versions differ per service. Confirmed: refer-serious-misconduct and access-your-teaching-qualifications use 18; teacher-success uses 16. Always read the service's tfvars.
- The variable name differs per service (`postgres_version`, `server_version`, `postgres_server_version`), as does the maintenance window variable. Check the service's `variables.tf`.

## Containers

- Ruby and .NET versions differ widely across services. Do not assume a shared base.

## Maintenance pages

Reported: most services have a `maintenance_page/` directory with `maintenance-image-push`, `maintenance-fail-over`, `enable-maintenance` and `disable-maintenance` Make targets. teaching-record-system and get-information-about-schools had none found.
