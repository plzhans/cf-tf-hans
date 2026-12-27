# 모든 존 공통 봇 관리 설정 (2026-12-25 사용자 결정: AI 크롤러 차단은 Cloudflare 관리형 기능을 쓴다)
# Cloudflare "AI Crawler and Agent access policies". 검증 봇과 비슷한 미검증 봇에 적용되고, 목록은 Cloudflare 가 관리한다.
# AI 검색(aisearch)은 허용: Cloudflare 가 Googlebot·Bingbot·Yeti·YandexBot 도 AI Search 로 분류해 실제 검색엔진이 막혔다
# (2026-12-24~27 Security Events, Google·Microsoft·NAVER ASN). AI 전용 검색 봇은 rulesets/ruleset_bots.hcl 의 UA 목록이 막는다
locals {
  common = {
    ai_training = "block"    # 학습: GPTBot, ClaudeBot, CCBot, Bytespider, Amazonbot, meta-externalagent ...
    aisearch    = "disabled" # 끔(허용). 검색엔진이 같이 걸려서. AI 전용 검색 봇은 UA 규칙으로
    ai_user     = "block"    # AI 에이전트: ChatGPT-User, Claude-User, Perplexity-User, DuckAssistBot ...

    # Bot Fight Mode 는 Free 에서 예외를 줄 수 없어 끈다 (내 API·모니터링까지 막힐 수 있다)
    fight_mode = false
  }

  # 존별 값. 관리형 robots.txt 는 지금 값 그대로 고정 (AI 정책을 바꾸면 provider 가 끄려고 한다)
  zones = {
    "medifinder.kr" = { is_robots_txt_managed = true }
    "plzhans.com"   = { is_robots_txt_managed = false }
  }
}
