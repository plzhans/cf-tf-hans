output "live" {
  description = "Cloudflare 에 있는 지출 정책 (이름 => product|cents|action|enabled|email)"
  value       = data.external.live.result
  # 메일 주소가 들어 있다. 공개 저장소 CI 로그에 찍히지 않게
  sensitive = true
}
