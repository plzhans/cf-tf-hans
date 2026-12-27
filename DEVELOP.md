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
│   ├── resource-tags/     # Resource Tagging (terraform_data + REST API 훅). 다른 모듈이 안에서 부른다
│   ├── zone-settings/     # 존 설정 (map, 항목마다 zone_name, setting_id)
│   ├── workers-domains/   # Worker 커스텀 도메인 / 라우트 (map, 항목마다 zone_name)
│   └── r2-bucket/         # R2 버킷 하나 (state 버킷, prevent_destroy)
└── accounts/
    ├── root.hcl           # remote_state (R2)
    ├── cloudflare.hcl     # provider.tf, versions_override.tf 생성 (provider 5.30.0 고정), default_tags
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

포맷 (저장소 루트에서):

```bash
make tf-fmt WORKING_DIR=terraform
```

validate:

```bash
make tf-validate WORKING_DIR=terraform/accounts/main
```

모듈 테스트 (모듈을 바꿨을 때):

```bash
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

## 현재 상태 (2026-12-25)

전체 적용 완료, plan 변경 없음. 지출 정책 `Workers overage block`은 2026-12-25 CI apply 로 생성 (무료 플랜에서도 생성됨).

## 할 일

- [x] CI 에서 지출 정책 apply 승인 (2026-12-25)
- [x] Workers Paid 결제 (2026-12-26 확인: 계정 구독에 Workers Paid $5. 나머지는 Free / $0)
- [ ] 이전 토큰 폐기, 토큰 권한 줄이기 (필요 권한: DEVELOP.md). 지금 토큰에 API Tokens 권한이 없어 API 로는 못 한다 (2026-12-27). `.env` 의 OLD 토큰 줄은 이미 없음
- [ ] Search Console, 네이버 서치어드바이저 수집 테스트 (2026-12-27 Security Events 로 확인하다 관리형 AI 검색 차단이 검색엔진을 막는 것을 발견, 수정. 적용 후 다시 확인)
- [x] 결정: workers.dev 는 유지 (2026-12-27 사용자 결정. 차단 우회 경로라는 점은 알고 둠)
- [ ] 결정: 개발 서버 접근 제한 (나중에)

## 운영 메모 (README 에서 옮김)

### 관리하지 않는 것

| 대상 | 관리하는 곳 |
|---|---|
| Worker 코드, workers.dev, `blog.plzhans.com` 커스텀 도메인 | 각 앱 저장소의 wrangler |
| `*.hvpn.plzhans.com` 레코드 | vpn-infra |
| plzhans.com 개인 레코드 (www, 메일, GitHub Pages, 인증 TXT 등) | 대시보드 (2026-12-24 결정) |
| 존 자체 | 조회만 (data) |
| Web Analytics (두 사이트, 자동 설치) | 대시보드. 이미 켜져 있다 (2026-12-27 확인). Terraform 으로 옮기려면 `cloudflare_web_analytics_site` import |
| Images 기본 알림 (`Default notification`) | Cloudflare 기본값 |

### 봇 차단 상세

- 기준 (2026-12-27 사용자 결정): 사이트로 유입을 만드는 봇은 허용, 유입 없이 가져가기만 하는 봇은 차단. 검색엔진·AI 검색·AI 에이전트·Applebot 허용, AI 학습·AI용 검색 API·SEO 도구·스크래퍼 차단.
- 관리형 (`bots/bot_global.hcl`): `ai_training` = block, `aisearch`·`ai_user` = disabled. AI 검색 차단은 Googlebot·Bingbot·Yeti·YandexBot 까지 막았다 (2026-12-24~27 Security Events, Google·Microsoft·NAVER ASN). Bot Fight Mode 는 예외를 줄 수 없어 끔.
- 검색엔진이 막히는지 확인: Security Events 에서 `Block AI Search bots` / 직접 규칙의 차단 UA 를 본다 (GraphQL `firewallEventsAdaptive`, Free 는 7일).
- 직접 규칙 (`rulesets/ruleset_bots.hcl`, Free 5개 중 4개): ① Exa·meta-webindexer·Epochal-Search·KeenableBot ② SEO 분석 봇 UA + SEO 카테고리 ③ 검색엔진·애드센스 UA 인데 `cf.client.bot` 아님 ④ 스크래퍼 UA·빈 UA (api·auth 호스트 제외). 예외 UA 는 `allowed_user_agents`.
- 속도 제한 (`ruleset_medifinder.hcl`, Free 1개): 검증 봇 아님 + 경로에 `.` 없음, IP·colo 당 10초 20회 초과 시 10초 차단.

### 지출 정책 상세

- Workers Paid 기본료 $5 는 계산에서 빠진다. Workers, Durable Objects 만 막는다 (KV, R2 는 못 막음). 차단되면 방문자는 1103 오류.
- provider 미지원([이슈 #7473](https://github.com/cloudflare/terraform-provider-cloudflare/issues/7473))이라 `terraform_data` + REST API 훅 (`spend-policies` 모듈 README). provider 리소스가 생기면 전환: [#1](https://github.com/plzhans/cf-tf-hans/issues/1). 값을 바꾸면 replace 가 정상. 메일은 정책당 한 주소 (`SPEND_ALERT_EMAILS`의 첫 주소).

### 알림 상세
- `notification_billing.hcl`: 예산 알림 (계정 청구액 달러 기준, `billing_budget_alert`).
- `notification_global.hcl`: HTTP DDoS 공격, Universal SSL, Security Insights, Passive Origin Monitoring(521). 필터 없음 = 모든 존. 모두 Free 에서 만들어지는 것을 API 로 확인 (2026-12-27, 시험 정책은 지움).
- 쓰지 않는 것: Billing Usage Alert (제품 사용량 기준, Pro 이상), Incident Alert (Cloudflare 장애 공지, 사용자 결정으로 제외), Workers Observability 알림 (Workers Logs 가 필요하고 포함량 초과 과금).

### 리소스 태그 상세
- AWS provider 의 `default_tags` 처럼 `accounts/cloudflare.hcl` 의 `default_tags`(`managed-by=terraform`, `repo=cf-tf-hans`, `unit=<폴더>`)를 모든 유닛에 넘긴다. dns 레코드와 Worker 라우트는 `category=<카테고리>` 를 더한다.
- 태그가 붙는 것: DNS 레코드, 존 룰셋, 알림 정책, R2 버킷, Worker 라우트. 존 설정·봇 설정·Worker 커스텀 도메인·지출 정책은 Resource Tagging 대상이 아니다. 존 자체는 Terraform 이 만든 것이 아니라 달지 않는다.
- Resource Tagging(2026-04 공개 베타, 모든 플랜)은 provider 미지원이라 `resource-tags` 모듈의 REST API 훅. 태그를 바꾸면 replace(지우고 다시 단다). 대시보드에서 단 태그는 다음 apply 때 덮어쓰고, 대시보드에서 바꾼 것은 감지하지 않는다. provider 전환은 이슈 #1.
- DNS 레코드 자체의 `tags` 필드는 Pro 이상이라 쓰지 않는다 (Free 에서는 API 가 거부).
- 대시보드: Manage Account > Resource Tagging 에서 태그로 거른다.

### make 명령 전체

`terraform/accounts/main`에서 (direnv 로 `.env`): `tf-plan`, `tf-apply`, `tf-validate`, `tf-init`(backend 바뀌었을 때), `tf-lock`(provider 버전 바꿨을 때, 리눅스·맥 해시), `tf-clean`(캐시 삭제). `WORKING_DIR=<유닛>`으로 좁힌다.
저장소 루트에서: `make tf-fmt WORKING_DIR=terraform`, `make tf-test WORKING_DIR=terraform/catalog/modules`.

### CI 설정

| 종류 | 이름 |
|---|---|
| Secrets | `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `SPEND_ALERT_EMAILS`, `HANSAPP_SERVER_IP`, `HANSAPP_PRIVATE_IP`, `MEDIFINDER_API_IP` |
| Variables | 없음. 공개 저장소라 plan 에 찍히는 값은 모두 Secrets 로 둔다 (Secrets 값은 로그에서 `***` 로 가려지고, Variables 는 그대로 찍힌다) |
| Environment | `production`: 본인 승인, main 브랜치만 |

