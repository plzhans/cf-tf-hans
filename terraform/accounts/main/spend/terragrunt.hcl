include "root" { path = find_in_parent_folders("root.hcl") }

# spend_<카테고리>.hcl 을 모두 읽는다. 파일 locals: policies = { <이름> = { name, product, threshold_cents, action, email } }
# state 주소는 "<카테고리>.<이름>". cloudflare provider 는 안 쓴다 (REST API 훅, 모듈 README)
locals {
  account = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
  dir     = get_terragrunt_dir()
  files   = { for f in fileset(local.dir, "spend_*.hcl") : trimsuffix(trimprefix(f, "spend_"), ".hcl") => read_terragrunt_config("${local.dir}/${f}").locals }
}

terraform {
  source = "${find_in_parent_folders("catalog/modules")}//cloudflare/spend-policies"
}

inputs = {
  account_id = local.account.cloudflare_account_id
  policies   = merge([for c, v in local.files : { for k, p in v.policies : "${c}.${k}" => p }]...)
}
