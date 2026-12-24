include "root" { path = find_in_parent_folders("root.hcl") }
include "cloudflare" { path = find_in_parent_folders("cloudflare.hcl") }

locals {
  layer = read_terragrunt_config(find_in_parent_folders("app.hcl")).locals
  zone  = local.layer.zone_name
}

terraform {
  source = "${find_in_parent_folders("catalog/modules")}//cloudflare/workers-domains"
}

inputs = {
  zone_name = local.zone

  custom_domains = {
    web         = { hostname = local.zone, service = "prod-medifinder-web" }
    develop-web = { hostname = "develop.${local.zone}", service = "dev-medifinder-web" }
  }

  routes = {
    sitemap         = { pattern = "${local.zone}/sitemap*", script = "prod-medifinder-sitemap" }
    develop-sitemap = { pattern = "develop.${local.zone}/sitemap*", script = "dev-medifinder-sitemap" }
  }
}
