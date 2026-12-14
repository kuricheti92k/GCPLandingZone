terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0, < 8.0"
    }
  }
}

# Only one org-level access policy can exist. Create it here or pass an existing one.
resource "google_access_context_manager_access_policy" "this" {
  count  = var.access_policy_id == null ? 1 : 0
  parent = "organizations/${var.org_id}"
  title  = var.access_policy_title
}

locals {
  policy_id   = var.access_policy_id == null ? google_access_context_manager_access_policy.this[0].name : var.access_policy_id
  policy_path = "accessPolicies/${local.policy_id}"

  access_level_names = [for k, v in google_access_context_manager_access_level.this : v.name]
}

resource "google_access_context_manager_access_level" "this" {
  for_each = var.access_levels
  parent   = local.policy_path
  name     = "${local.policy_path}/accessLevels/${each.key}"
  title    = each.key

  basic {
    combining_function = "OR"

    dynamic "conditions" {
      for_each = length(each.value.ip_subnetworks) > 0 ? [1] : []
      content {
        ip_subnetworks = each.value.ip_subnetworks
        regions        = each.value.regions
      }
    }

    dynamic "conditions" {
      for_each = length(each.value.members) > 0 ? [1] : []
      content {
        members = each.value.members
      }
    }
  }
}

resource "google_access_context_manager_service_perimeter" "this" {
  parent         = local.policy_path
  name           = "${local.policy_path}/servicePerimeters/${var.perimeter_name}"
  title          = var.perimeter_name
  perimeter_type = "PERIMETER_TYPE_REGULAR"

  # Roll out in dry-run first, review violations in logs, then enforce.
  use_explicit_dry_run_spec = var.dry_run

  dynamic "status" {
    for_each = var.dry_run ? [] : [1]
    content {
      resources           = var.resources
      restricted_services = var.restricted_services
      access_levels       = local.access_level_names

      vpc_accessible_services {
        enable_restriction = true
        allowed_services   = ["RESTRICTED-SERVICES"]
      }

      # TODO: add ingress_policies / egress_policies for CI/CD, partner
      # integrations (e.g. NPCI, card networks) and cross-perimeter flows.
    }
  }

  dynamic "spec" {
    for_each = var.dry_run ? [1] : []
    content {
      resources           = var.resources
      restricted_services = var.restricted_services
      access_levels       = local.access_level_names

      vpc_accessible_services {
        enable_restriction = true
        allowed_services   = ["RESTRICTED-SERVICES"]
      }
    }
  }

  # Projects are added later by 4-projects using *_perimeter_resource resources.
  lifecycle {
    ignore_changes = [status[0].resources, spec[0].resources]
  }
}
