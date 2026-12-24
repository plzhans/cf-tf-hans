variable "records" {
  description = "DNS 레코드. key = 논리 이름 (여러 존에서 겹치지 않게). name 은 FQDN"
  type = map(object({
    zone_name = string
    name      = string
    type      = string
    content   = string
    proxied   = optional(bool, false)
    # 1 = 자동
    ttl     = optional(number, 1)
    comment = optional(string)
  }))
  default  = {}
  nullable = false
}
