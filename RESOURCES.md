# RESOURCES

apply하면 관리하게 되는 리소스. 대부분 이미 있는 것을 import 하고, 새로 만드는 것은 medifinder 봇 차단·속도 제한 룰셋 2개뿐이다.

| 유닛 | 리소스 | 수 | 새로 만듦 |
|---|---|---|---|
| `_global/state-bucket` | `cloudflare_r2_bucket` | 1 | 없음 (스크립트로 만든 것을 import) |
| `_global/plzhans.com/rulesets` | `cloudflare_ruleset` (redirect, headers, cache, config, origin) | 5 | 없음 |
| `_global/plzhans.com/settings` | `cloudflare_zone_setting` | 4 | 없음 |
| `medifinder/dns` | `cloudflare_dns_record` | 4 | 없음 |
| `medifinder/rulesets` | `cloudflare_ruleset` (firewall_custom, ratelimit, config, redirect) | 4 | firewall_custom, ratelimit |
| `medifinder/settings` | `cloudflare_zone_setting` | 2 | 없음 |
| `medifinder/workers` | `cloudflare_workers_custom_domain` 2, `cloudflare_workers_route` 2 | 4 | 없음 |
| `hansapp/dns` | `cloudflare_dns_record` | 11 | 없음 |
| `hansapp/workers` | `cloudflare_workers_custom_domain` 4, `cloudflare_workers_route` 6 | 10 | 없음 |
| `landing/workers` | `cloudflare_workers_custom_domain` | 2 | 없음 |

Terraform 밖:

| 스크립트 | 리소스 |
|---|---|
| `scripts/create-state-bucket.sh` | R2 버킷 `cf-tf-hans-tfstate` (state 용) |
| (API, 1회) | 계정 토큰 `cf-tf-hans-terraform`, `cf-tf-hans-state-r2` |
| `scripts/spend-policies.sh` | 지출 정책 `Workers $10 limit` (usage_block), `Workers $3 alert` (notification) |
