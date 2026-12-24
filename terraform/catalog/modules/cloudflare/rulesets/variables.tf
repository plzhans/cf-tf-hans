variable "rulesets" {
  description = "존·phase 별 entrypoint 룰셋. key = 논리 이름 (보통 \"<존>/<phase>\"). rules 는 phase 마다 모양이 달라 JSON 문자열로 받는다"
  type = map(object({
    zone_name   = string
    phase       = string
    name        = string
    description = optional(string, "")
    rules       = string
  }))
  default  = {}
  nullable = false

  validation {
    condition     = length(distinct([for r in var.rulesets : "${r.zone_name}/${r.phase}"])) == length(var.rulesets)
    error_message = "한 존의 phase 마다 룰셋은 하나여야 한다."
  }

  validation {
    condition     = alltrue([for r in var.rulesets : can(tolist(jsondecode(r.rules)))])
    error_message = "rules 는 규칙 목록의 JSON 이어야 한다."
  }

  validation {
    condition     = alltrue([for r in var.rulesets : length(distinct([for x in jsondecode(r.rules) : x.ref])) == length(jsondecode(r.rules))])
    error_message = "한 룰셋 안에서 ref 는 겹치면 안 된다."
  }
}
