# cloudflare/workers-domains

Worker 를 주소에 연결한다: 커스텀 도메인(`cloudflare_workers_custom_domain`)과 라우트(`cloudflare_workers_route`). Worker 코드와 설정(workers.dev 등)은 각 앱 저장소의 wrangler 가 배포한다.

- 여러 존을 받는다. 존·계정 ID는 항목의 `zone_name`으로 조회한다.
- 이미 있는 것은 hostname / 존+pattern 으로 찾아 import 한다.
- wrangler 설정(`routes`의 `custom_domain: true`)에 있는 도메인은 여기에 넣지 않는다 (두 곳이 관리하게 됨).

| 입력 | 타입 | 설명 |
|---|---|---|
| `custom_domains` | map(object) | `zone_name`, `hostname`, `service`, `environment`(선택) |
| `routes` | map(object) | `zone_name`, `pattern`, `script` |

| 출력 | 설명 |
|---|---|
| `custom_domain_ids` | 커스텀 도메인 ID |
| `route_ids` | 라우트 ID |
