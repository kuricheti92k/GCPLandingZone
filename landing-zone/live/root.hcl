# Root Terragrunt configuration, included by every landing-zone unit except
# 0-bootstrap. It provides:
#   * GCS remote state in the CMEK bucket created by 0-bootstrap
#   * a generated google provider that impersonates the unit's own stage SA
#   * org-wide inputs from common.hcl

terraform_version_constraint  = ">= 1.6"
terragrunt_version_constraint = ">= 0.81"

locals {
  common = read_terragrunt_config("${get_parent_terragrunt_dir()}/common.hcl").locals

  # Unit directory relative to this file, e.g. "1-org".
  stage = path_relative_to_include()

  # Each stage runs as its own least-privilege service account.
  stage_service_account_key = {
    "1-org"      = "org"
    "2-security" = "security"
    "3-networks" = "networks"
    "4-projects" = "projects"
  }

  impersonate_sa = "sa-tf-${local.stage_service_account_key[local.stage]}@${local.common.seed_project_id}.iam.gserviceaccount.com"
}

remote_state {
  backend = "gcs"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }

  config = {
    bucket                      = local.common.state_bucket
    prefix                      = "landing-zone/${local.stage}"
    project                     = local.common.seed_project_id
    location                    = local.common.default_region
    impersonate_service_account = local.impersonate_sa

    # The bucket is created (CMEK, versioned) by 0-bootstrap, never by Terragrunt.
    skip_bucket_creation = true
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"

  contents = <<-EOF
    provider "google" {
      region                      = "${local.common.default_region}"
      impersonate_service_account = "${local.impersonate_sa}"
      user_project_override       = true
      billing_project             = "${local.common.seed_project_id}"
    }
  EOF
}

inputs = {
  org_id          = local.common.org_id
  billing_account = local.common.billing_account
  default_region  = local.common.default_region
  groups          = local.common.groups
}
