locals {
  # plzhans.com 존 설정. hansapp, landing, blog 가 같이 쓴다
  zone = "plzhans.com"

  settings = {
    always_use_https    = "on"
    ipv6                = "on"
    replace_insecure_js = "on"
    ssl                 = "strict"
  }
}
