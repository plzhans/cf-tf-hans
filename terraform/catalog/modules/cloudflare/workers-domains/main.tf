data "cloudflare_zone" "this" {
  for_each = local.zone_names

  filter = {
    name = each.key
  }
}

data "cloudflare_workers_custom_domains" "existing" {
  for_each = local.zone_names

  account_id = local.account_ids[each.key]
  zone_id    = local.zone_ids[each.key]
}

data "cloudflare_workers_routes" "existing" {
  for_each = local.zone_names

  zone_id = local.zone_ids[each.key]
}

locals {
  zone_names  = toset(concat([for d in var.custom_domains : d.zone_name], [for r in var.routes : r.zone_name]))
  zone_ids    = { for z, d in data.cloudflare_zone.this : z => d.zone_id }
  account_ids = { for z, d in data.cloudflare_zone.this : z => d.account.id }

  existing_domain_ids = merge([for z, d in data.cloudflare_workers_custom_domains.existing : { for x in d.result : x.hostname => x.id }]...)
  existing_route_ids  = merge([for z, d in data.cloudflare_workers_routes.existing : { for x in d.result : "${z}|${x.pattern}" => x.id }]...)
}

import {
  for_each = { for k, d in var.custom_domains : k => local.existing_domain_ids[d.hostname] if contains(keys(local.existing_domain_ids), d.hostname) }

  to = cloudflare_workers_custom_domain.this[each.key]
  id = "${local.account_ids[var.custom_domains[each.key].zone_name]}/${each.value}"
}

import {
  for_each = { for k, r in var.routes : k => local.existing_route_ids["${r.zone_name}|${r.pattern}"] if contains(keys(local.existing_route_ids), "${r.zone_name}|${r.pattern}") }

  to = cloudflare_workers_route.this[each.key]
  id = "${local.zone_ids[var.routes[each.key].zone_name]}/${each.value}"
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
