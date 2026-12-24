# cloudflare/r2-bucket

R2 버킷 하나(`cloudflare_r2_bucket`). `prevent_destroy`가 걸려 있어 destroy 할 수 없다 (state 버킷 용).

| 입력 | 타입 | 기본값 | 설명 |
|---|---|---|---|
| `account_id` | string | | 계정 ID |
| `name` | string | | 버킷 이름 |
| `location` | string | null | 위치 힌트 (apac 등). 만든 뒤 못 바꾼다 |
| `import_existing` | bool | false | 이미 있는 버킷을 가져온다 |

| 출력 | 설명 |
|---|---|
| `name` | 버킷 이름 |
