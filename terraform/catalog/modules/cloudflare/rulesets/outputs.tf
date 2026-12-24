output "zone_id" {
  description = "존 ID"
  value       = local.zone_id
}

output "ruleset_ids" {
  description = "phase 별 룰셋 ID"
  value       = { for phase, r in cloudflare_ruleset.this : phase => r.id }
}
