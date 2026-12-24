data "cloudflare_zone" "this" {
  for_each = local.zone_names

  filter = {
    name = each.key
  }
}

data "cloudflare_dns_records" "existing" {
  for_each = local.zone_names

  zone_id   = local.zone_ids[each.key]
  max_items = 1000
}

locals {
  zone_names = toset([for r in var.records : r.zone_name])
  zone_ids   = { for z, d in data.cloudflare_zone.this : z => d.zone_id }

  # 같은 name / type 에 레코드가 여러 개(apex TXT 등)라 content 까지 묶어 찾는다
  existing_ids = { for x in flatten([
    for z, d in data.cloudflare_dns_records.existing : [for r in d.result : { key = "${z}|${r.name}|${r.type}|${r.content}", id = r.id }]
  ]) : x.key => x.id... }
  record_keys = { for k, r in var.records : k => "${r.zone_name}|${r.name}|${r.type}|${r.content}" }
}

import {
  for_each = { for k, key in local.record_keys : k => local.existing_ids[key][0] if contains(keys(local.existing_ids), key) }

  to = cloudflare_dns_record.this[each.key]
  id = "${local.zone_ids[var.records[each.key].zone_name]}/${each.value}"
}

resource "cloudflare_dns_record" "this" {
  for_each = var.records

  zone_id = local.zone_ids[each.value.zone_name]
  name    = each.value.name
  type    = each.value.type
  content = each.value.content
  proxied = each.value.proxied
  ttl     = each.value.ttl
  comment = each.value.comment
}
