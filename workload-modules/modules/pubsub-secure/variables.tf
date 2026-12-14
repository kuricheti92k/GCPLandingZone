variable "project_id" {
  description = "Project ID."
  type        = string
}

variable "name" {
  description = "Topic name."
  type        = string
}

variable "kms_key_id" {
  description = "CMEK key."
  type        = string
}

variable "allowed_regions" {
  description = "Regions where messages may be stored (data residency)."
  type        = list(string)
  default     = ["asia-south1", "asia-south2"]
}

variable "topic_retention" {
  description = "Topic message retention (allows replay)."
  type        = string
  default     = "604800s"
}

variable "publishers" {
  description = "Members allowed to publish."
  type        = list(string)
  default     = []
}

variable "subscriptions" {
  description = "Subscriptions to create."
  type = map(object({
    ack_deadline_seconds         = optional(number, 60)
    enable_message_ordering      = optional(bool, true)
    enable_exactly_once_delivery = optional(bool, true)
    max_delivery_attempts        = optional(number, 10)
    subscribers                  = optional(list(string), [])
  }))
  default = {}
}

variable "labels" {
  description = "Labels."
  type        = map(string)
  default     = {}
}
