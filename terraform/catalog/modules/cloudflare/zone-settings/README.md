# cloudflare/zone-settings

여러 존의 존 설정(`cloudflare_zone_setting`)을 관리한다. 존 설정은 항상 있으므로 넣은 것은 전부 import 한다. 기본값에서 바꾼 설정만 넣는다.

| 입력 | 타입 | 설명 |
|---|---|---|
| `settings` | map(object) | key = 논리 이름 (보통 `<존>/<setting_id>`). `zone_name`, `setting_id`(`ssl`, `ipv6` 등), `value`. 같은 존·setting_id 가 두 번이면 오류 |

| 출력 | 설명 |
|---|---|
| `setting_ids` | 관리 중인 setting_id |

import 는 mock provider 로 테스트할 수 없어 `tests/`가 없다.
