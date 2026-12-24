variable "zone_name" {
  description = "존 이름"
  type        = string
}

variable "settings" {
  description = "존 설정. key = setting_id (ssl, ipv6 등), value = 값"
  type        = map(string)
  default     = {}
  nullable    = false
}
