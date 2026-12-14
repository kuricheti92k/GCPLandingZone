variable "parent" {
  description = "Owner of the policy: organizations/NNN or folders/NNN."
  type        = string
}

variable "name" {
  description = "Policy short name."
  type        = string
}

variable "description" {
  description = "Policy description."
  type        = string
  default     = "Org-wide network guardrails"
}

variable "attachment_targets" {
  description = "Org/folders to associate the policy with (organizations/NNN or folders/NNN)."
  type        = list(string)
  default     = []
}

variable "rules" {
  description = "Rules keyed by description. action: allow | deny | goto_next."
  type = map(object({
    priority       = number
    direction      = string
    action         = string
    ranges         = list(string)
    enable_logging = optional(bool, true)
    layer4 = optional(list(object({
      protocol = string
      ports    = optional(list(string))
    })), [{ protocol = "all" }])
  }))

  validation {
    condition     = alltrue([for r in values(var.rules) : contains(["allow", "deny", "goto_next"], r.action)])
    error_message = "action must be allow, deny or goto_next."
  }
}
