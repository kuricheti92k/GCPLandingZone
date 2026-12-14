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
  # OWASP Top-10 preconfigured WAF rules (CRS 3.3).
  waf_rules = {
    "sqli-v33-stable"              = 1000
    "xss-v33-stable"               = 1001
    "lfi-v33-stable"               = 1002
    "rfi-v33-stable"               = 1003
    "rce-v33-stable"               = 1004
    "methodenforcement-v33-stable" = 1005
    "scannerdetection-v33-stable"  = 1006
    "protocolattack-v33-stable"    = 1007
    "sessionfixation-v33-stable"   = 1008
    "php-v33-stable"               = 1009
  }

  geo_expression = join(" || ", [for c in var.allowed_countries : "origin.region_code == '${c}'"])
}

resource "google_compute_security_policy" "this" {
  project     = var.project_id
  name        = var.name
  description = "WAF + DDoS + rate limiting for internet-facing banking apps"
  type        = "CLOUD_ARMOR"

  advanced_options_config {
    json_parsing = "STANDARD"
    log_level    = "VERBOSE"
  }

  adaptive_protection_config {
    layer_7_ddos_defense_config {
      enable          = true
      rule_visibility = "STANDARD"
    }
  }

  # Explicit deny-list (threat intel / fraud team feeds).
  dynamic "rule" {
    for_each = length(var.blocked_ip_ranges) == 0 ? [] : [1]
    content {
      action      = "deny(403)"
      priority    = 100
      description = "Blocked IP ranges"
      match {
        versioned_expr = "SRC_IPS_V1"
        config {
          src_ip_ranges = var.blocked_ip_ranges
        }
      }
    }
  }

  # Geo-fencing: only serve customers from allowed countries.
  dynamic "rule" {
    for_each = length(var.allowed_countries) == 0 ? [] : [1]
    content {
      action      = "deny(403)"
      priority    = 200
      description = "Deny traffic outside allowed countries"
      match {
        expr {
          expression = "!(${local.geo_expression})"
        }
      }
    }
  }

  # Per-client rate limiting (credential stuffing / brute force on login, OTP).
  rule {
    action      = "throttle"
    priority    = 900
    description = "Per-IP rate limit"
    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
    rate_limit_options {
      conform_action = "allow"
      exceed_action  = "deny(429)"
      enforce_on_key = "IP"
      rate_limit_threshold {
        count        = var.rate_limit_per_minute
        interval_sec = 60
      }
    }
  }

  dynamic "rule" {
    for_each = local.waf_rules
    content {
      action      = "deny(403)"
      priority    = rule.value
      description = "Preconfigured WAF: ${rule.key}"
      preview     = var.waf_preview
      match {
        expr {
          expression = "evaluatePreconfiguredWaf('${rule.key}', {'sensitivity': ${var.waf_sensitivity}})"
        }
      }
    }
  }

  rule {
    action      = "allow"
    priority    = 2147483647
    description = "Default rule"
    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
  }
}
