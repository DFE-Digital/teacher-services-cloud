# Ownership and service agent files

Source: service repos' default branches (`origin/main` or `origin/master`), fetched and re-checked in December 2026.

## CODEOWNERS

- Confirmed: refer-serious-misconduct and access-your-teaching-qualifications route `/.github/`, `/terraform/` and `Makefile` to `@DFE-Digital/teacher-services-infrastructure` plus the service team.
- Many other services were reported as having no CODEOWNERS. Check the repo before assuming infra review is automatic.

## Existing agent instructions in service repos

Confirmed on each default branch to have `AGENTS.md`, `CLAUDE.md` or `.claude`: apply-for-teacher-training, apply-for-qualified-teacher-status, teaching-record-system, get-information-about-pupils, check-performance-data, teaching-vacancies (includes a `guard-bash.rb` hook and copilot instructions) and register-early-career-teachers-public.

When working in one of these repos, read its own agent file as well as this repo's `AGENTS.md`. This repo's rules still apply to infrastructure and production safety. If the two conflict, ask the user.
