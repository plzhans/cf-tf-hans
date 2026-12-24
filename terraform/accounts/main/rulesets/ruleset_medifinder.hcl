locals {
  zone = "medifinder.kr"

  # 속도 제한 기준. 정적 파일(경로에 . 포함)과 검증된 봇은 세지 않는다. Free: 10초 / IP / 10초 차단 고정
  requests_per_10s = 20

  # 봇 차단은 ruleset_bots.hcl (모든 존 공통)

  rulesets = {
    ratelimit = {
      description = "속도 제한 (cf-tf-hans)"
    }
  }

  rules = {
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
