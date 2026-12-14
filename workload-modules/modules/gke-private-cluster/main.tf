terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0, < 8.0"
    }
  }
}

data "google_project" "this" {
  project_id = var.project_id
}

locals {
  gke_agent     = "serviceAccount:service-${data.google_project.this.number}@container-engine-robot.iam.gserviceaccount.com"
  compute_agent = "serviceAccount:service-${data.google_project.this.number}@compute-system.iam.gserviceaccount.com"

  node_sa_roles = [
    "roles/artifactregistry.reader",
    "roles/logging.logWriter",
    "roles/monitoring.metricWriter",
    "roles/monitoring.viewer",
    "roles/stackdriver.resourceMetadata.writer",
  ]
}

# ---------------------------------------------------------------------------
# Dedicated, minimal node service account (never the default compute SA)
# ---------------------------------------------------------------------------
resource "google_service_account" "nodes" {
  project      = var.project_id
  account_id   = "sa-gke-${var.name}-nodes"
  display_name = "GKE ${var.name} node pool"
}

resource "google_project_iam_member" "nodes" {
  for_each = toset(local.node_sa_roles)
  project  = var.project_id
  role     = each.value
  member   = "serviceAccount:${google_service_account.nodes.email}"
}

# ---------------------------------------------------------------------------
# CMEK: application-layer secrets encryption + node boot disks
# ---------------------------------------------------------------------------
resource "google_kms_crypto_key_iam_member" "gke_secrets" {
  crypto_key_id = var.database_encryption_key
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = local.gke_agent
}

resource "google_kms_crypto_key_iam_member" "boot_disk" {
  crypto_key_id = var.boot_disk_kms_key
  role          = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
  member        = local.compute_agent
}

# ---------------------------------------------------------------------------
# Shared VPC permissions for the GKE service agent (in the host project)
# ---------------------------------------------------------------------------
resource "google_project_iam_member" "host_service_agent" {
  project = var.host_project_id
  role    = "roles/container.hostServiceAgentUser"
  member  = local.gke_agent
}

resource "google_compute_subnetwork_iam_member" "gke_agent" {
  project    = var.host_project_id
  region     = var.region
  subnetwork = var.subnetwork_name
  role       = "roles/compute.networkUser"
  member     = local.gke_agent
}

# ---------------------------------------------------------------------------
# Private, regional GKE Standard cluster
# ---------------------------------------------------------------------------
resource "google_container_cluster" "this" {
  project             = var.project_id
  name                = var.name
  location            = var.region
  network             = var.network
  subnetwork          = "projects/${var.host_project_id}/regions/${var.region}/subnetworks/${var.subnetwork_name}"
  deletion_protection = true

  remove_default_node_pool = true
  initial_node_count       = 1

  # Dataplane V2 gives Kubernetes NetworkPolicy enforcement and policy logging.
  datapath_provider     = "ADVANCED_DATAPATH"
  enable_shielded_nodes = true

  release_channel {
    channel = var.release_channel
  }

  ip_allocation_policy {
    cluster_secondary_range_name  = var.pods_range_name
    services_secondary_range_name = var.services_range_name
  }

  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = true
    master_ipv4_cidr_block  = var.master_ipv4_cidr_block

    master_global_access_config {
      enabled = false
    }
  }

  master_authorized_networks_config {
    gcp_public_cidrs_access_enabled = false

    dynamic "cidr_blocks" {
      for_each = var.master_authorized_networks
      content {
        cidr_block   = cidr_blocks.value.cidr_block
        display_name = cidr_blocks.value.display_name
      }
    }
  }

  master_auth {
    client_certificate_config {
      issue_client_certificate = false
    }
  }

  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  database_encryption {
    state    = "ENCRYPTED"
    key_name = var.database_encryption_key
  }

  binary_authorization {
    evaluation_mode = "PROJECT_SINGLETON_POLICY_ENFORCE"
  }

  security_posture_config {
    mode               = "BASIC"
    vulnerability_mode = "VULNERABILITY_BASIC"
  }

  confidential_nodes {
    enabled = var.enable_confidential_nodes
  }

  logging_config {
    enable_components = ["SYSTEM_COMPONENTS", "WORKLOADS", "APISERVER", "CONTROLLER_MANAGER", "SCHEDULER"]
  }

  monitoring_config {
    enable_components = ["SYSTEM_COMPONENTS"]
    managed_prometheus {
      enabled = true
    }
  }

  # Weekend window starting 02:00 IST.
  maintenance_policy {
    recurring_window {
      start_time = "2025-01-04T20:30:00Z"
      end_time   = "2025-01-05T00:30:00Z"
      recurrence = "FREQ=WEEKLY;BYDAY=SA,SU"
    }
  }

  node_config {
    service_account = google_service_account.nodes.email
    oauth_scopes    = ["https://www.googleapis.com/auth/cloud-platform"]

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }
  }

  resource_labels = var.labels

  depends_on = [
    google_kms_crypto_key_iam_member.gke_secrets,
    google_project_iam_member.host_service_agent,
    google_compute_subnetwork_iam_member.gke_agent,
  ]

  lifecycle {
    ignore_changes = [node_config, initial_node_count]
  }
}

resource "google_container_node_pool" "this" {
  for_each = var.node_pools
  project  = var.project_id
  name     = each.key
  location = var.region
  cluster  = google_container_cluster.this.name

  autoscaling {
    total_min_node_count = each.value.min_nodes
    total_max_node_count = each.value.max_nodes
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  upgrade_settings {
    strategy        = "SURGE"
    max_surge       = 1
    max_unavailable = 0
  }

  node_config {
    machine_type      = each.value.machine_type
    image_type        = "COS_CONTAINERD"
    disk_type         = "pd-balanced"
    disk_size_gb      = each.value.disk_size_gb
    boot_disk_kms_key = var.boot_disk_kms_key
    service_account   = google_service_account.nodes.email
    oauth_scopes      = ["https://www.googleapis.com/auth/cloud-platform"]
    labels            = merge(var.labels, each.value.labels)
    tags              = ["gke-${var.name}"]

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }

    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    dynamic "taint" {
      for_each = each.value.taints
      content {
        key    = taint.value.key
        value  = taint.value.value
        effect = taint.value.effect
      }
    }
  }

  depends_on = [google_kms_crypto_key_iam_member.boot_disk]
}
