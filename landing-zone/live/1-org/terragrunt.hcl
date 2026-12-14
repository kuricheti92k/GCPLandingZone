include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  common = read_terragrunt_config(find_in_parent_folders("common.hcl")).locals
}

terraform {
  source = "${get_terragrunt_dir()}/../..//stages/1-org"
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

inputs = {
  terraform_service_accounts = dependency.bootstrap.outputs.terraform_service_accounts

  allowed_locations       = ["in:${local.common.default_region}-locations", "in:${local.common.dr_region}-locations"]
  allowed_customer_ids    = ["is:${local.common.directory_customer_id}"]
  allowed_contact_domains = [local.common.contact_domain]

  log_retention_days     = 400
  lock_log_bucket        = false
  enable_siem_export     = true
  platform_budget_amount = 200000

  essential_contacts = {
    "cloud-security@bank.example.com" = ["SECURITY", "TECHNICAL", "LEGAL", "SUSPENSION"]
    "cloud-billing@bank.example.com"  = ["BILLING"]
  }
}
