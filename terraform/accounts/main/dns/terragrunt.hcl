include "root" { path = find_in_parent_folders("root.hcl") }
include "cloudflare" { path = find_in_parent_folders("cloudflare.hcl") }

# dns_<카테고리>.hcl 을 모두 읽는다. 파일 locals: zone, records = { <이름> = { name, type, content, proxied?, ttl?, comment? } }
# state 주소는 "<카테고리>.<이름>" (예: hansapp.api)
locals {
  dir   = get_terragrunt_dir()
  files = { for f in fileset(local.dir, "dns_*.hcl") : trimsuffix(trimprefix(f, "dns_"), ".hcl") => read_terragrunt_config("${local.dir}/${f}").locals }
}

terraform {
  source = "${find_in_parent_folders("catalog/modules")}//cloudflare/dns-records"
}

inputs = {
  records = merge([
    for c, v in local.files : { for k, r in v.records : "${c}.${k}" => merge(r, { zone_name = v.zone }) }
  ]...)
}
