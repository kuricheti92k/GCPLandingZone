locals {
  host_apis = [
    "compute.googleapis.com",
    "container.googleapis.com",
    "dns.googleapis.com",
    "networkmanagement.googleapis.com",
    "servicenetworking.googleapis.com",
  ]

  # Workload folders that inherit the org-wide firewall guardrails.
  firewall_targets = [
    local.org.folder_ids["production"],
    local.org.folder_ids["nonproduction"],
    local.org.folder_ids["development"],
    local.org.folder_ids["network"],
  ]
}

# ---------------------------------------------------------------------------
# Shared VPC host projects (one per environment tier)
# ---------------------------------------------------------------------------
module "host_project" {
  source   = "../../modules/project-factory"
  for_each = var.networks

  prefix              = "prj-net"
  name                = "${each.key}-host"
  folder_id           = local.org.folder_ids["network"]
  billing_account     = local.bootstrap.billing_account
  environment         = "network"
  data_classification = "confidential"
  cost_center         = var.cost_center
  activate_apis       = local.host_apis

  iam = {
    "roles/compute.networkViewer" = ["group:${local.bootstrap.groups.platform_admins}"]
  }
}

module "shared_vpc" {
  source   = "../../modules/shared-vpc"
  for_each = var.networks

  project_id             = module.host_project[each.key].project_id
  network_name           = "vpc-${each.key}-shared"
  subnets                = each.value.subnets
  psa_range              = each.value.psa_range
  nat_regions            = each.value.nat_regions
  enable_internet_egress = each.value.enable_internet_egress

  depends_on = [module.host_project]
}

# ---------------------------------------------------------------------------
# Hierarchical firewall policy — evaluated before any VPC rule
# ---------------------------------------------------------------------------
module "org_firewall" {
  source = "../../modules/hierarchical-firewall"

  parent             = "organizations/${local.bootstrap.org_id}"
  name               = "fwp-bank-baseline"
  attachment_targets = local.firewall_targets

  rules = merge(
    {
      "allow-iap-tcp-forwarding" = {
        priority  = 1000
        direction = "INGRESS"
        action    = "allow"
        ranges    = ["35.235.240.0/20"]
        layer4    = [{ protocol = "tcp", ports = ["22", "3389"] }]
      }
      "allow-google-health-checks" = {
        priority  = 1001
        direction = "INGRESS"
        action    = "allow"
        ranges    = ["35.191.0.0/16", "130.211.0.0/22"]
        layer4    = [{ protocol = "tcp" }]
      }
      "delegate-internal-ingress" = {
        priority  = 2000
        direction = "INGRESS"
        action    = "goto_next"
        ranges    = var.internal_ranges
      }
      "deny-all-other-ingress" = {
        priority  = 65000
        direction = "INGRESS"
        action    = "deny"
        ranges    = ["0.0.0.0/0"]
      }
      "allow-restricted-googleapis-egress" = {
        priority  = 1000
        direction = "EGRESS"
        action    = "allow"
        ranges    = ["199.36.153.4/30"]
        layer4    = [{ protocol = "tcp", ports = ["443"] }]
      }
      "delegate-internal-egress" = {
        priority  = 2000
        direction = "EGRESS"
        action    = "goto_next"
        ranges    = var.internal_ranges
      }
    },
    { for k, v in local.egress_lockdown_rules : k => v if var.deny_internet_egress },
  )
}

locals {
  egress_lockdown_rules = {
    "deny-internet-egress" = {
      priority  = 65000
      direction = "EGRESS"
      action    = "deny"
      ranges    = ["0.0.0.0/0"]
    }
  }
}

# ---------------------------------------------------------------------------
# Hybrid connectivity to the bank's on-prem data centres
# ---------------------------------------------------------------------------
# TODO: Dedicated / Partner Interconnect (2x2 for 99.99% SLA) or HA VPN into
# the prod and non-prod host VPCs, with Cloud Router BGP sessions and custom
# route advertisements. Kept out of the skeleton because circuit details are
# site-specific.
