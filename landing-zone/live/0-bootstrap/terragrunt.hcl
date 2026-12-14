# 0-bootstrap runs once, as an org admin using your own gcloud ADC.
# It does NOT include root.hcl: the state bucket and stage SAs don't exist yet.
#
# First run:
#   terragrunt apply                       (local state, see generate "backend")
#   terragrunt output seed_project_id      -> copy into ../common.hcl
#   terragrunt output state_bucket         -> copy into ../common.hcl
#
# Then move this state to GCS:
#   1. delete the generate "backend" block below and uncomment remote_state
#   2. terragrunt init -migrate-state
#   3. delete the local terraform.tfstate* files

locals {
  common = read_terragrunt_config(find_in_parent_folders("common.hcl")).locals
}

terraform {
  source = "${get_terragrunt_dir()}/../..//stages/0-bootstrap"
}

generate "backend" {
  path      = "backend.tf"
  if_exists = "overwrite_terragrunt"

  contents = <<-EOF
    terraform {
      backend "local" {
        path = "${get_terragrunt_dir()}/terraform.tfstate"
      }
    }
  EOF
}

# remote_state {
#   backend = "gcs"
#   generate = {
#     path      = "backend.tf"
#     if_exists = "overwrite_terragrunt"
#   }
#   config = {
#     bucket               = local.common.state_bucket
#     prefix               = "landing-zone/0-bootstrap"
#     project              = local.common.seed_project_id
#     location             = local.common.default_region
#     skip_bucket_creation = true
#   }
# }

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"

  contents = <<-EOF
    provider "google" {
      region = "${local.common.default_region}"
    }
  EOF
}

inputs = {
  org_id            = local.common.org_id
  billing_account   = local.common.billing_account
  default_region    = local.common.default_region
  cost_center       = local.common.cost_center
  github_repository = local.common.github_repository
  groups            = local.common.groups
}
