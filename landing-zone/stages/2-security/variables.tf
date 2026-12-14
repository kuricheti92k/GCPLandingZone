variable "state_bucket" {
  description = "Terraform state bucket created by 0-bootstrap."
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
