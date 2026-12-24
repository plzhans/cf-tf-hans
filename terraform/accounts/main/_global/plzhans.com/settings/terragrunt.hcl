include "root" { path = find_in_parent_folders("root.hcl") }
include "cloudflare" { path = find_in_parent_folders("cloudflare.hcl") }

locals {
  layer = read_terragrunt_config(find_in_parent_folders("zone.hcl")).locals
  zone  = local.layer.zone_name
}

terraform {
  source = "${find_in_parent_folders("catalog/modules")}//cloudflare/zone-settings"
}

inputs = {
  zone_name = local.zone

  settings = {
    always_use_https    = "on"
    ipv6                = "on"
    replace_insecure_js = "on"
    ssl                 = "strict"
  }
}
