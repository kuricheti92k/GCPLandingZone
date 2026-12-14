variable "prefix" {
  description = "Project ID prefix, e.g. 'prj-p' (prod), 'prj-n' (non-prod), 'prj-c' (common)."
  type        = string
}

variable "name" {
  description = "Short project name; a random 4-hex suffix is appended."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,18}$", var.name))
    error_message = "name must be lowercase, start with a letter and be <= 19 chars so the project ID stays <= 30."
  }
}

variable "folder_id" {
  description = "Parent folder (folders/NNN)."
  type        = string
}

variable "billing_account" {
  description = "Billing account ID."
  type        = string
}

variable "environment" {
  description = "Environment label."
  type        = string

  validation {
    condition     = contains(["bootstrap", "common", "network", "production", "nonproduction", "development"], var.environment)
    error_message = "environment must be one of bootstrap, common, network, production, nonproduction, development."
  }
}

variable "data_classification" {
  description = "Highest data classification held in the project."
  type        = string
  default     = "internal"

  validation {
    condition     = contains(["public", "internal", "confidential", "restricted-pci"], var.data_classification)
    error_message = "data_classification must be public, internal, confidential or restricted-pci."
  }
}

variable "cost_center" {
  description = "Cost centre code for chargeback."
  type        = string
}

variable "labels" {
  description = "Extra labels."
  type        = map(string)
  default     = {}
}

variable "activate_apis" {
  description = "APIs to enable."
  type        = list(string)
  default     = []
}

variable "iam" {
  description = "Project IAM: role => list of members. Use groups, not users."
  type        = map(list(string))
  default     = {}

  validation {
    condition     = length(setintersection(keys(var.iam), ["roles/owner", "roles/editor", "roles/viewer"])) == 0
    error_message = "Basic roles are not permitted."
  }
}

variable "enable_lien" {
  description = "Add a deletion lien."
  type        = bool
  default     = true
}

variable "shared_vpc_host_project_id" {
  description = "Host project to attach to. Null = standalone project."
  type        = string
  default     = null
}

variable "shared_vpc_subnets" {
  description = "Host subnets this project may use."
  type = list(object({
    region = string
    name   = string
  }))
  default = []
}

variable "network_users" {
  description = "Extra members granted networkUser on the subnets (e.g. GKE robot SA, app deployer group)."
  type        = list(string)
  default     = []
}

variable "budget_amount" {
  description = "Monthly budget. Null = no budget."
  type        = number
  default     = null
}

variable "budget_currency" {
  description = "Budget currency (must match billing account currency)."
  type        = string
  default     = "INR"
}
