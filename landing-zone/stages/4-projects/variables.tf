variable "state_bucket" {
  description = "Terraform state bucket created by 0-bootstrap."
  type        = string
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
