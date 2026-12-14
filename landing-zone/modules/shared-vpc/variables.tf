variable "project_id" {
  description = "Shared VPC host project."
  type        = string
}

variable "network_name" {
  description = "VPC name, e.g. vpc-prod-shared."
  type        = string
}

variable "subnets" {
  description = "Subnets. secondary_ranges is name => CIDR (for GKE pods/services)."
  type = list(object({
    name             = string
    region           = string
    cidr             = string
    secondary_ranges = optional(map(string), {})
  }))
}

variable "enable_internet_egress" {
  description = "Create a tagged 0.0.0.0/0 route. Keep false unless egress goes via an inspected proxy."
  type        = bool
  default     = false
}

variable "nat_regions" {
  description = "Regions to deploy Cloud Router + NAT in."
  type        = list(string)
  default     = []
}

variable "router_asn" {
  description = "Private ASN for Cloud Routers."
  type        = number
  default     = 64514
}

variable "psa_range" {
  description = "CIDR reserved for Private Service Access (e.g. 10.10.240.0/20). Null to skip."
  type        = string
  default     = null
}
