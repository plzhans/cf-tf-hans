include "root" { path = find_in_parent_folders("root.hcl") }
include "cloudflare" { path = find_in_parent_folders("cloudflare.hcl") }
include "rulesets" { path = find_in_parent_folders("rulesets.hcl") }

# 규칙은 이 폴더의 ruleset_<카테고리>.hcl (형식은 terraform/accounts/rulesets.hcl 참고)
locals {
  layer = read_terragrunt_config(find_in_parent_folders("zone.hcl")).locals
}

inputs = {
  zone_name = local.layer.zone_name
}
