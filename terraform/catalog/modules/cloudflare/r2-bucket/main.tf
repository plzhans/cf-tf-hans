resource "cloudflare_r2_bucket" "this" {
  account_id = var.account_id
  name       = var.name
  location   = var.location

  # state 버킷이면 지우는 순간 모든 유닛의 state 가 사라진다
  lifecycle {
    prevent_destroy = true
  }
}

module "tags" {
  source = "../resource-tags"

  tags = var.default_tags
  # R2 는 버킷 이름이 resource_id
  resources = length(var.default_tags) == 0 ? {} : {
    bucket = { scope = "accounts", scope_id = var.account_id, type = "r2_bucket", id = cloudflare_r2_bucket.this.name }
  }
}
