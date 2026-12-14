terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0, < 8.0"
    }
  }
}

locals {
  # Keyed by position, not member, so members that are unknown until apply
  # (e.g. service agents of a project created in the same run) still plan.
  key_users = flatten([
    for key, cfg in var.keys : [
      for idx, member in cfg.users : { id = "${key}|${idx}", key = key, member = member }
    ]
  ])
}

resource "google_kms_key_ring" "this" {
  project  = var.project_id
  name     = var.keyring_name
  location = var.location
}

resource "google_kms_crypto_key" "this" {
  for_each        = var.keys
  name            = each.key
  key_ring        = google_kms_key_ring.this.id
  purpose         = "ENCRYPT_DECRYPT"
  rotation_period = each.value.rotation_period
  labels          = var.labels

  # 30 days before a destroyed key version is really gone.
  destroy_scheduled_duration = "2592000s"

  version_template {
    algorithm        = "GOOGLE_SYMMETRIC_ENCRYPTION"
    protection_level = each.value.protection_level
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Least privilege: users get encrypt/decrypt only, never key admin.
resource "google_kms_crypto_key_iam_member" "users" {
  for_each      = { for u in local.key_users : u.id => u }
  crypto_key_id = google_kms_crypto_key.this[each.value.key].id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = each.value.member
}

# Separation of duties: key admins cannot use keys.
resource "google_kms_key_ring_iam_member" "admins" {
  for_each    = toset(var.keyring_admins)
  key_ring_id = google_kms_key_ring.this.id
  role        = "roles/cloudkms.admin"
  member      = each.value
}
