locals {
  zone = read_terragrunt_config(find_in_parent_folders("zone.hcl")).locals.zone_name

  # hansapp API 서버가 포트로 운영 / develop 을 나눈다. 대시보드에서 만든 규칙이라 ref 가 자동 생성 값이다
  ruleset = {
    name = "default"
    rules = [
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
