output "instance_name" {
  description = "Primary instance name."
  value       = google_sql_database_instance.primary.name
}

output "connection_name" {
  description = "Connection name for the Cloud SQL Auth Proxy / connectors."
  value       = google_sql_database_instance.primary.connection_name
}

output "private_ip" {
  description = "Primary private IP."
  value       = google_sql_database_instance.primary.private_ip_address
  sensitive   = true
}

output "dr_replica_name" {
  description = "DR replica name."
  value       = var.dr_region == null ? null : google_sql_database_instance.dr_replica[0].name
}
