include "root" { path = find_in_parent_folders("root.hcl") }
include "cloudflare" { path = find_in_parent_folders("cloudflare.hcl") }

locals {
  layer = read_terragrunt_config(find_in_parent_folders("zone.hcl")).locals

  # phases/<phase>.hcl 하나가 phase 하나. 파일에 없는 phase 는 건드리지 않는다
  phases = {
    for f in fileset("${get_terragrunt_dir()}/phases", "*.hcl") :
    trimsuffix(f, ".hcl") => read_terragrunt_config("${get_terragrunt_dir()}/phases/${f}").locals.ruleset
  }
}

terraform {
  source = "${find_in_parent_folders("catalog/modules")}//cloudflare/rulesets"
}

inputs = {
  zone_name = local.layer.zone_name
  rulesets = {
    for phase, r in local.phases : phase => {
      name        = r.name
      description = try(r.description, "")
      rules       = jsonencode(r.rules)
    }
  }
}
