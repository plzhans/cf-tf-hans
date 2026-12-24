output "record_ids" {
  description = "레코드 ID. key = 논리 이름"
  value       = { for k, r in cloudflare_dns_record.this : k => r.id }
}
