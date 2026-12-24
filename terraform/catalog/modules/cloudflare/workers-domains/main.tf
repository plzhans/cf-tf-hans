data "cloudflare_zone" "this" {
  filter = {
    name = var.zone_name
  }
}

data "cloudflare_workers_custom_domains" "existing" {
  account_id = local.account_id
  zone_id    = local.zone_id
}

data "cloudflare_workers_routes" "existing" {
  zone_id = local.zone_id
}

locals {
  zone_id    = data.cloudflare_zone.this.zone_id
  account_id = data.cloudflare_zone.this.account.id

  existing_domain_ids = { for d in data.cloudflare_workers_custom_domains.existing.result : d.hostname => d.id }
  existing_route_ids  = { for r in data.cloudflare_workers_routes.existing.result : r.pattern => r.id }
}

import {
  for_each = { for k, d in var.custom_domains : k => local.existing_domain_ids[d.hostname] if contains(keys(local.existing_domain_ids), d.hostname) }

  to = cloudflare_workers_custom_domain.this[each.key]
  id = "${local.account_id}/${each.value}"
}

import {
  for_each = { for k, r in var.routes : k => local.existing_route_ids[r.pattern] if contains(keys(local.existing_route_ids), r.pattern) }

  to = cloudflare_workers_route.this[each.key]
  id = "${local.zone_id}/${each.value}"
}

# Worker 코드와 설정은 각 앱 저장소의 wrangler 가 배포한다. 여기서는 주소 연결만
resource "cloudflare_workers_custom_domain" "this" {
  for_each = var.custom_domains

  account_id  = local.account_id
  zone_id     = local.zone_id
  hostname    = each.value.hostname
  service     = each.value.service
  environment = each.value.environment
}

resource "cloudflare_workers_route" "this" {
  for_each = var.routes

  zone_id = local.zone_id
  pattern = each.value.pattern
  script  = each.value.script
}
