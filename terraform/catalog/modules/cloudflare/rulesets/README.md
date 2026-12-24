# cloudflare/rulesets

존 하나의 phase 별 entrypoint 룰셋(`cloudflare_ruleset`, kind `zone`)을 만든다. 존 ID는 `zone_name`으로 조회한다.

- 룰셋은 phase 전체를 덮어쓴다. `rulesets`에 넣은 phase 의 규칙은 전부 여기서만 관리하고, 넣지 않은 phase 는 건드리지 않는다.
- 같은 phase 의 룰셋이 이미 있으면 import 한다 (`data.cloudflare_rulesets` 로 찾음).
- `rules`는 phase 마다 모양이 달라 JSON 문자열로 받는다.

| 입력 | 타입 | 설명 |
|---|---|---|
| `zone_name` | string | 존 이름 |
| `rulesets` | map(object) | key = phase. `name`, `description`(선택), `rules`(JSON) |

| 출력 | 설명 |
|---|---|
| `zone_id` | 존 ID |
| `ruleset_ids` | phase 별 룰셋 ID |
