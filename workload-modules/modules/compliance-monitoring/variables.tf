variable "project_id" {
  description = "Project to monitor (apply once per regulated project, or on a scoping project)."
  type        = string
}

variable "notification_emails" {
  description = "SOC email addresses."
  type        = list(string)
  default     = []
}

variable "notification_topic" {
  description = "Pub/Sub topic ID for SIEM / ticketing integration."
  type        = string
  default     = null
}