Cloudflare 는 GitHub OIDC 를 지원하지 않아 토큰을 Secrets 에 둔다. 러너는 ubuntu-24.04 (x64), python3 는 러너 기본.

### API 토큰 권한

| 대상 | 권한 |
|---|---|
| 존 (두 존, "영역" 정책으로 따로 추가) | Edit: Zone Settings, DNS, Workers Routes, Zone WAF, Config Rules, Dynamic Redirect, Cache Rules, Transform Rules, Origin Rules, Bot Management / Read: Zone, Analytics |
| 계정 | Edit: Workers Scripts, Workers R2 Storage, Notifications, Billing / Read: Account Settings |

R2 state 키는 별도 토큰 `cf-tf-hans-state-r2` (버킷 하나 읽기·쓰기).

### 되돌리기

- 규칙 끄기: `enabled = false` → apply. 급하면 대시보드 WAF 에서 끄기 (다음 apply 때 다시 켜짐)
- 지출 정책으로 Workers 멈춤: 대시보드 Billing → Spend policies 에서 끄거나 금액 올리고 apply
- 관리에서만 빼기: 지우기 전에 `removed { lifecycle { destroy = false } }`

## 변경 이력

| 날짜 | 내용 |
|---|---|
| 2026-12-24 | 프로젝트 생성, 기존 설정 45개 import, 인프라별 유닛 구조 |
| 2026-12-24 | 봇 차단·속도 제한 적용 (두 존 공통) |
| 2026-12-25 | AI 봇은 Cloudflare 관리형 차단으로, 예산 알림·지출 정책 추가 |
| 2026-12-25 | 공개 저장소, GitHub Actions CI |
| 2026-12-25 | README 간소화 |
| 2026-12-25 | README 에서 할 일·변경 이력을 DEVELOP.md 로 옮김 |
| 2026-12-25 | README 의 현재 상태도 DEVELOP.md 로 |
| 2026-12-25 | 지출 정책 CI apply 로 생성. 공개 저장소 git 이력에서 개인 정보(계정 이름, 개인 레코드 이름 등) 제거 후 강제 push |
| 2026-12-25 | DNS 서버 IP 를 코드에서 빼 `.env`·GitHub Secrets 로 (`HANSAPP_SERVER_IP`, `HANSAPP_PRIVATE_IP`, `MEDIFINDER_API_IP`). git 이력에서도 제거 |
| 2026-12-25 | spend 모듈: 메일이 공개 CI 로그에 찍히던 것 수정 (output·triggers_replace sensitive, drift 경고는 이름만). plan: 값은 그대로, sensitive 표시만 바뀌는 in-place 1 |
| 2026-12-25 | CI 에서 plan.log 아티팩트 업로드 제거 (공개 저장소라 누구나 받을 수 있고 Secrets 마스킹이 파일에는 안 됨). 기존 아티팩트 삭제 |
| 2026-12-25 | README: 지출 정책 구현 NOTE 제거 (DEVELOP.md 운영 메모에 있음) |
| 2026-12-25 | 지출 정책 provider 전환 이슈 #1 등록, 운영 메모에 링크 |
| 2026-12-25 | README·DEVELOP 명령 코드 블록을 명령 하나씩 나눔 (복사용) |
| 2026-12-25 | README 에서 direnv 명령 제거 (선택 사항. 계정 폴더 `.envrc` 는 그대로) |
| 2026-12-25 | README: 폴더 단위 plan 을 별도 명령 대신 `WORKING_DIR` 옵션 설명으로 |
| 2026-12-25 | Resource Tagging: `resource-tags` 모듈 + `cloudflare.hcl` `default_tags`. dns·rulesets·notifications·r2·workers 에 태그 (plan: 태그 훅 35 add, destroy·replace 없음) |
| 2026-12-26 | Workers Paid 활성 확인 ($5/월, 나머지 무료). 방침: 추가 비용 없음. README 요금 열 갱신 |
| 2026-12-27 | 무료 알림 4개 추가 (DDoS, Universal SSL, Security Insights, Passive Origin Monitoring). Web Analytics 는 이미 켜져 있음 확인 |
| 2026-12-27 | 긴급: 관리형 AI 검색 차단이 Googlebot·Bingbot·Yeti·YandexBot 을 막고 있어 `aisearch` = disabled. AI 전용 검색 봇은 직접 규칙 ① UA 목록으로 |
| 2026-12-27 | Epochal-Search·Epochal-User 차단 추가 (AI 에이전트용 검색 API 크롤러, 사용자 결정) |
| 2026-12-27 | 결정: workers.dev 유지 |
| 2026-12-27 | 봇 기준 변경: 유입을 만드는 봇 허용. AI 검색·AI 에이전트·Applebot 허용 (`aisearch`·`ai_user` = disabled), AI 학습만 관리형 차단. 직접 규칙 ① 은 Exa·meta-webindexer·Epochal-Search·KeenableBot |
| 2026-12-27 | CI apply (실행 52058008751, 사용자 요청으로 승인): 봇 기준 변경, 알림 4개, 태그 39곳 (알림 정책 5 포함), spend sensitive. 적용 후 bots plan no changes, API 로 값 확인 |
| 2026-12-27 | 공개 저장소 점검: 계정 ID 가 Variables 라 CI 로그(env, plan 의 account_id·scope_id)에 그대로 찍혀 Secrets 로 옮김. 저장소 파일·이력에는 계정 ID·IP·메일 없음 (커밋 작성자 메일 제외). output 에 민감값 없음 (spend `live` 는 sensitive) |
| 2026-12-27 | 예전 CI 실행 20개 삭제 (로그에 계정 ID). git 이력의 작성자·커미터 메일을 GitHub noreply 주소로 바꿔 강제 push, 이 저장소 git 메일 설정도 noreply |
