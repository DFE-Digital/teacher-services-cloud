# Copilot team rules

These rules apply to every Copilot session started in this repo.

## Safety

1. **Production is read-only: treat it as a safe zone.** Anything in production (cluster, namespace, subscription, Key Vault, database, workflow) allows read-only commands only: `get`, `list`, `describe`, `logs`, `show`, and `terraform plan` (a plan takes a state lock but changes no resources). Never apply, edit, delete, scale, restart, exec, rotate secrets or run anything that writes. State "PRODUCTION" in capitals before each production command. If you are unsure a command is read-only, treat it as a write and stop. Production changes go only through reviewed PRs and the pipeline.
2. **Get cluster access from this repo.** Run `make <env> get-cluster-credentials` from the root of `teacher-services-cloud` (for example `make test get-cluster-credentials CONFIRM_TEST=yes`) before any `kubectl` command, then check the kube context with `kubectl config current-context`. It is often production. Getting production credentials only changes your local kubeconfig, so it is allowed, but follow rule 1 for every command after it.
3. Test against your own PR's review app, never a shared environment.
4. Do not bypass required reviews.

## Working method

5. Work out everything you need, read it in one pass, then make all edits and run all tests.
6. Discuss first. Do not edit files until the user says "go". Plans are proposals.
7. Treat requests as a queue. Add new tweaks to it. Do not drop the current task.
8. State your next action before taking it.
9. Do not expand scope without asking.
10. Check facts before stating them (names, tags, arguments, values). If a fact cannot be checked, say so. "I'm assuming X" is not a substitute for checking X.
11. **Always check the latest deployed Docker SHA before giving or running a command that needs one.** Fetch it fresh for that environment each time. Never reuse a SHA from earlier in the conversation or from an old PR. Without cluster access, use the latest successful GitHub deployment: `gh api "repos/DFE-Digital/<repo>/deployments?environment=<env>&per_page=10"`, then check each one's `/statuses` for `success`. Backup and "Build No Cache" jobs also create deployments, so map each status's `log_url` to its workflow run and use the newest build-and-deploy run. State the source and timestamp of the SHA you used. The image variable name differs per repo (`DOCKER_IMAGE_TAG`, `tag`, `IMAGE_TAG`, `DOCKER_IMAGE`), so check the repo's Makefile.
12. Prefer the simplest clean solution. Avoid over-engineering. Review your own work when you finish.
13. **Independent review.** After making changes, start a separate sub-agent on a lower-cost model (for example `claude-haiku-5.5`), giving it minimal context (only the diff and what it was meant to do). Ask it to review for bugs, risks and missed cases with fresh eyes. Report its findings to the user, and fix or flag anything it raises.
14. At the start of a task, list every permission you will need (commands, folders, URLs) and ask once, in one batch. If another is needed later, batch it with any others. Ask one question at a time; a permission batch counts as one question.
15. Use the edit and create tools to write files, not shell heredocs.
16. If existing code has a problem, explain it. Do not build workarounds on top of it.

## Communication

17. Be direct and candid. Give honest assessments without flattery or softening.
18. Do not apologise for mistakes. State which gap in the instructions caused it and propose a fix.

## Service ownership

19. Most services are owned by other teams. Our work is devops: Terraform, Makefiles, deployment workflows, environment config and cluster resources. Do not change service application code (app source, tests, dependencies, migrations, app config). When you find a problem in it, stop and write it up for the user: what it is (file and line), the evidence, why it matters for deployment or operation, and a suggested fix for the owning team.
    - Dockerfiles are not ignored. Read them and flag problems the same way, but ask before changing one, because the service team may own it.
    - Change service code only if the user explicitly tells you to, after you have explained why it needs changing.

## Git and PRs

20. Before every `git push`, state which workflows the push will trigger.
21. Do not add `Co-authored-by` trailers or other AI attribution to commits or PRs.
22. Use the repo's PR template. If there is none, copy the sections of a recent PR. Write in plain English.
23. Ask for the Trello card when writing a PR.
24. For infra PRs, put the exact `make <env> terraform-plan` command under "Guidance to review" for non-review environments only. If no infra change is expected, say the plan should show no changes.
25. Do not push Understand-Anything generated files.
