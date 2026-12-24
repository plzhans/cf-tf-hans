import {
  for_each = var.import_existing ? toset(["this"]) : toset([])

  to = cloudflare_r2_bucket.this
  id = "${var.account_id}/${var.name}/default"
}

resource "cloudflare_r2_bucket" "this" {
  account_id = var.account_id
  name       = var.name
  location   = var.location

  # state 버킷이면 지우는 순간 모든 유닛의 state 가 사라진다
  lifecycle {
    prevent_destroy = true
  }
}
