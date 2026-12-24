include "root" { path = find_in_parent_folders("root.hcl") }
include "cloudflare" { path = find_in_parent_folders("cloudflare.hcl") }

# notification_<카테고리>.hcl 을 모두 읽는다. 파일 locals: policies = { <이름> = { name, alert_type, filters, emails, ... } }
# state 주소는 "<카테고리>.<이름>"
locals {
  account = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
  dir     = get_terragrunt_dir()
  files   = { for f in fileset(local.dir, "notification_*.hcl") : trimsuffix(trimprefix(f, "notification_"), ".hcl") => read_terragrunt_config("${local.dir}/${f}").locals }
}

terraform {
  source = "${find_in_parent_folders("catalog/modules")}//cloudflare/notification-policies"
}

inputs = {
  account_id = local.account.cloudflare_account_id
  policies   = merge([for c, v in local.files : { for k, p in v.policies : "${c}.${k}" => p }]...)
}
