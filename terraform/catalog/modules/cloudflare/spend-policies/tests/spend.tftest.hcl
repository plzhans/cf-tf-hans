# API 는 부르지 않는다: external 은 mock, terraform_data 는 plan 만 (provisioner 는 apply 때만 돈다)
mock_provider "external" {
  mock_data "external" {
    defaults = {
      result = {}
    }
  }
}

variables {
  account_id = "00000000000000000000000000000000"
}

run "plan_one_block_policy" {
  command = plan

  # Cloudflare 에 이미 같은 값이 있는 상태 (check "drift" 통과)
  override_data {
    target = data.external.live
    values = {
      result = { "Workers overage block" = "workers|1|usage_block|true|ops@example.com" }
    }
  }

  variables {
    policies = {
      "billing.workers_block" = {
        name            = "Workers overage block"
        product         = "workers"
        threshold_cents = 1
        action          = "usage_block"
        email           = "ops@example.com"
      }
    }
  }

  assert {
    condition     = terraform_data.this["billing.workers_block"].triggers_replace.desired == "workers|1|usage_block|true|ops@example.com"
    error_message = "desired 문자열이 다르다"
  }
}

run "two_block_policies_per_product_rejected" {
  command = plan

  variables {
    policies = {
      a = { name = "a", product = "workers", threshold_cents = 1, action = "usage_block" }
      b = { name = "b", product = "workers", threshold_cents = 2, action = "usage_block" }
    }
  }

  expect_failures = [var.policies]
}

run "notification_needs_email" {
  command = plan

  variables {
    policies = {
      a = { name = "a", product = "workers", threshold_cents = 100, action = "notification" }
    }
  }

  expect_failures = [var.policies]
}
