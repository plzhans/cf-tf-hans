variable "account_id" {
  description = "Cloudflare 계정 ID"
  type        = string
}

variable "name" {
  description = "버킷 이름"
  type        = string
}

variable "location" {
  description = "위치 힌트 (apac, enam, weur 등). 만든 뒤에는 바뀌지 않는다"
  type        = string
  default     = null
}
