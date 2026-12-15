# Org findings

A compact digest of cross-service facts, so an agent doesn't have to find and read many service READMEs, Makefiles and config files. It is not documentation. Each entry is a short fact. Go to the source for detail.

Entries are marked "confirmed" (checked) or "reported" (from a scan, not re-checked). Treat "reported" as a lead, not a fact.

## How to add a finding

- Add only facts you have checked, with the source (repo and file, command or link) and the date.
- One short line per fact. Link or name the source instead of explaining it.
- Put it in the topic file it belongs to, or create a new one and list it below.
- Remove or correct entries that stop being true.
- Findings go in through a normal PR. Changes under `copilot/` do not trigger a deploy.

## Topics

- [makefile-and-environments.md](makefile-and-environments.md): per-service Make variables and confirmation flags.
- [cluster-access.md](cluster-access.md): cluster names, getting cluster credentials, PIM and Key Vault naming.
- [airbyte.md](airbyte.md): Airbyte conventions and findings.
- [service-map.md](service-map.md): which service repos deploy into which namespace.
- [pipelines-and-modules.md](pipelines-and-modules.md): terraform-modules tag convention, shared actions, review-app labels, deploy order.
- [runtime-and-health.md](runtime-and-health.md): health probes, Postgres versions, containers, maintenance pages.
- [ownership-and-agent-files.md](ownership-and-agent-files.md): CODEOWNERS and agent files in service repos.
