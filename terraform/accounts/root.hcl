locals {
  account = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
}

# state 는 R2 (S3 호환). vpn-infra 와 버킷이 달라 key 가 겹치지 않는다
# R2 키는 AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY 환경 변수로만 받는다 (backend.tf 에 남기지 않음)
remote_state {
  backend = "s3"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }

  config = {
    bucket = local.account.state_bucket
    key    = "${path_relative_to_include()}/terraform.tfstate"
    region = "auto"

    endpoints = {
      s3 = "https://${local.account.cloudflare_account_id}.r2.cloudflarestorage.com"
    }

    use_lockfile = true

    skip_credentials_validation = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_s3_checksum            = true
    use_path_style              = true

    # 버킷은 대시보드에서 만든다. terragrunt 의 AWS 전용 버킷 설정은 R2 에 없다
    disable_bucket_update              = true
    skip_bucket_versioning             = true
    skip_bucket_ssencryption           = true
    skip_bucket_accesslogging          = true
    skip_bucket_root_access            = true
    skip_bucket_enforced_tls           = true
    skip_bucket_public_access_blocking = true
  }
}
