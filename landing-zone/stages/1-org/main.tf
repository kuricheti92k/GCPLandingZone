locals {
  org_id          = local.bootstrap.org_id
  org_parent      = "organizations/${local.org_id}"
  billing_account = local.bootstrap.billing_account
  groups          = local.bootstrap.groups
  region          = local.bootstrap.default_region
  tf_sa           = local.bootstrap.terraform_service_accounts
}

# ---------------------------------------------------------------------------
# Resource hierarchy
# ---------------------------------------------------------------------------
module "folders" {
  source = "../../modules/folders"

  parent            = local.org_parent
  top_level_folders = ["common", "network", "production", "nonproduction", "development"]
  child_folders     = var.business_unit_folders

  folder_iam = [
    { folder = "network", role = "roles/compute.networkAdmin", member = "group:${local.groups.network_admins}" },
    { folder = "network", role = "roles/compute.xpnAdmin", member = "group:${local.groups.network_admins}" },
    { folder = "production", role = "roles/resourcemanager.folderViewer", member = "group:${local.groups.platform_admins}" },
    { folder = "production", role = "roles/logging.viewer", member = "group:${local.groups.platform_admins}" },
    { folder = "nonproduction", role = "roles/resourcemanager.folderViewer", member = "group:${local.groups.platform_admins}" },
    { folder = "development", role = "roles/resourcemanager.folderViewer", member = "group:${local.groups.platform_admins}" },
  ]
}

# ---------------------------------------------------------------------------
# Organization policies — banking baseline
# ---------------------------------------------------------------------------
module "org_policies" {
  source = "../../modules/org-policies"
  parent = local.org_parent

  boolean_policies = [
    "compute.disableGuestAttributesAccess",
    "compute.disableNestedVirtualization",
    "compute.disableSerialPortAccess",
    "compute.disableVpcExternalIpv6",
    "compute.requireOsLogin",
    "compute.requireShieldedVm",
    "compute.restrictXpnProjectLienRemoval",
    "compute.setNewProjectDefaultToZonalDNSOnly",
    "compute.skipDefaultNetworkCreation",
    "iam.automaticIamGrantsForDefaultServiceAccounts",
    "iam.disableServiceAccountKeyCreation",
    "iam.disableServiceAccountKeyUpload",
    "sql.restrictAuthorizedNetworks",
    "sql.restrictPublicIp",
    "storage.publicAccessPrevention",
    "storage.uniformBucketLevelAccess",
  ]

  # Exempt the network folder from vmCanIpForward if you run NVA firewalls.
  list_policies_deny_all = [
    "compute.vmExternalIpAccess",
    "compute.vmCanIpForward",
  ]

  list_policies_allow = {
    "gcp.resourceLocations"                              = var.allowed_locations
    "iam.allowedPolicyMemberDomains"                     = var.allowed_customer_ids
    "essentialcontacts.allowedContactDomains"            = var.allowed_contact_domains
    "compute.restrictSharedVpcHostProjects"              = ["under:${module.folders.folder_ids["network"]}"]
    "compute.restrictProtocolForwardingCreationForTypes" = ["INTERNAL"]
    "run.allowedIngress"                                 = ["is:internal-and-cloud-load-balancing"]
    "cloudfunctions.allowedIngressSettings"              = ["ALLOW_INTERNAL_AND_GCLB"]
    "iam.workloadIdentityPoolProviders"                  = ["https://token.actions.githubusercontent.com"]
  }

  list_policies_deny = {
    "gcp.restrictTLSVersion" = ["TLS_VERSION_1", "TLS_VERSION_1_1"]
  }
}

# CMEK is mandatory for workload folders (not org-wide, so platform
# projects can be bootstrapped before keys exist).
module "workload_cmek_policies" {
  source   = "../../modules/org-policies"
  for_each = toset(["production", "nonproduction"])
  parent   = module.folders.folder_ids[each.key]

  list_policies_deny = {
    "gcp.restrictNonCmekServices" = var.cmek_required_services
  }

  list_policies_allow = {
    "gcp.restrictCmekCryptoKeyProjects" = ["under:${module.folders.folder_ids["common"]}"]
  }
}

# ---------------------------------------------------------------------------
# Org-level IAM — groups only, separation of duties
# ---------------------------------------------------------------------------
locals {
  org_group_roles = {
    "roles/resourcemanager.organizationAdmin" = ["group:${local.groups.org_admins}"]
    "roles/billing.creator"                   = ["group:${local.groups.billing_admins}"]
    "roles/securitycenter.admin"              = ["group:${local.groups.security_admins}"]
    "roles/iam.securityReviewer" = [
      "group:${local.groups.security_admins}",
      "group:${local.groups.auditors}",
    ]
    "roles/orgpolicy.policyViewer" = [
      "group:${local.groups.security_admins}",
      "group:${local.groups.auditors}",
    ]
    "roles/logging.viewer"                     = ["group:${local.groups.auditors}"]
    "roles/cloudasset.viewer"                  = ["group:${local.groups.auditors}"]
    "roles/resourcemanager.organizationViewer" = ["group:${local.groups.platform_admins}"]
  }

  org_group_bindings = flatten([
    for role, members in local.org_group_roles : [for m in members : { role = role, member = m }]
  ])
}

