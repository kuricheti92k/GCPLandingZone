# --- Inputs from landing-zone/live/common.hcl (via root.hcl) ---------------
variable "org_id" {
  description = "Organization ID."
  type        = string
}

variable "billing_account" {
  description = "Billing account ID."
  type        = string
}

variable "groups" {
  description = "Cloud Identity group emails (platform_admins is used here)."
  type        = map(string)
}

# --- Inputs from dependency "org" ------------------------------------------
variable "folder_ids" {
  description = "Folder key => folders/NNN (1-org output)."
  type        = map(string)
}

variable "cost_center" {
  description = "Cost centre for network projects."
  type        = string
  default     = "cc-cloud-network"
}

variable "internal_ranges" {
  description = "RFC1918 / on-prem ranges whose traffic is delegated to VPC firewall rules."
  type        = list(string)
  default     = ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "100.64.0.0/10"]
}

variable "deny_internet_egress" {
  description = "Block all internet egress at org level (recommended for PCI zones)."
  type        = bool
  default     = true
}

variable "networks" {
  description = "Shared VPCs, keyed by environment tier (e.g. prod, nonprod)."
  type = map(object({
    subnets = list(object({
      name             = string
      region           = string
      cidr             = string
      secondary_ranges = optional(map(string), {})
    }))
    psa_range              = optional(string)
    nat_regions            = optional(list(string), [])
    enable_internet_egress = optional(bool, false)
  }))

  default = {
    prod = {
      psa_range = "10.10.240.0/20"
      subnets = [
        {
          name   = "sn-prod-app-as1"
          region = "asia-south1"
          cidr   = "10.10.0.0/20"
          secondary_ranges = {
            pods     = "100.64.0.0/14"
            services = "100.68.0.0/20"
          }
        },
        { name = "sn-prod-data-as1", region = "asia-south1", cidr = "10.10.16.0/20" },
        { name = "sn-prod-app-as2", region = "asia-south2", cidr = "10.11.0.0/20" },
        { name = "sn-prod-data-as2", region = "asia-south2", cidr = "10.11.16.0/20" },
      ]
    }
    nonprod = {
      psa_range = "10.20.240.0/20"
      subnets = [
        {
          name   = "sn-nonprod-app-as1"
          region = "asia-south1"
          cidr   = "10.20.0.0/20"
          secondary_ranges = {
            pods     = "100.72.0.0/14"
            services = "100.76.0.0/20"
          }
        },
        { name = "sn-nonprod-data-as1", region = "asia-south1", cidr = "10.20.16.0/20" },
      ]
    }
  }
}
