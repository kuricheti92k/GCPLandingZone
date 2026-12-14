output "keyring_id" {
  description = "Key ring ID."
  value       = google_kms_key_ring.this.id
}

output "key_ids" {
  description = "Map of key name => crypto key ID."
  value       = { for k, v in google_kms_crypto_key.this : k => v.id }
}