resource "google_organization_iam_member" "groups" {
  for_each = { for b in local.org_group_bindings : "${b.role}|${b.member}" => b }
  org_id   = local.org_id
  role     = each.value.role
  member   = each.value.member
}

# Data Access audit logs for every service (required for PCI-DSS 10.x).
resource "google_organization_iam_audit_config" "all" {
  org_id  = local.org_id
  service = "allServices"

  audit_log_config {
    log_type = "ADMIN_READ"
  }
  audit_log_config {
    log_type = "DATA_READ"
  }
  audit_log_config {
    log_type = "DATA_WRITE"
  }
}

# ---------------------------------------------------------------------------
# Common (shared platform) projects
# ---------------------------------------------------------------------------
module "logging_project" {
  source = "../../modules/project-factory"

  prefix              = "prj-c"
  name                = "logging"
  folder_id           = module.folders.folder_ids["common"]
  billing_account     = local.billing_account
  environment         = "common"
  data_classification = "restricted-pci"
  cost_center         = var.cost_center
  activate_apis       = ["logging.googleapis.com", "bigquery.googleapis.com", "pubsub.googleapis.com", "cloudkms.googleapis.com"]
  budget_amount       = var.platform_budget_amount

  iam = {
    "roles/logging.privateLogViewer" = ["group:${local.groups.auditors}", "group:${local.groups.security_admins}"]
    "roles/bigquery.dataViewer"      = ["group:${local.groups.auditors}", "group:${local.groups.security_admins}"]
  }
}

module "security_project" {
  source = "../../modules/project-factory"

  prefix              = "prj-c"
  name                = "security"
  folder_id           = module.folders.folder_ids["common"]
  billing_account     = local.billing_account
  environment         = "common"
  data_classification = "restricted-pci"
  cost_center         = var.cost_center
  activate_apis       = ["cloudkms.googleapis.com", "pubsub.googleapis.com", "securitycenter.googleapis.com", "secretmanager.googleapis.com"]
  budget_amount       = var.platform_budget_amount

  # The security stage manages KMS here; humans only view.
  iam = {
    "roles/cloudkms.admin"                  = ["serviceAccount:${local.tf_sa["security"]}"]
    "roles/serviceusage.serviceUsageAdmin"  = ["serviceAccount:${local.tf_sa["security"]}"]
    "roles/resourcemanager.projectIamAdmin" = ["serviceAccount:${local.tf_sa["security"]}"]
    "roles/cloudkms.viewer"                 = ["group:${local.groups.security_admins}", "group:${local.groups.auditors}"]
  }
}

# ---------------------------------------------------------------------------
# Centralised immutable logging
# ---------------------------------------------------------------------------
module "logging" {
  source = "../../modules/centralized-logging"

  org_id             = local.org_id
  logging_project_id = module.logging_project.project_id
  location           = local.region
  bigquery_location  = local.region
  retention_days     = var.log_retention_days
  lock_bucket        = var.lock_log_bucket
  enable_siem_export = var.enable_siem_export
  labels             = { environment = "common", managed_by = "terraform" }

  depends_on = [module.logging_project]
}

# ---------------------------------------------------------------------------
# Security Command Center — stream HIGH/CRITICAL findings to Pub/Sub (SOC)
# ---------------------------------------------------------------------------
resource "google_pubsub_topic" "scc" {
  project = module.security_project.project_id
  name    = "tp-scc-findings"

  message_storage_policy {
    allowed_persistence_regions = [local.region]
  }

  depends_on = [module.security_project]
}

resource "google_scc_notification_config" "high_critical" {
  config_id    = "scc-high-critical-findings"
  organization = local.org_id
  description  = "Active HIGH and CRITICAL findings to SOC"
  pubsub_topic = google_pubsub_topic.scc.id

  streaming_config {
    filter = "state = \"ACTIVE\" AND (severity = \"HIGH\" OR severity = \"CRITICAL\")"
  }
}

# ---------------------------------------------------------------------------
# Essential contacts (security, legal, billing notifications from Google)
# ---------------------------------------------------------------------------
resource "google_essential_contacts_contact" "this" {
  for_each                            = var.essential_contacts
  parent                              = local.org_parent
  email                               = each.key
  language_tag                        = "en"
  notification_category_subscriptions = each.value
}
