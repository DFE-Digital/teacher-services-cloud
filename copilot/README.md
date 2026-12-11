# New to SD infra? Start here

How to work as a devops engineer on the SD infra team with GitHub Copilot CLI: how to set it up, what it can do for you, what it won't do, and when it must stop and ask you. The exact rules Copilot follows are in [AGENTS.md](../AGENTS.md).

## How it works: this repo is your base

Always start Copilot from the root of `teacher-services-cloud`, even when the work is in a service repo.

```
teacher-services-cloud/                 <- start Copilot here: team rules, plugins, findings
  ├── /add-dir ~/repos/apply-for-teacher-training      <- the service you are working on
  └── /add-dir ~/repos/register-trainee-teachers
```

- This repo holds the team rules (`AGENTS.md`), the shared plugins (`.github/copilot/settings.json`), the cluster overview and what we know about each service (`copilot/`). They only load when Copilot starts here.
- Copilot works on your clones of the service repos from here. It finds the clone, adds it with `/add-dir`, and runs `git` and `gh` inside it. PRs are raised in the service repo, not here.
- Cluster access comes from here too: `make <env> get-cluster-credentials`.
- If you start Copilot inside a service repo instead, none of the team rules or plugins load.

## Day one setup

Do this once.

1. **Install the tools.** Copilot CLI (signed in, `copilot` runs), `az` (signed in with `az login`), `kubelogin`, `kubectl`, `make` and `gh`. See [developer onboarding](../documentation/developer-onboarding.md) for access requests and PIM.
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
4. **Trust the folder** when asked. Choose "Yes, and remember this folder". Trusting it installs and turns on the team plugins (`superpowers`, `terraform`, `azure`) for this repo only.
5. **Check it loaded.** Run `/instructions` and check `AGENTS.md` is listed. Run `/plugin` and check the three plugins are enabled.
6. **Give your repos folder.** The first time you ask Copilot to work on a service, it asks where your DFE-Digital repos are cloned. With your confirmation, it saves the path in `~/.copilot/copilot-instructions.md` (your personal file, not shared). It will not ask again.
7. **Sign in to the cluster.** Ask Copilot, or run it yourself from the root of this repo:
   ```shell
   az login
   make test get-cluster-credentials CONFIRM_TEST=yes
   ```
   See [cluster-access.md](org-findings/cluster-access.md) for all environments. Copilot never gets production credentials.

## What you can do

### Look into things (read-only)

