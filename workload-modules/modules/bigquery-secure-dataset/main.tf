terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0, < 8.0"
    }
  }
}

data "google_bigquery_default_service_account" "bq" {
  project = var.project_id
}

resource "google_kms_crypto_key_iam_member" "bq" {
  crypto_key_id = var.kms_key_id
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = "serviceAccount:${data.google_bigquery_default_service_account.bq.email}"
}

locals {
  iam = flatten([
    for role, members in var.iam : [for m in members : { role = role, member = m }]
  ])

  fine_grained_readers = flatten([
    for tag, members in var.policy_tags : [for m in members : { tag = tag, member = m }]
  ])
}

resource "google_bigquery_dataset" "this" {
  project                    = var.project_id
  dataset_id                 = var.dataset_id
  friendly_name              = var.dataset_id
  description                = var.description
  location                   = var.location
  max_time_travel_hours      = "168"
  delete_contents_on_destroy = false
  labels                     = var.labels

  default_encryption_configuration {
    kms_key_name = var.kms_key_id
  }

  depends_on = [google_kms_crypto_key_iam_member.bq]
}

resource "google_bigquery_dataset_iam_member" "this" {
  for_each   = { for b in local.iam : "${b.role}|${b.member}" => b }
  project    = var.project_id
  dataset_id = google_bigquery_dataset.this.dataset_id
  role       = each.value.role
  member     = each.value.member
}

# ---------------------------------------------------------------------------
# Column-level security: policy tags for PAN, Aadhaar, account numbers, etc.
# Columns tagged with these are readable only by fine-grained readers.
# ---------------------------------------------------------------------------
resource "google_data_catalog_taxonomy" "this" {
  count                  = length(var.policy_tags) == 0 ? 0 : 1
  project                = var.project_id
  region                 = var.location
  display_name           = "${var.dataset_id}-sensitive-data"
  description            = "Sensitive data classification for ${var.dataset_id}"
  activated_policy_types = ["FINE_GRAINED_ACCESS_CONTROL"]
}

resource "google_data_catalog_policy_tag" "this" {
  for_each     = var.policy_tags
  taxonomy     = google_data_catalog_taxonomy.this[0].id
  display_name = each.key
  description  = "Restricted: ${each.key}"
}

resource "google_data_catalog_policy_tag_iam_member" "readers" {
  for_each   = { for r in local.fine_grained_readers : "${r.tag}|${r.member}" => r }
  policy_tag = google_data_catalog_policy_tag.this[each.value.tag].name
  role       = "roles/datacatalog.categoryFineGrainedReader"
  member     = each.value.member
}
