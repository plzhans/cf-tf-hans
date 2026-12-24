locals {
  # plzhans.com 랜딩과 blog.plzhans.com (둘 다 hans-blog 저장소)

  zone = read_terragrunt_config(find_in_parent_folders("zone.hcl")).locals.zone_name

  # redirect 등 phase 안에서 다른 파일보다 앞에 둔다
  order = 10

  rules = {
    redirect = [
      {
        ref         = "www-to-apex"
        description = "[www-to-apex] www.plzhans.com을 plzhans.com(비-www)으로 301 리다이렉트 - canonical/OG/JSON-LD가 전부 비-www 기준이라 도메인 통일"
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
    transform = [
      {
        ref         = "security-headers"
        description = "[security-headers] blog.plzhans.com, plzhans.com 응답에 보안 헤더 강제 세팅"
        enabled     = true
        expression  = "(http.host eq \"blog.${local.zone}\") or (http.host eq \"${local.zone}\")"
        action      = "rewrite"
        action_parameters = {
          headers = {
            Referrer-Policy = {
              operation = "set"
              value     = "strict-origin-when-cross-origin"
            }
            Strict-Transport-Security = {
              operation = "set"
              value     = "max-age=31536000; includeSubDomains"
            }
            X-Content-Type-Options = {
              operation = "set"
              value     = "nosniff"
            }
            X-Frame-Options = {
              operation = "set"
              value     = "SAMEORIGIN"
            }
          }
        }
      },
    ]
    config = [
      {
        ref         = "robots-txt-bic-off"
        description = "[robots-txt-bic-off] robots.txt만 Browser Integrity Check 예외 - Python urllib 등 기본 UA로 robots.txt를 읽는 컴플라이언스 크롤러가 403을 받아 사이트 전체를 크롤링 금지로 오판하는 문제(SEO 감사에서 발견) 수정. robots.txt 외 나머지 경로는 그대로 보호됨."
        enabled     = true
        expression  = "(http.host eq \"blog.${local.zone}\" or http.host eq \"${local.zone}\") and (http.request.uri.path eq \"/robots.txt\")"
        action      = "set_config"
        action_parameters = {
          bic = false
        }
      },
    ]
  }
}
