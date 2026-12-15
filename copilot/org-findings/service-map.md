# Service map

Which service repos deploy into which cluster namespace. Source: each repo's tfvars `namespace`, read from the fetched default branch in December 2026. Re-check the repo before relying on it.

| Namespace | Repos |
|---|---|
| `bat` | apply-for-teacher-training, register-trainee-teachers, teacher-success, publish-teacher-training, find-placement-schools |
| `tra` | access-your-teaching-qualifications, apply-for-qualified-teacher-status, find-a-lost-trn, refer-serious-misconduct, teaching-record-system, check-childrens-barred-list, Find-Teachers-For-Research |
| `cpd` | early-careers-framework, npq-registration, teacher-training-entitlement, register-early-career-teachers-public, teaching-school-hub-finder |
| `git` | get-into-teaching-app, schools-experience |
| `giap` | get-information-about-pupils |
| `gias` | education-provider-registry-public-API |
| `srtl` | claim-additional-payments-for-teaching |
| `schoolstandards` | check-performance-data |
| `tv` | teaching-vacancies |
| `sip` | sap-sector |

- get-information-about-schools is Azure DevOps and App Service, not AKS.
- Namespaces `common`, `data`, `di`, `send` and `tech-arch` exist on the cluster (`cluster/terraform_kubernetes/config/production.tfvars.json`), but no service repo scanned deploys into them.
- early-careers-framework is archived.
- GIAP runs App Service and AKS pipelines in parallel (mid-migration).
