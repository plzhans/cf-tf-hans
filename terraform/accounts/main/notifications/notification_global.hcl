# 장애·보안 알림 (모두 Free 플랜에서 쓸 수 있고 비용이 없다. 2026-12-27 API 로 확인)
# 필터를 비우면 계정의 모든 존이 대상. 받을 메일은 account.hcl (spend_alert_emails)
locals {
  account = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals

  policies = {
    ddos = {
      name        = "HTTP DDoS attack"
      description = "HTTP DDoS 공격을 감지하면 알림"
      alert_type  = "dos_attack_l7"
      emails      = local.account.spend_alert_emails
    }
    ssl = {
      name        = "Universal SSL"
      description = "무료 인증서 발급·갱신 실패 등 Universal SSL 이벤트"
      alert_type  = "universal_ssl_event_type"
      emails      = local.account.spend_alert_emails
    }
    security_insights = {
      name        = "Security insights"
      description = "Security Center 가 찾은 보안 설정 문제"
      alert_type  = "security_insights_alert"
      emails      = local.account.spend_alert_emails
    }
    origin = {
      name        = "Passive origin monitoring"
      description = "Cloudflare 가 원본 서버에 닿지 못할 때 (521)"
      alert_type  = "real_origin_monitoring"
      emails      = local.account.spend_alert_emails
    }
  }
}
