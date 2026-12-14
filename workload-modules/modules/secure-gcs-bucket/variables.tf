variable "project_id" {
  description = "Project ID."
  type        = string
}

variable "name" {
  description = "Globally unique bucket name."
  type        = string
}

variable "location" {
  description = "Bucket location. Use a region or the IN dual-region (ASIA-SOUTH1+ASIA-SOUTH2 via custom placement)."
  type        = string
  default     = "ASIA-SOUTH1"
}

variable "storage_class" {
  description = "Default storage class."
  type        = string
  default     = "STANDARD"
}

variable "kms_key_id" {
  description = "CMEK key (same location as the bucket)."
  type        = string
}

variable "soft_delete_days" {
  description = "Soft-delete window for recovery."
  type        = number
  default     = 30
}

variable "retention_days" {
  description = "Object retention (WORM). Null = none."
  type        = number
  default     = null
}

variable "lock_retention" {
  description = "Lock the retention policy (irreversible)."
  type        = bool
  default     = false
}

variable "lifecycle_rules" {
  description = "Lifecycle rules."
  type = list(object({
    action             = string
    storage_class      = optional(string)
    age_days           = optional(number)
    num_newer_versions = optional(number)
    with_state         = optional(string)
  }))
  default = [
    { action = "SetStorageClass", storage_class = "NEARLINE", age_days = 30 },
    { action = "SetStorageClass", storage_class = "COLDLINE", age_days = 180 },
    { action = "Delete", num_newer_versions = 10, with_state = "ARCHIVED" },
  ]
}

variable "access_log_bucket" {
  description = "Bucket for usage/access logs (null = rely on Data Access audit logs only)."
  type        = string
  default     = null
}

variable "iam" {
  description = "role => members."
  type        = map(list(string))
  default     = {}

  validation {
    condition = alltrue(flatten([
      for members in values(var.iam) : [for m in members : !contains(["allUsers", "allAuthenticatedUsers"], m)]
    ]))
    error_message = "Public principals are not allowed."
  }
}

variable "labels" {
  description = "Labels."
  type        = map(string)
  default     = {}
}
