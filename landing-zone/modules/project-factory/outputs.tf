output "project_id" {
  description = "Project ID."
  value       = google_project.this.project_id
}

output "project_number" {
  description = "Project number."
  value       = google_project.this.number
}

output "enabled_apis" {
  description = "Enabled APIs (use as a dependency)."
  value       = [for s in google_project_service.this : s.service]
}
