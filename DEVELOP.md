# DEVELOP

## 구조

vpn-infra와 같은 Gruntwork 표준 구조 (catalog / live).

```
terraform/
├── catalog/modules/cloudflare/
│   ├── rulesets/          # phase 별 entrypoint 룰셋 (map, key = phase)
│   ├── dns-records/       # DNS 레코드 (map)
│   ├── zone-settings/     # 존 설정 (map, key = setting_id)
│   ├── workers-domains/   # Worker 커스텀 도메인 / 라우트 (map)
│   └── r2-bucket/         # R2 버킷 하나 (state 버킷, prevent_destroy)
└── accounts/
    ├── root.hcl           # remote_state (R2)
    ├── cloudflare.hcl     # provider.tf, versions_override.tf 생성 (provider 5.30.0 고정)
    └── main/              # Cloudflare 계정
        ├── account.hcl    # 계정 ID, state 버킷
        ├── .env / .env.example / .envrc / Makefile
        ├── _global/state-bucket/       # state 버킷 (스크립트로 만들고 import)
        ├── _global/plzhans.com/        # 공용 존의 존 단위 설정
        │   ├── zone.hcl
        │   └── rulesets/ settings/
        ├── medifinder/                 # 앱 (vpn-infra 의 환경 층 자리)
        │   ├── app.hcl                 # 존 이름, 예외 UA, 속도 제한 기준
        │   └── dns/ rulesets/ settings/ workers/
        ├── hansapp/
        │   ├── app.hcl
        │   └── dns/ workers/
        └── landing/                    # plzhans.com 랜딩 (hans-blog/landing)
            ├── app.hcl
            └── workers/
```

- vpn-infra와 같은 점: 계정 아래 `_global`(전역)과 나머지 층을 나란히 둔다.
- vpn-infra와 다른 점: 환경 층(`<env>/env.hcl`) 대신 앱 층(`<app>/app.hcl`)을 둔다. 앱의 prd/dev는 같은 존을 쓰므로 존 단위 룰셋을 나눌 수 없어 환경 층을 두지 않는다. 필요해지면 `<app>/<env>/`를 추가한다.
- 존 단위 룰셋은 phase당 하나다. 여러 앱이 같이 쓰는 존은 `_global/<존>/`(값은 `zone.hcl`), 한 앱만 쓰는 존은 그 앱 폴더에 둔다.
- DNS 레코드, Worker 도메인·라우트는 레코드 단위라 공용 존이어도 쓰는 앱 폴더에 둔다.
- state key = `main/<_global|앱>/<유닛>/terraform.tfstate`. 버킷이 vpn-infra(S3)와 달라 겹치지 않는다.
- 환경 변수는 `account.hcl`만 읽는다 (`CLOUDFLARE_ACCOUNT_ID`, `STATE_BUCKET`). 토큰과 R2 키는 provider·backend가 환경 변수로 직접 읽어 파일에 남지 않는다.
- 생성 파일(`backend.tf`, `provider.tf`, `versions_override.tf`)은 git 제외. lock은 유닛 폴더에 커밋.
- 모듈이 존 ID(와 계정 ID)를 `zone_name`으로 조회한다. 유닛은 존 이름만 넘긴다.
- import: 모듈이 data source 로 이미 있는 리소스를 찾아 `import` 블록을 만든다 (유닛이 루트 모듈이라 가능). 이미 state 에 있으면 아무 일도 하지 않는다.
- 룰셋 유닛은 `terragrunt.hcl` 옆의 `ruleset_<카테고리>.hcl`을 모두 읽어 phase 별 룰셋 하나로 합친다. 카테고리는 앱 단위다 (plzhans.com: `ruleset_hansapp`, `ruleset_landing`, `ruleset_telegram-exporter` / medifinder.kr: `ruleset_medifinder`). 파일 locals: `rules = { <phase 키> = [규칙...] }`(필수, 키: waf, ratelimit, redirect, transform, cache, config, origin), `order`(기본 50, 같은 phase 안 파일 순서, 같으면 이름 순), `rulesets = { <phase 키> = { name, description } }`(선택, phase 마다 한 파일에만). 읽는 로직과 phase 표는 [terraform/accounts/rulesets.hcl](terraform/accounts/rulesets.hcl) (`include "rulesets"`). 어느 파일에도 없는 phase 는 관리하지 않고, 한 phase 규칙을 모든 파일에서 지우면 그 룰셋은 destroy 된다.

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
- import 는 mock provider 로 테스트할 수 없다. 모듈 테스트는 import 대상이 없는 경우만 본다
