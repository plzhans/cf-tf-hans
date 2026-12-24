variable "zone_name" {
  description = "존 이름"
  type        = string
}

variable "custom_domains" {
  description = "Worker 커스텀 도메인. key = 논리 이름"
  type = map(object({
    hostname    = string
    service     = string
    environment = optional(string)
  }))
  default  = {}
  nullable = false
}

variable "routes" {
  description = "Worker 라우트. key = 논리 이름"
  type = map(object({
    pattern = string
    script  = string
  }))
  default  = {}
  nullable = false
}
