variable "project_id" {
  description = "Project ID."
  type        = string
}

variable "replica_kms_keys" {
  description = "Replica region => CMEK key ID in that region. Keeps secrets in-country."
  type        = map(string)
}

variable "secrets" {
  description = "Secrets to create. Rotation requires rotation_topic."
  type = map(object({
    accessors          = optional(list(string), [])
    labels             = optional(map(string), {})
    rotation_period    = optional(string)
    next_rotation_time = optional(string)
  }))
}

variable "rotation_topic" {
  description = "Pub/Sub topic ID notified on rotation events."
  type        = string
  default     = null
}

variable "labels" {
  description = "Labels."
  type        = map(string)
  default     = {}
}
