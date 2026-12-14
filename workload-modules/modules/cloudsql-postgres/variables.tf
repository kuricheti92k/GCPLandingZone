variable "project_id" {
  description = "Service project."
  type        = string
}

variable "name" {
  description = "Instance name."
  type        = string
}

variable "region" {
  description = "Primary region."
  type        = string
  default     = "asia-south1"
}

variable "database_version" {
  description = "PostgreSQL version."
  type        = string
  default     = "POSTGRES_16"
}

variable "edition" {
  description = "ENTERPRISE or ENTERPRISE_PLUS (99.99% SLA, faster failover)."
  type        = string
  default     = "ENTERPRISE_PLUS"
}

variable "tier" {
  description = "Machine tier."
  type        = string
  default     = "db-perf-optimized-N-4"
}

variable "private_network" {
  description = "Shared VPC self link with Private Service Access configured."
  type        = string
}

variable "kms_key_id" {
  description = "CMEK key in the primary region."
  type        = string
}

variable "dr_region" {
  description = "DR region for a cross-region replica, e.g. asia-south2 (null = none). Requires dr_kms_key_id."
  type        = string
  default     = null
}

variable "dr_kms_key_id" {
  description = "CMEK key in the DR region (required when dr_region is set)."
  type        = string
  default     = null
}

variable "backup_location" {
  description = "Backup location (keep in-country)."
  type        = string
  default     = "asia-south1"
}

variable "retained_backups" {
  description = "Number of automated backups to keep."
  type        = number
  default     = 30
}

variable "databases" {
  description = "Databases to create."
  type        = list(string)
  default     = []
}

variable "iam_service_accounts" {
  description = "Service account emails granted IAM DB login."
  type        = list(string)
  default     = []
}

variable "iam_groups" {
  description = "Group emails granted IAM DB login."
  type        = list(string)
  default     = []
}

variable "extra_database_flags" {
  description = "Additional / override database flags."
  type        = map(string)
  default     = {}
}

variable "labels" {
  description = "User labels."
  type        = map(string)
  default     = {}
}
