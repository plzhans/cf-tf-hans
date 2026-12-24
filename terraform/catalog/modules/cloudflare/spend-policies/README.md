# cloudflare/spend-policies

계정 지출 정책(Billing > Spend policies)을 관리한다. cloudflare provider 에 리소스가 없어
(issue #7473) `terraform_data` + `local-exec` 로 REST API(`/accounts/{id}/billing/spend-policies`)를 부른다.
`cf` CLI 는 필요 없다. 필요한 것: `python3`, 환경 변수 `CLOUDFLARE_API_TOKEN` (Account > Billing > Edit).

- 만들 때: 같은 이름이 Cloudflare 에 있으면 그 정책을 코드 값으로 고치고(가져오기), 없으면 만든다.
- 값(금액, 동작, 메일 등)을 바꾸면 plan 에 replace 로 나온다: 지웠다가 다시 만든다 (몇 초 동안 정책이 없다).
- 코드에서 빼거나 destroy 하면 지운다 (soft delete).
- 대시보드에서 바꾸거나 지운 것은 state 가 모른다. plan 때 `check "drift"` 경고로 알린다. 되돌리려면 `apply -replace`.
- 정책은 이름으로 찾는다. 계정 안에서 이름이 겹치면 안 된다.

| 입력 | 타입 | 설명 |
|---|---|---|
| `account_id` | string | 계정 ID |
| `policies` | map(object) | `name`, `product`(workers, durable_objects), `threshold_cents`(1 이상), `action`(usage_block, notification), `enabled`(true), `email`(한 주소) |

| 출력 | 설명 |
|---|---|
| `live` | Cloudflare 에 있는 정책 (이름 => product\|cents\|action\|enabled\|email) |

제약 (Cloudflare): product 마다 켜진 `usage_block` 은 하나. 메일은 정책당 한 주소. 80%, 100% 에서 메일.
