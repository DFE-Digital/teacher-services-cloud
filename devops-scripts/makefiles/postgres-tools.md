# PostgreSQL Tools

## Updating and testing consumer repositories

List consumer repositories in `devops-scripts/updates/postgres-tools/repos.csv` with the header `repo,test_env`,
followed by one repository folder name and test environment per row. Both scripts
resolve repositories as siblings of this repository, or under `BASE_DIR` if set.

- `./devops-scripts/updates/postgres-tools/update-repos.sh -b <branch> -m "<message>" [-s] [-p]`
  updates workflows and the Makefile stub, commits and pushes. The `test_env`
  column is ignored by the updater.
  Its summary is saved to a date-stamped `update-repos-*.txt` file next to the
  script and displayed in the terminal. Edit `REPORT_DIR` in
  `./devops-scripts/updates/postgres-tools/update-repos.sh` to change the folder; it is created if needed, and
  each run creates a separate report.
  Add `-p` to create a PR or update the branch's existing open PR, including
  when no new file changes are needed. The first line of `update/pull-request.md`
  supplies the title; the remaining lines supply the description verbatim.
  This requires authenticated `gh` access. The PR receives an existing label
  matching `devops` case-insensitively (for example `DevOps`); labels are never
  created. Missing labels or GitHub failures mark the repository as failed.
  Repositories with only PR metadata updates remain in the unchanged category
  of the report.
- `./devops-scripts/updates/postgres-tools/test-repos.sh` runs
  `make <test_env> postgres-tools-action-inputs` from each repository root.
  Output must contain exactly one assignment for each of `cluster_name`,
  `cluster_rg`, `namespace`, `storage_account_name`, `deployment_name`,
  `db_tools_pod_name`, and `container_name`, with no empty or whitespace-only
  values or additional output.

The test script reports passed and failed repositories, continues after failures,
and exits nonzero if any repository fails. It also saves the summary to a
date-stamped `test-repos-*.txt` file next to the script and prints its path.
Edit `REPORT_DIR` in `./devops-scripts/updates/postgres-tools/test-repos.sh` to change the output folder; the
folder is created if needed. Each run creates a separate report.
It invokes the consumer Makefile, so
any prerequisites or side effects defined there will also run.

Back up, list, and restore PostgreSQL databases using a temporary tools pod in AKS. The scripts in `scripts/` are shared by this composite action and the Makefile integrations in the consumer repositories.

Supported operations:

- `backup` - Create a PostgreSQL backup and upload it to Azure Blob Storage.
- `list-backups` - List backup files in Azure Blob Storage.
- `restore` - Restore a backup to the database configured in the application's deployment.
- `restore-custom` - Restore a backup to a specified PostgreSQL server and database.

The action creates a temporary db-tools pod and runs the requested operation. The operation scripts clean up the pod and SAS secret when they complete. The caller must authenticate to Azure before invoking the action.

## Permissions and authentication

For GitHub Actions OIDC, grant the workflow:

```yaml
permissions:
  id-token: write
```

Log in to Azure in a preceding step using the same client, tenant, and subscription IDs passed to the action.

## Inputs

| Input | Description | Required |
| --- | --- | --- |
| `operation` | `backup`, `list-backups`, `restore`, or `restore-custom` | Yes |
| `azure-client-id` | Azure client ID used to configure kubelogin | Yes |
| `azure-subscription-id` | Azure subscription ID | Yes |
| `azure-tenant-id` | Azure tenant ID | Yes |
| `cluster-name` | Target AKS cluster name | Yes |
| `cluster-rg` | Resource group containing the AKS cluster | Yes |
| `namespace` | Kubernetes namespace containing the application deployment | Yes |
| `storage-account-name` | Azure storage account for database backups | Yes |
| `deployment-name` | Application deployment used to discover its database secret | Yes |
| `db-tools-pod-name` | Name for the temporary PostgreSQL tools pod | Yes |
| `container-name` | Azure Blob Storage container | Yes |
| `restore-file` | Backup file to restore; required for both restore operations | No |
| `destination-server` | Destination PostgreSQL server for `restore-custom` | No |
| `destination-database` | Destination database for `restore-custom` | No |

For `restore-custom`, provide both destination inputs. The target server and database must already exist.

## Output

- `backup_filename` - Name of the backup blob created by the `backup` operation.

## Example: backup

