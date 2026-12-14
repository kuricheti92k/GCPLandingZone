variable "project_id" {
  description = "Project ID."
  type        = string
}

variable "name" {
  description = "Repository ID."
  type        = string
}

variable "location" {
  description = "Region."
  type        = string
  default     = "asia-south1"
}

variable "description" {
  description = "Description."
  type        = string
  default     = "Hardened container images"
}

variable "format" {
  description = "Repository format."
  type        = string
  default     = "DOCKER"
}

variable "kms_key_id" {
  description = "CMEK key (same region)."
  type        = string
}

variable "keep_versions" {
  description = "Number of recent versions always kept."
  type        = number
  default     = 20
}

variable "readers" {
  description = "Members with read access (e.g. GKE node SA)."
  type        = list(string)
  default     = []
}

variable "writers" {
  description = "Members with push access (CI service account only)."
  type        = list(string)
  default     = []
}

variable "labels" {
  description = "Labels."
  type        = map(string)
  default     = {}
}
