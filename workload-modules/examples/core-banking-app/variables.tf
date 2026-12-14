variable "project_id" {
  description = "Workload project (4-projects output)."
  type        = string
}

variable "host_project_id" {
  description = "Shared VPC host project (3-networks host_project_ids.prod)."
  type        = string
}

variable "network_self_link" {
  description = "Shared VPC self link (3-networks networks.prod)."
  type        = string
}

variable "app_subnet_name" {
  description = "App subnet with pods/services secondary ranges."
  type        = string
  default     = "sn-prod-app-as1"
}

variable "region" {
  description = "Primary region."
  type        = string
  default     = "asia-south1"
}

variable "dr_region" {
  description = "DR region."
  type        = string
  default     = "asia-south2"
}

variable "kms_key_ids" {
  description = "2-security output kms_key_ids: region => key name => key ID."
  type        = map(map(string))
}

variable "app_name" {
  description = "Short application name."
  type        = string
  default     = "cbs"
}

variable "deployer_service_account" {
  description = "Service account the pipeline impersonates for this app."
  type        = string
}

variable "ci_service_account" {
  description = "CI service account allowed to push images."
  type        = string
}

variable "gke_master_cidr" {
  description = "/28 for the GKE control plane."
  type        = string
  default     = "172.16.0.0/28"
}

variable "gke_authorized_networks" {
  description = "Private ranges allowed to reach the GKE API."
  type = list(object({
    cidr_block   = string
    display_name = string
  }))
  default = []
}

variable "k8s_namespace" {
  description = "Kubernetes namespace of the app."
  type        = string
  default     = "core-banking"
}

variable "k8s_service_account" {
  description = "Kubernetes service account of the app."
  type        = string
  default     = "cbs-app"
}

variable "dba_group" {
  description = "DBA group email (IAM DB auth)."
  type        = string
}

variable "analysts_group" {
  description = "Analysts group email."
  type        = string
}

variable "fraud_team_group" {
  description = "Fraud team group allowed to read PAN / account number columns."
  type        = string
}

variable "soc_emails" {
  description = "SOC notification emails."
  type        = list(string)
  default     = []
}
