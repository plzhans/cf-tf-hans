# cloudflare/dns-records

여러 존의 DNS 레코드(`cloudflare_dns_record`)를 만든다. 존 ID는 항목의 `zone_name`으로 존마다 한 번 조회한다. 이미 있는 레코드는 `존|name|type|content` 가 같은 것을 찾아 import 한다.

- `name`은 FQDN 으로 적는다.
- Worker 커스텀 도메인이 만드는 레코드(`AAAA 100::`)는 넣지 않는다 (커스텀 도메인이 관리).

| 입력 | 타입 | 설명 |
|---|---|---|
| `records` | map(object) | key = 논리 이름 (존이 달라도 겹치지 않게). `zone_name`, `name`, `type`, `content`, `proxied`(false), `ttl`(1 = 자동), `comment` |

| 출력 | 설명 |
|---|---|
| `record_ids` | 레코드 ID |
