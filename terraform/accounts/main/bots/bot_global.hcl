# 모든 존 공통 봇 관리 설정 (2026-12-25 사용자 결정: AI 크롤러 차단은 Cloudflare 관리형 기능을 쓴다)
# Cloudflare "AI Crawler and Agent access policies". 검증 봇과 비슷한 미검증 봇에 적용되고, 목록은 Cloudflare 가 관리한다.
# 기준: 사이트로 유입을 만드는 봇은 허용, 유입 없이 가져가기만 하는 봇은 차단 (2026-12-27 사용자 결정)
# AI 학습만 막는다. AI 검색·AI 에이전트는 허용. AI 검색 차단은 Googlebot·Bingbot·Yeti·YandexBot 까지 막았다
# (2026-12-24~27 Security Events, Google·Microsoft·NAVER ASN)
locals {
  common = {
    ai_training = "block"    # 학습: GPTBot, ClaudeBot, CCBot, Bytespider, Amazonbot, meta-externalagent ...
    aisearch    = "disabled" # 끔(허용). 답변에 출처 링크가 붙어 유입이 생긴다. 검색엔진도 이 분류에 걸렸다
    ai_user     = "disabled" # 끔(허용). AI 에이전트는 사용자 요청으로 페이지를 가져간다 (2026-12-27 사용자 결정)

    # Bot Fight Mode 는 Free 에서 예외를 줄 수 없어 끈다 (내 API·모니터링까지 막힐 수 있다)
    fight_mode = false
  }

  # 존별 값. 관리형 robots.txt 는 지금 값 그대로 고정 (AI 정책을 바꾸면 provider 가 끄려고 한다)
  zones = {
    "medifinder.kr" = { is_robots_txt_managed = true }
    "plzhans.com"   = { is_robots_txt_managed = false }
  }
}
