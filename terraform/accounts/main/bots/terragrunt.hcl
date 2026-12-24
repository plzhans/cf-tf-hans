include "root" { path = find_in_parent_folders("root.hcl") }
include "cloudflare" { path = find_in_parent_folders("cloudflare.hcl") }

# bot_<카테고리>.hcl 을 모두 읽는다. 파일 locals:
#   common (선택) 파일의 모든 존에 넣을 값
#   zones  (필수) { <존> = { 존별 값 } }
# 값: ai_bots_protection, fight_mode, is_robots_txt_managed, ai_training. 존 하나는 한 파일에만. state 주소는 존 이름
locals {
  dir   = get_terragrunt_dir()
  files = { for f in fileset(local.dir, "bot_*.hcl") : f => read_terragrunt_config("${local.dir}/${f}").locals }
}

terraform {
  source = "${find_in_parent_folders("catalog/modules")}//cloudflare/bot-management"
}

inputs = {
  zones = merge([
    for f, v in local.files : { for z, o in v.zones : z => merge(try(v.common, {}), o) }
  ]...)
}
