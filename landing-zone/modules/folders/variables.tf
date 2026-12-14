variable "parent" {
  description = "Parent of the top-level folders, e.g. organizations/123456789012."
  type        = string
}

variable "prefix" {
  description = "Naming prefix, e.g. 'fldr'."
  type        = string
  default     = "fldr"
}

variable "top_level_folders" {
  description = "Top-level folder keys."
  type        = list(string)
}

variable "child_folders" {
  description = "Map of top-level folder key => list of child folder names."
  type        = map(list(string))
  default     = {}
}

variable "folder_iam" {
  description = "Folder IAM bindings. 'folder' is a top-level key or '<parent>/<child>'."
  type = list(object({
    folder = string
    role   = string
    member = string
  }))
  default = []

  validation {
    condition     = alltrue([for b in var.folder_iam : !contains(["roles/owner", "roles/editor", "roles/viewer"], b.role)])
    error_message = "Basic roles (owner/editor/viewer) are not allowed in a regulated landing zone."
  }
}
