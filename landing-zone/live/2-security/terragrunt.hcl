include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  common = read_terragrunt_config(find_in_parent_folders("common.hcl")).locals
}

terraform {
  source = "${get_terragrunt_dir()}/../..//stages/2-security"
}

dependency "bootstrap" {
  config_path = "../0-bootstrap"

  mock_outputs = {
    terraform_service_accounts = {
      org      = "sa-tf-org@mock-project.iam.gserviceaccount.com"
      security = "sa-tf-security@mock-project.iam.gserviceaccount.com"
      networks = "sa-tf-networks@mock-project.iam.gserviceaccount.com"
      projects = "sa-tf-projects@mock-project.iam.gserviceaccount.com"
    }
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate"]
}

dependency "org" {
  config_path = "../1-org"

  mock_outputs = {
    security_project_id = "prj-c-security-mock"
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate"]
}

inputs = {
  terraform_service_accounts = dependency.bootstrap.outputs.terraform_service_accounts
  security_project_id        = dependency.org.outputs.security_project_id

  kms_regions = [local.common.default_region, local.common.dr_region]

  # Keep true until VPC-SC violation logs have been reviewed (2-4 weeks).
  vpc_sc_dry_run        = true
  corp_egress_ip_ranges = []
}
