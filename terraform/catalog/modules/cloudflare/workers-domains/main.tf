data "cloudflare_zone" "this" {
  for_each = local.zone_names

  filter = {
    name = each.key
  }
}

locals {
  zone_names  = toset(concat([for d in var.custom_domains : d.zone_name], [for r in var.routes : r.zone_name]))
  zone_ids    = { for z, d in data.cloudflare_zone.this : z => d.zone_id }
  account_ids = { for z, d in data.cloudflare_zone.this : z => d.account.id }
}

# Worker 코드와 설정은 각 앱 저장소의 wrangler 가 배포한다. 여기서는 주소 연결만
resource "cloudflare_workers_custom_domain" "this" {
  for_each = var.custom_domains

  account_id  = local.account_ids[each.value.zone_name]
  zone_id     = local.zone_ids[each.value.zone_name]
  hostname    = each.value.hostname
  service     = each.value.service
  environment = each.value.environment
}

resource "cloudflare_workers_route" "this" {
  for_each = var.routes

  zone_id = local.zone_ids[each.value.zone_name]
  pattern = each.value.pattern
  script  = each.value.script
}
