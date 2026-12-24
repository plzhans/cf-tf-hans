data "cloudflare_zone" "this" {
  for_each = local.zone_names

  filter = {
    name = each.key
  }
}

locals {
  zone_names = toset([for s in var.settings : s.zone_name])
  zone_ids   = { for z, d in data.cloudflare_zone.this : z => d.zone_id }
}

# 존 설정은 항상 있으므로 전부 가져온다
import {
  for_each = var.settings

  to = cloudflare_zone_setting.this[each.key]
  id = "${local.zone_ids[each.value.zone_name]}/${each.value.setting_id}"
}

resource "cloudflare_zone_setting" "this" {
  for_each = var.settings

  zone_id    = local.zone_ids[each.value.zone_name]
  setting_id = each.value.setting_id
  value      = each.value.value
}
