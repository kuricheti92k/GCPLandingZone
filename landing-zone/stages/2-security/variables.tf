# --- Inputs from landing-zone/live/common.hcl (via root.hcl) ---------------
variable "org_id" {
  description = "Organization ID."
  type        = string
}

variable "groups" {
  description = "Cloud Identity group emails (security_admins is used here)."
  type        = map(string)
}

# --- Inputs from dependencies ----------------------------------------------
variable "terraform_service_accounts" {
  description = "Stage => Terraform service account email (0-bootstrap output)."
  type        = map(string)
}

variable "security_project_id" {
  description = "Central security / KMS project (1-org output)."
  type        = string
}

variable "kms_regions" {
  description = "Regions to create HSM key rings in (primary + DR)."
  type        = list(string)
  default     = ["asia-south1", "asia-south2"]
}

variable "access_policy_id" {
  description = "Existing org access policy number (null = create)."
  type        = string
  default     = null
}

variable "vpc_sc_dry_run" {
  description = "Keep the perimeter in dry-run. Switch to false after reviewing violation logs."
  type        = bool
  default     = true
}

variable "corp_egress_ip_ranges" {
  description = "Public egress IPs of corporate / branch networks allowed into the perimeter."
  type        = list(string)
  default     = []
}
