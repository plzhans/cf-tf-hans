locals {
  # 바꾸면 lock 파일 재생성
  provider_version = "5.30.0"
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOT
provider "cloudflare" {}
EOT
}

generate "versions" {
  path      = "versions_override.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOT
terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "${local.provider_version}"
    }
  }
}
EOT
}
