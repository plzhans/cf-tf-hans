variable "tags" {
  description = "모든 대상에 다는 공통 태그 (root 의 default_tags)"
  type        = map(string)
  default     = {}
  nullable    = false
}

variable "resources" {
  description = "태그를 달 리소스. scope = zones|accounts, scope_id = 존 또는 계정 ID, type = Resource Tagging 의 resource_type, tags = 이 리소스에만 더할 태그"
  type = map(object({
    scope    = string
    scope_id = string
    type     = string
    id       = string
    tags     = optional(map(string), {})
  }))
  default  = {}
  nullable = false

  validation {
    condition     = alltrue([for r in values(var.resources) : contains(["zones", "accounts"], r.scope)])
    error_message = "scope 는 zones 또는 accounts."
  }
}
