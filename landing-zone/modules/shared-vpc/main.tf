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
  subnets = { for s in var.subnets : "${s.region}/${s.name}" => s }
}

resource "google_compute_shared_vpc_host_project" "this" {
  project = var.project_id
}

resource "google_compute_network" "this" {
  project                 = var.project_id
  name                    = var.network_name
  auto_create_subnetworks = false
  routing_mode            = "GLOBAL"
  mtu                     = 1460

  # No implicit internet route.
  delete_default_routes_on_create = true
}

resource "google_compute_subnetwork" "this" {
  for_each                 = local.subnets
  project                  = var.project_id
  network                  = google_compute_network.this.id
  name                     = each.value.name
  region                   = each.value.region
  ip_cidr_range            = each.value.cidr
  private_ip_google_access = true
  purpose                  = "PRIVATE"
  stack_type               = "IPV4_ONLY"

  log_config {
    aggregation_interval = "INTERVAL_5_SEC"
    flow_sampling        = 1.0
    metadata             = "INCLUDE_ALL_METADATA"
  }

  dynamic "secondary_ip_range" {
    for_each = each.value.secondary_ranges
    content {
      range_name    = secondary_ip_range.key
      ip_cidr_range = secondary_ip_range.value
    }
  }
}

# ---------------------------------------------------------------------------
# Routes: Google APIs only via restricted VIP; internet egress is opt-in.
# ---------------------------------------------------------------------------
resource "google_compute_route" "restricted_apis" {
  project          = var.project_id
  network          = google_compute_network.this.name
  name             = "rt-${var.network_name}-restricted-googleapis"
  dest_range       = "199.36.153.4/30"
  next_hop_gateway = "default-internet-gateway"
  priority         = 1000
}

resource "google_compute_route" "internet_egress" {
  count            = var.enable_internet_egress ? 1 : 0
  project          = var.project_id
  network          = google_compute_network.this.name
  name             = "rt-${var.network_name}-egress-internet"
  dest_range       = "0.0.0.0/0"
  next_hop_gateway = "default-internet-gateway"
  priority         = 1000

  # Only tagged workloads (e.g. an inspected egress proxy) get internet.
  tags = ["egress-internet"]
}

# ---------------------------------------------------------------------------
# Cloud NAT per region (only useful with enable_internet_egress).
# ---------------------------------------------------------------------------
resource "google_compute_router" "this" {
  for_each = toset(var.nat_regions)
  project  = var.project_id
  name     = "cr-${var.network_name}-${each.key}"
  region   = each.key
  network  = google_compute_network.this.id

  bgp {
    asn = var.router_asn
  }
}

resource "google_compute_router_nat" "this" {
  for_each                            = toset(var.nat_regions)
  project                             = var.project_id
  name                                = "nat-${var.network_name}-${each.key}"
  router                              = google_compute_router.this[each.key].name
  region                              = each.key
  nat_ip_allocate_option              = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat  = "ALL_SUBNETWORKS_ALL_IP_RANGES"
  enable_endpoint_independent_mapping = false

  log_config {
    enable = true
    filter = "ALL"
  }
}

# ---------------------------------------------------------------------------
# Private DNS: force *.googleapis.com to restricted.googleapis.com (VPC-SC).
# ---------------------------------------------------------------------------
resource "google_dns_policy" "logging" {
  project        = var.project_id
  name           = "dp-${var.network_name}-logging"
  enable_logging = true

  networks {
    network_url = google_compute_network.this.id
  }
}

resource "google_dns_managed_zone" "googleapis" {
  project     = var.project_id
  name        = "dz-${var.network_name}-googleapis"
  dns_name    = "googleapis.com."
  visibility  = "private"
  description = "Route Google APIs to restricted VIP"

  private_visibility_config {
    networks {
      network_url = google_compute_network.this.id
    }
  }
}

resource "google_dns_record_set" "restricted_a" {
  project      = var.project_id
  managed_zone = google_dns_managed_zone.googleapis.name
  name         = "restricted.googleapis.com."
  type         = "A"
  ttl          = 300
  rrdatas      = ["199.36.153.4", "199.36.153.5", "199.36.153.6", "199.36.153.7"]
}

resource "google_dns_record_set" "googleapis_cname" {
  project      = var.project_id
  managed_zone = google_dns_managed_zone.googleapis.name
  name         = "*.googleapis.com."
  type         = "CNAME"
  ttl          = 300
  rrdatas      = ["restricted.googleapis.com."]
}

# TODO: add equivalent zones for pkg.dev, gcr.io and run.app if used.

# ---------------------------------------------------------------------------
# Private Service Access (Cloud SQL, Memorystore, etc. on private IPs only).
# ---------------------------------------------------------------------------
resource "google_compute_global_address" "psa" {
  count         = var.psa_range == null ? 0 : 1
  project       = var.project_id
  name          = "ga-${var.network_name}-psa"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  address       = split("/", var.psa_range)[0]
  prefix_length = tonumber(split("/", var.psa_range)[1])
  network       = google_compute_network.this.id
}

resource "google_service_networking_connection" "psa" {
  count                   = var.psa_range == null ? 0 : 1
  network                 = google_compute_network.this.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.psa[0].name]
}

# ---------------------------------------------------------------------------
# Baseline VPC firewall rules (hierarchical policy handles org-wide guardrails).
# ---------------------------------------------------------------------------
resource "google_compute_firewall" "deny_all_ingress" {
  project   = var.project_id
  network   = google_compute_network.this.name
  name      = "fw-${var.network_name}-deny-all-ingress"
  direction = "INGRESS"
  priority  = 65534

  deny {
    protocol = "all"
  }

  source_ranges = ["0.0.0.0/0"]

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}

resource "google_compute_firewall" "allow_restricted_apis_egress" {
  project            = var.project_id
  network            = google_compute_network.this.name
  name               = "fw-${var.network_name}-allow-restricted-apis-egress"
  direction          = "EGRESS"
  priority           = 1000
  destination_ranges = ["199.36.153.4/30"]

  allow {
    protocol = "tcp"
    ports    = ["443"]
  }

  log_config {
    metadata = "INCLUDE_ALL_METADATA"
  }
}
