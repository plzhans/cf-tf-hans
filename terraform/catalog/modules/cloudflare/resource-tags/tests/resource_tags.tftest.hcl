variables {
  tags = { managed-by = "terraform" }
  resources = {
    rec = { scope = "zones", scope_id = "z1", type = "dns_record", id = "r1", tags = { category = "hansapp" } }
  }
}

run "merges_common_and_resource_tags" {
  command = plan

  assert {
    condition     = output.tags["rec"] == tomap({ managed-by = "terraform", category = "hansapp" })
    error_message = "공통 태그와 리소스 태그가 합쳐져야 한다"
  }
}

run "bad_scope_rejected" {
  command = plan

  variables {
    resources = { x = { scope = "zone", scope_id = "z1", type = "zone", id = "z1" } }
  }

  expect_failures = [var.resources]
}
