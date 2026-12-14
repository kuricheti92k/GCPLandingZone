output "log_bucket_id" {
  description = "Full resource ID of the audit log bucket."
  value       = google_logging_project_bucket_config.audit.id
}

output "bigquery_dataset_id" {
  description = "BigQuery dataset receiving the org log export."
  value       = var.enable_bigquery_export ? google_bigquery_dataset.audit[0].dataset_id : null
}

output "siem_topic" {
  description = "Pub/Sub topic for SIEM export."
  value       = var.enable_siem_export ? google_pubsub_topic.siem[0].id : null
}
