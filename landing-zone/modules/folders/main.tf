terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0, < 8.0"
    }
  }
}

locals {
  children = flatten([
    for parent, names in var.child_folders : [
      for name in names : { parent = parent, name = name }
    ]
  ])

  all_folder_ids = merge(
    { for k, f in google_folder.top : k => f.name },
    { for k, f in google_folder.child : k => f.name },
  )
}

resource "google_folder" "top" {
  for_each            = toset(var.top_level_folders)
  display_name        = "${var.prefix}-${each.key}"
  parent              = var.parent
  deletion_protection = true
}

resource "google_folder" "child" {
  for_each            = { for c in local.children : "${c.parent}/${c.name}" => c }
  display_name        = "${var.prefix}-${each.value.name}"
  parent              = google_folder.top[each.value.parent].name
  deletion_protection = true
}

# Group-based IAM only. Key = "<folder key>|<role>|<member>" keeps plans stable.
resource "google_folder_iam_member" "this" {
  for_each = {
    for b in var.folder_iam : "${b.folder}|${b.role}|${b.member}" => b
  }
  folder = local.all_folder_ids[each.value.folder]
  role   = each.value.role
  member = each.value.member
}
