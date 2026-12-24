output "live" {
  description = "Cloudflare 에 있는 지출 정책 (이름 => product|cents|action|enabled|email)"
  value       = data.external.live.result
}
