output "topic_id" {
  description = "Topic ID."
  value       = google_pubsub_topic.this.id
}

output "dead_letter_topic_id" {
  description = "Dead-letter topic ID."
  value       = google_pubsub_topic.dead_letter.id
}

output "subscription_ids" {
  description = "Subscription name => ID."
  value       = { for k, s in google_pubsub_subscription.this : k => s.id }
}
