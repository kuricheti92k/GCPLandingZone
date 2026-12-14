# Values shared by every workload unit. Take them from the landing-zone outputs.
locals {
  # landing-zone/live/common.hcl
  seed_project_id = "prj-b-seed-xxxx"
  state_bucket    = "prj-b-seed-xxxx-tfstate"
  default_region  = "asia-south1"
  dr_region       = "asia-south2"

  # landing-zone 1-org output security_project_id (hosts the HSM key rings)
  security_project_id = "prj-c-security-xxxx"
}
