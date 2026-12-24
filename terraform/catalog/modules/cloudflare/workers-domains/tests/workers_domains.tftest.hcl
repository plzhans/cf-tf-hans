mock_provider "cloudflare" {
  mock_data "cloudflare_zone" {
    defaults = {
      zone_id = "00000000000000000000000000000000"
      account = { id = "ffffffffffffffffffffffffffffffff" }
    }
  }


}

run "domains_and_routes" {
  command = plan

  variables {
    zone_name      = "example.com"
    custom_domains = { web = { hostname = "example.com", service = "web" } }
    routes         = { docs = { pattern = "example.com/docs*", script = "docs" } }
  }

  assert {
    condition     = cloudflare_workers_custom_domain.this["web"].account_id == "ffffffffffffffffffffffffffffffff"
    error_message = "account_id 를 존에서 가져오지 못했다."
  }

  assert {
    condition     = cloudflare_workers_route.this["docs"].script == "docs"
    error_message = "라우트 script 가 다르다."
  }
}
