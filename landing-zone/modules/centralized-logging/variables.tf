variable "org_id" {
  description = "Organization ID (numeric)."
  type        = string
}

variable "logging_project_id" {
  description = "Central logging project."
  type        = string
}

variable "location" {
  description = "Log bucket location (keep in-country for data residency)."
  type        = string
  default     = "asia-south1"
}

variable "log_bucket_id" {
  description = "Log bucket ID."
  type        = string
  default     = "org-audit-logs"
}

variable "retention_days" {
  description = "Log retention. Most banking regulators expect >= 1 year online."
  type        = number
  default     = 400

  validation {
    condition     = var.retention_days >= 365
    error_message = "Retention must be at least 365 days for regulated workloads."
  }
}

variable "lock_bucket" {
  description = "Lock retention (irreversible). Keep false until retention is finalised."
  type        = bool
  default     = false
}

variable "sink_filter" {
  description = "Log filter for org sinks. Default: all audit logs, VPC flow logs, firewall and DNS logs."
  type        = string

  default = <<-EOT
    logName:"cloudaudit.googleapis.com" OR
    logName:"compute.googleapis.com%2Fvpc_flows" OR
    logName:"compute.googleapis.com%2Ffirewall" OR
    logName:"dns.googleapis.com%2Fdns_queries" OR
    logName:"cloudaudit.googleapis.com%2Faccess_transparency" OR
    logName:"cloudaudit.googleapis.com%2Fpolicy"
  EOT
}

variable "kms_key_name" {
  description = "Optional CMEK for the log bucket / dataset / topic. Set after 2-security creates keys."
  type        = string
  default     = null
}

variable "enable_bigquery_export" {
  description = "Also export logs to BigQuery."
  type        = bool
  default     = true
}

variable "bigquery_dataset_id" {
  description = "BigQuery dataset ID for exported logs."
  type        = string
  default     = "org_audit_logs"
}

variable "bigquery_location" {
  description = "BigQuery dataset location."
  type        = string
  default     = "asia-south1"
}

variable "enable_siem_export" {
  description = "Create a Pub/Sub topic + sink for an external SIEM."
  type        = bool
  default     = false
}

variable "labels" {
  description = "Labels for created resources."
  type        = map(string)
  default     = {}
}
