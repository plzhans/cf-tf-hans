include "root" { path = find_in_parent_folders("root.hcl") }
include "cloudflare" { path = find_in_parent_folders("cloudflare.hcl") }

# ruleset_<카테고리>.hcl 을 모두 읽어 존·phase 별 룰셋 하나로 합친다. 카테고리는 앱 단위.
#
# 파일 locals:
#   zone      (필수) 존 이름. 여러 존에 같은 규칙을 걸 때는 zones = [...] (예: ruleset_bots.hcl)
#   rules     (필수) { <phase 키> = [규칙, ...] }. phase 키는 아래 phases 표
#   order     (선택, 기본 50) 같은 존·phase 안에서 파일 순서. 같으면 파일 이름 순
#   rulesets  (선택) { <phase 키> = { name, description } }. 존·phase 마다 한 파일에만. name 기본 "default"
#
# 어느 파일에도 없는 존·phase 는 건드리지 않는다. 한 존·phase 의 규칙을 모든 파일에서 지우면 그 룰셋은 destroy 된다.
# state 주소는 "<존>/<phase>"
locals {
  phases = {
    waf       = "http_request_firewall_custom"
    ratelimit = "http_ratelimit"
    redirect  = "http_request_dynamic_redirect"
    transform = "http_response_headers_transform"
    cache     = "http_request_cache_settings"
    config    = "http_config_settings"
    origin    = "http_request_origin"
  }

  dir = get_terragrunt_dir()

  raw = { for f in fileset(local.dir, "ruleset_*.hcl") : f => read_terragrunt_config("${local.dir}/${f}").locals }

  files = {
    for f, v in local.raw : f => merge({ order = 50, rulesets = {} }, v, { zones = try(v.zones, [v.zone]) })
  }

  # order(3자리) + 파일 이름 순
  sorted = [for k in sort([for f, v in local.files : format("%03d|%s", v.order, f)]) : split("|", k)[1]]

  # 쓰인 (존, phase 키). 표에 없는 키는 local.phases[k] 에서 오류가 난다
  used = distinct(flatten([for f in local.sorted : [for z in local.files[f].zones : [for k in keys(local.files[f].rules) : { zone = z, key = k }]]]))

  rulesets = {
    for u in local.used : "${u.zone}/${local.phases[u.key]}" => {
      zone_name   = u.zone
      phase       = local.phases[u.key]
      name        = concat([for f in local.sorted : local.files[f].rulesets[u.key].name if contains(local.files[f].zones, u.zone) && can(local.files[f].rulesets[u.key].name)], ["default"])[0]
      description = concat([for f in local.sorted : local.files[f].rulesets[u.key].description if contains(local.files[f].zones, u.zone) && can(local.files[f].rulesets[u.key].description)], [""])[0]
      rules       = jsonencode(flatten([for f in local.sorted : lookup(local.files[f].rules, u.key, []) if contains(local.files[f].zones, u.zone)]))
    }
  }
}

terraform {
  source = "${find_in_parent_folders("catalog/modules")}//cloudflare/rulesets"
}

inputs = {
  rulesets = local.rulesets
}
