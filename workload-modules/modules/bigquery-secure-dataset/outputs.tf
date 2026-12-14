output "dataset_id" {
  description = "Dataset ID."
  value       = google_bigquery_dataset.this.dataset_id
}

output "policy_tag_ids" {
  description = "Policy tag name => ID (attach to sensitive columns in table schemas)."
  value       = { for k, t in google_data_catalog_policy_tag.this : k => t.name }
}
