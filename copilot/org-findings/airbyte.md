# Airbyte

Seeded from team workspace notes (November to December 2026). Airbyte replicates Azure Postgres to BigQuery through the shared module `terraform-modules/aks/airbyte`. The Airbyte server for each namespace is deployed from this repo (`airbyte/`, see `airbyte/README.md`).

## How it works

- The module creates the Airbyte source (Postgres, logical replication), destination (BigQuery), connection, a GCP service account, the BigQuery dataset and a DB setup job.
- A stream-update job runs after deploy. Rails: `rake dfe:analytics:airbyte_deploy_tasks` (from the `dfe-analytics` gem). .NET: `dfe-analytics/apply-config.sh` when `use_legacy_dotnet_shim` is true (the default), otherwise `dfe-analytics/dfe-analytics config apply --path dfe-analytics/db-config.json`.
- Flags in service tfvars: `pg_airbyte_enabled` (replication on, restarts Postgres), `airbyte_enabled` (creates the connection), `connection_status` (`active` or `inactive`). Services mix JSON booleans and the string `"true"`: copy the type the service already uses.
- The Airbyte server URL is `https://airbyte-<namespace>.<cluster-ingress-domain>`. The namespace must be in `airbyte_namespaces` in `airbyte/terraform/config/<env>.tfvars.json` in this repo.

## Secrets

`AIRBYTE-CLIENT-ID`, `AIRBYTE-CLIENT-SECRET`, `AIRBYTE-WORKSPACE-ID`, `AIRBYTE-REPLICATION-PASSWORD` and `AIRBYTE-BQ-SA` must exist in the infrastructure Key Vault before a plan. Some services also need `AIRBYTE-CLIENT-ID` and `AIRBYTE-CLIENT-SECRET` in the application Key Vault.

The client ID, client secret and workspace ID come from the namespace's Airbyte server (instance-admin credentials are in the `airbyte-auth-secrets` secret in the namespace). `AIRBYTE-BQ-SA` is the full GCP service account email, usually starting `app-wif`. The replication password is created by hand following team standards (the module generates one only if it is not given).

## Learnings

- Provider credentials use `try()` (confirmed in check-performance-data, register-early-career-teachers-public and teaching-vacancies).
- Review apps: the Airbyte DB setup job fills the DB before `db:prepare`, so register-early-career-teachers-public replaces the migration args with `["exec","rails","db:schema:load","db:migrate"]` in `review.tfvars.json`.
- `connection_streams` is unused by the module.
- The module has a 60s `time_sleep` before the stream-update job.

## Hidden PII config

The app's hidden-PII config is `config/analytics_hidden_pii.yml` under `:shared` (Rails) or `AnalyticsSyncConfiguration.cs` (.NET).