```yaml
permissions:
  id-token: write

steps:
  - uses: actions/checkout@v7

  - uses: azure/login@v3
    with:
      client-id: ${{ secrets.AZURE_CLIENT_ID }}
      tenant-id: ${{ secrets.AZURE_TENANT_ID }}
      subscription-id: ${{ secrets.AZURE_SUBSCRIPTION_ID }}

  - uses: DFE-Digital/github-actions/postgres-tools@<pinned-commit-sha>
    with:
      azure-client-id: ${{ secrets.AZURE_CLIENT_ID }}
      azure-subscription-id: ${{ secrets.AZURE_SUBSCRIPTION_ID }}
      azure-tenant-id: ${{ secrets.AZURE_TENANT_ID }}
      operation: backup
      cluster-name: ${{ vars.AKS_CLUSTER_NAME }}
      cluster-rg: ${{ vars.AKS_CLUSTER_RESOURCE_GROUP }}
      namespace: ${{ vars.APP_NAMESPACE }}
      storage-account-name: ${{ vars.POSTGRES_BACKUP_STORAGE_ACCOUNT }}
      deployment-name: ${{ vars.APP_DEPLOYMENT_NAME }}
      db-tools-pod-name: ${{ vars.DB_TOOLS_POD_NAME }}
      container-name: database-backup
```

For listing, set `operation: list-backups`. For a regular restore, set `operation: restore` and provide `restore-file`. For a custom restore, use `operation: restore-custom` and also provide `destination-server` and `destination-database`.

## Using the scripts from Makefiles

The action and Makefile callers run the same scripts from this directory. A Makefile should fetch a **full commit SHA** of `DFE-Digital/github-actions` into a cache (the example repositories pin `POSTGRES_TOOLS_REF`), then set up Azure/Kubernetes credentials and call the scripts with their required environment variables.

Rather than copying the recipes, service Makefiles can include `templates/Makefile-standard` from the fetched cache. Define the service variables (`NAMESPACE`, `DEPLOYMENT_NAME`, `SERVICE_SHORT`, `AZURE_RESOURCE_PREFIX`) and the `get-cluster-credentials` target, set `POSTGRES_TOOLS_REF` (a branch or tag) and add a rule that clones the repository to `$(POSTGRES_TOOLS_CACHE_DIR)` followed by `-include $(POSTGRES_TOOLS_CACHE_DIR)/postgres-tools/templates/Makefile-standard`. GNU make builds the missing include and restarts. Run `make postgres-tools-fetch` to refresh the cached copy. See `templates/Makefile-service-specific` and the consumer repositories for examples.

The common operation flow is:

1. `create-backup-secret.sh` with `STORAGE_ACCOUNT_NAME`, `CONTAINER_NAME`, `NAMESPACE`, `EXPIRY`, `SAS_PERMISSIONS`, and `BLOB_URL`.
2. `create-db-tools-pod.sh` with `NAMESPACE`, `DB_TOOLS_POD_NAME`, `SECRET_REF_NAME`, and `TEMPLATE_FILE`.
3. One of `db-backup.sh`, `db-list-backups.sh`, `db-restore.sh`, or `db-restore-custom-target.sh`, with `NAMESPACE` and `DB_TOOLS_POD_NAME`. The custom restore script also requires `DESTINATION_SERVER` and `DESTINATION_DATABASE`.

Each operation script cleans up the temporary pod and SAS secret by default. Set `CLEANUP_DB_TOOLS_POD=false` only when intentionally retaining the pod for an interactive session, and use `cleanup-db-tools-pod.sh` when finished.

The shared scripts require Bash, Azure CLI, `kubectl`, `jq`, `envsubst`, and Python 3 on the runner. PostgreSQL client tools and `azcopy` run inside the tools pod.

## Using AKS dynamically created Pod to run DB Backups and Restores

### Overview
This pod definition allows for use of an AKS pod to handle specific database-related operations that are proving unreliable via GitHub runners, namely backup (and restore) of large databases. This should work around network connectivity issues between GitHub runners and the target resources by keeping all actions within the Azure data plane.

There are various assumptions and limitations implicit from the design of these operations:
Single instance of the pod per namespace - with the expectation this pod will typically be used for DB backup or restore operations a single instance is assumed and checked for before standard operations.

Limited access from the pod - by default a limited life SAS token is passed to the pod granting access only to the database backup container.

Limited tooling - Only AzCopy and Postgres client tools are installed, no Az CLI.

For standard backup and restore operations, the pod is run interactively, feeding operations and errors back to the user or GitHub runner.

### Operation

#### Standard Environment Backup

For Test or Production Cluster:
`make <Environment> aks_db_job_backup`

