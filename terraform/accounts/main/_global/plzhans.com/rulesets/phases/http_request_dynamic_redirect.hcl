locals {
  zone = read_terragrunt_config(find_in_parent_folders("zone.hcl")).locals.zone_name

  ruleset = {
    name = "default"
    rules = [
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
      {
        ref         = "console-docs-to-root"
        description = "[console-docs-to-root] console.plzhans.com/docs* 를 plzhans.com/docs* 로 301 - 문서를 콘솔 밑에서 루트 도메인으로 옮겼다. 콘솔 시절 주소가 색인되어 있고 외부 링크도 남아 있어 끊지 않고 넘긴다. 리다이렉트 규칙은 워커 라우팅보다 먼저 돌아서, 이 규칙이 켜지면 console.plzhans.com/docs* Route 는 더 이상 타지 않는다(그 Route 는 확인 후 수동으로 지운다)."
        enabled     = true
        expression  = "(http.host eq \"console.${local.zone}\" and (http.request.uri.path eq \"/docs\" or starts_with(http.request.uri.path, \"/docs/\")))"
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
      {
        ref         = "develop-console-docs-to-root"
        description = "[develop-console-docs-to-root] develop-console.plzhans.com/docs* 를 develop.plzhans.com/docs* 로 301 - console-docs-to-root 의 develop 짝이다. develop 은 색인 대상이 아니라 SEO 상 의미는 없고, 운영과 같은 모양을 유지해 설정 실수가 develop 에서 먼저 드러나게 하려는 것이다."
        enabled     = true
        expression  = "(http.host eq \"develop-console.${local.zone}\" and (http.request.uri.path eq \"/docs\" or starts_with(http.request.uri.path, \"/docs/\")))"
        action      = "redirect"
        action_parameters = {
          from_value = {
            preserve_query_string = true
            status_code           = 301
            target_url = {
              expression = "concat(\"https://develop.${local.zone}\", http.request.uri.path)"
            }
          }
        }
      }
    ]
  }
}
