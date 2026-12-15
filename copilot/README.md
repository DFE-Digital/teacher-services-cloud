# New to SD infra? Start here

How to use GitHub Copilot CLI on the SD infra team: how to set it up, what it is approved to do, what it won't do, and what we want to add once it is approved. The exact rules Copilot follows are in [AGENTS.md](../AGENTS.md).

Copilot is an assistant. You keep full ownership of any code, configuration or command you commit or run. Treat everything it produces as untrusted code from an external contributor.

## How it works: this repo is your base

Always start Copilot from the root of `teacher-services-cloud`, even when the work is in a service repo.

```
teacher-services-cloud/                 <- start Copilot here: team rules and findings
  ├── /add-dir ~/repos/apply-for-teacher-training      <- the service you are working on
  └── /add-dir ~/repos/register-trainee-teachers
```

- This repo holds the team rules (`AGENTS.md`), the cluster overview and the cross-service findings (`copilot/`). They only load when Copilot starts here.
- Copilot works on your clones of the service repos from here. It finds the clone, adds it with `/add-dir`, and runs `git` and `gh` inside it. PRs are raised in the service repo, not here.
- Copilot reads `AGENTS.md` from the repository root, so start it from the root of this repo.

## Day one setup

Do this once.

1. **Install Copilot CLI** and sign in with your DfE GitHub account (`copilot` runs). Copilot is the only approved AI coding tool when you are logged in with a DfE account.
2. **Clone this repo and your service repos.** Service repos can be anywhere on your machine.
   ```shell
   git clone https://github.com/DFE-Digital/teacher-services-cloud.git
   cd teacher-services-cloud
   git checkout main && git pull
   ```
3. **Start Copilot from the root of this repo.**
   ```shell
   copilot
   ```
4. **Trust the folder** when asked. Choose "Yes, and remember this folder".
5. **Check it loaded.** Run `/instructions` and check `AGENTS.md` is listed.
6. **Give your repos folder.** The first time you ask Copilot to work on a service, it asks where your DFE-Digital repos are cloned. With your confirmation, it saves the path in `~/.copilot/copilot-instructions.md` (your personal file, not shared). It will not ask again.

## What you can do

Copilot is approved for these tasks only: inline suggestions, coding (application code, infrastructure as code, CI/CD code and scripts), creating and updating documentation, and searching our GitHub repositories for specific issues or configuration settings.

### Look things up in the repos

- **Service details:** which Make variable, image variable or namespace a service uses.
- **Differences between environments:** compare a service's tfvars, for example "why does staging have 2 replicas and production 4?"
- **Who a module change affects:** before changing `terraform-modules`, list every service that uses the module and the inputs it passes.
- **Terraform versions:** the spread across repos, and workflows that hard-code a version.
- **Runbooks:** find the right one in `documentation/` and walk you through it.
- **What is deployed:** the latest deployment recorded in GitHub for a service and environment.

### Write and change things, through PRs

Copilot proposes each change and edits only after you say "go". It asks before changing a Dockerfile and does not change service application code unless you explicitly tell it to, after it has explained why.

- **Infra changes in service repos:** tfvars, Makefiles and workflows, then a PR with the repo's template. Copilot asks for the Trello card.
- **The same change in many repos:** for example a Terraform version bump, including the workflows that hard-code it.
- **Onboard a new service** from `templates/new_service`.
- **Fix a runbook** when a step turns out to be wrong.
- **Documentation:** create and update it.

### Review

- A teammate's Terraform or workflow PR, your own change before you raise a PR, or a Dependabot provider bump (read the changelog and flag breaking changes).

## Safe first tasks

1. "Which Make variable does `<service>` use for the Docker image?"
2. "Read the `documentation/` runbook for upgrading AKS and list the steps."
3. "What does `make test terraform-plan` run, and in what order?" (Copilot explains it; you run it.)
4. "Compare `<service>`'s tfvars between development and production."

## What Copilot will not do

