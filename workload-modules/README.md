# Workload Modules (branch: `workload-modules`)

Hardened, reusable modules for banking applications deployed into service projects
created by the landing zone (`landing-zone` branch, stage `4-projects`).

| Module | What it enforces |
|---|---|
| `gke-private-cluster` | Private nodes + private endpoint, Dataplane V2, Workload Identity, Binary Authorization, Shielded/optional Confidential nodes, CMEK for etcd secrets and boot disks, dedicated least-privilege node SA, Shared VPC agent IAM |
| `cloudsql-postgres` | Private IP only, TLS-only, CMEK, regional HA, PITR + 30 backups, pgaudit, IAM DB auth (no passwords), optional cross-region DR replica |
| `secure-gcs-bucket` | CMEK, uniform access, public access prevention, versioning, soft delete, optional locked WORM retention, no `allUsers` |
| `secret-manager` | User-managed in-country replication with per-region CMEK, per-secret accessors, rotation hooks; values never in TF state |
| `artifact-registry` | CMEK, immutable tags, vulnerability scanning, cleanup policies, CI-only writers |
| `bigquery-secure-dataset` | CMEK, time travel, Data Catalog policy tags for column-level security (PAN, Aadhaar, account numbers) |
| `cloud-armor-policy` | OWASP CRS 3.3 WAF (preview mode to tune), Adaptive Protection, per-IP rate limiting, geo-fencing to India, IP deny-list |
| `pubsub-secure` | CMEK, in-region storage policy, DLQ with retries, ordering + exactly-once |
| `compliance-monitoring` | CIS GCP §2 log-based alerts (IAM, audit config, firewall, routes, KMS destroy, VPC-SC violations) to SOC |

`examples/core-banking-app` composes all of them into one regulated application stack.

## Prerequisites

* Landing zone stages 0–4 applied; the project is inside the VPC-SC perimeter.
* KMS keys from `2-security` (`kms_key_ids` output) — modules grant their own service agents.
* The deploying identity needs `cloudkms.cryptoKeys.setIamPolicy` on the keys it uses,
  and `compute.subnetworks.setIamPolicy` / `resourcemanager.projects.setIamPolicy` on the
  host project for GKE.
* Provider `google-beta` is required for service identity creation.

## Layout

```
workload-modules/
├── modules/                         # Terraform modules
├── examples/core-banking-app/       # Terraform root module composing them (no backend/provider)
└── live/                            # Terragrunt
    ├── common.hcl                   # state bucket, seed project, regions, security project
    ├── root.hcl                     # GCS remote_state, google + google-beta providers, KMS key IDs
    └── prod/
        ├── env.hcl                  # deployer SA, host project, network
        └── core-banking-app/terragrunt.hcl
```

## Usage

```bash
# Fill landing-zone outputs into live/common.hcl, live/prod/env.hcl and the unit inputs.
cd workload-modules/live/prod/core-banking-app
terragrunt plan
terragrunt apply

# All apps in an environment
cd workload-modules/live/prod && terragrunt run --all plan
```

To add an app, create `live/<env>/<app>/terragrunt.hcl` pointing `terraform.source`
at its root module; state lands under `workloads/<env>/<app>` automatically.

## Notes

* Attach `waf_policy` to the external HTTPS load balancer backend service (not included —
  front-end/LB topology is app-specific). Switch `waf_preview = false` after tuning.
* Add VPC firewall rules in the host project for GKE control-plane → node traffic and
  intra-cluster traffic; the landing zone baseline denies all ingress.
* Create a Binary Authorization policy (attestors from your CI) before deploying workloads.
