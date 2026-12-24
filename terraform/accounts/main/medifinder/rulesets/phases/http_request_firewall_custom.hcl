locals {
  app = read_terragrunt_config(find_in_parent_folders("app.hcl")).locals

  ua = "lower(http.user_agent)"

  # Exa 는 검색엔진 크롤러(ExaSearchBot) / AI Assistant(ExaUser) 로,
  # meta-webindexer 는 Page Preview 로 분류돼 카테고리로는 안 걸린다 (2026-12 트래픽의 90% 이상)
  blocked_bots = [
    "exasearchbot", "exauser", "meta-webindexer", "meta-externalagent",
    "gptbot", "oai-searchbot", "claudebot", "claude-searchbot", "anthropic-ai",
    "ccbot", "perplexitybot", "bytespider", "amazonbot", "amzn-searchbot", "cohere-ai", "diffbot",
    "ahrefsbot", "ahrefssiteaudit", "semrushbot", "siteauditbot", "mj12bot", "dotbot",
    "dataforseobot", "serankingbacklinksbot", "blexbot", "barkrowler",
  ]

  # Googlebot / Bingbot 도 AI Crawler 카테고리를 같이 달고 있어 카테고리 차단에서 뺀다
  search_engines = ["googlebot", "bingbot", "yeti", "daum"]

  scrapers = [
    "python-requests", "python-urllib", "aiohttp", "httpx", "scrapy", "curl/", "wget/",
    "go-http-client", "libwww-perl", "node-fetch", "axios/", "java/",
  ]

  any_of = { for k, list in {
    blocked  = local.blocked_bots
    search   = local.search_engines
    scrapers = local.scrapers
    allowed  = local.app.allowed_user_agents
  } : k => join(" or ", [for s in list : "${local.ua} contains \"${s}\""]) }

  not_allowed = length(local.app.allowed_user_agents) == 0 ? "" : " and not (${local.any_of.allowed})"

  ruleset = {
    name        = "default"
    description = "봇 차단 (cf-tf-hans)"
    rules = [
      {
        ref         = "block_ai_seo_bots"
        description = "AI 학습·AI 검색·SEO 봇"
        expression  = "((${local.any_of.blocked}) or (cf.verified_bot_category in {\"AI Crawler\" \"AI Search\" \"Search Engine Optimization\"} and not (${local.any_of.search})))${local.not_allowed}"
        action      = "block"
        enabled     = true
      },
      {
        ref         = "block_fake_search_engines"
        description = "검색엔진 사칭 (UA 는 검색엔진, 검증된 봇 아님)"
        expression  = "(${local.any_of.search}) and not cf.client.bot"
        action      = "block"
        enabled     = true
      },
      {
        ref         = "block_scrapers"
        description = "스크래핑 라이브러리 UA, 빈 UA"
        expression  = "((${local.any_of.scrapers}) or http.user_agent eq \"\")${local.not_allowed}"
        action      = "block"
        enabled     = true
      },
    ]
  }
}
