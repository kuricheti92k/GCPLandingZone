output "cluster_id" {
  description = "Cluster ID."
  value       = google_container_cluster.this.id
}

output "cluster_name" {
  description = "Cluster name."
  value       = google_container_cluster.this.name
}

output "private_endpoint" {
  description = "Control plane private IP."
  value       = google_container_cluster.this.private_cluster_config[0].private_endpoint
  sensitive   = true
}

output "node_service_account" {
  description = "Node pool service account email."
  value       = google_service_account.nodes.email
}

output "workload_identity_pool" {
  description = "Workload Identity pool for KSA -> GSA bindings."
  value       = "${var.project_id}.svc.id.goog"
}
