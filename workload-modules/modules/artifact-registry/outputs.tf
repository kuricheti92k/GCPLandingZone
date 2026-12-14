output "repository_id" {
  description = "Repository resource ID."
  value       = google_artifact_registry_repository.this.id
}

output "docker_url" {
  description = "Docker push/pull URL."
  value       = "${var.location}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.this.repository_id}"
}
