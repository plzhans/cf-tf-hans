variable "zone_name" {
  description = "존 이름"
  type        = string
}

variable "records" {
  description = "DNS 레코드. key = 논리 이름. name 은 FQDN"
  type = map(object({
    name    = string
    type    = string
    content = string
    proxied = optional(bool, false)
    # 1 = 자동
    ttl     = optional(number, 1)
    comment = optional(string)
  }))
  default  = {}
  nullable = false
}
