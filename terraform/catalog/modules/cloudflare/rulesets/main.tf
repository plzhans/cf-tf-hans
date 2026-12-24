data "cloudflare_zone" "this" {
  for_each = local.zone_names

  filter = {
    name = each.key
  }
}

locals {
  zone_names = toset([for r in var.rulesets : r.zone_name])
  zone_ids   = { for z, d in data.cloudflare_zone.this : z => d.zone_id }
}

resource "cloudflare_ruleset" "this" {
  for_each = var.rulesets

  zone_id     = local.zone_ids[each.value.zone_name]
  kind        = "zone"
  phase       = each.value.phase
  name        = each.value.name
  description = each.value.description
  rules       = jsondecode(each.value.rules)
}
