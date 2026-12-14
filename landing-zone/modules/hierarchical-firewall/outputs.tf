output "policy_id" {
  description = "Firewall policy ID."
  value       = google_compute_firewall_policy.this.id
}
