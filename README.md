# GCP Landing Zone — Banking / Regulated Financial Services

Terraform skeleton for a secure, enterprise-grade Google Cloud landing zone aimed at
banking workloads (PCI-DSS, RBI / SEBI cloud guidelines, ISO 27001, SOC 2, NIST 800-53 style controls).

> **Status:** skeleton. Every resource is wired together with security-first defaults,
> but you must fill in org IDs, billing accounts, CIDRs, groups and review every
> control against your bank's own policies before applying.

## Branch strategy

| Branch | Contents |
|---|---|
| `main` | Repo scaffolding: this README, CI pipeline, pre-commit, gitignore, CODEOWNERS |
| `landing-zone` | The foundation — staged deployment (`0-bootstrap` → `4-projects`) and the modules it uses |
| `workload-modules` | Reusable, hardened modules for banking workloads (GKE, Cloud SQL, GCS, KMS-backed secrets, Cloud Armor, BigQuery, Pub/Sub, monitoring) plus a reference app composition |

Promote changes into `main` through pull requests only; protect `main` with required
reviews (2 approvers incl. a security CODEOWNER), signed commits and passing CI.

## Architecture at a glance

```
Organization
├── fldr-bootstrap     → prj-b-seed (TF state, CI service accounts, WIF)
├── fldr-common        → prj-c-logging, prj-c-security (KMS/HSM, SCC), prj-c-billing-export
├── fldr-network       → prj-net-hub, prj-net-prod-host, prj-net-nonprod-host
├── fldr-production    → workload service projects (PCI scope)
├── fldr-nonproduction → UAT / SIT service projects
└── fldr-development   → dev service projects (no customer data)
```

Key controls built in:

* **Org policies**: no external IPs, no default networks, no SA keys, domain-restricted sharing,
  resource-location restriction (India regions by default), uniform bucket access,
  Shielded VM, OS Login, CMEK required for key services, disabled serial port, restricted
  Private Service Connect / VPC peering, and more.
* **VPC Service Controls** perimeter around regulated projects (dry-run first, then enforced).
* **CMEK everywhere** with Cloud HSM key rings, 90-day rotation, separate key per service.
* **Centralised, immutable logging** — org-level aggregated sinks to a locked log bucket
  (retention lock) + BigQuery for analytics; Data Access audit logs enabled for all services.
* **Hub-and-spoke Shared VPC** with private Google access, `restricted.googleapis.com` DNS,
  hierarchical firewall policies (default deny), Cloud NAT, VPC flow logs at full sampling.
* **Identity**: group-based IAM only, no basic roles, Workload Identity Federation for CI
  (no long-lived keys), separation of duties (network / security / platform / app teams).
* **Detection**: Security Command Center notifications, CIS log-based alerts.

## Deployment order

```
landing-zone/stages/0-bootstrap   (run once, locally, by an org admin)
landing-zone/stages/1-org
landing-zone/stages/2-security
landing-zone/stages/3-networks
landing-zone/stages/4-projects
workload-modules/examples/core-banking-app   (per application)
```

Each stage reads the outputs of the previous stages via `terraform_remote_state`.

## Prerequisites

* Terraform >= 1.6, Google provider >= 6.0
* A Cloud Identity / Workspace org, a billing account, and these groups created up-front:
  `gcp-org-admins`, `gcp-billing-admins`, `gcp-security-admins`, `gcp-network-admins`,
  `gcp-platform-admins`, `gcp-auditors`, `gcp-break-glass`
* Access Context Manager access policy permission for the bootstrap identity

## CI

`.github/workflows/terraform-ci.yml` runs `terraform fmt`, `validate`, `tflint` and
`checkov` on every PR. Apply runs should use Workload Identity Federation from
`0-bootstrap` — never service-account keys.
