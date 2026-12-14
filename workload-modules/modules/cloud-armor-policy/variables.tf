variable "project_id" {
  description = "Project hosting the load balancer."
  type        = string
}

variable "name" {
  description = "Policy name."
  type        = string
}

variable "allowed_countries" {
  description = "ISO 3166-1 alpha-2 codes allowed to reach the app. Empty = no geo-fencing."
  type        = list(string)
  default     = ["IN"]
}

variable "blocked_ip_ranges" {
  description = "Ranges to block outright."
  type        = list(string)
  default     = []
}

variable "rate_limit_per_minute" {
  description = "Requests per minute per client IP."
  type        = number
  default     = 300
}

variable "waf_sensitivity" {
  description = "Preconfigured WAF sensitivity (1 = fewest false positives, 4 = strictest)."
  type        = number
  default     = 1
}

variable "waf_preview" {
  description = "Run WAF rules in preview (log-only) while tuning."
  type        = bool
  default     = true
}
