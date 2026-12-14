# Root Terragrunt configuration for workload units.
#   * GCS remote state in the landing-zone state bucket, prefix workloads/<env>/<app>
#   * generated google + google-beta providers impersonating the env deployer SA
#   * KMS key IDs from the landing-zone HSM key rings, passed as inputs

terraform_version_constraint  = ">= 1.6"
terragrunt_version_constraint = ">= 0.81"

locals {
  common = read_terragrunt_config("${get_parent_terragrunt_dir()}/common.hcl").locals
  env    = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals

  kms_services = ["key-gcs", "key-bigquery", "key-cloudsql", "key-gke", "key-pubsub", "key-secrets", "key-compute", "key-registry"]

  # Same naming as landing-zone stage 2-security: kr-bank-<region>/<key>.
  kms_key_ids = {
    for region in [local.common.default_region, local.common.dr_region] : region => {
      for key in local.kms_services :
      key => "projects/${local.common.security_project_id}/locations/${region}/keyRings/kr-bank-${region}/cryptoKeys/${key}"
    }
  }
}

remote_state {
  backend = "gcs"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }

  config = {
    bucket                      = local.common.state_bucket
    prefix                      = "workloads/${path_relative_to_include()}"
    project                     = local.common.seed_project_id
    location                    = local.common.default_region
    impersonate_service_account = local.env.deployer_service_account
    skip_bucket_creation        = true
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"

  contents = <<-EOF
    provider "google" {
      region                      = "${local.common.default_region}"
      impersonate_service_account = "${local.env.deployer_service_account}"
    }

    provider "google-beta" {
      region                      = "${local.common.default_region}"
      impersonate_service_account = "${local.env.deployer_service_account}"
    }
  EOF
}

inputs = {
  region      = local.common.default_region
  dr_region   = local.common.dr_region
  kms_key_ids = local.kms_key_ids
}
