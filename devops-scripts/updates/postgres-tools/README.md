# Postgres-tools Update

Update repos listed in repos.csv, `-s` squash commits for the given branch, `-p` create a pull request using the `pull-request.md` file.
```
./devops-scripts/updates/postgres-tools/update-repos.sh -b 3186-pod-backup-au -m "update to use central pod based backup action" -s -p
```

Test running `make <env> postgres-tools-action-inputs` for each repo, ensuring that 7 expected keys are returned and each has a value.
```
./devops-scripts/updates/postgres-tools/ -b 3186-pod-backup-test -m "test list backups" -s
```
Summary reports of success and failures are written to the ./reports folder by default.

Review script files for more details on usage.

Retrieve a list of repositories that `teacher-services-infrastructure` have access to.
```
gh api --paginate "orgs/DFE-Digital/teams/teacher-services-infrastructure/repos" --jq '.[].name' | sort -f > repositories.txt
```