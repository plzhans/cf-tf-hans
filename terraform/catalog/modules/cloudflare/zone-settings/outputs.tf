output "setting_ids" {
  description = "관리 중인 setting_id"
  value       = keys(cloudflare_zone_setting.this)
}
