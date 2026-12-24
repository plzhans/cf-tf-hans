# cloudflare/dns-records

존 하나의 DNS 레코드(`cloudflare_dns_record`)를 만든다. 이미 있는 레코드는 `name|type|content` 가 같은 것을 찾아 import 한다.

- `name`은 FQDN 으로 적는다.
- Worker 커스텀 도메인이 만드는 레코드(`AAAA 100::`)는 넣지 않는다 (커스텀 도메인이 관리).

| 입력 | 타입 | 설명 |
|---|---|---|
| `zone_name` | string | 존 이름 |
| `records` | map(object) | key = 논리 이름. `name`, `type`, `content`, `proxied`(false), `ttl`(1 = 자동), `comment` |

| 출력 | 설명 |
|---|---|
| `record_ids` | 레코드 ID |
