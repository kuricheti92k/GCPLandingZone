output "kms_key_ids" {
  description = "region => key name => crypto key ID."
  value       = { for region, m in module.kms : region => m.key_ids }
}

output "access_policy_id" {
  description = "Access Context Manager policy number."
  value       = module.vpc_sc.access_policy_id
}

output "perimeter_name" {
  description = "Regulated service perimeter."
  value       = module.vpc_sc.perimeter_name
}

output "vpc_sc_dry_run" {
  description = "Perimeter mode."
  value       = module.vpc_sc.dry_run
}
