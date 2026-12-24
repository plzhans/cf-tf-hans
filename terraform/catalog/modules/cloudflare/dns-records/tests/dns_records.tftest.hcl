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

run "apex_txt_records_kept_apart" {
  command = plan

  variables {
    records = {
      spf    = { name = "example.com", type = "TXT", content = "\"v=spf1 -all\"" }
      verify = { name = "example.com", type = "TXT", content = "\"google-site-verification=x\"" }
      api    = { name = "api.example.com", type = "A", content = "192.0.2.1", proxied = true }
    }
  }

  assert {
    condition     = length(cloudflare_dns_record.this) == 3
    error_message = "레코드 수가 다르다."
  }

  assert {
    condition     = cloudflare_dns_record.this["api"].ttl == 1 && cloudflare_dns_record.this["api"].proxied
    error_message = "기본값(ttl 자동)과 proxied 가 전달되지 않았다."
  }
}
