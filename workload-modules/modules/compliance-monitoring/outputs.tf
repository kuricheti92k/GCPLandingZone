output "alert_policy_ids" {
  description = "Alert name => policy ID."
  value       = { for k, p in google_monitoring_alert_policy.this : k => p.id }
}
