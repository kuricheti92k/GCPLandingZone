output "policy_self_link" {
  description = "Attach to backend services via security_policy."
  value       = google_compute_security_policy.this.self_link
}