For development cluster:
`make <Environment> aks_db_job_backup PR_NUMBER=<PR Number> CLUSTER=<Cluster Name, e.g. cluster4> `

#### Standard Environment Restore (to primary database)

For Test or Production Cluster:
`make <Environment> aks_db_job_restore` RESTORE_FILE=<Filename, e.g. postgres-backup-2026-08-11_094602.sql>

For development cluster:
`make <Environment> aks_db_job_restore PR_NUMBER=<PR Number> CLUSTER=<Cluster Name, e.g. cluster4> ` RESTORE_FILE=<Filename, e.g. postgres-backup-2026-08-11_094602.sql>

#### Interactive Use of Pod

##### Connecting to an existing pod (e.g. when there has been an error in a backup or restore job)

For Test or Production Cluster:
`make <Environment> aks_db_job_interactive_join`

For development cluster:
`make <Environment> aks_db_job_interactive_join PR_NUMBER=<PR Number> CLUSTER=<Cluster Name, e.g. cluster4> `

##### Creating a new pod

For Test or Production Cluster:
`make <Environment> aks_db_job_interactive_new`

For development cluster:
`make <Environment> aks_db_job_interactive_new PR_NUMBER=<PR Number> CLUSTER=<Cluster Name, e.g. cluster4> `

##### Killing backup and restore pods

A choice has been made to limit the pod to a single instance per namespace to prevent duplicate actions. The pod created to handle the backup should be killed after completion but if it errors it is likely to not complete this step. In this case it should manually be killed off (or used for investigation and then killed). If a pod is manually created it will not be automatically killed, this will need to be done manually.

For Test or Production Cluster:
`make <Environment> aks_db_job_backup`

For development cluster:
`make <Environment> aks_db_job_backup PR_NUMBER=<PR Number> CLUSTER=<Cluster Name, e.g. cluster4> `

### Non-Standard Operation

Currently, non-standard operations such as backing up a PTR will need to be run via an interactive pod.

#### Backups of non-standard servers (e.g. PTRs)

1. Get the current DATABASE_URL while connected to a pod `echo $DATABASE_URL`
2. Change the server name to the PTR version and export it back out for use in later commands...
`export DATABASE_URL="postgres://postgres:<existing password>@<ptr name>.postgres.database.azure.com:5432/<database>?sslmode=require"`
3. Run pg_dump, either using the same command as in the backup script or customising it to suit the use case, e.g.

```
pg_dump \
  -d "$DATABASE_URL" \
  -E utf8 \
  --clean \
  --compress=1 \
  --if-exists \
  --no-owner \
  --verbose \
  --no-password \
  -f pg_backup.gz \
  2>&1 | tee pg_dump.log
```

4. Obtain a SAS URL with create permission for the target storage account, and export it as `SAS_TOKEN="<token>"` (the default for an interactive session is read-only).

5. Join the blob URL and backup filename (pick a new name based on the date and time, for example `postgres-backup-2026-08-24_082726.sql`) and export it to an environment variable:
   `export AZURE_STORAGE_SAS_URL="<URL+SAS>"`

6. Use AzCopy to copy the backup file to the storage account:
```
    azcopy cp ./pg_backup.gz "$AZURE_STORAGE_SAS_URL"
```

### Troubleshooting

Adding `VERBOSE=1` to the command will show selected variable values that may be of interest in troubleshooting, as well as echo the commands from the Makefile, e.g. `make <Environment> aks_db_job_interactive_join VERBOSE=1`

#### CRLF Issues running on Windows WSL
Typical errors will be something like:
```
: invalid option nameup-secret.sh: line 2: set: pipefail
make: *** [Makefile:482: aks_db_job_prepare_interactive] Error 2
```
By default, Git converts line endings based on the OS and direction (e.g. on checkout to Windows, CRLF line endings are used and converted to LF when pushed to the remote). This is generally beneficial, but Bash and other scripts running on WSL may fail with the error shown above.
As we typically want the standard git behaviour the best option seems to be to explicitly change the line endings for script files as required.
Test with `file scripts/<filename.sh>` if you see `shell script, ASCII text executable, with CRLF line terminators` then you'll need to convert it.

This command will handle a single file.
```
sed -i 's/\r$//' scripts/<filename.sh>
```

This modifies files that actually contain CRLF line endings, avoiding unnecessary file changes.
```
find ./scripts -name "*.sh" -exec grep -Il $'\r' {} + | xargs sed -i 's/\r$//'
```
