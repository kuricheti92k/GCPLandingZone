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

  backend "gcs" {
    prefix = "3-networks"
  }
}

data "terraform_remote_state" "bootstrap" {
  backend = "gcs"
  config = {
    bucket = var.state_bucket
    prefix = "0-bootstrap"
  }
}

data "terraform_remote_state" "org" {
  backend = "gcs"
  config = {
    bucket = var.state_bucket
    prefix = "1-org"
  }
}

locals {
  bootstrap = data.terraform_remote_state.bootstrap.outputs
  org       = data.terraform_remote_state.org.outputs
}

provider "google" {
  region                      = local.bootstrap.default_region
  impersonate_service_account = local.bootstrap.terraform_service_accounts["networks"]
  user_project_override       = true
  billing_project             = local.bootstrap.seed_project_id
}
