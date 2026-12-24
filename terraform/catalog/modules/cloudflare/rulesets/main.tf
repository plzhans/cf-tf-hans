data "cloudflare_zone" "this" {
  for_each = local.zone_names

  filter = {
    name = each.key
  }
}

data "cloudflare_rulesets" "existing" {
  for_each = local.zone_names

  zone_id = local.zone_ids[each.key]
}

locals {
  zone_names = toset([for r in var.rulesets : r.zone_name])
  zone_ids   = { for z, d in data.cloudflare_zone.this : z => d.zone_id }

  # key = "<존>/<phase>"
  existing_ids = merge([
    for z, d in data.cloudflare_rulesets.existing : { for r in d.rulesets : "${z}/${r.phase}" => r.id if r.kind == "zone" }
  ]...)
}

# 대시보드 등에서 이미 만든 entrypoint 룰셋은 새로 만들지 않고 가져온다
import {
  for_each = { for k, r in var.rulesets : k => local.existing_ids["${r.zone_name}/${r.phase}"] if contains(keys(local.existing_ids), "${r.zone_name}/${r.phase}") }

  to = cloudflare_ruleset.this[each.key]
  id = "zones/${local.zone_ids[var.rulesets[each.key].zone_name]}/${each.value}"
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
