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

# AWS provider 의 default_tags 처럼 모든 유닛에 같은 태그를 넘긴다 (Resource Tagging, resource-tags 모듈)
# 태그를 지원하는 모듈만 받는다: dns_record, zone_ruleset, alerting_policy, r2_bucket, worker_route
inputs = {
  default_tags = {
    managed-by = "terraform"
    repo       = "cf-tf-hans"
    unit       = basename(get_terragrunt_dir())
  }
}
