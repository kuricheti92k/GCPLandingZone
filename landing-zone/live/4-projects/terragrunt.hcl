include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${get_terragrunt_dir()}/../..//stages/4-projects"
}

dependency "org" {
  config_path = "../1-org"

  mock_outputs = {
    folder_ids = {
      "production/core-banking"    = "folders/333333333331"
      "production/payments"        = "folders/333333333332"
      "nonproduction/core-banking" = "folders/444444444441"
    }
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate"]
}

dependency "security" {
  config_path = "../2-security"

  mock_outputs = {
    perimeter_name = "accessPolicies/000000000000/servicePerimeters/sp_regulated"
    vpc_sc_dry_run = true
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate"]
}

dependency "networks" {
  config_path = "../3-networks"

  mock_outputs = {
    host_project_ids = {
      prod    = "prj-net-prod-host-mock"
      nonprod = "prj-net-nonprod-host-mock"
    }
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate"]
}

inputs = {
  folder_ids       = dependency.org.outputs.folder_ids
  perimeter_name   = dependency.security.outputs.perimeter_name
  vpc_sc_dry_run   = dependency.security.outputs.vpc_sc_dry_run
  host_project_ids = dependency.networks.outputs.host_project_ids

  projects = {
    core_banking_prod = {
      name                = "cbs-app"
      environment         = "production"
      folder              = "production/core-banking"
      business_unit       = "core-banking"
      cost_center         = "cc-cbs-001"
      data_classification = "restricted-pci"
      budget_amount       = 500000
      apis = [
        "artifactregistry.googleapis.com",
        "cloudkms.googleapis.com",
        "container.googleapis.com",
        "logging.googleapis.com",
        "monitoring.googleapis.com",
        "secretmanager.googleapis.com",
        "sqladmin.googleapis.com",
      ]
      iam = {
        "roles/container.viewer" = ["group:cbs-app-team@bank.example.com"]
      }
      subnets = [
        { region = "asia-south1", name = "sn-prod-app-as1" },
        { region = "asia-south1", name = "sn-prod-data-as1" },
      ]
    }

    payments_prod = {
      name                = "payments-app"
      environment         = "production"
      folder              = "production/payments"
      business_unit       = "payments"
      cost_center         = "cc-pay-001"
      data_classification = "restricted-pci"
      apis                = ["cloudkms.googleapis.com", "pubsub.googleapis.com", "run.googleapis.com"]
      subnets             = [{ region = "asia-south1", name = "sn-prod-app-as1" }]
    }

    # Masked / synthetic data only outside production.
    core_banking_uat = {
      name                = "cbs-uat"
      environment         = "nonproduction"
      folder              = "nonproduction/core-banking"
      business_unit       = "core-banking"
      cost_center         = "cc-cbs-001"
      data_classification = "confidential"
      apis                = ["container.googleapis.com", "sqladmin.googleapis.com"]
      subnets             = [{ region = "asia-south1", name = "sn-nonprod-app-as1" }]
    }
  }
}
