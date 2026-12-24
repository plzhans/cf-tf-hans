include "root" { path = find_in_parent_folders("root.hcl") }
include "cloudflare" { path = find_in_parent_folders("cloudflare.hcl") }

locals {
  layer = read_terragrunt_config(find_in_parent_folders("app.hcl")).locals
  zone  = local.layer.zone_name
}

terraform {
  source = "${find_in_parent_folders("catalog/modules")}//cloudflare/dns-records"
}

inputs = {
  zone_name = local.zone

  records = {
    api           = { name = "api.${local.zone}", type = "A", content = "<HANSAPP_SERVER_IP>", proxied = true }
    develop-api   = { name = "develop-api.${local.zone}", type = "A", content = "<HANSAPP_SERVER_IP>", proxied = true }
    admin         = { name = "admin.${local.zone}", type = "A", content = "<HANSAPP_PRIVATE_IP>" }
    develop-admin = { name = "develop-admin.${local.zone}", type = "A", content = "<HANSAPP_SERVER_IP>" }
    batch = {
      name    = "batch.${local.zone}"
      type    = "A"
      content = "<HANSAPP_PRIVATE_IP>"
      comment = "hansapp-batch. nginx 가 TLS 를 끝내고 127.0.0.1:3002 로 넘긴다. admin 과 같은 곳"
    }
    develop-batch = {
      name    = "develop-batch.${local.zone}"
      type    = "A"
      content = "<HANSAPP_SERVER_IP>"
      comment = "hansapp-batch(develop). nginx 가 127.0.0.1:3012 로 넘긴다. develop-admin 과 같은 곳"
    }
    local       = { name = "local.${local.zone}", type = "A", content = "127.0.0.1" }
    local-admin = { name = "local-admin.${local.zone}", type = "A", content = "127.0.0.1" }
    local-api   = { name = "local-api.${local.zone}", type = "A", content = "127.0.0.1" }
    local-auth  = { name = "local-auth.${local.zone}", type = "A", content = "127.0.0.1" }
    docs-api    = { name = "docs-api.${local.zone}", type = "CNAME", content = "plzhans.github.io" }
  }
}
