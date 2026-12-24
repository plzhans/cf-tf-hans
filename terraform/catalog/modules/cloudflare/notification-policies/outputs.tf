output "policy_ids" {
  description = "알림 정책 ID. key = 입력 key"
  value       = { for k, p in cloudflare_notification_policy.this : k => p.id }
}
