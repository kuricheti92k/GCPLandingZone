# GCP Landing Zone — Banking / Regulated Financial Services

Terraform modules + Terragrunt live configuration for a secure, enterprise-grade Google
Cloud landing zone aimed at banking workloads (PCI-DSS, RBI / SEBI cloud guidelines,
ISO 27001, SOC 2, NIST 800-53 style controls).

> **Status:** skeleton. Every resource is wired together with security-first defaults,
> but you must fill in org IDs, billing accounts, CIDRs, groups and review every
> control against your bank's own policies before applying.

## Tooling

| Tool | Role |
|---|---|
| **Terraform** (>= 1.6) | All infrastructure code: reusable modules and stage root modules |
| **Terragrunt** (>= 0.81) | Live configuration: DRY remote state (GCS), generated provider blocks with per-stage impersonation, cross-stage `dependency` wiring, run ordering |

Terraform code never declares backends, providers or `terraform_remote_state`;
Terragrunt generates the backend and provider and passes outputs between stages as inputs.

## Branch strategy

| Branch | Contents |
|---|---|
| `main` | Repo scaffolding: this README, CI pipeline, pre-commit, gitignore, CODEOWNERS |
| `landing-zone` | Foundation: Terraform modules + stages (`0-bootstrap` → `4-projects`) and the Terragrunt live tree that deploys them |
| `workload-modules` | Hardened Terraform modules for banking workloads (GKE, Cloud SQL, GCS, Secret Manager, Cloud Armor, BigQuery, Pub/Sub, monitoring), a reference app, and its Terragrunt live config |

Promote changes into `main` through pull requests only; protect `main` with required
reviews (2 approvers incl. a security CODEOWNER), signed commits and passing CI.

## Repository layout (per branch)

```
landing-zone/
├── modules/            # Terraform modules (folders, org-policies, kms, vpc-sc, shared-vpc, ...)
├── stages/             # Terraform root modules, one per stage (no backend/provider)
└── live/               # Terragrunt
    ├── root.hcl        # remote_state (GCS) + generated provider (impersonation)
    ├── common.hcl      # org-wide values: org ID, billing, region, groups, state bucket
    ├── 0-bootstrap/terragrunt.hcl
    ├── 1-org/terragrunt.hcl
    ├── 2-security/terragrunt.hcl
    ├── 3-networks/terragrunt.hcl
    └── 4-projects/terragrunt.hcl

workload-modules/
├── modules/            # Terraform workload modules
├── examples/core-banking-app/   # Terraform root module composing them
└── live/               # Terragrunt
    ├── root.hcl
    ├── common.hcl
    └── prod/
        ├── env.hcl
        └── core-banking-app/terragrunt.hcl
```

## Architecture at a glance

```
Organization
├── fldr-bootstrap     → prj-b-seed (TF state, stage service accounts, WIF)
├── fldr-common        → prj-c-logging, prj-c-security (KMS/HSM, SCC)
├── fldr-network       → prj-net-prod-host, prj-net-nonprod-host
├── fldr-production    → workload service projects (PCI scope)
├── fldr-nonproduction → UAT / SIT service projects
└── fldr-development   → dev service projects (no customer data)
```

Key controls built in:

* **Org policies**: no external IPs, no default networks, no SA keys, domain-restricted sharing,
  resource-location restriction (India regions by default), uniform bucket access,
  Shielded VM, OS Login, CMEK required for workload folders, TLS >= 1.2, and more.
* **VPC Service Controls** perimeter around regulated projects (dry-run first, then enforced).
* **CMEK everywhere** with Cloud HSM key rings, 90-day rotation, separate key per service.
* **Centralised, immutable logging** — org-level aggregated sinks to a retention-locked
  log bucket + BigQuery + SIEM Pub/Sub; Data Access audit logs enabled for all services.
* **Shared VPC** per tier with private Google access, `restricted.googleapis.com` DNS,
  hierarchical firewall policies (default deny), VPC flow logs at full sampling.
* **Identity**: group-based IAM only, no basic roles, Workload Identity Federation for CI
  (no long-lived keys), one Terraform service account per stage.
* **Detection**: Security Command Center notifications, CIS log-based alerts.

## Deployment

```bash
# Prerequisites: terraform >= 1.6, terragrunt >= 0.81, gcloud auth application-default login

cd landing-zone/live

# 1. Bootstrap once as an org admin (local state, see 0-bootstrap/terragrunt.hcl)
cd 0-bootstrap && terragrunt apply && cd ..
#    Copy seed_project_id and state_bucket outputs into common.hcl,
#    then move bootstrap state to GCS (instructions in the unit file).

# 2. Everything else, in dependency order, impersonating the stage SAs
terragrunt run --all plan  --queue-exclude-dir 0-bootstrap
terragrunt run --all apply --queue-exclude-dir 0-bootstrap
```

(On Terragrunt versions before the CLI redesign use `terragrunt run-all plan`
and `--terragrunt-exclude-dir`.)

## CI

`.github/workflows/terraform-ci.yml` runs `terraform fmt`, `terraform validate`,
`tflint`, `checkov`, `terragrunt hcl fmt --check` and `terragrunt hcl validate`
on every PR. Apply runs use Workload Identity Federation from `0-bootstrap` —
never service-account keys.
