# 룰셋 유닛 공용 설정. 유닛 폴더의 ruleset_<카테고리>.hcl 을 모두 읽어 phase 별 룰셋으로 합친다.
# 카테고리는 앱 단위 (hansapp, landing, medifinder, telegram-exporter ...).
#
# 파일 locals:
#   rules     (필수) { <phase 키> = [규칙, ...] }. phase 키는 아래 phases 표
#   order     (선택, 기본 50) 같은 phase 안에서 파일 순서. 같으면 파일 이름 순
#   rulesets  (선택) { <phase 키> = { name, description } }. phase 마다 한 파일에만 둔다. name 기본 "default"
#
# 어느 파일에도 없는 phase 는 건드리지 않는다. 한 phase 의 규칙을 모든 파일에서 지우면 그 룰셋은 destroy 된다.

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

  files = {
    for f in fileset(local.dir, "ruleset_*.hcl") : f => merge(
      { order = 50, rulesets = {} },
      read_terragrunt_config("${local.dir}/${f}").locals,
    )
  }

  # order(3자리) + 파일 이름 순
  sorted = [for k in sort([for f, v in local.files : format("%03d|%s", v.order, f)]) : split("|", k)[1]]

  # 쓰인 phase 키. 표에 없는 키는 local.phases[k] 에서 오류가 난다
  used = distinct(flatten([for f in local.sorted : keys(local.files[f].rules)]))

  rulesets = {
    for k in local.used : local.phases[k] => {
      name        = concat([for f in local.sorted : local.files[f].rulesets[k].name if can(local.files[f].rulesets[k].name)], ["default"])[0]
      description = concat([for f in local.sorted : local.files[f].rulesets[k].description if can(local.files[f].rulesets[k].description)], [""])[0]
      rules       = jsonencode(flatten([for f in local.sorted : lookup(local.files[f].rules, k, [])]))
    }
  }
}

terraform {
  source = "${find_in_parent_folders("catalog/modules")}//cloudflare/rulesets"
}

inputs = {
  rulesets = local.rulesets
}
