data "cloudflare_zone" "this" {
  filter = {
    name = var.zone_name
  }
}

locals {
  zone_id = data.cloudflare_zone.this.zone_id
}

# 존 설정은 항상 있으므로 전부 가져온다
import {
  for_each = var.settings

  to = cloudflare_zone_setting.this[each.key]
  id = "${local.zone_id}/${each.key}"
}

resource "cloudflare_zone_setting" "this" {
  for_each = var.settings

  zone_id    = local.zone_id
  setting_id = each.key
  value      = each.value
}
