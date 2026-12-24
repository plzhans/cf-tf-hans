# provider 에 지출 정책 리소스가 없어(cloudflare/terraform-provider-cloudflare#7473) terraform_data + local-exec 로 관리한다.
# - 만들 때: 같은 이름이 있으면 고치고 없으면 만든다 (spend_policy.py upsert)
# - 값이 바뀌면 replace: 지웠다가 다시 만든다 (몇 초 동안 정책이 없다)
# - 코드에서 빼면: 지운다
# - 대시보드에서 바꾸거나 지운 것(drift)은 check 경고로만 알린다. 되돌리려면 apply -replace
locals {
  script = "${path.module}/spend_policy.py"

  desired = { for k, p in var.policies : k => join("|", [
    p.product, tostring(p.threshold_cents), p.action, tostring(p.enabled), coalesce(p.email, "")
  ]) }
}

data "external" "live" {
  program = ["python3", local.script, "read"]
  query   = { account_id = var.account_id }
}

resource "terraform_data" "this" {
  for_each = var.policies

  input = {
    account_id = var.account_id
    name       = each.value.name
    # destroy 때는 path.module 을 못 쓰고 terragrunt 캐시 경로도 바뀔 수 있어 스크립트 본문을 state 에 둔다 (비밀값 없음)
    script = sensitive(file(local.script)) # plan 에 본문이 길게 찍히지 않게
  }

  # desired 에 메일 주소가 있어 plan 에 안 찍히게 sensitive (공개 CI 로그)
  triggers_replace = sensitive({
    account_id = var.account_id
    name       = each.value.name
    desired    = local.desired[each.key]
  })

  provisioner "local-exec" {
    command = "python3 \"${local.script}\" upsert"
    environment = {
      SP_ACCOUNT_ID      = var.account_id
      SP_NAME            = each.value.name
      SP_PRODUCT         = each.value.product
      SP_THRESHOLD_CENTS = tostring(each.value.threshold_cents)
      SP_ACTION          = each.value.action
      SP_ENABLED         = tostring(each.value.enabled)
      SP_EMAIL           = coalesce(each.value.email, "")
    }
  }

  provisioner "local-exec" {
    when    = destroy
    command = "python3 -c \"$SP_SCRIPT\" delete"
    environment = {
      SP_SCRIPT     = self.input.script
      SP_ACCOUNT_ID = self.input.account_id
      SP_NAME       = self.input.name
    }
  }
}

check "drift" {
  assert {
    condition = alltrue([for k, p in var.policies :
    lookup(data.external.live.result, p.name, "") == local.desired[k]])
    # 값(메일 주소 포함)은 공개 CI 로그에 찍지 않고 이름만 보여 준다
    error_message = "Cloudflare 의 지출 정책이 코드와 다르다: ${join(", ", [for k, p in var.policies : p.name if lookup(data.external.live.result, p.name, "") != local.desired[k]])}. 처음 만들기 전이면 정상. 아니면 apply -replace='terraform_data.this[\"<key>\"]'"
  }
}
