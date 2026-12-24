# 지출 정책 (차단). 기준은 account.hcl 의 spend_policies, 메일은 spend_alert_emails 의 첫 주소 (API 가 정책당 한 주소만 받는다)
locals {
  account = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals

  policies = { for p in local.account.spend_policies : p.key => {
    name            = p.name
    product         = p.product
    threshold_cents = p.threshold_cents
    action          = p.action
    email           = try(local.account.spend_alert_emails[0], null)
  } }
}
