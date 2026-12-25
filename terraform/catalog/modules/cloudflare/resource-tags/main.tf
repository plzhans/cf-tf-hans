# Resource Tagging 은 provider 에 리소스가 없다. terraform_data + REST API 훅 (spend-policies 와 같은 방식)
# 태그나 대상이 바뀌면 replace: 옛 태그를 지우고(DELETE) 새로 단다(PUT)
locals {
  script = "${path.module}/resource_tags.py"
}

resource "terraform_data" "this" {
  for_each = var.resources

  input = {
    scope    = each.value.scope
    scope_id = each.value.scope_id
    type     = each.value.type
    id       = each.value.id
    # destroy 때는 path.module 을 못 쓴다. plan 에 본문이 찍히지 않게 sensitive
    script = sensitive(file(local.script))
  }

  triggers_replace = {
    scope    = each.value.scope
    scope_id = each.value.scope_id
    type     = each.value.type
    id       = each.value.id
    tags     = jsonencode(merge(var.tags, each.value.tags))
  }

  provisioner "local-exec" {
    command = "python3 \"${local.script}\" put"
    environment = {
      RT_SCOPE    = each.value.scope
      RT_SCOPE_ID = each.value.scope_id
      RT_TYPE     = each.value.type
      RT_ID       = each.value.id
      RT_TAGS     = jsonencode(merge(var.tags, each.value.tags))
    }
  }

  provisioner "local-exec" {
    when    = destroy
    command = "python3 -c \"$RT_SCRIPT\" delete"
    environment = {
      RT_SCRIPT   = self.input.script
      RT_SCOPE    = self.input.scope
      RT_SCOPE_ID = self.input.scope_id
      RT_TYPE     = self.input.type
      RT_ID       = self.input.id
    }
  }
}
