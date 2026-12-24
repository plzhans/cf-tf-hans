# 모든 존 공통 봇 관리 설정 (2026-12-25 사용자 결정: AI 크롤러 차단은 Cloudflare 관리형 기능을 쓴다)
locals {
  common = {
    # Cloudflare 가 관리하는 AI 크롤러·스크래퍼 목록을 차단한다. 검색엔진(Googlebot 등)은 대상이 아니다
    ai_bots_protection = "block"

    # Bot Fight Mode 는 Free 에서 예외를 줄 수 없어 끈다 (내 API·모니터링까지 막힐 수 있다)
    fight_mode = false
  }

  # 존별 값. 관리형 robots.txt 는 지금 값 그대로 고정 (ai_bots_protection 을 바꾸면 provider 가 끄려고 한다)
  zones = {
    "medifinder.kr" = { is_robots_txt_managed = true, ai_training = "disallow" }
    "plzhans.com"   = { is_robots_txt_managed = false, ai_training = "disabled" }
  }
}
