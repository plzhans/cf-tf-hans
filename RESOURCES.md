# RESOURCES

apply하면 관리하게 되는 리소스. 대부분 이미 있는 것을 import 하고, 새로 만드는 것은 medifinder 봇 차단·속도 제한 룰셋 2개뿐이다.

| 유닛 | 리소스 | 수 | 새로 만듦 |
|---|---|---|---|
| `r2` | `cloudflare_r2_bucket` | 1 | 없음 (스크립트로 만든 것을 import) |
| `dns` | `cloudflare_dns_record`: hansapp 11, medifinder 4 | 15 | 없음 |
| `rulesets` | `cloudflare_ruleset`: plzhans.com 5 (redirect, transform, cache, config, origin), medifinder.kr 4 (waf, ratelimit, config, redirect) | 9 | medifinder.kr waf, ratelimit |
| `settings` | `cloudflare_zone_setting`: plzhans.com 4, medifinder.kr 2 | 6 | 없음 |
| `workers` | `cloudflare_workers_custom_domain` 8 (hansapp 4, landing 2, medifinder 2), `cloudflare_workers_route` 8 (hansapp 6, medifinder 2) | 16 | 없음 |

Terraform 밖:

| 스크립트 | 리소스 |
|---|---|
| `scripts/create-state-bucket.sh` | R2 버킷 `cf-tf-hans-tfstate` (state 용) |
| (API, 1회) | 계정 토큰 `cf-tf-hans-terraform`, `cf-tf-hans-state-r2` |
| `scripts/spend-policies.sh` | 지출 정책 `Workers $10 limit` (usage_block), `Workers $3 alert` (notification) |
