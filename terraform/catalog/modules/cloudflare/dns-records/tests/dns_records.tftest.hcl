mock_provider "cloudflare" {
  mock_data "cloudflare_zone" {
    defaults = {
      zone_id = "00000000000000000000000000000000"
    }
  }
}

run "records_across_zones" {
  command = plan

  variables {
    records = {
      "a.spf"    = { zone_name = "example.com", name = "example.com", type = "TXT", content = "\"v=spf1 -all\"" }
      "a.verify" = { zone_name = "example.com", name = "example.com", type = "TXT", content = "\"google-site-verification=x\"" }
      "b.api"    = { zone_name = "example.org", name = "api.example.org", type = "A", content = "192.0.2.1", proxied = true }
    }
  }

  assert {
    condition     = length(cloudflare_dns_record.this) == 3
    error_message = "레코드 수가 다르다."
  }

  assert {
    condition     = length(data.cloudflare_zone.this) == 2
    error_message = "존마다 한 번씩 조회해야 한다."
  }

  assert {
    condition     = cloudflare_dns_record.this["b.api"].ttl == 1 && cloudflare_dns_record.this["b.api"].proxied
    error_message = "기본값(ttl 자동)과 proxied 가 전달되지 않았다."
  }
}
