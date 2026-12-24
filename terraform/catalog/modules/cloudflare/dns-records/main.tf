data "cloudflare_zone" "this" {
  filter = {
    name = var.zone_name
  }
}

data "cloudflare_dns_records" "existing" {
  zone_id   = local.zone_id
  max_items = 1000
}

locals {
  zone_id = data.cloudflare_zone.this.zone_id

  # 같은 name / type 에 레코드가 여러 개(apex TXT 등)라 content 까지 묶어 찾는다
  existing_ids = { for r in data.cloudflare_dns_records.existing.result : "${r.name}|${r.type}|${r.content}" => r.id... }
  record_keys  = { for k, r in var.records : k => "${r.name}|${r.type}|${r.content}" }
}

import {
  for_each = { for k, key in local.record_keys : k => local.existing_ids[key][0] if contains(keys(local.existing_ids), key) }

  to = cloudflare_dns_record.this[each.key]
  id = "${local.zone_id}/${each.value}"
}

resource "cloudflare_dns_record" "this" {
  for_each = var.records

  zone_id = local.zone_id
  name    = each.value.name
  type    = each.value.type
  content = each.value.content
  proxied = each.value.proxied
  ttl     = each.value.ttl
  comment = each.value.comment
}
