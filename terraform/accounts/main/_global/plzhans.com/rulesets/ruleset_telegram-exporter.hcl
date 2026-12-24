locals {
  # telegram-exporter.plzhans.com (GitHub Pages). 캐시 룰셋 이름은 예전 그대로 둔다

  zone = read_terragrunt_config(find_in_parent_folders("zone.hcl")).locals.zone_name

  rulesets = {
    cache = {
      name        = "blog.plzhans.com cache rules (terraform managed)"
      description = "blog.plzhans.com 정적 자산 캐시 기간 설정. terraform/caching/variables.tf의 cache_immutable_*, cache_static_*로 관리"
    }
  }

  rules = {
    cache = [
      {
        ref         = "telegram-exporter-html-pages"
        description = "[telegram-exporter-html-pages] HTML 페이지(확장자 없는 clean URL)를 엣지에서 10분 캐싱 - Cloudflare 기본값은 HTML 미캐시라 매 요청이 origin(GitHub Pages)까지 왕복한다(cf-cache-status: DYNAMIC). 랜딩 15개 언어판(/ , /en-us/ …)과 앱 셸(/run/)이 대상. 경로 접두사가 아니라 확장자 유무로 판별해 에셋과 절대 안 겹치게 함. edge_ttl 은 origin 의 Cache-Control 을 따르지 않고 600초로 직접 고정 - origin 이 바뀌어도 의도한 수명이 안 흔들린다. 릴리스 뒤에는 deploy.yml 이 캐시를 퍼지하므로 곧바로 새 판이 보인다 - 퍼지가 없으면 최대 10분간 이전 문서가 나갔다."
        enabled     = true
        expression  = "(http.host eq \"telegram-exporter.${local.zone}\") and (http.request.uri.path.extension eq \"\")"
        action      = "set_cache_settings"
        action_parameters = {
          browser_ttl = {
            default = 600
            mode    = "override_origin"
          }
          cache = true
          edge_ttl = {
            default = 600
            mode    = "override_origin"
          }
        }
      },
      {
        ref         = "telegram-exporter-immutable"
        description = "[telegram-exporter-immutable] 내용이 바뀌면 이름도 바뀌는(해시 붙은) 번들. Vite 가 /assets/ 와 /run/assets/ 아래에 index-CPKCG8bi.css 처럼 찍는다 - 같은 URL 이 다른 내용을 담는 일이 없으므로 1년을 걸어도 상해가 없다. **analytics.js 만 뺀다**: 그 파일은 HTML 이 이름을 알아야 해서 일부러 해시를 안 붙였고(landing/vite.config.ts 의 ANALYTICS_FILE), 여기에 걸리면 측정 ID 를 바꾸거나 애널리틱스를 꺼도 1년간 옛 파일이 남는다. 이름이 고정된 나머지(shot-*.webp · og.png · favicon.svg)는 static 규칙이 따로 받는다 - 그쪽은 같은 이름으로 내용이 바뀔 수 있어 엣지와 브라우저에 다른 수명을 준다."
        enabled     = true
        expression  = "(http.host eq \"telegram-exporter.${local.zone}\") and (http.request.uri.path wildcard \"/assets/*\" or http.request.uri.path wildcard \"/run/assets/*\") and not (http.request.uri.path eq \"/assets/analytics.js\")"
        action      = "set_cache_settings"
        action_parameters = {
          browser_ttl = {
            default = 31536000
            mode    = "override_origin"
          }
          cache = true
          edge_ttl = {
            default = 31536000
            mode    = "override_origin"
          }
        }
      },
      {
        ref         = "telegram-exporter-static"
        description = "[telegram-exporter-static] 이름이 고정된 자산 - 스크린샷(shot-*.webp/png) · og.png · favicon.svg. 해시가 없어 같은 URL 이 다른 내용을 담을 수 있다(실제로 스크린샷을 같은 이름으로 다시 찍은 적이 있다). **엣지와 브라우저에 다른 수명을 준다.** 배포 뒤 퍼지(deploy.yml)가 지울 수 있는 것은 엣지뿐이라 그쪽은 30일을 줘도 새 판이 곧바로 반영되지만, 브라우저 캐시에는 퍼지가 닿지 못해서 길게 잡으면 다시 온 사람이 그 기간 내내 옛 그림을 본다 - 그래서 브라우저는 하루로 묶는다. 해시가 붙은 번들은 이 규칙이 아니라 immutable 로 간다."
        enabled     = true
        expression  = "(http.host eq \"telegram-exporter.${local.zone}\") and (http.request.uri.path wildcard \"/shot-*\" or http.request.uri.path wildcard \"/en/shot-*\" or http.request.uri.path eq \"/og.png\" or http.request.uri.path eq \"/favicon.svg\")"
        action      = "set_cache_settings"
        action_parameters = {
          browser_ttl = {
            default = 86400
            mode    = "override_origin"
          }
          cache = true
          edge_ttl = {
            default = 2592000
            mode    = "override_origin"
          }
        }
      },
    ]
    transform = [
      {
        ref         = "security-headers-telegram-exporter"
        description = "[security-headers-telegram-exporter] telegram-exporter.plzhans.com - meta 로는 못 거는 헤더만 채운다"
        enabled     = true
        expression  = "(http.host eq \"telegram-exporter.${local.zone}\")"
        action      = "rewrite"
        action_parameters = {
          headers = {
            Content-Security-Policy = {
              operation = "set"
              value     = "frame-ancestors 'none'"
            }
            Cross-Origin-Opener-Policy = {
              operation = "set"
              value     = "same-origin"
            }
            Permissions-Policy = {
              operation = "set"
              value     = "camera=(), microphone=(), geolocation=(), interest-cohort=()"
            }
            Referrer-Policy = {
              operation = "set"
              value     = "no-referrer"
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
              value     = "DENY"
            }
          }
        }
      },
    ]
  }
}
