variable "org_id" {
  description = "GCP organization ID (numeric)."
  type        = string
}

variable "billing_account" {
  description = "Billing account ID (XXXXXX-XXXXXX-XXXXXX)."
  type        = string
}

variable "default_region" {
  description = "Primary region. asia-south1 (Mumbai) keeps data in India."
  type        = string
  default     = "asia-south1"
}

variable "cost_center" {
  description = "Cost centre for platform projects."
  type        = string
  default     = "cc-cloud-platform"
}

variable "github_repository" {
  description = "owner/repo allowed to deploy via Workload Identity Federation."
  type        = string
  default     = "kuricheti92k/GCPLandingZone"
}

variable "groups" {
  description = "Pre-created Cloud Identity group emails."
  type = object({
    org_admins      = string
    billing_admins  = string
    security_admins = string
    network_admins  = string
    platform_admins = string
    auditors        = string
    break_glass     = string
  })
}
