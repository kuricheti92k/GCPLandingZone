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
  # CIS GCP Foundations Benchmark §2 log-based alerts + banking extras.
  alerts = {
    "iam-ownership-change" = {
      severity = "CRITICAL"
      filter   = "protoPayload.serviceName=\"cloudresourcemanager.googleapis.com\" AND (ProjectOwnership OR projectOwnerInvitee) OR (protoPayload.serviceData.policyDelta.bindingDeltas.action=\"REMOVE\" AND protoPayload.serviceData.policyDelta.bindingDeltas.role=\"roles/owner\") OR (protoPayload.serviceData.policyDelta.bindingDeltas.action=\"ADD\" AND protoPayload.serviceData.policyDelta.bindingDeltas.role=\"roles/owner\")"
    }
    "audit-config-change" = {
      severity = "CRITICAL"
      filter   = "protoPayload.methodName=\"SetIamPolicy\" AND protoPayload.serviceData.policyDelta.auditConfigDeltas:*"
    }
    "custom-role-change" = {
      severity = "WARNING"
      filter   = "resource.type=\"iam_role\" AND (protoPayload.methodName=\"google.iam.admin.v1.CreateRole\" OR protoPayload.methodName=\"google.iam.admin.v1.DeleteRole\" OR protoPayload.methodName=\"google.iam.admin.v1.UpdateRole\")"
    }
    "firewall-change" = {
      severity = "WARNING"
      filter   = "resource.type=\"gce_firewall_rule\" AND (protoPayload.methodName:\"compute.firewalls.patch\" OR protoPayload.methodName:\"compute.firewalls.insert\" OR protoPayload.methodName:\"compute.firewalls.delete\")"
    }
    "route-change" = {
      severity = "WARNING"
      filter   = "resource.type=\"gce_route\" AND (protoPayload.methodName:\"compute.routes.delete\" OR protoPayload.methodName:\"compute.routes.insert\")"
    }
    "network-change" = {
      severity = "WARNING"
      filter   = "resource.type=\"gce_network\" AND (protoPayload.methodName:\"compute.networks.insert\" OR protoPayload.methodName:\"compute.networks.patch\" OR protoPayload.methodName:\"compute.networks.delete\" OR protoPayload.methodName:\"compute.networks.removePeering\" OR protoPayload.methodName:\"compute.networks.addPeering\")"
    }
    "bucket-iam-change" = {
      severity = "WARNING"
      filter   = "resource.type=\"gcs_bucket\" AND protoPayload.methodName=\"storage.setIamPermissions\""
    }
    "sql-config-change" = {
      severity = "WARNING"
      filter   = "protoPayload.methodName=\"cloudsql.instances.update\""
    }
    "kms-key-destroy" = {
      severity = "CRITICAL"
      filter   = "resource.type=\"cloudkms_cryptokeyversion\" AND protoPayload.methodName=\"DestroyCryptoKeyVersion\""
    }
    "secret-access-denied" = {
      severity = "WARNING"
      filter   = "protoPayload.serviceName=\"secretmanager.googleapis.com\" AND protoPayload.status.code=7"
    }
    "vpc-sc-violation" = {
      severity = "CRITICAL"
      filter   = "protoPayload.metadata.\"@type\"=\"type.googleapis.com/google.cloud.audit.VpcServiceControlAuditMetadata\""
    }
  }
}

resource "google_monitoring_notification_channel" "email" {
  for_each     = toset(var.notification_emails)
  project      = var.project_id
  display_name = "SOC - ${each.value}"
  type         = "email"

  labels = {
    email_address = each.value
  }
}

resource "google_monitoring_notification_channel" "pubsub" {
  count        = var.notification_topic == null ? 0 : 1
  project      = var.project_id
  display_name = "SOC SIEM topic"
  type         = "pubsub"

  labels = {
    topic = var.notification_topic
  }
}

resource "google_monitoring_alert_policy" "this" {
  for_each     = local.alerts
  project      = var.project_id
  display_name = "[${each.value.severity}] ${each.key}"
  combiner     = "OR"
  severity     = each.value.severity
  enabled      = true

  conditions {
    display_name = each.key
    condition_matched_log {
      filter = each.value.filter
    }
  }

  alert_strategy {
    notification_rate_limit {
      period = "300s"
    }
    auto_close = "1800s"
  }

  notification_channels = concat(
    [for c in google_monitoring_notification_channel.email : c.id],
    [for c in google_monitoring_notification_channel.pubsub : c.id],
  )

  documentation {
    content   = "CIS / regulatory control alert `${each.key}`. Follow the SOC runbook and raise an incident if the change was not approved."
    mime_type = "text/markdown"
  }
}
