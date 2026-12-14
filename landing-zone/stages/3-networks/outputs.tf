output "host_project_ids" {
  description = "tier => host project ID."
  value       = { for k, m in module.host_project : k => m.project_id }
}

output "networks" {
  description = "tier => VPC self link."
  value       = { for k, m in module.shared_vpc : k => m.network_self_link }
}

output "subnets" {
  description = "tier => region/name => subnet attributes."
  value       = { for k, m in module.shared_vpc : k => m.subnets }
}

output "psa_connections" {
  description = "tier => PSA connection (dependency for Cloud SQL)."
  value       = { for k, m in module.shared_vpc : k => m.psa_connection }
}
