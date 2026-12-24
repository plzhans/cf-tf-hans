# 대시보드나 Cloudflare 가 이미 만든 정책은 import_id 를 적어 가져온다 (state 에 있으면 아무 일도 안 한다)
import {
  for_each = { for k, p in var.policies : k => p.import_id if p.import_id != null }

  to = cloudflare_notification_policy.this[each.key]
  id = "${var.account_id}/${each.value}"
}

resource "cloudflare_notification_policy" "this" {
  for_each = var.policies

  account_id  = var.account_id
  name        = each.value.name
  description = each.value.description
  alert_type  = each.value.alert_type
  enabled     = each.value.enabled
  filters     = each.value.filters

  mechanisms = {
    email = [for e in each.value.emails : { id = e }]
  }
}
