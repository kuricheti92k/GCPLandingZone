variable "project_id" {
  description = "Service project hosting the cluster."
  type        = string
}

variable "host_project_id" {
  description = "Shared VPC host project."
  type        = string
}

variable "name" {
  description = "Cluster name."
  type        = string
}

variable "region" {
  description = "Region (regional cluster for HA)."
  type        = string
  default     = "asia-south1"
}

variable "network" {
  description = "Shared VPC network self link."
  type        = string
}

variable "subnetwork_name" {
  description = "Subnet name in the host project."
  type        = string
}

variable "pods_range_name" {
  description = "Secondary range name for pods."
  type        = string
  default     = "pods"
}

variable "services_range_name" {
  description = "Secondary range name for services."
  type        = string
  default     = "services"
}

variable "master_ipv4_cidr_block" {
  description = "/28 for the control plane private endpoint."
  type        = string
}

variable "master_authorized_networks" {
  description = "Private ranges allowed to reach the control plane (bastion / CI runners / on-prem)."
  type = list(object({
    cidr_block   = string
    display_name = string
  }))
  default = []
}

variable "release_channel" {
  description = "GKE release channel."
  type        = string
  default     = "REGULAR"
}

variable "database_encryption_key" {
  description = "KMS key ID for etcd application-layer secrets encryption (same region)."
  type        = string
}

variable "boot_disk_kms_key" {
  description = "KMS key ID for node boot disks (same region)."
  type        = string
}

variable "enable_confidential_nodes" {
  description = "Confidential GKE nodes (memory encryption; requires N2D/C2D machine types)."
  type        = bool
  default     = false
}

variable "node_pools" {
  description = "Node pools."
  type = map(object({
    machine_type = optional(string, "e2-standard-4")
    min_nodes    = optional(number, 3)
    max_nodes    = optional(number, 9)
    disk_size_gb = optional(number, 100)
    labels       = optional(map(string), {})
    taints = optional(list(object({
      key    = string
      value  = string
      effect = string
    })), [])
  }))
  default = {
    "np-default" = {}
  }
}

variable "labels" {
  description = "Labels for cluster and nodes."
  type        = map(string)
  default     = {}
}
