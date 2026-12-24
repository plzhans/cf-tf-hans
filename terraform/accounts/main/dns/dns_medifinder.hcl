locals {
  zone = "medifinder.kr"

  # 서버 IP 는 공개 저장소에 두지 않는다: .env (CI 는 GitHub Secrets)
  api_ip = get_env("MEDIFINDER_API_IP")

  records = {
    api       = { name = "api.${local.zone}", type = "A", content = local.api_ip }
    local     = { name = "local.${local.zone}", type = "A", content = "127.0.0.1" }
    local-api = { name = "local-api.${local.zone}", type = "A", content = "127.0.0.1" }
    google-site-verification = {
      name    = local.zone
      type    = "TXT"
      content = "\"google-site-verification=RH8BHpL8Bv1s2nlciPc9D5I3ld-8lbMx8kJBRpSLOuQ\""
      ttl     = 3600
    }
  }
}
