terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0, < 8.0"
    }
  }
}

# ---------------------------------------------------------------------------
# Immutable log bucket (retention-locked) — primary audit evidence store.
# ---------------------------------------------------------------------------
resource "google_logging_project_bucket_config" "audit" {
  project          = var.logging_project_id
  location         = var.location
  bucket_id        = var.log_bucket_id
  retention_days   = var.retention_days
  locked           = var.lock_bucket
  enable_analytics = true

  dynamic "cmek_settings" {
    for_each = var.kms_key_name == null ? [] : [1]
    content {
      kms_key_name = var.kms_key_name
    }
  }
}

resource "google_logging_organization_sink" "to_bucket" {
  name             = "sk-org-audit-to-bucket"
  org_id           = var.org_id
  destination      = "logging.googleapis.com/${google_logging_project_bucket_config.audit.id}"
  include_children = true
  filter           = var.sink_filter
}

resource "google_project_iam_member" "bucket_writer" {
  project = var.logging_project_id
  role    = "roles/logging.bucketWriter"
  member  = google_logging_organization_sink.to_bucket.writer_identity
}

# ---------------------------------------------------------------------------
# BigQuery export for SIEM / analytics / long-term investigations.
# ---------------------------------------------------------------------------
resource "google_bigquery_dataset" "audit" {
  count                      = var.enable_bigquery_export ? 1 : 0
  project                    = var.logging_project_id
  dataset_id                 = var.bigquery_dataset_id
  location                   = var.bigquery_location
  delete_contents_on_destroy = false

  dynamic "default_encryption_configuration" {
    for_each = var.kms_key_name == null ? [] : [1]
    content {
      kms_key_name = var.kms_key_name
    }
  }

  labels = var.labels
}

resource "google_logging_organization_sink" "to_bigquery" {
  count            = var.enable_bigquery_export ? 1 : 0
  name             = "sk-org-audit-to-bq"
  org_id           = var.org_id
  destination      = "bigquery.googleapis.com/projects/${var.logging_project_id}/datasets/${google_bigquery_dataset.audit[0].dataset_id}"
  include_children = true
  filter           = var.sink_filter

  bigquery_options {
    use_partitioned_tables = true
  }
}

resource "google_bigquery_dataset_iam_member" "sink_writer" {
  count      = var.enable_bigquery_export ? 1 : 0
  project    = var.logging_project_id
  dataset_id = google_bigquery_dataset.audit[0].dataset_id
  role       = "roles/bigquery.dataEditor"
  member     = google_logging_organization_sink.to_bigquery[0].writer_identity
}

# ---------------------------------------------------------------------------
# Optional Pub/Sub export to an external SIEM (Splunk / QRadar / Chronicle).
# ---------------------------------------------------------------------------
resource "google_pubsub_topic" "siem" {
  count        = var.enable_siem_export ? 1 : 0
  project      = var.logging_project_id
  name         = "tp-org-logs-siem"
  kms_key_name = var.kms_key_name

  message_storage_policy {
    allowed_persistence_regions = [var.location]
  }
}

resource "google_logging_organization_sink" "to_siem" {
  count            = var.enable_siem_export ? 1 : 0
  name             = "sk-org-logs-to-siem"
  org_id           = var.org_id
  destination      = "pubsub.googleapis.com/${google_pubsub_topic.siem[0].id}"
  include_children = true
  filter           = var.sink_filter
}

resource "google_pubsub_topic_iam_member" "siem_publisher" {
  count   = var.enable_siem_export ? 1 : 0
  project = var.logging_project_id
  topic   = google_pubsub_topic.siem[0].name
  role    = "roles/pubsub.publisher"
  member  = google_logging_organization_sink.to_siem[0].writer_identity
}
