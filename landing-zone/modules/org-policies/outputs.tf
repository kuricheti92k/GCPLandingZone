output "enforced_policies" {
  description = "All constraints managed by this module."
  value = concat(
    keys(google_org_policy_policy.boolean),
    keys(google_org_policy_policy.deny_all),
    keys(google_org_policy_policy.allow),
    keys(google_org_policy_policy.deny),
  )
}
