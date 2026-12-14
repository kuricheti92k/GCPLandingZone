locals {
  env_prefix = {
    production    = "prj-p"
    nonproduction = "prj-n"
    development   = "prj-d"
  }

  # production -> prod host VPC, everything else -> nonprod host VPC.
  network_tier = {
    production    = "prod"
    nonproduction = "nonprod"
    development   = "nonprod"
  }

  perimeter_projects = {
    for k, p in var.projects : k => p if p.in_vpc_sc_perimeter
  }
}

# ---------------------------------------------------------------------------
# Workload service projects
# ---------------------------------------------------------------------------
module "project" {
  source   = "../../modules/project-factory"
  for_each = var.projects

  prefix              = local.env_prefix[each.value.environment]
  name                = each.value.name
  folder_id           = local.org.folder_ids[each.value.folder]
  billing_account     = local.bootstrap.billing_account
  environment         = each.value.environment
  data_classification = each.value.data_classification
  cost_center         = each.value.cost_center
  activate_apis       = each.value.apis
  iam                 = each.value.iam
  budget_amount       = each.value.budget_amount
  labels              = { business_unit = each.value.business_unit }

  shared_vpc_host_project_id = local.networks.host_project_ids[local.network_tier[each.value.environment]]
  shared_vpc_subnets         = each.value.subnets
  network_users              = each.value.network_users
}

# ---------------------------------------------------------------------------
# VPC Service Controls membership
# ---------------------------------------------------------------------------
resource "google_access_context_manager_service_perimeter_resource" "enforced" {
  for_each       = local.security.vpc_sc_dry_run ? {} : local.perimeter_projects
  perimeter_name = local.security.perimeter_name
  resource       = "projects/${module.project[each.key].project_number}"
}

resource "google_access_context_manager_service_perimeter_dry_run_resource" "dry_run" {
  for_each       = local.security.vpc_sc_dry_run ? local.perimeter_projects : {}
  perimeter_name = local.security.perimeter_name
  resource       = "projects/${module.project[each.key].project_number}"
}
