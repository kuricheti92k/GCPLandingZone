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

  # First apply runs with local state (the bucket doesn't exist yet).
  # Then uncomment, set the bucket from `terraform output state_bucket`,
  # and run `terraform init -migrate-state`.
  #
  # backend "gcs" {
  #   bucket = "REPLACE_WITH_STATE_BUCKET"
  #   prefix = "0-bootstrap"
  # }
}

# Runs as an org admin user (ADC). Every later stage impersonates the
# stage service accounts created here.
provider "google" {
  region = var.default_region
}
