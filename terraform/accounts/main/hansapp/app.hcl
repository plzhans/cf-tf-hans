locals {
  app = "hansapp"

  # plzhans.com 은 plzhans(랜딩, 블로그 등)와 같이 쓰는 존이라 존 단위 설정은 _global/plzhans.com 에 둔다
  zone_name = "plzhans.com"

  # Worker 커스텀 도메인 (2026-12-24 기준)
  hosts = {
    prd = ["auth.plzhans.com", "console.plzhans.com"]
    dev = ["develop-auth.plzhans.com", "develop-console.plzhans.com"]
  }
}
