locals {
  zone = "medifinder.kr"

  # 봇 차단 예외로 둘 내 API·모니터링 User-Agent (소문자, 부분 일치)
  allowed_user_agents = []

  # 속도 제한 기준. 정적 파일(경로에 . 포함)과 검증된 봇은 세지 않는다. Free: 10초 / IP / 10초 차단 고정
  requests_per_10s = 20

  # ---- 허용 (2026-12-24 사용자 결정: 검색엔진과 애드센스만 들이고 나머지 봇은 막는다)
  # 검색엔진. Google-InspectionTool = Search Console URL 검사. daum 은 Daum 앱 인앱 브라우저(DaumApps)와 겹쳐 "daum/" "daumoa" 로 적는다
  search_engines = ["googlebot", "google-inspectiontool", "bingbot", "yeti", "daum/", "daumoa"]

  # 애드센스 심사·광고 크롤러
  adsense = ["mediapartners-google", "adsbot-google", "google-display-ads-bot"]

  # 링크 미리보기 (메신저·SNS 에 주소를 붙였을 때)
  link_previews = ["facebookexternalhit", "kakaotalk-scrap", "twitterbot", "slackbot", "discordbot", "telegrambot", "linkedinbot", "whatsapp"]

  # ---- 차단
  # 봇 UA 에 흔한 낱말. cubot 은 휴대폰 제조사(Cubot) 라 뺀다
  bot_words = ["bot", "crawl", "spider", "scrap", "slurp"]
  not_bots  = ["cubot"]

  # 위 낱말이 없는 봇 (AI 에이전트·사용자 대리 요청 포함)
  named_bots = [
    "exauser", "meta-webindexer", "meta-externalagent", "anthropic-ai", "cohere-ai",
    "chatgpt-user", "perplexity-user", "mistralai-user", "ahrefssiteaudit", "barkrowler",
  ]

  # 스크래핑 라이브러리
  scrapers = [
    "python-requests", "python-urllib", "aiohttp", "httpx", "curl/", "wget/",
    "go-http-client", "libwww-perl", "node-fetch", "axios/", "java/", "okhttp", "headlesschrome",
  ]

  # 목록 → Cloudflare 식 'lower(http.user_agent) contains "a" or ...'. Free 는 정규식(matches)을 못 써서 하나씩 잇는다
  ua = { for k, list in {
    allowed_bots = concat(local.search_engines, local.adsense, local.link_previews, local.allowed_user_agents)
    exempt       = concat(local.link_previews, local.allowed_user_agents, local.not_bots)
    bot_like     = concat(local.bot_words, local.named_bots, local.search_engines, local.adsense)
    scrapers     = local.scrapers
  } : k => join(" or ", formatlist("lower(http.user_agent) contains \"%s\"", list)) }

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
        ref         = "block_verified_bots"
        description = "Cloudflare 검증 봇 중 검색엔진·애드센스·링크 미리보기가 아닌 것 (AI, SEO, 모니터링 등)"
        expression  = "cf.client.bot and not (${local.ua.allowed_bots})"
        action      = "block"
        enabled     = true
      },
      {
        ref         = "block_unverified_bots"
        description = "검증 안 된 봇 UA. 검색엔진·애드센스 이름을 단 사칭도 여기서 막힌다"
        expression  = "not cf.client.bot and (${local.ua.bot_like}) and not (${local.ua.exempt})"
        action      = "block"
        enabled     = true
      },
      {
        ref         = "block_scrapers"
        description = "스크래핑 라이브러리 UA, 빈 UA"
        expression  = "((${local.ua.scrapers}) or http.user_agent eq \"\")${local.except_allowed}"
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
