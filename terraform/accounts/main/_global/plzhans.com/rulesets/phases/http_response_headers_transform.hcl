locals {
  zone = read_terragrunt_config(find_in_parent_folders("zone.hcl")).locals.zone_name

  ruleset = {
    name = "default"
    rules = [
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
      }
    ]
  }
}
