data "cloudflare_zone" "this" {
  for_each = var.zones

  filter = {
    name = each.key
  }
}

# 존마다 하나씩 항상 있는 설정이라 import 한다 (state 에 이미 있으면 아무 일도 안 한다)
import {
  for_each = var.zones

  to = cloudflare_bot_management.this[each.key]
  id = data.cloudflare_zone.this[each.key].zone_id
}

# 넣은 항목만 바꾼다. AI 정책을 바꾸면 provider 가 관리형 robots.txt 를 끄려고 해서 is_robots_txt_managed 는 지금 값을 적어 고정한다.
# ai_bots_protection 은 예전 방식이라 Cloudflare 가 무시한다 (2026-12-25 확인: 넣어도 disabled 로 돌아옴). 대신 행동별 정책을 쓴다
resource "cloudflare_bot_management" "this" {
  for_each = var.zones

  zone_id               = data.cloudflare_zone.this[each.key].zone_id
  ai_training           = each.value.ai_training
  aisearch              = each.value.aisearch
  ai_user               = each.value.ai_user
  fight_mode            = each.value.fight_mode
  is_robots_txt_managed = each.value.is_robots_txt_managed
}
