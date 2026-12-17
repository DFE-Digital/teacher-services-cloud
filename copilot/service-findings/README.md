# Service findings

One folder per service, named after its repo (`copilot/service-findings/<repo>/`). Each holds what we learned about that service, starting with the `architecture.md` produced by a security audit.

Copilot checks this folder when you start work on a service (rule 27), and keeps it up to date as you work, from any source, not just audits (rule 28).

This repo is public. This is the architecture summary only, never the audit report. Keep to architecture and how the service is built and deployed. Do not put vulnerabilities, unconfirmed security leads, weaknesses, credentials or default values in here (rule 18). Those go to the owning team.

| Service | Contents |
|---|---|
| `get-information-about-schools` | `architecture.md` (audit of commit `e67f2d0`) |
| `refer-serious-misconduct` | `architecture.md` (audit of 2026-12-09, commit `e5a8870d`) |
