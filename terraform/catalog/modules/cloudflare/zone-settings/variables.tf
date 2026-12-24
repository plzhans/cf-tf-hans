variable "settings" {
  description = "존 설정. key = 논리 이름 (보통 \"<존>/<setting_id>\")"
  type = map(object({
    zone_name  = string
    setting_id = string
    value      = string
  }))
  default  = {}
  nullable = false

  validation {
    condition     = length(distinct([for s in var.settings : "${s.zone_name}/${s.setting_id}"])) == length(var.settings)
    error_message = "한 존의 같은 설정을 두 번 넣으면 안 된다."
  }
}
