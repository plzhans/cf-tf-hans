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
    auth            = { hostname = "auth.${local.zone}", service = "prod-hansapp-auth" }
    develop-auth    = { hostname = "develop-auth.${local.zone}", service = "dev-hansapp-auth" }
    console         = { hostname = "console.${local.zone}", service = "prod-hansapp-web" }
    develop-console = { hostname = "develop-console.${local.zone}", service = "dev-hansapp-web" }
  }

  routes = {
    docs             = { pattern = "${local.zone}/docs", script = "prod-hansapp-docs" }
    docs-sub         = { pattern = "${local.zone}/docs/*", script = "prod-hansapp-docs" }
    develop-docs     = { pattern = "develop.${local.zone}/docs", script = "dev-hansapp-docs" }
    develop-docs-sub = { pattern = "develop.${local.zone}/docs/*", script = "dev-hansapp-docs" }
    sitemap          = { pattern = "console.${local.zone}/sitemap-auto*", script = "prod-hansapp-web-sitemap" }
    develop-sitemap  = { pattern = "develop-console.${local.zone}/sitemap-auto*", script = "dev-hansapp-web-sitemap" }
  }
}
