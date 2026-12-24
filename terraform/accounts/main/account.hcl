locals {
  cloudflare_account_id = get_env("CLOUDFLARE_ACCOUNT_ID")

  # 바꾸면 기존 state 를 못 찾는다
  state_bucket = coalesce(get_env("STATE_BUCKET", ""), "cf-tf-hans-tfstate")

  # 지출 정책 (2026-12-24 사용자 결정: 초과 요금이 생기면 바로 차단). provider 에 리소스가 없어
  # spend/ 유닛이 REST API 훅(terraform_data)으로 만든다. key = state 주소. Workers Paid 기본료($5)를 뺀 초과 요금 기준, 단위 센트
  #   action: usage_block = Workers·Durable Objects 실행을 멈춤 (계정 전체), notification = 메일만
  spend_policies = [
    { key = "workers_block", name = "Workers overage block", product = "workers", threshold_cents = 1, action = "usage_block" },
  ]

  # 예산 알림 (notifications/notification_billing.hcl). 이번 달 총 지출이 각 금액(달러)에 닿을 때마다 메일. 차단은 하지 않는다.
  # 지출 정책(차단)이 먼저 걸려야 정상이고, 이건 그게 안 될 때를 대비한 두 번째 경보 (2026-12-25 사용자 결정: 둘 다 받는다)
  spend_budget_alert_dollars = ["6", "10", "20", "50", "100"]

  # 지출 정책·예산 알림 메일. 주소는 저장소에 남기지 않고 .env 의 SPEND_ALERT_EMAILS 에서 받는다 (여러 개면 쉼표로)
  spend_alert_emails = compact([for e in split(",", get_env("SPEND_ALERT_EMAILS", "")) : trimspace(e)])
}
