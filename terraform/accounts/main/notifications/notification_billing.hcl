# 결제 알림. 금액과 받을 메일은 account.hcl (spend_budget_alert_dollars, spend_alert_emails)
locals {
  account = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals

  policies = {
    # Cloudflare 가 2026-12-24 자동으로 만든 기본 예산 알림을 가져와 관리한다
    budget = {
      name        = "Default budget alert (auto-created)"
      description = "Default budget alert policy automatically created by Cloudflare"
      alert_type  = "billing_budget_alert"
      filters     = { total_spend_dollars = local.account.spend_budget_alert_dollars }
      emails      = local.account.spend_alert_emails
      import_id   = "3c4fbf5b8e0841ea863ba14dabbb70c6"
    }
  }
}
