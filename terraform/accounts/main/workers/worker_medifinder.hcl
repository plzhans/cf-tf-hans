locals {
  zone = "medifinder.kr"

  custom_domains = {
    web         = { hostname = local.zone, service = "prod-medifinder-web" }
    develop-web = { hostname = "develop.${local.zone}", service = "dev-medifinder-web" }
  }

  routes = {
    sitemap         = { pattern = "${local.zone}/sitemap*", script = "prod-medifinder-sitemap" }
    develop-sitemap = { pattern = "develop.${local.zone}/sitemap*", script = "dev-medifinder-sitemap" }
  }
}
