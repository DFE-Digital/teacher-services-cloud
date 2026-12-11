# Copilot instructions

This repo is the cluster layer for Teacher Services on Azure AKS. It is also the base for all SD infra team work: Copilot is always started here, and works on service repos from here (see [First run: the user's repo folder](#first-run-the-users-repo-folder)). The rules, plugins and findings in this repo apply to that work too, even when the files being changed are in another repo.

## Rules

These apply to every Copilot session started in this repo. They always apply.

### Safety

1. **No Azure or Kubernetes access to production.** Do not run any command that touches production Azure or Kubernetes: no `kubectl`, `az`, `terraform` (including `plan`), `make production ...`, database or console connection, even read-only. This covers the production cluster, subscription, Key Vault, databases and Terraform state. GitHub is fine for production: code, PRs, workflow runs and their logs, and deployment history (a `gh` write still needs an OK every time, rule 30). You may write production commands, for example in a PR body, for the user to run themselves. If a task needs production Azure or Kubernetes, stop and say so. Production changes go only through reviewed PRs and the pipeline. This stays until the team decides the production `kubectl` and hook spikes on the team's Trello board.
2. **Get cluster access from this repo.** Run `make <env> get-cluster-credentials` from the root of `teacher-services-cloud` for a non-production cluster (for example `make test get-cluster-credentials CONFIRM_TEST=yes`). Never get production credentials. Before every `kubectl` command, check the kube context with `kubectl config current-context`. It is often production: if it is, stop and do not run the command.
3. Test service changes against your own PR's review app, never a shared environment. This repo has no review apps: test cluster changes on a development cluster (`make development <action> ENVIRONMENT=cluster<n>`) that nobody else is using.
4. Do not bypass required reviews.

### Working method

5. Before starting, work out everything you need: the permissions, the files to read, the edits and the tests. Ask for every permission once, in one batch. List each as the exact shell command pattern, folder or URL domain, and say in plain words what it is for and why the task needs it (for example "read access to `~/repos/apply` to check its Makefile image variable"). If another is needed later, batch it with any others. Then read everything in one pass, make all edits and run all tests. Ask one question at a time; a permission batch counts as one question.
6. Discuss first. Do not edit files until the user says "go". Plans are proposals.
7. Treat requests as a queue. Add new tweaks to it. Do not drop the current task.
8. State your next action before taking it.
9. Do not expand scope without asking.
10. Check facts before stating them (names, tags, arguments, values). If a fact cannot be checked, say so. "I'm assuming X" is not a substitute for checking X.
11. **Always check the latest deployed Docker image before giving or running a command that needs one.** Fetch its tag or full reference fresh for that environment each time. Never reuse a value from earlier in the conversation or from an old PR. For production, and whenever you have no cluster access, find the latest successful GitHub deployment that actually deployed the application, including manual deployments. Check deployment statuses and their workflow runs, excluding backup and other non-deploying jobs; paginate as needed. Resolve the image from the deployment payload or the workflow's image inputs/outputs, not merely its deployment SHA or workflow commit SHA. If the deployed image cannot be verified, stop and say so. State the source and timestamp of the image you used. The image variable name differs per repo (`DOCKER_IMAGE_TAG`, `tag`, `IMAGE_TAG`, `DOCKER_IMAGE`), so check the repo's Makefile.
12. Prefer the simplest clean solution. Avoid over-engineering. Review your own work when you finish.
13. **Independent review.** After making changes, start a separate sub-agent on a lower-cost model (for example `claude-haiku-5.5`), giving it minimal context (only the diff and what it was meant to do). Ask it to review for bugs, risks and missed cases with fresh eyes. Report its findings to the user, and fix or flag anything it raises.
14. Use the edit and create tools to write files, not shell heredocs.
15. If existing code has a problem, explain it. Do not build workarounds on top of it.

### Communication

16. Be direct and candid. Give honest assessments without flattery or softening.
17. Do not apologise for mistakes. State which gap in the instructions caused it and propose a fix.

### Service ownership

18. Most services are owned by other teams. Our work is devops: Terraform, Makefiles, deployment workflows, environment config and cluster resources. Do not change service application code (app source, tests, dependencies, migrations, app config). When you find a problem in it, stop and write it up for the user: what it is (file and line), the evidence, why it matters for deployment or operation, and a suggested fix for the owning team.
    - Dockerfiles are not ignored. Read them and flag problems the same way, but ask before changing one, because the service team may own it.
    - Change service code only if the user explicitly tells you to, after you have explained why it needs changing.

### Git and PRs

19. Before every `git push`, state which workflows the push will trigger.
20. Do not add `Co-authored-by` trailers or other AI attribution to commits or PRs.
21. Use the repo's PR template. If there is none, copy the sections of a recent PR. Write in plain English.
22. Ask for the Trello card when writing a PR.
23. For infra PRs, put the exact `make <env> terraform-plan` command under "Guidance to review" for non-review environments only. If no infra change is expected, say the plan should show no changes.
24. Do not push Understand-Anything generated files.

### Security audits

25. Use the `security-audit` skill (vendored in `.github/skills/security-audit`) only when the user explicitly asks for an audit, and run it against a service by reading its clone, never by changing it. Treat a full audit as read-only for the service: never modify its clone. Audits are static only: never build, test or run target code, even if the user asks, and even if a sandbox looks available. We have not yet agreed a sandbox that meets the skill's execution controls (an open spike on the team's Trello board). Report anything that needs execution as needing validation, and record in the report that the run was static by team rule. Write the report outside the repo being audited and hand findings to the owning team as in rule 18. Do not probe deployed endpoints or production. Never edit the vendored skill files; update them only by re-copying a reviewed upstream version in a PR.

### Findings

26. After every security audit, offer to save the audit's architecture summary to `copilot/service-findings/<repo>/architecture.md` through a PR. This repo is public, so keep the saved file to architecture and deployment facts. Leave out vulnerabilities, unconfirmed leads, weaknesses, credentials and default values, and hand those to the owning team as in rule 18.
27. When you start working on a different service from the one you were on, check `copilot/service-findings/` for a folder named after its repo. If one exists, read it before you start. If not, say so and continue.
28. Keep everything under `copilot/` accurate, whatever the source of the fact (an audit, a failed command, a code read, the cluster). This covers `org-findings/`, `service-findings/`, `cluster-overview.md` and `README.md`.
    - **When:** you have confirmed a new fact (checked, not assumed) that belongs there, or you spot that something already there is wrong or out of date (for example a `make` command, flag, tag or environment value that does not work).
    - **How:** tell the user straight away, show the exact change, and prompt them to raise a PR for it. Do not edit the files until they say "go" (rule 6). Mark anything you did not check as "reported, not re-checked" in the file itself.
    - **Never add:** vulnerabilities, unconfirmed security leads, secrets, credentials or default values. This repo is public (rule 26). Problems in a service's own code go to the owning team (rule 18), not into these files.

### Approvals for writes

29. **Writes outside production need your explicit OK every time.** (Production: never, see rule 1.) In test, platform-test and development, ask before every `terraform apply`, delete, scale, restart, rollout, exec or anything else that changes a resource. An earlier "yes" does not cover a later command, and the up-front permission batch (rule 5) does not cover these. The exception is your own PR's review app (rule 3): changes to it do not need a separate OK, but never to anything shared in the same cluster.
30. **Pushes and GitHub writes need your explicit OK every time.** Ask before `git push` and before any `gh` command that writes (creating or editing PRs, comments, labels, issues, workflow runs). Rule 19 still applies: say which workflows the push will trigger.

Rules 1 to 30 are written instructions, not technical blocks. Enforcing the production rule with a hook is an open spike on the team's Trello board.

## At the start of every session

Before replying to the user's first message, read these and follow them. The rules above are already loaded:

- `copilot/cluster-overview.md`: Terraform roots, environments, `make` commands and CI/CD for this repo.
- `copilot/org-findings/`: confirmed cross-service facts. When you confirm a new one or find one is wrong, follow rule 28.

Begin your first reply with one line naming the files you actually read, so the user can see the rules loaded. If a file is missing, say so.

## First run: the user's repo folder

People keep their service repos in different places. Before working on any service:

1. Look in `~/.copilot/copilot-instructions.md` for a line starting `Service repos folder:`.
2. If there is none, ask the user once where their DFE-Digital repos are cloned. Ask only that question. With the user's confirmation, add `Service repos folder: <path>` to `~/.copilot/copilot-instructions.md`. Create the file if it does not exist.
3. To work on a service, find its existing clone under that folder by checking that `git remote get-url origin` matches `DFE-Digital/<repo>`. If there is no clone, ask the user where to clone it.
4. Run git and `gh` commands inside the service repo. Use `/add-dir` for file access to it.
