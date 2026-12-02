# Org findings

Cross-service facts the team has confirmed while working on services that deploy to our cluster.

## How to add a finding

- Only add facts you have checked. Say how and when (command, link or date).
- Put it in the topic file it belongs to, or create a new one and list it below.
- Keep entries short. Remove or correct entries that stop being true.
- Findings go in through a normal PR. Changes under `documentation/` do not trigger a deploy.

## Topics

- [makefile-and-environments.md](makefile-and-environments.md): per-service Make variables and confirmation flags.
- [production-access.md](production-access.md): kube contexts, PIM access and Key Vault naming.
- [airbyte.md](airbyte.md): Airbyte conventions and findings.
