output "folder_ids" {
  description = "Folder key => folders/NNN."
  value       = module.folders.folder_ids
}

output "logging_project_id" {
  description = "Central logging project."
  value       = module.logging_project.project_id
}

output "security_project_id" {
  description = "Central security / KMS project."
  value       = module.security_project.project_id
}

output "log_bucket_id" {
  description = "Audit log bucket."
  value       = module.logging.log_bucket_id
}

output "scc_findings_topic" {
  description = "Pub/Sub topic for SCC findings."
  value       = google_pubsub_topic.scc.id
}
