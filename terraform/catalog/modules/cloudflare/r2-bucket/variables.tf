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

variable "import_existing" {
  description = "이미 있는 버킷을 가져온다"
  type        = bool
  default     = false
  nullable    = false
}
