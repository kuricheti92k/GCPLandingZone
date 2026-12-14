output "network_id" {
  description = "VPC ID."
  value       = google_compute_network.this.id
}

output "network_self_link" {
  description = "VPC self link."
  value       = google_compute_network.this.self_link
}

output "network_name" {
  description = "VPC name."
  value       = google_compute_network.this.name
}

output "subnets" {
  description = "Map of region/name => subnet attributes."
  value = {
    for k, s in google_compute_subnetwork.this : k => {
      id               = s.id
      self_link        = s.self_link
      name             = s.name
      region           = s.region
      cidr             = s.ip_cidr_range
      secondary_ranges = { for r in s.secondary_ip_range : r.range_name => r.ip_cidr_range }
    }
  }
}

output "psa_connection" {
  description = "Private Service Access peering (dependency for Cloud SQL)."
  value       = var.psa_range == null ? null : google_service_networking_connection.psa[0].id
}
