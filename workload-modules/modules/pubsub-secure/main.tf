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

resource "google_project_service_identity" "pubsub" {
  provider = google-beta
  project  = var.project_id
  service  = "pubsub.googleapis.com"
}

locals {
  pubsub_agent = "serviceAccount:${google_project_service_identity.pubsub.email}"
}

resource "google_kms_crypto_key_iam_member" "pubsub" {
  crypto_key_id = var.kms_key_id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = local.pubsub_agent
}

resource "google_pubsub_topic" "this" {
  project                    = var.project_id
  name                       = var.name
  kms_key_name               = var.kms_key_id
  message_retention_duration = var.topic_retention
  labels                     = var.labels

  message_storage_policy {
    allowed_persistence_regions = var.allowed_regions
  }

  depends_on = [google_kms_crypto_key_iam_member.pubsub]
}

resource "google_pubsub_topic" "dead_letter" {
  project      = var.project_id
  name         = "${var.name}-dlq"
  kms_key_name = var.kms_key_id
  labels       = var.labels

  message_storage_policy {
    allowed_persistence_regions = var.allowed_regions
  }

  depends_on = [google_kms_crypto_key_iam_member.pubsub]
}

resource "google_pubsub_subscription" "this" {
  for_each                     = var.subscriptions
  project                      = var.project_id
  name                         = each.key
  topic                        = google_pubsub_topic.this.id
  ack_deadline_seconds         = each.value.ack_deadline_seconds
  message_retention_duration   = "604800s"
  retain_acked_messages        = false
  enable_message_ordering      = each.value.enable_message_ordering
  enable_exactly_once_delivery = each.value.enable_exactly_once_delivery
  labels                       = var.labels

  expiration_policy {
    ttl = ""
  }

  retry_policy {
    minimum_backoff = "10s"
    maximum_backoff = "600s"
  }

  dead_letter_policy {
    dead_letter_topic     = google_pubsub_topic.dead_letter.id
    max_delivery_attempts = each.value.max_delivery_attempts
  }
}

# The Pub/Sub agent must be able to forward to the DLQ and ack the source.
resource "google_pubsub_topic_iam_member" "dlq_publisher" {
  project = var.project_id
  topic   = google_pubsub_topic.dead_letter.name
  role    = "roles/pubsub.publisher"
  member  = local.pubsub_agent
}

resource "google_pubsub_subscription_iam_member" "dlq_subscriber" {
  for_each     = var.subscriptions
  project      = var.project_id
  subscription = google_pubsub_subscription.this[each.key].name
  role         = "roles/pubsub.subscriber"
  member       = local.pubsub_agent
}

resource "google_pubsub_topic_iam_member" "publishers" {
  for_each = toset(var.publishers)
  project  = var.project_id
  topic    = google_pubsub_topic.this.name
  role     = "roles/pubsub.publisher"
  member   = each.value
}

resource "google_pubsub_subscription_iam_member" "subscribers" {
  for_each = {
    for pair in flatten([
      for sub, cfg in var.subscriptions : [for m in cfg.subscribers : { sub = sub, member = m }]
    ]) : "${pair.sub}|${pair.member}" => pair
  }
  project      = var.project_id
  subscription = google_pubsub_subscription.this[each.value.sub].name
  role         = "roles/pubsub.subscriber"
  member       = each.value.member
}
