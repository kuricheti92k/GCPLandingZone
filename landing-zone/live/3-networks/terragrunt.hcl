include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${get_terragrunt_dir()}/../..//stages/3-networks"
}

dependency "org" {
  config_path = "../1-org"

  mock_outputs = {
    folder_ids = {
      common        = "folders/111111111111"
      network       = "folders/222222222222"
      production    = "folders/333333333333"
      nonproduction = "folders/444444444444"
      development   = "folders/555555555555"
    }
  }
  mock_outputs_allowed_terraform_commands = ["init", "validate"]
}

# Apply after keys and the perimeter exist.
dependencies {
  paths = ["../2-security"]
}

inputs = {
  folder_ids = dependency.org.outputs.folder_ids

  deny_internet_egress = true
  internal_ranges      = ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "100.64.0.0/10"]

  # `networks` (prod / nonprod Shared VPCs, subnets, PSA ranges) uses the
  # defaults in stages/3-networks/variables.tf. Override here if needed.
}
