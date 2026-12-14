terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0, < 8.0"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.5"
    }
  }
}

resource "random_id" "suffix" {
  byte_length = 2
}

locals {
  project_id = "${var.prefix}-${var.name}-${random_id.suffix.hex}"

  # Mandatory labels for cost allocation, data classification and audit scoping.
  labels = merge(var.labels, {
    environment         = var.environment
    data_classification = var.data_classification
    cost_center         = var.cost_center
    managed_by          = "terraform"
  })

  iam = flatten([
    for role, members in var.iam : [for m in members : { role = role, member = m }]
  ])

  # Keys must be known at plan time, so static members and the project's own
  # Google APIs service agent are bound by separate resources.
  subnet_bindings = flatten([
    for s in var.shared_vpc_subnets : [
      for m in var.network_users : { region = s.region, name = s.name, member = m }
    ]
  ])

  subnets = { for s in var.shared_vpc_subnets : "${s.region}/${s.name}" => s }
}

resource "google_project" "this" {
  name                = substr("${var.prefix}-${var.name}", 0, 30)
  project_id          = local.project_id
  folder_id           = var.folder_id
  billing_account     = var.billing_account
  labels              = local.labels
  auto_create_network = false
  deletion_policy     = "PREVENT"
}

resource "google_project_service" "this" {
  for_each                   = toset(var.activate_apis)
  project                    = google_project.this.project_id
  service                    = each.value
  disable_on_destroy         = false
  disable_dependent_services = false
}

# Protect from accidental deletion.
resource "google_resource_manager_lien" "this" {
  count        = var.enable_lien ? 1 : 0
  parent       = "projects/${google_project.this.number}"
  restrictions = ["resourcemanager.projects.delete"]
  origin       = "landing-zone"
  reason       = "Regulated project — deletion requires change approval"
}

resource "google_project_iam_member" "this" {
  for_each = { for b in local.iam : "${b.role}|${b.member}" => b }
  project  = google_project.this.project_id
  role     = each.value.role
  member   = each.value.member
}

# ---------------------------------------------------------------------------
# Shared VPC attachment + subnet-level networkUser (never project-level).
# ---------------------------------------------------------------------------
resource "google_compute_shared_vpc_service_project" "this" {
  count           = var.shared_vpc_host_project_id == null ? 0 : 1
  host_project    = var.shared_vpc_host_project_id
  service_project = google_project.this.project_id

  depends_on = [google_project_service.this]
}

resource "google_compute_subnetwork_iam_member" "network_user" {
  for_each   = var.shared_vpc_host_project_id == null ? {} : { for b in local.subnet_bindings : "${b.region}/${b.name}|${b.member}" => b }
  project    = var.shared_vpc_host_project_id
  region     = each.value.region
  subnetwork = each.value.name
  role       = "roles/compute.networkUser"
  member     = each.value.member

  depends_on = [google_compute_shared_vpc_service_project.this]
}

resource "google_compute_subnetwork_iam_member" "cloudservices" {
  for_each   = var.shared_vpc_host_project_id == null ? {} : local.subnets
  project    = var.shared_vpc_host_project_id
  region     = each.value.region
  subnetwork = each.value.name
  role       = "roles/compute.networkUser"
  member     = "serviceAccount:${google_project.this.number}@cloudservices.gserviceaccount.com"

  depends_on = [google_compute_shared_vpc_service_project.this]
}

# ---------------------------------------------------------------------------
# Budget alert.
# ---------------------------------------------------------------------------
resource "google_billing_budget" "this" {
  count           = var.budget_amount == null ? 0 : 1
  billing_account = var.billing_account
  display_name    = "budget-${local.project_id}"

  budget_filter {
    projects = ["projects/${google_project.this.number}"]
  }

  amount {
    specified_amount {
      currency_code = var.budget_currency
      units         = tostring(var.budget_amount)
    }
  }

  dynamic "threshold_rules" {
    for_each = [0.5, 0.75, 0.9, 1.0]
    content {
      threshold_percent = threshold_rules.value
    }
  }
}
