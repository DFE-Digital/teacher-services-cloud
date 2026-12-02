# Copilot instructions

This repo is the cluster layer for Teacher Services on Azure AKS, and also the shared context for all DfE service work done by the SD infra team.

At the start of every session, read these and follow them:

- `documentation/cluster-overview.md`: Terraform roots, environments, `make` commands and CI/CD for this repo.
- `documentation/copilot-rules.md`: the team rules. They always apply.
- `documentation/org-findings/`: confirmed cross-service facts. When you confirm a new one, tell the user and offer to add it through a PR.

## First run: the user's repo folder

People keep their service repos in different places. Before working on any service:

1. Look in `~/.copilot/copilot-instructions.md` for a line starting `Service repos folder:`.
2. If there is none, ask the user once where their DFE-Digital repos are cloned. Ask only that question. With the user's confirmation, add `Service repos folder: <path>` to `~/.copilot/copilot-instructions.md`. Create the file if it does not exist.
3. To work on a service, find its existing clone under that folder by checking that `git remote get-url origin` matches `DFE-Digital/<repo>`. If there is no clone, ask the user where to clone it.
4. Run git and `gh` commands inside the service repo. Use `/add-dir` for file access to it.
