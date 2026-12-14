locals {
  groups = local.bootstrap.groups

  # One key per data service, so a compromise or revocation is contained.
  # Workload modules grant their own service agents access to these keys.
  service_keys = {
    "key-gcs"      = {}
    "key-bigquery" = {}
    "key-cloudsql" = {}
    "key-gke"      = {}
    "key-pubsub"   = {}
    "key-secrets"  = {}
    "key-logging"  = {}
    "key-compute"  = {}
    "key-registry" = {}
  }
}

# ---------------------------------------------------------------------------
# Cloud HSM key rings — primary (Mumbai) and DR (Delhi) regions
# ---------------------------------------------------------------------------
module "kms" {
  source   = "../../modules/kms"
  for_each = toset(var.kms_regions)

  project_id     = local.org.security_project_id
  keyring_name   = "kr-bank-${each.key}"
  location       = each.key
  keys           = local.service_keys
  keyring_admins = ["group:${local.groups.security_admins}"]
  labels         = { environment = "common", managed_by = "terraform" }
}

# ---------------------------------------------------------------------------
# VPC Service Controls — data-exfiltration perimeter for regulated projects
# ---------------------------------------------------------------------------
module "vpc_sc" {
  source = "../../modules/vpc-service-controls"

  org_id           = local.bootstrap.org_id
  access_policy_id = var.access_policy_id
  perimeter_name   = "sp_regulated"
  dry_run          = var.vpc_sc_dry_run

  # An access level needs at least one condition, so corp ranges are optional.
  access_levels = merge(
    {
      al_ci_identities = {
        members = [for sa in values(local.bootstrap.terraform_service_accounts) : "serviceAccount:${sa}"]
      }
    },
    length(var.corp_egress_ip_ranges) == 0 ? {} : {
      al_corp_network = {
        ip_subnetworks = var.corp_egress_ip_ranges
      }
    },
  )
}
