include "root" { path = find_in_parent_folders("root.hcl") }
include "cloudflare" { path = find_in_parent_folders("cloudflare.hcl") }

# setting_<카테고리>.hcl 을 모두 읽는다. 파일 locals: zone, settings = { <setting_id> = 값 }
# 존 설정은 존 전체에 걸리므로 한 존은 한 파일에만 둔다 (plzhans.com 은 setting_global.hcl). state 주소는 "<존>/<setting_id>"
locals {
  dir   = get_terragrunt_dir()
  files = { for f in fileset(local.dir, "setting_*.hcl") : f => read_terragrunt_config("${local.dir}/${f}").locals }
  zones = [for f, v in local.files : v.zone]
}

terraform {
  source = "${find_in_parent_folders("catalog/modules")}//cloudflare/zone-settings"
}

inputs = {
  settings = length(distinct(local.zones)) == length(local.zones) ? merge([
    for f, v in local.files : { for k, val in v.settings : "${v.zone}/${k}" => { zone_name = v.zone, setting_id = k, value = val } }
  ]...) : file("한 존의 설정은 setting_*.hcl 한 파일에만 둔다")
}
