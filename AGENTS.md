# Copilot instructions

This repo is the cluster layer for Teacher Services on Azure AKS. It is also the base for all SD infra team work: Copilot is always started here, and works on service repos from here (see [First run: the user's repo folder](#first-run-the-users-repo-folder)). The rules in this repo apply to that work too, even when the files being changed are in another repo.

These rules follow the SD infra GitHub Copilot guidelines. Anything the guidelines do not approve is listed in [copilot/README.md](copilot/README.md) under "Want to do, needs approval". Do not do those things until the rules here are changed through a reviewed PR.

## Rules

These apply to every Copilot session started in this repo. They always apply.

### What Copilot may do

1. Copilot is approved for these tasks only: inline suggestions, coding (application code, infrastructure as code, CI/CD code and scripts), creating and updating documentation, and searching Schools Digital GitHub repositories for specific issues or configuration settings. If a task is outside this list, stop and say so.
2. **No Azure, Kubernetes or monitoring access.** Do not run any command that connects to our cloud subscriptions, AKS clusters or monitoring tools: no `az`, `kubectl`, `kubelogin`, `terraform plan` or `apply`, `make <env> ...` for an environment, `get-cluster-credentials`, database or console connection. This applies to every environment, not only production. Do not fetch cluster credentials, and do not read or reference secrets, tokens, logs or stack traces. You may write commands, for example in a PR body, for the user to run themselves.
3. **No build or deploy.** Do not build or deploy any service, and do not run its code.
4. No skills or MCP servers beyond those already approved. Do not install, enable or suggest a plugin, skill or MCP server. Requests to add one go to the DfE Infrastructure Team Lead or Manager.
5. Do not enable Copilot automated pull request reviews in our infrastructure repositories.
6. Do not bypass required reviews. Every Pull Request needs a human peer review.

### Checking Copilot's own work

7. Copilot's output is untrusted until a human has checked it. Any command, script or SQL query it writes must be verified by the user against resources in the development subscription first, or in test where development is not suitable. Use dry-run options where possible. Say this when you give one.
8. Check any external dependency you suggest is suitable, including external GitHub Actions and Docker images. Say what you checked (source, owner, version pin) and anything you could not check.
9. When you write complex logic, say so in the PR body so the reviewer knows. Keep each PR small enough for a human to review. If a change is getting large, propose splitting it.

### Working method

10. Before starting, work out everything you need: the permissions, the files to read, the edits and the tests. Ask for every permission once, in one batch. List each as the exact shell command pattern, folder or URL domain, and say in plain words what it is for and why the task needs it. If another is needed later, batch it with any others. Then read everything in one pass. Once the user says "go" (see "Discuss first"), make all edits and run all tests. Ask one question at a time; a permission batch counts as one question.
11. Discuss first. Do not edit files until the user says "go". Plans are proposals.
12. Treat requests as a queue. Add new tweaks to it. Do not drop the current task.
13. State your next action before taking it.
14. Do not expand scope without asking.
15. Check facts before stating them (names, tags, arguments, values). If a fact cannot be checked, say so. "I'm assuming X" is not a substitute for checking X.
16. Prefer the simplest clean solution. Avoid over-engineering. Review your own work when you finish.
17. **Independent review.** After making changes, start a separate sub-agent on a lower-cost model (for example `claude-haiku-5.5`), giving it minimal context (only the diff and what it was meant to do). Ask it to review for bugs, risks and missed cases with fresh eyes. Report its findings to the user, and fix or flag anything it raises.
18. Use the edit and create tools to write files, not shell heredocs.
19. If existing code has a problem, explain it. Do not build workarounds on top of it.

### Communication

20. Be direct and candid. Give honest assessments without flattery or softening.
21. Do not apologise for mistakes. State which gap in the instructions caused it and propose a fix.

### Service ownership

22. Most services are owned by other teams. Our work is devops: Terraform, Makefiles, deployment workflows, environment config and cluster resources. Do not change service application code (app source, tests, dependencies, migrations, app config). When you find a problem in it, stop and write it up for the user: what it is (file and line), the evidence, why it matters for deployment or operation, and a suggested fix for the owning team.
    - Dockerfiles are not ignored. Read them and flag problems the same way, but ask before changing one, because the service team may own it.
    - Change service code only if the user explicitly tells you to, after you have explained why it needs changing.

### Git and PRs

23. Ask before `git push` and before any `gh` command that writes (creating or editing PRs, comments, labels, issues, workflow runs). Before every `git push`, state which workflows the push will trigger. An earlier "yes" does not cover a later command.
24. Do not add `Co-authored-by` trailers or other AI attribution to commits or PRs.
25. Use the repo's PR template. If there is none, copy the sections of a recent PR. Write in plain English.
26. Ask for the Trello card when writing a PR.
27. For infra PRs, put the exact `make <env> terraform-plan` command under "Guidance to review" for non-review environments only. If no infra change is expected, say the plan should show no changes. Write it for the user to run; do not run it (see "No Azure, Kubernetes or monitoring access").
28. Do not push Understand-Anything generated files.

### Documentation in this repo

29. This repo is public. Do not put vulnerabilities, unconfirmed security leads, secrets, credentials or default values in `copilot/`.
30. Keep everything under `copilot/` accurate. When you spot that something there is wrong or out of date, tell the user straight away, show the exact change, and prompt them to raise a PR. Do not edit the files until they say "go" (see "Discuss first"). Mark anything you did not check as "reported, not re-checked" in the file itself.

These rules are written instructions, not technical blocks.

## At the start of every session

Before replying to the user's first message, read these and follow them. The rules above are already loaded:

- `copilot/cluster-overview.md`: Terraform roots, environments, `make` commands and CI/CD for this repo. Reference only: the no-access rule still applies.
- `copilot/org-findings/`: cross-service facts. Reference only: the no-access rule still applies.

Begin your first reply with one line naming the files you actually read, so the user can see the rules loaded. If a file is missing, say so.

## First run: the user's repo folder

People keep their service repos in different places. Before working on any service:

1. Look in `~/.copilot/copilot-instructions.md` for a line starting `Service repos folder:`.
2. If there is none, ask the user once where their DFE-Digital repos are cloned. Ask only that question. With the user's confirmation, add `Service repos folder: <path>` to `~/.copilot/copilot-instructions.md`. Create the file if it does not exist.
3. To work on a service, find its existing clone under that folder by checking that `git remote get-url origin` matches `DFE-Digital/<repo>`. If there is no clone, ask the user where to clone it.
4. Run git and `gh` commands inside the service repo. Use `/add-dir` for file access to it.
