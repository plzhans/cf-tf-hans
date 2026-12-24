output "zone_ids" {
  description = "존 이름 => 존 ID"
  value       = local.zone_ids
}

output "ruleset_ids" {
  description = "룰셋 ID. key = 입력 key"
  value       = { for k, r in cloudflare_ruleset.this : k => r.id }
}
