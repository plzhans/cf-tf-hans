# DEVELOP

## 구조

vpn-infra와 같은 Gruntwork 표준 구조 (catalog / live).

```
.github/
├── workflows/terraform.yml  # validate·test → plan(main) → apply(production 승인)
└── actions/setup-tools/     # terraform·terragrunt 설치·캐시, python3 확인
terraform/
├── catalog/modules/cloudflare/
│   ├── rulesets/          # 존·phase 별 entrypoint 룰셋 (map, 항목마다 zone_name, phase)
│   ├── dns-records/       # DNS 레코드 (map, 항목마다 zone_name)
│   ├── spend-policies/    # 지출 정책 (terraform_data + REST API 훅, provider 미지원)
│   ├── zone-settings/     # 존 설정 (map, 항목마다 zone_name, setting_id)
│   ├── workers-domains/   # Worker 커스텀 도메인 / 라우트 (map, 항목마다 zone_name)
│   └── r2-bucket/         # R2 버킷 하나 (state 버킷, prevent_destroy)
└── accounts/
    ├── root.hcl           # remote_state (R2)
    ├── cloudflare.hcl     # provider.tf, versions_override.tf 생성 (provider 5.30.0 고정)
    └── main/              # Cloudflare 계정
        ├── account.hcl    # 계정 ID, state 버킷
        ├── .env / .env.example / .envrc / Makefile
        ├── r2/            # state 버킷 (스크립트로 만든 것을 import 해 관리)
        ├── dns/           # terragrunt.hcl + dns_<카테고리>.hcl
        ├── rulesets/      # terragrunt.hcl + ruleset_<카테고리>.hcl
        ├── settings/      # terragrunt.hcl + setting_<카테고리>.hcl
        ├── bots/          # terragrunt.hcl + bot_<카테고리>.hcl (봇 관리 설정)
        ├── notifications/ # terragrunt.hcl + notification_<카테고리>.hcl (계정 알림 정책)
        ├── spend/         # terragrunt.hcl + spend_<카테고리>.hcl (지출 정책, REST API 훅)
        └── workers/       # terragrunt.hcl + worker_<카테고리>.hcl
```

