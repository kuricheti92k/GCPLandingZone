terraform {
  required_version = ">= 1.6"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0, < 8.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = ">= 6.0, < 8.0"
    }
  }

  backend "gcs" {
    prefix = "apps/core-banking"
  }
}

provider "google" {
  region                      = var.region
  impersonate_service_account = var.deployer_service_account
}

provider "google-beta" {
  region                      = var.region
  impersonate_service_account = var.deployer_service_account
}
