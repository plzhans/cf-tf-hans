variable "account_id" {
  description = "Cloudflare 계정 ID"
  type        = string
}

variable "policies" {
  description = "알림 정책. key = 논리 이름. filters 는 알림 종류마다 다르다 (예: billing_budget_alert 는 total_spend_dollars)"
  type = map(object({
    name        = string
    description = optional(string)
    alert_type  = string
    enabled     = optional(bool, true)
    filters     = optional(map(list(string)))
    emails      = list(string)
    import_id   = optional(string)
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for p in var.policies : length(p.emails) > 0 && alltrue([for e in p.emails : length(e) > 0])])
    error_message = "받을 메일이 비어 있다 (.env 의 SPEND_ALERT_EMAILS 확인)."
  }
}

variable "default_tags" {
  description = "Resource Tagging 공통 태그 (cloudflare.hcl 이 넣는다). 비우면 태그를 달지 않는다"
  type        = map(string)
  default     = {}
  nullable    = false
}
