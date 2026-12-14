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

  # terraform init -backend-config="bucket=<state_bucket from 0-bootstrap>"
  backend "gcs" {
    prefix = "1-org"
  }
}

data "terraform_remote_state" "bootstrap" {
  backend = "gcs"
  config = {
    bucket = var.state_bucket
    prefix = "0-bootstrap"
  }
}

locals {
  bootstrap = data.terraform_remote_state.bootstrap.outputs
}

provider "google" {
  region                      = local.bootstrap.default_region
  impersonate_service_account = local.bootstrap.terraform_service_accounts["org"]
  user_project_override       = true
  billing_project             = local.bootstrap.seed_project_id
}
