locals {
  keys    = var.kms_key_ids[var.region]
  dr_keys = var.kms_key_ids[var.dr_region]

  labels = {
    application         = var.app_name
    environment         = "production"
    data_classification = "restricted-pci"
    managed_by          = "terraform"
  }
}

# ---------------------------------------------------------------------------
# Application identity (Workload Identity: KSA -> GSA, no keys)
# ---------------------------------------------------------------------------
resource "google_service_account" "app" {
  project      = var.project_id
  account_id   = "sa-${var.app_name}-app"
  display_name = "${var.app_name} workload identity"
}

resource "google_service_account_iam_member" "app_wi" {
  service_account_id = google_service_account.app.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[${var.k8s_namespace}/${var.k8s_service_account}]"

  depends_on = [module.gke]
}

resource "google_project_iam_member" "app_sql_client" {
  for_each = toset(["roles/cloudsql.client", "roles/cloudsql.instanceUser"])
  project  = var.project_id
  role     = each.value
  member   = "serviceAccount:${google_service_account.app.email}"
}

# ---------------------------------------------------------------------------
# Compute: private GKE
# ---------------------------------------------------------------------------
module "gke" {
  source = "../../modules/gke-private-cluster"

  project_id              = var.project_id
  host_project_id         = var.host_project_id
  name                    = "gke-${var.app_name}"
  region                  = var.region
  network                 = var.network_self_link
  subnetwork_name         = var.app_subnet_name
  master_ipv4_cidr_block  = var.gke_master_cidr
  database_encryption_key = local.keys["key-gke"]
  boot_disk_kms_key       = local.keys["key-compute"]
  labels                  = local.labels

  master_authorized_networks = var.gke_authorized_networks

  node_pools = {
    "np-app" = {
      machine_type = "n2d-standard-4"
      min_nodes    = 3
      max_nodes    = 12
    }
  }
}

# ---------------------------------------------------------------------------
# Data: Cloud SQL (HA + DR replica), statements bucket, analytics
# ---------------------------------------------------------------------------
module "cbs_db" {
  source = "../../modules/cloudsql-postgres"

  project_id           = var.project_id
  name                 = "sql-${var.app_name}"
  region               = var.region
  private_network      = var.network_self_link
  kms_key_id           = local.keys["key-cloudsql"]
  dr_region            = var.dr_region
  dr_kms_key_id        = local.dr_keys["key-cloudsql"]
  databases            = ["accounts", "ledger", "customers"]
  iam_service_accounts = [google_service_account.app.email]
  iam_groups           = [var.dba_group]
  labels               = local.labels
}

module "statements_bucket" {
  source = "../../modules/secure-gcs-bucket"

  project_id     = var.project_id
  name           = "${var.project_id}-statements"
  kms_key_id     = local.keys["key-gcs"]
  retention_days = 3650
  lock_retention = false
  labels         = local.labels

  iam = {
    "roles/storage.objectCreator" = ["serviceAccount:${google_service_account.app.email}"]
    "roles/storage.objectViewer"  = ["serviceAccount:${google_service_account.app.email}"]
  }
}

module "analytics" {
  source = "../../modules/bigquery-secure-dataset"

  project_id = var.project_id
  dataset_id = replace("${var.app_name}_analytics", "-", "_")
  kms_key_id = local.keys["key-bigquery"]
  labels     = local.labels

  iam = {
    "roles/bigquery.dataViewer" = ["group:${var.analysts_group}"]
  }

  policy_tags = {
    "PAN_CARD_NUMBER" = ["group:${var.fraud_team_group}"]
    "AADHAAR_NUMBER"  = []
    "ACCOUNT_NUMBER"  = ["group:${var.fraud_team_group}"]
    "PII_CONTACT"     = []
  }
}

# ---------------------------------------------------------------------------
# Integration & secrets
# ---------------------------------------------------------------------------
module "transactions_topic" {
  source = "../../modules/pubsub-secure"

  project_id = var.project_id
  name       = "tp-${var.app_name}-transactions"
  kms_key_id = local.keys["key-pubsub"]
  publishers = ["serviceAccount:${google_service_account.app.email}"]
  labels     = local.labels

  subscriptions = {
    "sub-fraud-scoring"  = { subscribers = ["serviceAccount:${google_service_account.app.email}"] }
    "sub-ledger-posting" = { subscribers = ["serviceAccount:${google_service_account.app.email}"] }
  }
}

module "secrets" {
  source = "../../modules/secret-manager"

  project_id = var.project_id
  labels     = local.labels

  replica_kms_keys = {
    (var.region)    = local.keys["key-secrets"]
    (var.dr_region) = local.dr_keys["key-secrets"]
  }

  secrets = {
    "npci-api-credentials"  = { accessors = ["serviceAccount:${google_service_account.app.email}"] }
    "card-network-mtls-key" = { accessors = ["serviceAccount:${google_service_account.app.email}"] }
    "sms-gateway-token"     = { accessors = ["serviceAccount:${google_service_account.app.email}"] }
  }
}

module "registry" {
  source = "../../modules/artifact-registry"

  project_id = var.project_id
  name       = "ar-${var.app_name}"
  kms_key_id = local.keys["key-registry"]
  readers    = ["serviceAccount:${module.gke.node_service_account}"]
  writers    = ["serviceAccount:${var.ci_service_account}"]
  labels     = local.labels
}

# ---------------------------------------------------------------------------
# Edge protection + detection
# ---------------------------------------------------------------------------
module "waf" {
  source = "../../modules/cloud-armor-policy"

  project_id        = var.project_id
  name              = "ca-${var.app_name}"
  allowed_countries = ["IN"]
  waf_preview       = true
}

module "monitoring" {
  source = "../../modules/compliance-monitoring"

  project_id          = var.project_id
  notification_emails = var.soc_emails
}
