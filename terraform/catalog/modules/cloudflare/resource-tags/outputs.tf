output "tags" {
  description = "리소스별로 단 태그. key = 입력 key"
  value       = { for k, r in var.resources : k => merge(var.tags, r.tags) }
}
