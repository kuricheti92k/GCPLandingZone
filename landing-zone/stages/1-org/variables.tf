# --- Inputs from landing-zone/live/common.hcl (via root.hcl) ---------------
variable "org_id" {
  description = "Organization ID."
  type        = string
}

variable "billing_account" {
  description = "Billing account ID."
  type        = string
}

variable "default_region" {
  description = "Primary region."
  type        = string
}

variable "groups" {
  description = "Cloud Identity group emails."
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

# --- Inputs from dependency "bootstrap" ------------------------------------
variable "terraform_service_accounts" {
  description = "Stage => Terraform service account email (0-bootstrap output)."
  type        = map(string)
}

variable "business_unit_folders" {
  description = "Child folders per environment folder."
  type        = map(list(string))
  default = {
    production    = ["core-banking", "payments", "digital-channels"]
    nonproduction = ["core-banking", "payments", "digital-channels"]
    development   = ["core-banking", "payments", "digital-channels"]
  }
}

variable "allowed_locations" {
  description = "gcp.resourceLocations values. Default: India regions only (RBI data localisation)."
  type        = list(string)
  default     = ["in:asia-south1-locations", "in:asia-south2-locations"]
}

variable "allowed_customer_ids" {
  description = "Cloud Identity customer IDs allowed in IAM (e.g. is:C0abc123)."
  type        = list(string)
}

variable "allowed_contact_domains" {
  description = "Domains allowed for essential contacts, e.g. @bank.example.com."
  type        = list(string)
}

variable "cmek_required_services" {
  description = "Services that must use CMEK in workload folders."
  type        = list(string)
  default = [
    "artifactregistry.googleapis.com",
    "bigquery.googleapis.com",
    "compute.googleapis.com",
    "container.googleapis.com",
    "pubsub.googleapis.com",
    "secretmanager.googleapis.com",
    "sqladmin.googleapis.com",
    "storage.googleapis.com",
  ]
}

variable "cost_center" {
  description = "Cost centre for common projects."
  type        = string
  default     = "cc-cloud-platform"
}

variable "platform_budget_amount" {
  description = "Monthly budget per common project (null = none)."
  type        = number
  default     = null
}

variable "log_retention_days" {
  description = "Audit log bucket retention."
  type        = number
  default     = 400
}

variable "lock_log_bucket" {
  description = "Irreversibly lock log retention. Enable once retention is approved."
  type        = bool
  default     = false
}

variable "enable_siem_export" {
  description = "Create Pub/Sub log export for external SIEM."
  type        = bool
  default     = true
}

variable "essential_contacts" {
  description = "email => notification categories."
  type        = map(list(string))
  default     = {}
}
