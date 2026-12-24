mock_provider "cloudflare" {
  mock_data "cloudflare_zone" {
    defaults = {
      zone_id = "00000000000000000000000000000000"
    }
  }

}

variables {
  zone_name = "example.com"
}

run "one_ruleset_per_phase" {
  command = plan

  variables {
    rulesets = {
      http_config_settings = {
        name  = "default"
        rules = "[{\"ref\":\"a\",\"expression\":\"true\",\"action\":\"set_config\",\"action_parameters\":{\"bic\":false}}]"
      }
      http_request_firewall_custom = {
        name  = "default"
        rules = "[{\"ref\":\"a\",\"expression\":\"true\",\"action\":\"block\"},{\"ref\":\"b\",\"expression\":\"true\",\"action\":\"block\",\"enabled\":false}]"
      }
    }
  }

  assert {
    condition     = length(cloudflare_ruleset.this) == 2
    error_message = "phase 마다 룰셋 하나여야 한다."
  }

  assert {
    condition     = [for r in cloudflare_ruleset.this["http_request_firewall_custom"].rules : r.ref] == ["a", "b"]
    error_message = "규칙 순서가 바뀌었다."
  }
}

run "duplicate_ref_rejected" {
  command = plan

  variables {
    rulesets = {
      http_request_firewall_custom = {
        name  = "default"
        rules = "[{\"ref\":\"a\",\"expression\":\"true\",\"action\":\"block\"},{\"ref\":\"a\",\"expression\":\"true\",\"action\":\"block\"}]"
      }
    }
  }

  expect_failures = [var.rulesets]
}
