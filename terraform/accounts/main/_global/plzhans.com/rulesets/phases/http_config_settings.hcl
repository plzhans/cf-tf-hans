locals {
  zone = read_terragrunt_config(find_in_parent_folders("zone.hcl")).locals.zone_name

  ruleset = {
    name = "default"
    rules = [
      {
        ref         = "robots-txt-bic-off"
        description = "[robots-txt-bic-off] robots.txt만 Browser Integrity Check 예외 - Python urllib 등 기본 UA로 robots.txt를 읽는 컴플라이언스 크롤러가 403을 받아 사이트 전체를 크롤링 금지로 오판하는 문제(SEO 감사에서 발견) 수정. robots.txt 외 나머지 경로는 그대로 보호됨."
        enabled     = true
        expression  = "(http.host eq \"blog.${local.zone}\" or http.host eq \"${local.zone}\") and (http.request.uri.path eq \"/robots.txt\")"
        action      = "set_config"
        action_parameters = {
          bic = false
        }
      }
    ]
  }
}
