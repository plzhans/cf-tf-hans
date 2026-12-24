locals {
  # hansapp: console 문서 이전 리다이렉트, API 서버 포트(운영 7443 / develop 8443)
  # origin 규칙은 대시보드에서 만들어 ref 가 자동 생성 값이다

  zone = read_terragrunt_config(find_in_parent_folders("zone.hcl")).locals.zone_name

  rules = {
    redirect = [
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
      },
    ]
    origin = [
      {
        ref         = "4b53705aa3824cc7bb876ff6f838303a"
        description = "production-hansapp-api -> 7443"
        enabled     = true
        expression  = "(http.host eq \"api.${local.zone}\")"
        action      = "route"
        action_parameters = {
          origin = {
            port = 7443
          }
        }
      },
      {
        ref         = "c0d39013e7c34dbf8239220106be39fd"
        description = "develop-hansapp-api -> 8443"
        enabled     = true
        expression  = "(http.host eq \"develop-api.${local.zone}\")"
        action      = "route"
        action_parameters = {
          origin = {
            port = 8443
          }
        }
      },
    ]
  }
}