These work in development, platform-test, test and your review apps. Copilot does not touch production Azure or Kubernetes for now (see [What Copilot will not do](#what-copilot-will-not-do)). For production it uses GitHub only: the code, workflow runs and their logs, and deployment history. It gives you any other production commands to run yourself.

- **Why a pod is failing:** describe it, read its events and logs, and spot OOM kills, image pull errors and failing probes.
- **What is deployed where:** the image in each environment compared with `main`, for example "is staging behind production?"
- **Why a plan shows a change:** for example an image diff in a review app. Run `terraform plan` to see what would change.
- **Differences between environments:** compare a service's tfvars, for example "why does staging have 2 replicas and production 4?"
- **Who a module change affects:** before changing `terraform-modules`, list every service that uses the module and the inputs it passes.
- **Module tag drift:** what is on `testing` and not yet on `stable`, and which services pick it up when the tag moves.
- **Why a workflow failed:** read the failed run's logs and say what actually broke.
- **Cluster capacity:** node use, pending pods and how full each node pool is.
- **Review apps left behind:** namespaces and deployments whose PR is closed.
- **Secrets before a plan:** check the secret names exist in the infra Key Vault. Not the values.
- **Airbyte health:** connection status and failed syncs.
- **Postgres from Azure:** version, storage and recent backups, without connecting to the database.
- **Service details:** which Make variable, image variable or namespace a service uses.
- **Runbooks:** find the right one in `documentation/` and walk you through it.
- **Reviews:** a teammate's Terraform or workflow PR, your own change before you raise a PR, or a Dependabot provider bump (read the changelog and flag breaking changes).
- **Security audits** of a service, from its source only. See [Running a security audit](#running-a-security-audit).

### Change things (through PRs, or in your own sandbox)

Copilot proposes each change and edits only after you say "go". It asks before changing a Dockerfile and never changes service application code.

- **Infra changes in service repos:** tfvars, Makefiles and workflows, then a PR with the repo's template and a `make` command that uses the image deployed now. Copilot asks for the Trello card.
- **The same change in many repos:** for example a Terraform version bump, including the workflows that hard-code it.
- **Onboard a new service** from `templates/new_service`.
- **Fix a runbook** when a step turns out to be wrong as you follow it.
- **Your own review app:** plan, apply, restart, scale and destroy it.
- **A development cluster nobody else is using:** build and test cluster changes on it. Each write still needs your OK.
- **Incident write-ups:** a timeline and postmortem drafted from workflow runs, and from logs and events outside production. It describes what happened; it does not paste log lines.

### Future things we might add: infrastructure audits

Ideas we have not tried yet. Each would be read-only. The Azure and cluster ones that need production (for example Postgres high availability) wait until the team decides on production access. The results stay on your machine, not in this repo (it is public), unless the team agrees that a result makes sense to share.

Across the service repos:

- **Module tags:** each repo's `TERRAFORM_MODULES_TAG` per environment. Flag production that is not on `stable`, and old pinned tags.
- **Terraform and provider versions:** the spread across repos, end-of-life versions, and workflows that hard-code a version.
- **Workflow hygiene:** third-party actions pinned to tags instead of SHAs, missing `permissions:` blocks, `pull_request_target`, and production deploys with no environment gate.
- **Dependabot coverage:** which repos get Terraform, Actions and Docker updates.
- **CODEOWNERS:** who owns each Terraform folder and workflow.

In Azure and the cluster:

- **Postgres:** versions near end of life, SKU sizes, high availability in production, backup retention and geo-redundancy.
- **Review apps left behind:** resource groups, Postgres servers and namespaces from closed PRs.
- **Dangling DNS:** records that point at resources that no longer exist.
- **Unused resources:** unattached disks and public IPs, idle storage accounts, and Log Analytics retention.
- **Alert coverage:** which services have StatusCake checks and Prometheus alerts, and which have none.

## Safe first tasks

Try these. They are all read-only.

1. "Why does the `<service>` review app plan show an image diff?"
2. "Which Make variable does `<service>` use for the Docker image, and what is deployed to production right now?"
3. "Read the `documentation/` runbook for upgrading AKS and list the steps."
4. "What does `make test terraform-plan` run, and in what order?"

## What Copilot will not do

- **Touch production Azure or Kubernetes, for now.** No `kubectl`, `az`, `terraform plan`, `make production ...`, database or console, even read-only, and it never gets production credentials. GitHub is fine: it can read code, workflow runs and their logs, and deployment history, and give you production commands to run yourself. Production changes go through reviewed PRs and the pipeline. This stays until the team decides the production access spikes.
- **Change service application code.** Most services belong to other teams. It writes up the problem with the file, the line and the evidence, and you hand it to the owning team.
- **Bypass required reviews.**
- **Probe deployed endpoints** during a security audit.
- **Put vulnerabilities, secrets or credentials in this repo.** The repo is public.
- **Add AI attribution** to your commits or PRs.

## What it must ask you first, every time

| It wants to | Why you decide |
|---|---|
| Apply, delete, scale, restart, roll out, exec or anything else that changes a resource in test, platform-test or development (except your own PR's review app) | An earlier "yes" doesn't cover the next command |
| `git push` | You get told which workflows it will trigger first |
| Run a `gh` command that writes (PRs, issues, comments, labels, workflow runs) | It changes shared state |
| Edit a file | It discusses first and waits for you to say "go" |
| Change a Dockerfile | The service team may own it |

It asks for the permissions it needs once, in one batch, at the start of a task, with a plain reason for each. That batch never covers the writes and pushes above: those are asked every time.

Other things to expect:

- Before giving a `make` command that needs a Docker image, it checks the image that is deployed now.
- After making changes, a second sub-agent reviews them, and Copilot reports what it found.

## What to check yourself

- Copilot can be wrong. Check any command against the Makefile before you run it.
- Check the kube context with `kubectl config current-context` before any `kubectl` command. It is often production, and Copilot stops if it is.
- Findings marked "reported, not re-checked" in `copilot/org-findings/` are leads, not facts.
- Security audit findings are leads. `needs_validation` means nothing was run to prove it.

## When it gets something wrong

1. Stop it and say what is wrong.
2. Check the fact yourself.
3. If a rule or a finding in this repo is wrong, raise a PR. Copilot shows you the change when it spots one, and only edits after you say "go".
4. Tell the team, so the rules get fixed rather than everyone hitting the same problem.

## Running a security audit

Copilot only runs an audit when you ask for one. It uses Cloudflare's `security-audit` skill, which is included in this repo (`.github/skills/security-audit`).

1. **Start Copilot from the root of this repo** so the skill and rules load.
2. **Ask for it by name:** "run a full security audit of `<repo>`". Copilot finds your clone, lists the permissions it needs in one batch, and waits for "go".
3. **Expect it to be slow.** It starts many sub-agents and uses a lot of tokens. One run on `refer-serious-misconduct` took about 15 minutes.
4. **It is static only.** The audit reads your clone and never changes it. It does not build, test or run the service's code, even if you ask, until the team agrees a safe sandbox. Anything that needed running is marked `needs_validation`.
5. **Read the results** in `~/security-audit-skill/<repo>/run-<n>/`, outside the service repo:

   | File | What it holds |
   |---|---|
   | `REPORT.md` | Summary, verdict counts, hardening notes, process deviations |
   | `NEEDS-VALIDATION.md` | A plan for each finding that could not be confirmed |
   | `FINDINGS-DETAIL.md` | Full detail for confirmed findings only |
   | `findings.json` | Every finding with its code trace and evidence |
   | `architecture.md` | The audit's summary of how the service works |

6. **Treat findings as leads.** Ask Copilot to check them by reading the source, then hand them to the owning team with the file, line and evidence (rule 18). Do not probe deployed endpoints or production (rule 25).
7. **Keep reports out of this repo.** It is public. The one thing worth saving is the architecture summary: Copilot offers to add it to `copilot/service-findings/<repo>/architecture.md` through a PR (rule 26), with weaknesses, credentials and default values left out.

## Keeping it up to date

- The rules are in [AGENTS.md](../AGENTS.md). The findings are in [org-findings/](org-findings/) and [service-findings/](service-findings/). Change them through a normal PR. Changes to them do not trigger a deploy.
- Copilot tries to keep all of `copilot/` accurate as you work (rule 28). If it spots a wrong `make` command or learns something useful, it shows you the change and prompts you to raise a PR.
- Run `git pull` on `main` now and then to get rule changes.

## If something is wrong

- **Rules not applied:** you probably started Copilot outside the root of this repo. Check `/instructions`.
- **Plugins missing:** run `/plugin`. If they are off, check you trusted the folder.
- **Asked for your repos folder again:** check that `~/.copilot/copilot-instructions.md` has a line starting `Service repos folder:`.
- **kubectl says forbidden:** check the context, namespace and your team permissions first. If access is still stale, sign out of Azure and back in as described in [developer onboarding](../documentation/developer-onboarding.md#how-to-access-the-cluster), then run `get-cluster-credentials` again.
