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
    api       = { name = "api.${local.zone}", type = "A", content = "<MEDIFINDER_API_IP>" }
    local     = { name = "local.${local.zone}", type = "A", content = "127.0.0.1" }
    local-api = { name = "local-api.${local.zone}", type = "A", content = "127.0.0.1" }
    google-site-verification = {
      name    = local.zone
      type    = "TXT"
      content = "\"google-site-verification=RH8BHpL8Bv1s2nlciPc9D5I3ld-8lbMx8kJBRpSLOuQ\""
      ttl     = 3600
    }
  }
}
