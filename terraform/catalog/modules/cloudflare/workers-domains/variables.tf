variable "custom_domains" {
  description = "Worker 커스텀 도메인. key = 논리 이름 (여러 존에서 겹치지 않게)"
  type = map(object({
    zone_name   = string
    hostname    = string
    service     = string
    environment = optional(string)
  }))
  default  = {}
  nullable = false
}

variable "routes" {
  description = "Worker 라우트. key = 논리 이름 (여러 존에서 겹치지 않게)"
  type = map(object({
    zone_name = string
    pattern   = string
    script    = string
  }))
  default  = {}
  nullable = false
}

variable "default_tags" {
  description = "Resource Tagging 공통 태그 (cloudflare.hcl 이 넣는다). 비우면 태그를 달지 않는다"
  type        = map(string)
  default     = {}
  nullable    = false
}
