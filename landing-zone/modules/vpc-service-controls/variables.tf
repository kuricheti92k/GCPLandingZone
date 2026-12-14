variable "org_id" {
  description = "Organization ID."
  type        = string
}

variable "access_policy_id" {
  description = "Existing access policy number. Null = create one."
  type        = string
  default     = null
}

variable "access_policy_title" {
  description = "Title for a newly created access policy."
  type        = string
  default     = "bank-org-access-policy"
}

variable "perimeter_name" {
  description = "Service perimeter name (letters, digits, underscores)."
  type        = string
  default     = "sp_regulated_prod"
}

variable "dry_run" {
  description = "Deploy perimeter as dry-run spec only."
  type        = bool
  default     = true
}

variable "resources" {
  description = "Initial resources, as projects/<PROJECT_NUMBER>."
  type        = list(string)
  default     = []
}

variable "restricted_services" {
  description = "Google APIs protected by the perimeter."
  type        = list(string)
  default = [
    "artifactregistry.googleapis.com",
    "bigquery.googleapis.com",
    "cloudfunctions.googleapis.com",
    "cloudkms.googleapis.com",
    "compute.googleapis.com",
    "container.googleapis.com",
    "containerregistry.googleapis.com",
    "dataflow.googleapis.com",
    "dlp.googleapis.com",
    "logging.googleapis.com",
    "monitoring.googleapis.com",
    "pubsub.googleapis.com",
    "run.googleapis.com",
    "secretmanager.googleapis.com",
    "spanner.googleapis.com",
    "sqladmin.googleapis.com",
    "storage.googleapis.com",
  ]
}

variable "access_levels" {
  description = "Access levels: name => IP ranges (corp egress / branch network) and/or identities (CI SAs)."
  type = map(object({
    ip_subnetworks = optional(list(string), [])
    regions        = optional(list(string), [])
    members        = optional(list(string), [])
  }))
  default = {}
}
