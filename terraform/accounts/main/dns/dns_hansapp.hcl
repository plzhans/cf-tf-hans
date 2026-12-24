locals {
  zone = "plzhans.com"

  # 서버 IP 는 공개 저장소에 두지 않는다: .env (CI 는 GitHub Secrets)
  server_ip  = get_env("HANSAPP_SERVER_IP")
  private_ip = get_env("HANSAPP_PRIVATE_IP")

  records = {
    api           = { name = "api.${local.zone}", type = "A", content = local.server_ip, proxied = true }
    develop-api   = { name = "develop-api.${local.zone}", type = "A", content = local.server_ip, proxied = true }
    admin         = { name = "admin.${local.zone}", type = "A", content = local.private_ip }
    develop-admin = { name = "develop-admin.${local.zone}", type = "A", content = local.server_ip }
    batch = {
      name    = "batch.${local.zone}"
      type    = "A"
      content = local.private_ip
      comment = "hansapp-batch. nginx 가 TLS 를 끝내고 127.0.0.1:3002 로 넘긴다. admin 과 같은 곳"
    }
    develop-batch = {
      name    = "develop-batch.${local.zone}"
      type    = "A"
      content = local.server_ip
      comment = "hansapp-batch(develop). nginx 가 127.0.0.1:3012 로 넘긴다. develop-admin 과 같은 곳"
    }
    local       = { name = "local.${local.zone}", type = "A", content = "127.0.0.1" }
    local-admin = { name = "local-admin.${local.zone}", type = "A", content = "127.0.0.1" }
    local-api   = { name = "local-api.${local.zone}", type = "A", content = "127.0.0.1" }
    local-auth  = { name = "local-auth.${local.zone}", type = "A", content = "127.0.0.1" }
    docs-api    = { name = "docs-api.${local.zone}", type = "CNAME", content = "plzhans.github.io" }
  }
}
