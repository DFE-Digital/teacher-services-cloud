# Airbyte

Seeded from team workspace notes (November to December 2026). Airbyte replicates Azure Postgres to BigQuery through the shared module `terraform-modules/aks/airbyte`. The Airbyte server for each namespace is deployed from this repo (`airbyte/`, see `airbyte/README.md`).

## How it works

- The module creates the Airbyte source (Postgres, logical replication), destination (BigQuery), connection, a GCP service account, the BigQuery dataset and a DB setup job.
- A stream-update job runs after deploy. Rails: `rake dfe:analytics:airbyte_deploy_tasks` (from the `dfe-analytics` gem). .NET: `dfe-analytics/apply-config.sh`.
- Flags in service tfvars: `pg_airbyte_enabled` (replication on, restarts Postgres), `airbyte_enabled` (creates the connection), `connection_status` (`active` or `inactive`). Use JSON booleans.
- The Airbyte server URL is `https://airbyte-<namespace>.<cluster-ingress-domain>`. The namespace must be in `airbyte_namespaces` in `airbyte/terraform/config/<env>.tfvars.json` in this repo.

## Secrets

`AIRBYTE-CLIENT-ID`, `AIRBYTE-CLIENT-SECRET`, `AIRBYTE-WORKSPACE-ID`, `AIRBYTE-REPLICATION-PASSWORD` and `AIRBYTE-BQ-SA` must exist in the infrastructure Key Vault before a plan. `AIRBYTE-CLIENT-ID` and `AIRBYTE-CLIENT-SECRET` must also be in the application Key Vault.

The client ID, client secret and workspace ID come from the namespace's Airbyte server (instance-admin credentials are in the `airbyte-auth-secrets` secret in the namespace). `AIRBYTE-BQ-SA` is the `app-wif-<service>-<env>` service account email in GCP. The replication password is generated.

## Learnings

- Provider credentials must use `try()`. Do not gate them on `airbyte_enabled`, or destroying a review app or disabling Airbyte fails.
- `Airbyte_workflow_IAM` is required, bound to each repo's Workload Identity principalSet. Without it the deploy gets 403s on `ecf-bq`.
- Review apps: the Airbyte DB setup job fills the DB before `db:prepare`, so replace the migration args with `["exec","rails","db:schema:load","db:migrate"]`. `schema:load` does not alter existing enum types, so delete the review app if a half-migrated DB is left behind.
- `connection_streams` is unused by the module.
- A `depends_on = [module.migration]` on `module.airbyte` creates a cycle. Any wait has to live in the module (it has a 60s `time_sleep` before the stream-update job).
- With `create_bigquery_dataset: false`, the pod does not get the BigQuery or Workload Identity env vars, so `apply_policy_tags` fails with `ConfigurationError`.
- Daily Postgres memory spikes on `Standard_B1ms` servers were not caused by Airbyte (checked 2026-11-27 by comparing Postgres logs and metrics in the spike window against a quiet window). Every B1ms server in the production subscription ramps to 90-96% once a day, and the spike hour changed on the same days across servers. The cause is unconfirmed; it looks like an Azure platform task, and only Azure support can confirm. The `<server>-pg-memory` alert (average over `alert_window_size` PT5M above `azure_memory_threshold` 80) fires on it. Changing the alert window is a team decision, not a fix.

## Verify a sync

Count policy-tagged columns in BigQuery (`<service_short>_airbyte_<env>`) with `bq show --schema --format=prettyjson <project>:<dataset>.<table>`. Compare them with the app's hidden-PII config (Rails: `config/analytics_hidden_pii.yml` under `:shared`; .NET: `AnalyticsSyncConfiguration.cs`).
