variable "project_id" {
  description = "Project ID."
  type        = string
}

variable "dataset_id" {
  description = "Dataset ID."
  type        = string
}

variable "description" {
  description = "Dataset description."
  type        = string
  default     = "Regulated dataset"
}

variable "location" {
  description = "Dataset location (in-country)."
  type        = string
  default     = "asia-south1"
}

variable "kms_key_id" {
  description = "CMEK key (same location)."
  type        = string
}

variable "iam" {
  description = "Dataset role => members (groups / SAs)."
  type        = map(list(string))
  default     = {}
}

variable "policy_tags" {
  description = "Policy tag name => members allowed to read tagged columns."
  type        = map(list(string))
  default = {
    "PAN_CARD_NUMBER" = []
    "AADHAAR_NUMBER"  = []
    "ACCOUNT_NUMBER"  = []
    "PII_CONTACT"     = []
  }
}

variable "labels" {
  description = "Labels."
  type        = map(string)
  default     = {}
}
