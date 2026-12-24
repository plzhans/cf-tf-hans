data "cloudflare_zone" "this" {
  filter = {
    name = var.zone_name
  }
}

data "cloudflare_rulesets" "existing" {
  zone_id = local.zone_id
}

locals {
  zone_id      = data.cloudflare_zone.this.zone_id
  existing_ids = { for r in data.cloudflare_rulesets.existing.rulesets : r.phase => r.id if r.kind == "zone" }
}

# 대시보드 등에서 이미 만든 entrypoint 룰셋은 새로 만들지 않고 가져온다
import {
  for_each = { for phase, _ in var.rulesets : phase => local.existing_ids[phase] if contains(keys(local.existing_ids), phase) }

  to = cloudflare_ruleset.this[each.key]
  id = "zones/${local.zone_id}/${each.value}"
}

resource "cloudflare_ruleset" "this" {
  for_each = var.rulesets

  zone_id     = local.zone_id
  kind        = "zone"
  phase       = each.key
  name        = each.value.name
  description = each.value.description
  rules       = jsondecode(each.value.rules)
}
