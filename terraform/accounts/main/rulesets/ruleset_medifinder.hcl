locals {
  zone = "medifinder.kr"

  # 봇 차단 예외로 둘 내 API·모니터링 User-Agent (소문자, 부분 일치)
  allowed_user_agents = []

  # 속도 제한 기준. 정적 파일(경로에 . 포함)과 검증된 봇은 세지 않는다. Free: 10초 / IP / 10초 차단 고정
  requests_per_10s = 20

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

  # 목록 → Cloudflare 식 '(lower(http.user_agent) contains "a" or ... contains "b")'. Free 는 정규식(matches)을 못 써서 하나씩 잇는다
  blocked_ua  = join(" or ", formatlist("lower(http.user_agent) contains \"%s\"", local.blocked_bots))
  search_ua   = join(" or ", formatlist("lower(http.user_agent) contains \"%s\"", local.search_engines))
  scrapers_ua = join(" or ", formatlist("lower(http.user_agent) contains \"%s\"", local.scrapers))

  # 예외 UA 가 있을 때만 1·3번 규칙 끝에 ' and not (...)' 를 붙인다
  except_allowed = length(local.allowed_user_agents) == 0 ? "" : " and not (${join(" or ", formatlist("lower(http.user_agent) contains \"%s\"", local.allowed_user_agents))})"

  rulesets = {
    waf = {
      description = "봇 차단 (cf-tf-hans)"
    }
    ratelimit = {
      description = "속도 제한 (cf-tf-hans)"
    }
  }

  rules = {
    waf = [
      {
        ref         = "block_ai_seo_bots"
        description = "AI 학습·AI 검색·SEO 봇"
        expression  = "((${local.blocked_ua}) or (cf.verified_bot_category in {\"AI Crawler\" \"AI Search\" \"Search Engine Optimization\"} and not (${local.search_ua})))${local.except_allowed}"
        action      = "block"
        enabled     = true
      },
      {
        ref         = "block_fake_search_engines"
        description = "검색엔진 사칭 (UA 는 검색엔진, 검증된 봇 아님)"
        expression  = "(${local.search_ua}) and not cf.client.bot"
        action      = "block"
        enabled     = true
      },
      {
        ref         = "block_scrapers"
        description = "스크래핑 라이브러리 UA, 빈 UA"
        expression  = "((${local.scrapers_ua}) or http.user_agent eq \"\")${local.except_allowed}"
        action      = "block"
        enabled     = true
      },
    ]
    ratelimit = [
      {
        ref         = "rate_limit_pages"
        description = "미검증 IP 의 페이지(Worker 실행) 요청"
        expression  = "not cf.client.bot and not http.request.uri.path contains \".\""
        action      = "block"
        enabled     = true
        ratelimit = {
          characteristics     = ["ip.src", "cf.colo.id"]
          period              = 10
          requests_per_period = local.requests_per_10s
          mitigation_timeout  = 10
        }
      },
    ]
    redirect = [
      {
        ref         = "force-https"
        description = "[force-https] 평문 HTTP 요청을 같은 주소의 HTTPS 로 301 - http://medifinder.kr/ 이 리다이렉트 없이 200 을 주고 있었다(SEO 감사에서 발견). 대시보드의 SSL/TLS > Edge Certificates > Always Use HTTPS 토글과 같은 일을 하지만, 레포에 남겨 두려고 규칙으로 건다. 둘 다 켜도 충돌하지 않는다."
        enabled     = true
        expression  = "(not ssl)"
        action      = "redirect"
        action_parameters = {
          from_value = {
            preserve_query_string = true
            status_code           = 301
            target_url = {
              expression = "concat(\"https://\", http.host, http.request.uri.path)"
            }
          }
        }
      },
      {
        ref         = "www-to-apex"
        description = "[www-to-apex] www.medifinder.kr 을 medifinder.kr(비-www)로 301 - canonical·hreflang·sitemap 이 전부 비-www 기준이라 도메인을 하나로 모은다. dns/www-cname.json 이 먼저 있어야 동작한다(그 전에는 www 가 아예 안 뜬다)."
        enabled     = true
        expression  = "(http.host eq \"www.${local.zone}\")"
        action      = "redirect"
        action_parameters = {
          from_value = {
            preserve_query_string = true
            status_code           = 301
            target_url = {
              expression = "concat(\"https://${local.zone}\", http.request.uri.path)"
            }
          }
        }
      },
    ]
    config = [
      {
        ref         = "robots-txt-bic-off"
        description = "[robots-txt-bic-off] robots.txt 만 Browser Integrity Check 예외 - Python urllib 등 기본 UA 로 robots.txt 를 읽는 컴플라이언스 크롤러가 403 을 받으면 사이트 전체를 크롤링 금지로 오판한다. robots.txt 외 나머지 경로는 그대로 보호된다."
        enabled     = true
        expression  = "(http.host eq \"${local.zone}\" or http.host eq \"www.${local.zone}\") and (http.request.uri.path eq \"/robots.txt\")"
        action      = "set_config"
        action_parameters = {
          bic = false
        }
      },
    ]
  }
}
