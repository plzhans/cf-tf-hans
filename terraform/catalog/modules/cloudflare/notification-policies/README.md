# cloudflare/notification-policies

계정 알림 정책(`cloudflare_notification_policy`)을 관리한다. 메일 알림만 쓴다.

- 이미 있는 정책(대시보드나 Cloudflare 가 자동으로 만든 것)은 `import_id`를 적으면 가져온다.
- `filters`는 알림 종류마다 키가 다르다. `billing_budget_alert`: `total_spend_dollars`(달러, 여러 값이면 각각 알림).

| 입력 | 타입 | 설명 |
|---|---|---|
| `account_id` | string | 계정 ID |
| `policies` | map(object) | `name`, `description`, `alert_type`, `enabled`(true), `filters`, `emails`, `import_id` |

| 출력 | 설명 |
|---|---|
| `policy_ids` | 정책 ID |
