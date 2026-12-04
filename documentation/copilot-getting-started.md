# Getting started with Copilot in this repo

How to set up GitHub Copilot CLI for SD infra team work. Do this once. The rules and plugins then apply every time you start Copilot in this repo.

## Before you start

You need:

- Copilot CLI installed and signed in (`copilot` runs).
- `az` (signed in with `az login`), `kubelogin`, `kubectl`, `make` and `gh`.
- Your DFE-Digital service repos cloned somewhere on your machine. They can be anywhere.
- PIM activated for any production cluster access you need.

## Steps

1. **Clone and update this repo.**
   ```shell
   git clone https://github.com/DFE-Digital/teacher-services-cloud.git
   cd teacher-services-cloud
   git checkout main && git pull
   ```
2. **Start Copilot from the root of this repo.** Always start here, not inside a service repo. The rules are loaded from the repo root and the folder you start in.
   ```shell
   copilot
   ```
3. **Trust the folder** when asked. Choose "Yes, and remember this folder" to avoid being asked again. Trusting it installs and turns on the team plugins (`superpowers`, `terraform`, `azure`) for this repo only.
4. **Check it loaded.** Run `/instructions` and check `AGENTS.md` is listed. Run `/plugin` and check the three plugins are enabled.
5. **Give your repos folder.** The first time you ask Copilot to work on a service, it asks where your DFE-Digital repos are cloned. Answer with the folder path. With your confirmation, it saves this in `~/.copilot/copilot-instructions.md` (your personal file, not shared). It will not ask again.
6. **Sign in to the cluster.** Ask Copilot to get cluster credentials, or run it yourself from the root of this repo:
   ```shell
   az login
   make test get-cluster-credentials CONFIRM_TEST=yes
   ```
   See [production-access.md](org-findings/production-access.md) for all environments.
7. **Ask for the work.** For example: "Why does the apply-for-teacher-training review app plan show an image diff?" Copilot finds your clone of the service, works from there, and follows the [team rules](copilot-rules.md).

## What to expect

- **Production is read-only.** Copilot runs read-only commands only and writes "PRODUCTION" before each production command. Changes go through PRs and the pipeline.
- **Permissions come in one batch** at the start of a task, not one by one.
- **Discussion first.** Copilot proposes a plan and waits for you to say "go" before editing files.
- **It does not change service code.** It writes up problems with the evidence so you can raise them with the owning team. Dockerfile changes need your approval first.
- **It checks the latest deployed Docker SHA** before giving a `make` command that needs one.
- **A second sub-agent reviews changes** and Copilot reports what it found.
- **PRs:** Copilot asks for the Trello card, uses the repo's PR template and does not add AI attribution to commits.

## Keeping it up to date

- The rules are in [copilot-rules.md](copilot-rules.md), and the cross-service findings are in [org-findings/](org-findings/). Change them through a normal PR.
- If you confirm a new cross-service fact while working, ask Copilot to add it to the findings.
- Run `git pull` on `main` now and then to get rule changes.

## If something is wrong

- **Rules not applied:** you probably started Copilot outside the root of this repo. Check `/instructions`.
- **Plugins missing:** run `/plugin`. If they are off, check you trusted the folder.
- **Asked for your repos folder again:** check that `~/.copilot/copilot-instructions.md` has a line starting `Service repos folder:`.
- **kubectl says forbidden:** activate PIM, then run the `get-cluster-credentials` command again.
