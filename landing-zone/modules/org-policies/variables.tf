variable "parent" {
  description = "Where to attach policies: organizations/NNN, folders/NNN or projects/ID."
  type        = string
}

variable "boolean_policies" {
  description = "Boolean constraints to enforce (without the 'constraints/' prefix)."
  type        = list(string)
  default     = []
}

variable "list_policies_deny_all" {
  description = "List constraints set to deny all values."
  type        = list(string)
  default     = []
}

variable "list_policies_allow" {
  description = "List constraint => allowed values."
  type        = map(list(string))
  default     = {}
}

variable "list_policies_deny" {
  description = "List constraint => denied values."
  type        = map(list(string))
  default     = {}
}
