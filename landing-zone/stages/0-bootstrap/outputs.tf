output "org_id" {
  description = "Organization ID (consumed by later stages)."
  value       = var.org_id
}

output "billing_account" {
  description = "Billing account (consumed by later stages)."
  value       = var.billing_account
  sensitive   = true
}

output "default_region" {
  description = "Primary region."
  value       = var.default_region
}

output "groups" {
  description = "Group emails."
  value       = var.groups
}

output "seed_project_id" {
  description = "Seed project ID."
  value       = module.seed_project.project_id
}

output "bootstrap_folder" {
  description = "Bootstrap folder."
  value       = google_folder.bootstrap.name
}

output "state_bucket" {
  description = "Terraform state bucket for all stages."
  value       = google_storage_bucket.tfstate.name
}

output "terraform_service_accounts" {
  description = "Stage => Terraform service account email."
  value       = { for k, sa in google_service_account.terraform : k => sa.email }
}

output "wif_provider" {
  description = "Workload Identity provider for google-github-actions/auth."
  value       = google_iam_workload_identity_pool_provider.github.name
}
