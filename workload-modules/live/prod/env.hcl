# Production environment values (from landing-zone outputs).
locals {
  environment = "production"

  # landing-zone 0-bootstrap output terraform_service_accounts["projects"]
  # (or a dedicated per-app deployer SA created by your platform team)
  deployer_service_account = "sa-tf-projects@prj-b-seed-xxxx.iam.gserviceaccount.com"

  # landing-zone 3-networks outputs host_project_ids["prod"] / networks["prod"]
  host_project_id   = "prj-net-prod-host-xxxx"
  network_self_link = "https://www.googleapis.com/compute/v1/projects/prj-net-prod-host-xxxx/global/networks/vpc-prod-shared"

  soc_emails = ["soc@bank.example.com"]
}
