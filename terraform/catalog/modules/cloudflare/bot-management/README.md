# cloudflare/bot-management

존의 봇 관리 설정(`cloudflare_bot_management`)을 관리한다. 존마다 항상 있는 설정이라 import 블록이 들어 있다 (state 에 있으면 아무 일도 안 한다).

- 넣은 항목만 관리한다. AI 정책을 바꾸면 provider 가 관리형 robots.txt 를 끄려고 하므로 `is_robots_txt_managed`는 현재 값을 적어 둔다. 예전 `ai_bots_protection`은 Cloudflare 가 무시해서 쓰지 않는다.
- 그 밖의 항목은 대시보드 값 그대로 둔다.

| 입력 | 타입 | 설명 |
|---|---|---|
| `zones` | map(object) | key = 존 이름. `ai_training`, `aisearch`, `ai_user`(AI 행동별 정책: block / only_on_ad_pages / disabled), `fight_mode`(bool), `is_robots_txt_managed`(bool) |

| 출력 | 설명 |
|---|---|
| `zone_ids` | 존 이름 => 존 ID |
