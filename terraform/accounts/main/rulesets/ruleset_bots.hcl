# 봇 차단 (모든 존 공통, 2026-12-24 사용자 결정). 기본은 허용하고 목록에 있는 것만 막는다.
locals {
  zones = ["medifinder.kr", "plzhans.com"]

  # 봇 차단 예외로 둘 내 API·모니터링 User-Agent (소문자, 부분 일치)
  allowed_user_agents = []

  # 서버끼리 부르는 API·인증 호스트. 앱 백엔드·배치·웹훅이 라이브러리 UA(axios, Java, Go 등)나 빈 UA 로 올 수 있어
  # 스크래퍼 규칙만 건너뛴다 (AI·SEO·사칭 규칙은 그대로 적용)
  api_hosts = [
    "api.plzhans.com", "develop-api.plzhans.com",
    "auth.plzhans.com", "develop-auth.plzhans.com",
  ]

  # ---- 막지 않음 (카테고리 차단·사칭 판단용)
  # 검색엔진. Googlebot·Bingbot 은 AI Crawler 카테고리도 같이 달고 있어 카테고리 차단에서 뺀다.
  # daum 은 Daum 앱 인앱 브라우저(DaumApps)와 겹쳐 "daum/" "daumoa" 로 적는다
  search_engines = ["googlebot", "google-inspectiontool", "bingbot", "yeti", "daum/", "daumoa"]

  # 애드센스 심사·광고 크롤러
  adsense = ["mediapartners-google", "adsbot-google", "google-display-ads-bot"]

  # ---- 차단
  # AI 학습·AI 에이전트는 Cloudflare 관리형 차단(bots/bot_global.hcl)이 막는다.
  # 여기에는 관리형 차단에 맡길 수 없는 것을 둔다:
  # - Exa 는 Search Engine Crawler, meta-webindexer 는 Page Preview 로 분류된다 (2026-12 트래픽의 70% 이상)
  # - AI 전용 검색 봇: 관리형 AI 검색 차단이 Googlebot·Bingbot 까지 막아 허용으로 바꾸고 UA 로 막는다 (2026-12-27).
  #   Applebot 은 2026-12-25 사용자 결정으로 차단 유지
  ai_bots = [
    "exasearchbot", "exauser", "meta-webindexer",
    "oai-searchbot", "claude-searchbot", "perplexitybot", "amzn-searchbot", "keenablebot", "applebot",
    # Epochal (미국 Epochal, Inc.): AI 에이전트용 검색 API 의 크롤러. Cloudflare 분류 AI Search, Oracle Cloud 에서 옴 (2026-12-27 확인)
    "epochal-search", "epochal-user",
  ]

  # SEO 도구 봇 (2026-12 트래픽의 약 16%)
  seo_bots = [
    "ahrefsbot", "ahrefssiteaudit", "semrushbot", "siteauditbot", "mj12bot", "dotbot",
    "dataforseobot", "serankingbacklinksbot", "blexbot", "barkrowler",
  ]

  # 스크래핑 라이브러리
  scrapers = [
    "python-requests", "python-urllib", "aiohttp", "httpx", "scrapy", "curl/", "wget/",
    "go-http-client", "libwww-perl", "node-fetch", "axios/", "java/",
  ]

  # 목록 → Cloudflare 식 'lower(http.user_agent) contains "a" or ...'. Free 는 정규식(matches)을 못 써서 하나씩 잇는다
  ua = { for k, list in {
    ai       = local.ai_bots
    seo      = local.seo_bots
    good     = concat(local.search_engines, local.adsense)
    scrapers = local.scrapers
  } : k => join(" or ", formatlist("lower(http.user_agent) contains \"%s\"", list)) }

  seo_category = "cf.verified_bot_category in {\"Search Engine Optimization\"}"

  except  = length(local.allowed_user_agents) == 0 ? "" : " and not (${join(" or ", formatlist("lower(http.user_agent) contains \"%s\"", local.allowed_user_agents))})"
  not_api = length(local.api_hosts) == 0 ? "" : " and not http.host in {${join(" ", formatlist("\"%s\"", local.api_hosts))}}"

  rulesets = {
    waf = {
      description = "봇 차단 (cf-tf-hans)"
    }
  }

  rules = {
    waf = [
      {
        ref         = "block_ai_bots"
        description = "관리형 차단에 맡길 수 없는 AI 봇 (Exa, meta-webindexer, AI 전용 검색 봇)"
        expression  = "(${local.ua.ai})${local.except}"
        action      = "block"
        enabled     = true
      },
      {
        ref         = "block_seo_bots"
        description = "SEO 도구 봇 (이름 목록 또는 검증 카테고리)"
        expression  = "((${local.ua.seo}) or ${local.seo_category}) and not (${local.ua.good})${local.except}"
        action      = "block"
        enabled     = true
      },
      {
        ref         = "block_fake_search_engines"
        description = "검색엔진·애드센스 사칭 (UA 는 그렇지만 Cloudflare 검증 봇 아님)"
        expression  = "(${local.ua.good}) and not cf.client.bot"
        action      = "block"
        enabled     = true
      },
      {
        ref         = "block_scrapers"
        description = "스크래핑 라이브러리 UA, 빈 UA"
        expression  = "((${local.ua.scrapers}) or http.user_agent eq \"\")${local.except}${local.not_api}"
        action      = "block"
        enabled     = true
      },
    ]
  }
}
