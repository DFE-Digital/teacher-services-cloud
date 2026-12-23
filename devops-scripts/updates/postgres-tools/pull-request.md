Pod-based backup with central action

## Context

This change aligns the backup workflows with the central pod-based backup actions. The backup actions are managed by a set of shared scripts and Makefile recipes. See [postgres-tools.md](../../makefiles/postgres-tools.md).

[GitHub Actions PR 288](https://github.com/DFE-Digital/github-actions/pull/288)

## Changes proposed in this pull request
- Adds an include for the remote Makefile that handles pod-based backup actions. See the associated GitHub Actions PR.

## Guidance to review
Evaluate the Makefile and the associated backup and restore workflows.

See [GitHub Actions PR 288](https://github.com/DFE-Digital/github-actions/pull/288) for testing details.

## Before Merging
- Choose whether to use the existing scheduled PostgreSQL backup or the new pod-based backup, and disable the schedule for one.
- Review workflows to check whether they perform database operations such as copy and sanitise. If they do, do not merge; create an infrastructure card to ensure they continue working with the new PostgreSQL tools.
- Review the disaster recovery documentation and update it to include the new workflows.
- Create an associated PR to turn off public access for the backup storage account once pod-based backups are in use.