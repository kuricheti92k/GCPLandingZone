terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0, < 8.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = ">= 6.0, < 8.0"
    }
  }
}

resource "google_project_service_identity" "secretmanager" {
  provider = google-beta
  project  = var.project_id
  service  = "secretmanager.googleapis.com"
}

resource "google_kms_crypto_key_iam_member" "secretmanager" {
  for_each      = var.replica_kms_keys
  crypto_key_id = each.value
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = "serviceAccount:${google_project_service_identity.secretmanager.email}"
}

locals {
  accessors = flatten([
    for name, cfg in var.secrets : [for m in cfg.accessors : { secret = name, member = m }]
  ])
}

# Secret *containers* only. Versions (values) are added out-of-band by the
# owning team or a rotation function, so plaintext never lands in TF state.
resource "google_secret_manager_secret" "this" {
  for_each  = var.secrets
  project   = var.project_id
  secret_id = each.key
  labels    = merge(var.labels, each.value.labels)

  replication {
    user_managed {
      dynamic "replicas" {
        for_each = var.replica_kms_keys
        content {
          location = replicas.key
          customer_managed_encryption {
            kms_key_name = replicas.value
          }
        }
      }
    }
  }

  dynamic "rotation" {
    for_each = each.value.rotation_period == null ? [] : [1]
    content {
      rotation_period    = each.value.rotation_period
      next_rotation_time = each.value.next_rotation_time
    }
  }

  dynamic "topics" {
    for_each = var.rotation_topic == null ? [] : [1]
    content {
      name = var.rotation_topic
    }
  }

  depends_on = [google_kms_crypto_key_iam_member.secretmanager]
}

resource "google_secret_manager_secret_iam_member" "accessors" {
  for_each  = { for a in local.accessors : "${a.secret}|${a.member}" => a }
  project   = var.project_id
  secret_id = google_secret_manager_secret.this[each.value.secret].secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = each.value.member
}
