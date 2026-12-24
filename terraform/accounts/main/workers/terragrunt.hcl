include "root" { path = find_in_parent_folders("root.hcl") }
include "cloudflare" { path = find_in_parent_folders("cloudflare.hcl") }

# worker_<카테고리>.hcl 을 모두 읽는다. 파일 locals: zone, custom_domains = { <이름> = { hostname, service, environment? } },
# routes = { <이름> = { pattern, script } } (둘 다 선택). state 주소는 "<카테고리>.<이름>"
locals {
  dir   = get_terragrunt_dir()
  files = { for f in fileset(local.dir, "worker_*.hcl") : trimsuffix(trimprefix(f, "worker_"), ".hcl") => read_terragrunt_config("${local.dir}/${f}").locals }
}

terraform {
  source = "${find_in_parent_folders("catalog/modules")}//cloudflare/workers-domains"
}

inputs = {
  custom_domains = merge([
    for c, v in local.files : { for k, d in try(v.custom_domains, {}) : "${c}.${k}" => merge(d, { zone_name = v.zone }) }
  ]...)
  routes = merge([
    for c, v in local.files : { for k, r in try(v.routes, {}) : "${c}.${k}" => merge(r, { zone_name = v.zone }) }
  ]...)
}
