variable "project_id" {
  description = "Project hosting the key ring (central security/KMS project)."
  type        = string
}

variable "keyring_name" {
  description = "Key ring name."
  type        = string
}

variable "location" {
  description = "Key ring location. Must match the region of the resources it protects."
  type        = string
  default     = "asia-south1"
}

variable "keys" {
  description = "Map of key name => settings (rotation default 90 days). 'users' get roles/cloudkms.cryptoKeyEncrypterDecrypter."
  type = map(object({
    rotation_period  = optional(string, "7776000s")
    protection_level = optional(string, "HSM")
    users            = optional(list(string), [])
  }))

  validation {
    condition     = alltrue([for k in values(var.keys) : contains(["HSM", "SOFTWARE", "EXTERNAL", "EXTERNAL_VPC"], k.protection_level)])
    error_message = "protection_level must be HSM, SOFTWARE, EXTERNAL or EXTERNAL_VPC."
  }
}

variable "keyring_admins" {
  description = "Members (groups) allowed to administer — but not use — the keys."
  type        = list(string)
  default     = []
}

variable "labels" {
  description = "Labels applied to crypto keys."
  type        = map(string)
  default     = {}
}
