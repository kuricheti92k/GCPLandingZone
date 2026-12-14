output "access_policy_id" {
  description = "Access policy number."
  value       = local.policy_id
}

output "perimeter_name" {
  description = "Full perimeter resource name."
  value       = google_access_context_manager_service_perimeter.this.name
}

output "access_levels" {
  description = "Access level resource names."
  value       = local.access_level_names
}

output "dry_run" {
  description = "Whether the perimeter is in dry-run."
  value       = var.dry_run
}
