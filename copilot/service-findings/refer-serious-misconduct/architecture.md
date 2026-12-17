# refer-serious-misconduct: architecture

Source: `DFE-Digital/refer-serious-misconduct` at `e5a8870d`, from a read-only security audit on 2026-12-09. Read from source only; nothing was run. Re-check against the current code before relying on it.

## Product

GOV.UK-style Rails monolith (Ruby, Puma, Sidekiq, Postgres, Redis). Employers and members of the public refer a teacher for serious misconduct.

Protected resources: referral content (teacher personal data, allegations, evidence files), user email addresses, staff accounts and permissions, Azure Blob evidence storage.

## Principals

- **Anonymous visitor:** eligibility screener, feedback, error pages.
- **User (employer or public):** passwordless email one-time code (`app/controllers/users/otp_controller.rb`). Owns referrals, scoped through `current_user.referrals`.
- **Staff:** Devise (invitable, lockable). Permission flags `view_support`, `manage_referrals`, `developer`, `feedback_notification`, enforced by Pundit policies in `app/policies/` and base controllers per namespace (`support_interface`, `manage_interface`, `admin_interface`, `developer_interface`).
- **Support user:** a separate basic-auth login for support access.

## Stack and deployment

Docker image (Alpine, Chromium for PDF generation with Grover), Terraform in `terraform/`, a Makefile, and GitHub Actions in `.github/workflows` deploying to AKS. Front Door, ingress, Key Vault, storage and Redis settings are not in the app source.

## Main flows

- Referral and evidence flows: upload to Azure Blob via ActiveStorage, file validation, malware scan result polling, then zip export and PDF rendering (`RenderPdfJob`, Grover) for staff.
- Staff areas under `/support`, `/manage`, `/admin` and `/developer`.

## Findings

Security leads from the audit are not recorded here. They belong with the owning team (rule 18).
