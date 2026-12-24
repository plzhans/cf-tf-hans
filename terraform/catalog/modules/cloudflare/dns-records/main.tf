data "cloudflare_zone" "this" {
  for_each = local.zone_names

  filter = {
    name = each.key
  }
}

locals {
  zone_names = toset([for r in var.records : r.zone_name])
  zone_ids   = { for z, d in data.cloudflare_zone.this : z => d.zone_id }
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
