# Organization-wide values shared by every landing-zone unit.
# Replace every placeholder before the first apply.
locals {
  org_id                = "123456789012"
  billing_account       = "000000-AAAAAA-BBBBBB"
  directory_customer_id = "C0abc1234"
  contact_domain        = "@bank.example.com"
  github_repository     = "kuricheti92k/GCPLandingZone"
  cost_center           = "cc-cloud-platform"

  # Data residency: Mumbai primary, Delhi DR.
  default_region = "asia-south1"
  dr_region      = "asia-south2"

  groups = {
    org_admins      = "gcp-org-admins@bank.example.com"
    billing_admins  = "gcp-billing-admins@bank.example.com"
    security_admins = "gcp-security-admins@bank.example.com"
    network_admins  = "gcp-network-admins@bank.example.com"
    platform_admins = "gcp-platform-admins@bank.example.com"
    auditors        = "gcp-auditors@bank.example.com"
    break_glass     = "gcp-break-glass@bank.example.com"
  }

  # Fill these in from `terragrunt output` in 0-bootstrap after its first apply.
  seed_project_id = "prj-b-seed-xxxx"
  state_bucket    = "prj-b-seed-xxxx-tfstate"
}
