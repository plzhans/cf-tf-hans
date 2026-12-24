locals {
  app = read_terragrunt_config(find_in_parent_folders("app.hcl")).locals

  ruleset = {
    name        = "default"
    description = "속도 제한 (cf-tf-hans)"
    rules = [
      {
        ref         = "rate_limit_pages"
        description = "미검증 IP 의 페이지(Worker 실행) 요청"
        expression  = "not cf.client.bot and not http.request.uri.path contains \".\""
        action      = "block"
        enabled     = true
        ratelimit = {
          characteristics     = ["ip.src", "cf.colo.id"]
          period              = 10
          requests_per_period = local.app.rate_limit.requests_per_10s
          mitigation_timeout  = 10
        }
      },
    ]
  }
}