- **Connect to Azure, AKS or monitoring.** No `az`, `kubectl`, `terraform plan` or `apply`, `make <env> ...`, database or console, in any environment, and it never gets credentials. It can write the commands for you to run yourself.
- **Read or reference secrets, tokens, logs or stack traces.** Never paste them into Copilot either.
- **Build or deploy** any service.
- **Use skills, plugins or MCP servers** that are not approved.
- **Turn on automated Copilot PR reviews** in our infrastructure repos.
- **Change service application code** unless you explicitly tell it to, after it has explained why. Most services belong to other teams. It writes up the problem with the file, the line and the evidence, and you hand it to the owning team.
- **Bypass required reviews.**
- **Put vulnerabilities, secrets or credentials in `copilot/`.** The repo is public.
- **Add AI attribution** to your commits or PRs.

## What it must ask you first, every time

| It wants to | Why you decide |
|---|---|
| `git push` | You get told which workflows it will trigger first |
| Run a `gh` command that writes (PRs, issues, comments, labels, workflow runs) | It changes shared state |
| Edit a file | It discusses first and waits for you to say "go" |
| Change a Dockerfile | The service team may own it |

It asks for the permissions it needs once, in one batch, at the start of a task, with a plain reason for each. That batch never covers the pushes and writes above: those are asked every time.

## What to check yourself

- Copilot can be wrong. Check any command, script or SQL query it writes against the Makefile, and try it on development first (or test if development is not suitable). Use dry-run options where possible.
- Check any external dependency it suggests is suitable, including GitHub Actions and Docker images.
- Flag complex Copilot-written logic in the PR so the reviewer knows. Keep PRs small enough for a human to review.
- Check the findings in `copilot/org-findings/` against the source before relying on them. The files in `copilot/` describe cluster access for you, not for Copilot.

## When it gets something wrong

1. Stop it and say what is wrong.
2. Check the fact yourself.
3. If a rule or a finding in this repo is wrong, raise a PR. Copilot shows you the change when it spots one, and only edits after you say "go".
4. Tell the team, so the rules get fixed rather than everyone hitting the same problem.

## Want to do, needs approval

These are not approved yet, so Copilot will not do them and nothing in this repo enables them. Each needs approval from the DfE Infrastructure Team Lead or Manager. When one is approved, it moves up into "What you can do" and `AGENTS.md` changes in a reviewed PR. The full working version is on PR [#737](https://github.com/DFE-Digital/teacher-services-cloud/pull/737).

| Want | What it would let Copilot do | Why it needs approval |
|---|---|---|
| Read-only cluster access in development, platform-test and test | Diagnose failing pods, check capacity, compare deployed images with `main`, check Airbyte and Postgres health, find review apps left behind | Connects to cloud subscriptions and clusters with DfE accounts, and uses tokens and logs |
| Production read-only, enforced by a hook | The same checks in production | As above, plus we need a technical block, not only a written rule (spikes on the Trello board) |
| Writes in non-production, each one approved | `terraform apply`, restart, scale, roll out, delete, and changes to your own PR's review app | Guidelines say Copilot must not build or deploy |
| Incident write-ups from logs and events | A timeline and postmortem drafted from workflow runs, logs and events | Guidelines ban referencing logs and stack traces |
| Plugins: `superpowers`, `terraform`, `azure` | Shared skills across the team | Skills must be approved, and plugins may bring MCP servers (not yet checked) |
| `security-audit` skill | Static audits of a service from its source, then saving an architecture summary to `copilot/service-findings/` | Skills must be approved. We have not agreed a safe sandbox for running code, so audits would be static only |
| Infrastructure audits across repos and Azure | Workflow hygiene, Dependabot and CODEOWNERS coverage, Postgres versions and backups, dangling DNS, unused resources, alert coverage | Not an approved task, and the Azure ones need cloud access |

## Keeping it up to date

- The rules are in [AGENTS.md](../AGENTS.md). The findings are in [org-findings/](org-findings/). Change them through a normal PR. Changes to them do not trigger a deploy.
- Copilot tries to keep `copilot/` accurate as you work (see "Documentation in this repo" in [AGENTS.md](../AGENTS.md)). If it spots a wrong `make` command or learns something useful, it shows you the change and prompts you to raise a PR.
- Run `git pull` on `main` now and then to get rule changes.
- If DfE policy changes in a way that conflicts with these rules, confirm the change with the DfE Infrastructure Team Lead or Manager, then update `AGENTS.md` and this file.

## If something is wrong

- **Rules not applied:** you probably started Copilot outside the root of this repo. Check `/instructions`.
- **Asked for your repos folder again:** check that `~/.copilot/copilot-instructions.md` has a line starting `Service repos folder:`.
