output "zone_ids" {
  description = "존 이름 => 존 ID"
  value       = { for z, d in data.cloudflare_zone.this : z => d.zone_id }
}
