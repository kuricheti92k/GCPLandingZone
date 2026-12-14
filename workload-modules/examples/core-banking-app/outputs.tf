output "gke_cluster" {
  description = "GKE cluster name."
  value       = module.gke.cluster_name
}

output "db_connection_name" {
  description = "Cloud SQL connection name."
  value       = module.cbs_db.connection_name
}

output "registry_url" {
  description = "Docker registry URL."
  value       = module.registry.docker_url
}

output "waf_policy" {
  description = "Cloud Armor policy to attach to the external HTTPS LB backend."
  value       = module.waf.policy_self_link
}

output "app_service_account" {
  description = "Workload Identity service account for the app."
  value       = google_service_account.app.email
}
