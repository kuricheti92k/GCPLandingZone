terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0, < 8.0"
    }
  }
}

# Boolean constraints — enforced.
resource "google_org_policy_policy" "boolean" {
  for_each = toset(var.boolean_policies)
  name     = "${var.parent}/policies/${each.key}"
  parent   = var.parent

  spec {
    rules {
      enforce = "TRUE"
    }
  }
}

# List constraints — deny everything.
resource "google_org_policy_policy" "deny_all" {
  for_each = toset(var.list_policies_deny_all)
  name     = "${var.parent}/policies/${each.key}"
  parent   = var.parent

  spec {
    rules {
      deny_all = "TRUE"
    }
  }
}

# List constraints — allow-list.
resource "google_org_policy_policy" "allow" {
  for_each = var.list_policies_allow
  name     = "${var.parent}/policies/${each.key}"
  parent   = var.parent

  spec {
    rules {
      values {
        allowed_values = each.value
      }
    }
  }
}

# List constraints — deny-list.
resource "google_org_policy_policy" "deny" {
  for_each = var.list_policies_deny
  name     = "${var.parent}/policies/${each.key}"
  parent   = var.parent

  spec {
    rules {
      values {
        denied_values = each.value
      }
    }
  }
}
