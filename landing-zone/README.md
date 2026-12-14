# Landing Zone (branch: `landing-zone`)

Staged foundation for a regulated (banking) GCP organization. Each stage has its own
Terraform state and its own least-privilege service account.

```
landing-zone/
├── modules/
│   ├── folders                 # resource hierarchy + folder IAM
│   ├── org-policies            # boolean / list org policy constraints (v2 API)
│   ├── centralized-logging     # org sinks → locked log bucket, BigQuery, SIEM Pub/Sub
│   ├── kms                     # HSM key ring, rotating keys, SoD IAM
│   ├── vpc-service-controls    # access policy, access levels, perimeter (dry-run/enforced)
│   ├── shared-vpc              # host VPC, subnets, flow logs, restricted APIs DNS, PSA, NAT
│   ├── hierarchical-firewall   # org/folder firewall policy
│   └── project-factory         # labelled projects, APIs, lien, Shared VPC, budgets
└── stages/
    ├── 0-bootstrap   # seed project, CMEK state bucket, stage SAs, GitHub WIF
    ├── 1-org         # folders, org policies, audit logs, logging/security projects, SCC
    ├── 2-security    # HSM keys (asia-south1 + asia-south2), VPC-SC perimeter
    ├── 3-networks    # prod/nonprod Shared VPCs, hierarchical firewall
    └── 4-projects    # workload projects, Shared VPC attach, perimeter membership
```

## Run order

```bash
# 0 — as an org admin, with local state
cd stages/0-bootstrap
cp terraform.tfvars.example terraform.tfvars   # edit
terraform init && terraform apply
# then enable the gcs backend in versions.tf and: terraform init -migrate-state

# 1..4 — impersonating stage service accounts
for s in 1-org 2-security 3-networks 4-projects; do
  cd ../$s
  cp terraform.tfvars.example terraform.tfvars   # edit
  terraform init -backend-config="bucket=<state_bucket>"
  terraform apply
done
```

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

1. Apply VPC-SC in dry-run, review `violation` logs for 2–4 weeks, then set `vpc_sc_dry_run = false`.
2. After 2-security, set `kms_key_name` on the logging module (and grant the logging service agent) for CMEK logs.
3. Set `lock_log_bucket = true` once retention is signed off — it is irreversible.
4. Add Interconnect / HA VPN in 3-networks and VPC-SC ingress/egress rules for partner integrations.
5. Workloads in Shared VPC need their own VPC firewall rules (the baseline denies all ingress).
