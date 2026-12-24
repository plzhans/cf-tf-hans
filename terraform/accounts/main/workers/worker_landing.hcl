locals {
  # plzhans.com 랜딩 (코드: ~/projects/hans/hans-blog/landing)
  zone = "plzhans.com"

  custom_domains = {
    landing         = { hostname = local.zone, service = "plzhans-landing" }
    develop-landing = { hostname = "develop.${local.zone}", service = "dev-plzhans-landing" }
  }
}
