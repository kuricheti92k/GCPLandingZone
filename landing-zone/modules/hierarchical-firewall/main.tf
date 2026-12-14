terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0, < 8.0"
    }
  }
}

resource "google_compute_firewall_policy" "this" {
  parent      = var.parent
  short_name  = var.name
  description = var.description
}

resource "google_compute_firewall_policy_rule" "this" {
  for_each        = var.rules
  firewall_policy = google_compute_firewall_policy.this.name
  description     = each.key
  priority        = each.value.priority
  direction       = each.value.direction
  action          = each.value.action
  enable_logging  = each.value.enable_logging

  match {
    src_ip_ranges  = each.value.direction == "INGRESS" ? each.value.ranges : null
    dest_ip_ranges = each.value.direction == "EGRESS" ? each.value.ranges : null

    dynamic "layer4_configs" {
      for_each = each.value.layer4
      content {
        ip_protocol = layer4_configs.value.protocol
        ports       = layer4_configs.value.ports
      }
    }
  }
}

resource "google_compute_firewall_policy_association" "this" {
  for_each          = toset(var.attachment_targets)
  name              = "assoc-${var.name}-${replace(each.key, "/", "-")}"
  firewall_policy   = google_compute_firewall_policy.this.id
  attachment_target = each.key
}
