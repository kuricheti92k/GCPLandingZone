include "root" {
  path = find_in_parent_folders("root.hcl")
}

locals {
  env = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "${get_terragrunt_dir()}/../../..//examples/core-banking-app"
}

# Once landing-zone and workload-modules are both on one branch, values in
# env.hcl can come straight from the landing-zone units instead, e.g.:
#
# dependency "projects" {
#   config_path = "${get_repo_root()}/landing-zone/live/4-projects"
# }
# dependency "networks" {
#   config_path = "${get_repo_root()}/landing-zone/live/3-networks"
# }
# ...and then: project_id = dependency.projects.outputs.projects["core_banking_prod"].project_id

inputs = {
  # landing-zone 4-projects output projects["core_banking_prod"].project_id
  project_id = "prj-p-cbs-app-xxxx"

  host_project_id   = local.env.host_project_id
  network_self_link = local.env.network_self_link
  app_subnet_name   = "sn-prod-app-as1"
  soc_emails        = local.env.soc_emails

  app_name            = "cbs"
  k8s_namespace       = "core-banking"
  k8s_service_account = "cbs-app"
  ci_service_account  = "sa-ci-cbs@prj-p-cbs-app-xxxx.iam.gserviceaccount.com"

  gke_master_cidr = "172.16.0.0/28"
  gke_authorized_networks = [
    { cidr_block = "10.10.0.0/20", display_name = "prod-app-subnet (bastion / runners)" },
  ]

  dba_group        = "cbs-dba@bank.example.com"
  analysts_group   = "cbs-analysts@bank.example.com"
  fraud_team_group = "fraud-ops@bank.example.com"
}
