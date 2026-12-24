variable "account_id" {
  description = "Cloudflare 계정 ID"
  type        = string
}

variable "policies" {
  description = "지출 정책. key = 논리 이름 (state 주소). name 은 Cloudflare 에서 정책을 찾는 기준이라 계정 안에서 겹치면 안 된다"
  type = map(object({
    name            = string
    product         = string # workers | durable_objects
    threshold_cents = number # 이번 결제 주기 지출(센트). 0 보다 커야 한다
    action          = string # usage_block | notification
    enabled         = optional(bool, true)
    email           = optional(string) # 한 주소만 받는다 (API 제약). notification 이면 필수
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([for p in var.policies :
      contains(["workers", "durable_objects"], p.product) &&
      contains(["usage_block", "notification"], p.action) &&
      p.threshold_cents >= 1 && floor(p.threshold_cents) == p.threshold_cents &&
      (p.action != "notification" || try(length(p.email) > 0, false))
    ])
    error_message = "product 는 workers|durable_objects, action 은 usage_block|notification, threshold_cents 는 1 이상의 정수, notification 이면 email 이 필요하다."
  }

  validation {
    condition     = length(distinct([for p in var.policies : p.name])) == length(var.policies)
    error_message = "name 이 겹친다."
  }

  validation {
    condition = alltrue([for prod in distinct([for p in var.policies : p.product]) :
    length([for p in var.policies : p if p.product == prod && p.action == "usage_block" && p.enabled]) <= 1])
    error_message = "product 하나에 켜진 usage_block 정책은 하나만 둘 수 있다 (Cloudflare 제약)."
  }
}
