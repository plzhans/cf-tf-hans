locals {
  cloudflare_account_id = get_env("CLOUDFLARE_ACCOUNT_ID")

  # 바꾸면 기존 state 를 못 찾는다
  state_bucket = coalesce(get_env("STATE_BUCKET", ""), "cf-tf-hans-tfstate")
}
