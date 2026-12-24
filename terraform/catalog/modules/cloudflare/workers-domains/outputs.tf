output "custom_domain_ids" {
  description = "커스텀 도메인 ID. key = 논리 이름"
  value       = { for k, d in cloudflare_workers_custom_domain.this : k => d.id }
}

output "route_ids" {
  description = "라우트 ID. key = 논리 이름"
  value       = { for k, r in cloudflare_workers_route.this : k => r.id }
}
