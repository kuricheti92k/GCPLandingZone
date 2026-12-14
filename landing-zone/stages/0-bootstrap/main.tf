locals {
  org_parent = "organizations/${var.org_id}"

  # Least-privilege org-level roles per pipeline stage.
  stage_org_roles = {
    org = [
      "roles/orgpolicy.policyAdmin",
      "roles/resourcemanager.folderAdmin",
      "roles/resourcemanager.projectCreator",
      "roles/resourcemanager.organizationViewer",
      "roles/logging.configWriter",
      "roles/iam.securityAdmin",
      "roles/securitycenter.notificationConfigEditor",
      "roles/essentialcontacts.admin",
    ]
    security = [
      "roles/accesscontextmanager.policyAdmin",
      "roles/resourcemanager.organizationViewer",
      "roles/resourcemanager.folderViewer",
    ]
    networks = [
      "roles/compute.xpnAdmin",
      "roles/compute.orgFirewallPolicyAdmin",
      "roles/resourcemanager.projectCreator",
      "roles/resourcemanager.folderViewer",
      "roles/resourcemanager.organizationViewer",
    ]
    projects = [
      "roles/resourcemanager.projectCreator",
      "roles/resourcemanager.folderViewer",
      "roles/compute.xpnAdmin",
      "roles/accesscontextmanager.policyEditor",
    ]
  }

  stage_org_bindings = flatten([
    for stage, roles in local.stage_org_roles : [
      for role in roles : { stage = stage, role = role }
    ]
  ])

  seed_apis = [
    "accesscontextmanager.googleapis.com",
    "billingbudgets.googleapis.com",
    "cloudbilling.googleapis.com",
    "cloudkms.googleapis.com",
    "cloudresourcemanager.googleapis.com",
    "compute.googleapis.com",
    "dns.googleapis.com",
    "essentialcontacts.googleapis.com",
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "logging.googleapis.com",
    "orgpolicy.googleapis.com",
    "securitycenter.googleapis.com",
    "servicenetworking.googleapis.com",
    "serviceusage.googleapis.com",
    "storage.googleapis.com",
    "sts.googleapis.com",
  ]
}

# ---------------------------------------------------------------------------
# Bootstrap folder + seed project
# ---------------------------------------------------------------------------
resource "google_folder" "bootstrap" {
  display_name        = "fldr-bootstrap"
  parent              = local.org_parent
  deletion_protection = true
}

module "seed_project" {
  source = "../../modules/project-factory"

  prefix              = "prj-b"
  name                = "seed"
  folder_id           = google_folder.bootstrap.name
  billing_account     = var.billing_account
  environment         = "bootstrap"
  data_classification = "confidential"
  cost_center         = var.cost_center
  activate_apis       = local.seed_apis
}

# ---------------------------------------------------------------------------
# CMEK-encrypted, versioned Terraform state bucket
# ---------------------------------------------------------------------------
data "google_storage_project_service_account" "gcs" {
  project    = module.seed_project.project_id
  depends_on = [module.seed_project]
}

module "state_kms" {
  source = "../../modules/kms"

  project_id   = module.seed_project.project_id
  keyring_name = "kr-tfstate"
  location     = var.default_region
  keys = {
    "key-tfstate" = {
      users = ["serviceAccount:${data.google_storage_project_service_account.gcs.email_address}"]
    }
  }
  keyring_admins = ["group:${var.groups.security_admins}"]

  depends_on = [module.seed_project]
}

resource "google_storage_bucket" "tfstate" {
  project                     = module.seed_project.project_id
  name                        = "${module.seed_project.project_id}-tfstate"
  location                    = var.default_region
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = false

  versioning {
    enabled = true
  }

  encryption {
    default_kms_key_name = module.state_kms.key_ids["key-tfstate"]
  }

  lifecycle_rule {
    condition {
      num_newer_versions = 30
      with_state         = "ARCHIVED"
    }
    action {
      type = "Delete"
    }
  }

  depends_on = [module.state_kms]
}

# ---------------------------------------------------------------------------
# One Terraform service account per stage (blast-radius isolation)
# ---------------------------------------------------------------------------
resource "google_service_account" "terraform" {
  for_each     = local.stage_org_roles
  project      = module.seed_project.project_id
  account_id   = "sa-tf-${each.key}"
  display_name = "Terraform - ${each.key} stage"
}

resource "google_organization_iam_member" "terraform" {
  for_each = { for b in local.stage_org_bindings : "${b.stage}|${b.role}" => b }
  org_id   = var.org_id
  role     = each.value.role
  member   = "serviceAccount:${google_service_account.terraform[each.value.stage].email}"
}

resource "google_billing_account_iam_member" "terraform" {
  for_each           = google_service_account.terraform
  billing_account_id = var.billing_account
  role               = "roles/billing.user"
  member             = "serviceAccount:${each.value.email}"
}

# Budgets are created by the projects stage.
resource "google_billing_account_iam_member" "projects_budgets" {
  billing_account_id = var.billing_account
  role               = "roles/billing.costsManager"
  member             = "serviceAccount:${google_service_account.terraform["projects"].email}"
}

resource "google_project_iam_member" "seed_quota" {
  for_each = google_service_account.terraform
  project  = module.seed_project.project_id
  role     = "roles/serviceusage.serviceUsageConsumer"
  member   = "serviceAccount:${each.value.email}"
}

resource "google_storage_bucket_iam_member" "state" {
  for_each = google_service_account.terraform
  bucket   = google_storage_bucket.tfstate.name
  role     = "roles/storage.objectAdmin"
  member   = "serviceAccount:${each.value.email}"
}

# Humans never hold the stage roles directly — they impersonate (audited).
resource "google_service_account_iam_member" "impersonation" {
  for_each           = google_service_account.terraform
  service_account_id = each.value.name
  role               = "roles/iam.serviceAccountTokenCreator"
  member             = "group:${var.groups.org_admins}"
}

# ---------------------------------------------------------------------------
# Keyless CI/CD: GitHub Actions -> Workload Identity Federation
# ---------------------------------------------------------------------------
resource "google_iam_workload_identity_pool" "github" {
  project                   = module.seed_project.project_id
  workload_identity_pool_id = "wip-github"
  display_name              = "GitHub Actions"
}

resource "google_iam_workload_identity_pool_provider" "github" {
  project                            = module.seed_project.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "wpp-github"
  display_name                       = "GitHub OIDC"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
    "attribute.ref"        = "assertion.ref"
    "attribute.actor"      = "assertion.actor"
  }

  # Only this repository may exchange tokens.
  attribute_condition = "assertion.repository == \"${var.github_repository}\""

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

resource "google_service_account_iam_member" "wif" {
  for_each           = google_service_account.terraform
  service_account_id = each.value.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/${var.github_repository}"
}
