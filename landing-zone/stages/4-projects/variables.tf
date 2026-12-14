# --- Inputs from landing-zone/live/common.hcl (via root.hcl) ---------------
variable "billing_account" {
  description = "Billing account ID."
  type        = string
}

# --- Inputs from dependencies ----------------------------------------------
variable "folder_ids" {
  description = "Folder key => folders/NNN (1-org output)."
  type        = map(string)
}

variable "host_project_ids" {
  description = "Network tier => Shared VPC host project ID (3-networks output)."
  type        = map(string)
}

variable "perimeter_name" {
  description = "VPC-SC perimeter resource name (2-security output)."
  type        = string
}

variable "vpc_sc_dry_run" {
  description = "Whether the perimeter is in dry-run (2-security output)."
  type        = bool
}

variable "projects" {
  description = "Workload projects to create. 'folder' is a key from 1-org folder_ids (e.g. production/core-banking)."
  type = map(object({
    name                = string
    environment         = string
    folder              = string
    business_unit       = string
    cost_center         = string
    data_classification = optional(string, "confidential")
    apis                = optional(list(string), [])
    iam                 = optional(map(list(string)), {})
    budget_amount       = optional(number)
    in_vpc_sc_perimeter = optional(bool, true)
    network_users       = optional(list(string), [])
    subnets = optional(list(object({
      region = string
      name   = string
    })), [])
  }))
  default = {}
}