- 유닛 = 인프라 종류 하나 = state 하나. 유닛 `terragrunt.hcl`이 같은 폴더의 `<접두사>_<카테고리>.hcl`(fileset)을 읽어 모듈 입력으로 합친다. 카테고리는 앱 단위(global, hansapp, landing, telegram-exporter, medifinder). 존은 파일 locals 의 `zone`.
- vpn-infra와 다른 점: 환경 층이나 앱 층 폴더를 두지 않는다. 앱의 prd/dev는 같은 존을 쓰고, 존 단위 리소스(룰셋, 존 설정)는 앱끼리 나눌 수 없어서 인프라 유닛이 합친다.
- state key = `main/<유닛>/terraform.tfstate`. 버킷이 vpn-infra(S3)와 달라 겹치지 않는다.
- state 주소: DNS·Worker 는 `<카테고리>.<이름>` (예: `cloudflare_dns_record.this["hansapp.api"]`), 룰셋은 `<존>/<phase>`, 존 설정은 `<존>/<setting_id>`. 파일 이름(카테고리)이나 키를 바꾸면 주소가 바뀌어 destroy/create 가 되므로 apply 뒤에는 `moved` 블록이나 `terragrunt state mv` 를 같이 한다.
- 환경 변수는 `account.hcl`만 읽는다 (`CLOUDFLARE_ACCOUNT_ID`, `STATE_BUCKET`, `SPEND_ALERT_EMAILS`). `account.hcl`은 vpn-infra 의 `env.hcl` 자리로, 계정 단위 값(지출 정책 기준 `spend_policies` 포함)을 둔다. `spend/spend_billing.hcl`이 `spend_policies`를 읽는다. 토큰과 R2 키는 provider·backend가 환경 변수로 직접 읽어 파일에 남지 않는다.
- 생성 파일(`backend.tf`, `provider.tf`, `versions_override.tf`)은 git 제외. lock은 유닛 폴더에 커밋.
- 모듈이 항목의 `zone_name`으로 존 ID(와 계정 ID)를 존마다 한 번 조회한다.
- import: 처음 이관 때는 모듈이 data source 로 기존 리소스를 찾아 `import` 블록을 자동으로 만들었다. 2026-12-24 1단계 apply 로 모두 state 에 들어가 그 코드는 지웠다. 이제 Cloudflare 에 이미 있는 것을 코드에 추가하면 apply 전에 `terragrunt import '<주소>' <ID>` 로 가져온다 (ID 형식: DNS `<zone_id>/<record_id>`, 룰셋 `zones/<zone_id>/<ruleset_id>`, 존 설정 `<zone_id>/<setting_id>`, 커스텀 도메인 `<account_id>/<id>`, 라우트 `<zone_id>/<id>`, R2 `<account_id>/<name>/default`). 존 설정은 항상 있으므로 새 설정은 반드시 import 부터.
- 파일 형식 (locals):
  - `dns_*.hcl`: `zone`, `records = { <이름> = { name, type, content, proxied?, ttl?, comment? } }`
  - `worker_*.hcl`: `zone`, `custom_domains = { <이름> = { hostname, service, environment? } }`, `routes = { <이름> = { pattern, script } }` (둘 다 선택)
  - `setting_*.hcl`: `zone`, `settings = { <setting_id> = 값 }`. 한 존은 한 파일에만 (겹치면 오류)
  - `notification_*.hcl`: `policies = { <이름> = { name, alert_type, filters, emails, import_id? } }`. 이미 있는 정책은 `import_id`로 가져온다
  - `spend_*.hcl`: `policies = { <이름> = { name, product, threshold_cents, action, email? } }`. 같은 name 이 있으면 만들 때 가져온다 (모듈 README)
  - `bot_*.hcl`: `common`(선택, 파일의 모든 존에 넣을 값), `zones = { <존> = { 존별 값 } }`. 값: `ai_bots_protection`, `fight_mode`, `is_robots_txt_managed`, `ai_training`. 이 모듈만 import 블록이 남아 있다 (존마다 항상 있는 설정)
  - `ruleset_*.hcl`: `zone` (여러 존에 같은 규칙이면 `zones = [...]`, 예: `ruleset_bots.hcl`), `rules = { <phase 키> = [규칙...] }`(키: waf, ratelimit, redirect, transform, cache, config, origin), `order`(기본 50, 같은 존·phase 안 파일 순서, 같으면 이름 순), `rulesets = { <phase 키> = { name, description } }`(선택, 존·phase 마다 한 파일에만). 어느 파일에도 없는 존·phase 는 관리하지 않고, 한 존·phase 규칙을 모든 파일에서 지우면 그 룰셋은 destroy 된다.

## 검증

```bash
make tf-fmt WORKING_DIR=terraform
make tf-validate WORKING_DIR=terraform/accounts/main
make tf-test WORKING_DIR=terraform/catalog/modules
```

한 번 실제 backend 로 init 한 뒤에는 `tf-validate`도 R2 키가 필요하다. 계정 폴더에서 direnv 로 `.env`를 불러온 상태로 돌린다.

## Free 플랜 제약

- 커스텀 규칙 5개, Log 동작 없음, 정규식 없음 → UA는 `lower(http.user_agent) contains` 나열
- 속도 제한 1개, 10초 / IP / 10초 차단 고정, 조건 필드는 경로와 검증된 봇만
- `cf.verified_bot_category`의 Free 사용 가능 여부는 문서에 없다. apply에서 거절되면 1번 규칙의 카테고리 조건을 빼고 UA만 남긴다

## 미검증

- R2 백엔드 설정 (`endpoints`, `use_lockfile`): R2를 켠 뒤 첫 `init`에서 확인
- 규칙 표현식: Cloudflare API가 apply 때 검사한다. plan은 문법을 못 잡는다
