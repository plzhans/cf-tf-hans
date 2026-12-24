include "root" { path = find_in_parent_folders("root.hcl") }
include "cloudflare" { path = find_in_parent_folders("cloudflare.hcl") }

locals {
  account = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
}

terraform {
  source = "${find_in_parent_folders("catalog/modules")}//cloudflare/r2-bucket"
}

# 버킷은 scripts/create-state-bucket.sh 가 먼저 만든다 (state 를 둘 곳이 없어서). 여기서는 가져와 관리만
inputs = {
  account_id      = local.account.cloudflare_account_id
  name            = local.account.state_bucket
  location        = "apac"
  import_existing = true
}
