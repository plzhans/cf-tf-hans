locals {
  zone = "medifinder.kr"

  records = {
    api       = { name = "api.${local.zone}", type = "A", content = "<MEDIFINDER_API_IP>" }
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
