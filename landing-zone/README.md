# Landing Zone (branch: `landing-zone`)

Staged foundation for a regulated (banking) GCP organization.
**Terraform** holds all the infrastructure code; **Terragrunt** wires the stages together.

```
landing-zone/
├── modules/                    # Terraform modules
│   ├── folders                 # resource hierarchy + folder IAM
│   ├── org-policies            # boolean / list org policy constraints (v2 API)
│   ├── centralized-logging     # org sinks → locked log bucket, BigQuery, SIEM Pub/Sub
│   ├── kms                     # HSM key ring, rotating keys, SoD IAM
│   ├── vpc-service-controls    # access policy, access levels, perimeter (dry-run/enforced)
│   ├── shared-vpc              # host VPC, subnets, flow logs, restricted APIs DNS, PSA, NAT
│   ├── hierarchical-firewall   # org/folder firewall policy
│   └── project-factory         # labelled projects, APIs, lien, Shared VPC, budgets
├── stages/                     # Terraform root modules (no backend / provider / remote_state)
│   ├── 0-bootstrap             # seed project, CMEK state bucket, stage SAs, GitHub WIF
│   ├── 1-org                   # folders, org policies, audit logs, logging/security projects, SCC
│   ├── 2-security              # HSM keys (asia-south1 + asia-south2), VPC-SC perimeter
│   ├── 3-networks              # prod/nonprod Shared VPCs, hierarchical firewall
│   └── 4-projects              # workload projects, Shared VPC attach, perimeter membership
└── live/                       # Terragrunt
    ├── common.hcl              # org ID, billing, regions, groups, state bucket
    ├── root.hcl                # GCS remote_state + generated provider (per-stage impersonation)
    └── <stage>/terragrunt.hcl  # source + dependency blocks + stage inputs
```

## How Terragrunt is used

| Concern | Where |
|---|---|
| Remote state | `root.hcl` `remote_state` → GCS bucket from 0-bootstrap, prefix `landing-zone/<stage>`, `skip_bucket_creation = true` |
| Provider | `root.hcl` `generate "provider"` → impersonates `sa-tf-<stage>@<seed project>` |
| Cross-stage outputs | `dependency` blocks (e.g. 4-projects reads folder IDs, perimeter and host projects) with mocks for `init`/`validate` |
| Ordering | dependency graph: 0-bootstrap → 1-org → 2-security → 3-networks → 4-projects |
| Shared values | `common.hcl`, read with `read_terragrunt_config` |

## Run order

```bash
cd landing-zone/live

# 0 — once, as an org admin with gcloud ADC, local state
cd 0-bootstrap
terragrunt apply
terragrunt output seed_project_id   # → common.hcl
terragrunt output state_bucket      # → common.hcl
# switch 0-bootstrap to remote_state (see comments in its terragrunt.hcl)
terragrunt init -migrate-state
cd ..

# 1..4 — impersonating the stage service accounts
terragrunt run --all plan  --queue-exclude-dir 0-bootstrap
terragrunt run --all apply --queue-exclude-dir 0-bootstrap

# or one stage at a time
cd 2-security && terragrunt plan
```

The person or pipeline running stages 1–4 needs `roles/iam.serviceAccountTokenCreator`
on the stage SAs (0-bootstrap grants it to the org-admins group) and read access to the
state bucket.

## Controls mapped

| Control | Where |
|---|---|
| Data residency (India) | `gcp.resourceLocations` in 1-org; all regions default to asia-south1/2 |
| No public exposure | `vmExternalIpAccess`, `sql.restrictPublicIp`, `storage.publicAccessPrevention`, no default routes |
| Key management | Cloud HSM keys, 90-day rotation, CMEK enforced on workload folders |
| Exfiltration | VPC-SC perimeter, restricted.googleapis.com, org-level egress deny |
| Audit trail | Data Access logs on all services, locked log bucket (>= 365 d), BigQuery + SIEM export |
| Identity | Groups only, no basic roles, no SA keys, WIF for CI, stage-scoped SAs |
| Threat detection | SCC HIGH/CRITICAL findings streamed to SOC topic |

## Before going live

1. Apply VPC-SC in dry-run, review `violation` logs for 2–4 weeks, then set `vpc_sc_dry_run = false` in `live/2-security`.
2. After 2-security, set `kms_key_name` on the logging module (and grant the logging service agent) for CMEK logs.
3. Set `lock_log_bucket = true` in `live/1-org` once retention is signed off — it is irreversible.
4. Add Interconnect / HA VPN in 3-networks and VPC-SC ingress/egress rules for partner integrations.
5. Workloads in Shared VPC need their own VPC firewall rules (the baseline denies all ingress).
