# cf-tf-hans

개인 사이트의 Cloudflare 인프라 설정을 보관하고 관리하기 위한 Terraform 프로젝트다.

- **관리 대상:** [medifinder.kr](https://medifinder.kr), [plzhans.com](https://plzhans.com) 두 존의 다음 설정
  - DNS, 룰셋, 존 설정, Worker 주소
  - 봇 차단
  - 결제 알림, 지출 정책
- **도구:** Terraform + Terragrunt. state 는 R2 버킷 `cf-tf-hans-tfstate`
- **실행:**
  - 로컬: `.env` 파일 + `make` 명령으로 plan·검증·apply 를 할 수 있다.
  - 실제 적용: GitHub Actions CI 가 한다 ([plzhans/cf-tf-hans](https://github.com/plzhans/cf-tf-hans), 공개 저장소).
- **구조와 관례:** `~/projects/vpn-infra`를 따른다. 구현 설명은 [DEVELOP.md](DEVELOP.md)

## 1. 구성

`terraform/accounts/main/` 아래에 인프라 종류마다 폴더(유닛)가 하나씩 있다.

- 유닛마다 state 가 따로다.
- 유닛 안의 `<접두사>_<카테고리>.hcl` 파일을 유닛이 모두 읽어서 합친다.

| 유닛 | 관리하는 것 | 파일 |
|---|---|---|
| `r2` | state 버킷 1 (지우기 방지) | `terragrunt.hcl` |
| `dns` | DNS 레코드 15 | `dns_hansapp`, `dns_medifinder` |
| `rulesets` | 룰셋 10 (plzhans.com 6, medifinder.kr 4) | `ruleset_bots`, `ruleset_hansapp`, `ruleset_landing`, `ruleset_telegram-exporter`, `ruleset_medifinder` |
| `settings` | 존 설정 6 | `setting_global`, `setting_medifinder` |
| `bots` | 봇 관리 설정 2 (존마다) | `bot_global` |
| `notifications` | 예산 알림 1 | `notification_billing` |
| `spend` | 지출 정책 1 | `spend_billing` |
| `workers` | 커스텀 도메인 8, 라우트 8 | `worker_hansapp`, `worker_landing`, `worker_medifinder` |

카테고리 (파일 이름의 뒷부분):

| 카테고리 | 내용 |
|---|---|
| `global` | 여러 앱이 같이 쓰는 것 (plzhans.com 존 설정, 두 존 봇 설정) |
| `hansapp` | api, admin, batch, auth, console, docs |
| `landing` | plzhans.com 랜딩, blog (코드: `~/projects/hans/hans-blog`) |
| `telegram-exporter` | telegram-exporter.plzhans.com (GitHub Pages) |
| `medifinder` | medifinder.kr 전체 |
| `billing` | 결제 알림, 지출 정책 |

계정 단위 값은 [account.hcl](terraform/accounts/main/account.hcl)에 모여 있다.

- 지출 정책 기준
- 예산 알림 금액
- 알림 메일 (`.env`의 `SPEND_ALERT_EMAILS`에서 읽음)

### 관리하지 않는 것

| 대상 | 관리하는 곳 |
|---|---|
| Worker 코드, workers.dev, `blog.plzhans.com` 커스텀 도메인 | 각 앱 저장소의 wrangler |
| `*.hvpn.plzhans.com` 레코드 | vpn-infra 가 만들고 지운다 |
| plzhans.com 개인 레코드 (www, 메일, NAS, GitHub Pages, 인증 TXT) | 대시보드 (2026-12-24 결정) |
| 존 자체 | 지우면 사이트가 다 사라져서 조회만 한다 |

## 2. 보호 정책

원칙:

- 검색엔진(Googlebot, Bingbot, 네이버 Yeti, Daum)과 일반 방문자, 링크 미리보기(카카오톡 등)는 막지 않는다.
- 기본은 허용하고, 정해 둔 것만 막는다. 애매한 봇은 막기 전에 먼저 정한다.
- Bot Fight Mode 는 쓰지 않는다 (예외를 줄 수 없다).

### 봇 차단 (두 존 공통)

**Cloudflare 관리형 차단** ([bot_global.hcl](terraform/accounts/main/bots/bot_global.hcl)). 대상 목록은 Cloudflare 가 갱신한다.

| 종류 | 예 | 설정 |
|---|---|---|
| AI 학습 | GPTBot, ClaudeBot, CCBot, Bytespider | block |
| AI 검색 | OAI-SearchBot, PerplexityBot, Applebot | block |
| AI 에이전트 | ChatGPT-User, Claude-User | block |

**직접 만든 규칙** ([ruleset_bots.hcl](terraform/accounts/main/rulesets/ruleset_bots.hcl)). 관리형이 못 잡는 것만 맡는다. 무료 플랜 한도 5개 중 4개를 쓴다.

| 순서 | 막는 대상 |
|---|---|
| 1 | Exa, meta-webindexer (Cloudflare 가 검색엔진·미리보기로 분류해서 관리형에 안 걸림) |
| 2 | SEO 분석 봇 (Ahrefs, Semrush, MJ12, DataForSeo 등). 검색 색인과는 무관 |
| 3 | 검색엔진·애드센스를 사칭한 봇 (이름은 Googlebot 인데 Cloudflare 검증이 안 된 것) |
| 4 | 스크래퍼 (python-requests, curl, wget 등, 빈 UA). 서버끼리 부르는 api·auth 호스트는 제외 |

예외로 통과시킬 UA 는 `allowed_user_agents`에 넣는다 (지금 비어 있음).

### 속도 제한 (medifinder.kr)

검증된 봇이 아닌 페이지 요청이 IP 하나에서 10초에 20번을 넘으면 10초 동안 막는다. plzhans.com 은 API 가 있어서 걸지 않는다.

### 비용

Workers 무료 한도(하루 10만 요청)는 계정 전체가 같이 쓴다. medifinder.kr 이 한도를 넘기면 plzhans.com Worker 도 같이 멈춘다. 2026-12-19 에 Exa 봇 때문에 한도를 넘긴 적이 있다.

| 장치 | 동작 | 설정 |
|---|---|---|
| 예산 알림 | 총 지출이 $6, 10, 20, 50, 100 에 닿을 때마다 메일. 막지는 않음 | `account.hcl`의 `spend_budget_alert_dollars` |
| 지출 정책 | Workers 초과 요금이 1센트라도 생기면 Workers 를 멈추고 메일. 방문자는 1103 오류를 본다 | `account.hcl`의 `spend_policies` |

- **적용 시점:** Workers Paid 로 올린 뒤 의미가 있다. 기본료 $5 는 계산에서 빠진다.
- **범위:** Workers, Durable Objects 만 막는다. KV, R2 는 못 막는다.
- **관리 방식:** provider 에 리소스가 없어서 REST API 를 부르는 훅으로 관리한다 ([모듈 설명](terraform/catalog/modules/cloudflare/spend-policies/README.md)). state 에 남아서 두 번 만들어지지 않는다.
- **값을 바꿀 때:** plan 에 replace 로 나온다. 지웠다 다시 만드는 것이라 정상이다.
- **메일:** API 제약으로 `SPEND_ALERT_EMAILS`의 첫 주소만 받는다. 예산 알림은 전부 받는다.

## 3. 검증 및 배포

| 방식 | 용도 | 인증 |
|---|---|---|
| 로컬 (`make`) | 코드를 고치면서 plan·검증. 급할 때 apply | `terraform/accounts/main/.env` |
| GitHub CI | 실제 적용. main 에 push 하면 plan, 내가 승인하면 apply | GitHub Secrets |

### 로컬: 처음 한 번

```bash
brew install tfenv terragrunt direnv
tfenv install
cd terraform/accounts/main
cp .env.example .env   # 값 넣기
direnv allow           # 이 폴더에 들어오면 .env 를 자동으로 읽는다
```

| `.env` 변수 | 용도 |
|---|---|
| `CLOUDFLARE_API_TOKEN` | Cloudflare API 토큰 |
| `CLOUDFLARE_ACCOUNT_ID` | 계정 ID |
| `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` | R2 state 버킷 키 |
| `SPEND_ALERT_EMAILS` | 알림 받을 메일. 여러 개면 쉼표로 |
| `STATE_BUCKET` | (선택) 버킷 이름. 기본 `cf-tf-hans-tfstate` |

### 로컬: make 명령

`terraform/accounts/main`에서 실행한다 (`.env`가 이 폴더에서 읽히기 때문). `WORKING_DIR`를 주면 그 유닛만, 안 주면 전체 유닛이 대상이다.

| 명령 | 하는 일 |
|---|---|
| `make tf-plan` | 전체 plan (Cloudflare 에 바꾸는 것 없음) |
| `make tf-plan WORKING_DIR=rulesets` | 유닛 하나만 plan |
| `make tf-apply WORKING_DIR=rulesets` | 유닛 하나 apply. plan 을 확인한 뒤에만 |
| `make tf-validate` | fmt 검사 + 문법 검사 (Cloudflare 접속 안 함) |
| `make tf-init` | init 다시 하기 (backend 설정이 바뀌었을 때) |
| `make tf-lock` | provider lock 파일 갱신 (provider 버전을 바꿨을 때. 리눅스·맥 해시) |
| `make tf-clean` | `.terragrunt-cache`, `.terraform` 지우기 |

저장소 루트에서 실행하는 명령 (`.env` 필요 없음):

| 명령 | 하는 일 |
|---|---|
| `make tf-fmt WORKING_DIR=terraform` | 코드 정렬 (terraform, terragrunt) |
| `make tf-test WORKING_DIR=terraform/catalog/modules` | 모듈 테스트 |

### GitHub CI: 실제 적용

[.github/workflows/terraform.yml](.github/workflows/terraform.yml)

1. 모든 push: fmt 검사, validate, 모듈 테스트
2. main 브랜치: plan. destroy·replace 가 있으면 요약에 경고
3. apply: GitHub `production` 환경에서 내가 승인해야 실행

GitHub 설정 (2026-12-25 완료):

| 종류 | 이름 |
|---|---|
| Secrets | `CLOUDFLARE_API_TOKEN`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `SPEND_ALERT_EMAILS` |
| Variables | `CLOUDFLARE_ACCOUNT_ID` |
| Environment | `production`: 본인 승인, main 브랜치만 |

- Cloudflare 는 GitHub OIDC 로그인을 지원하지 않아서 토큰을 Secrets 에 둔다.
- 로컬 `.env`의 토큰을 바꾸면 GitHub Secret 도 같이 바꾼다.

### API 토큰 권한

| 대상 | 권한 |
|---|---|
| 존 (두 존) | Edit: Zone Settings, DNS, Workers Routes, Zone WAF, Config Rules, Dynamic Redirect, Cache Rules, Transform Rules, Origin Rules, Bot Management<br>Read: Zone, Analytics |
| 계정 | Edit: Workers Scripts, Workers R2 Storage, Notifications, Billing<br>Read: Account Settings |

- 존 권한은 대시보드에서 "영역(Zone)" 정책을 따로 추가해야 한다. 계정 정책에 넣어도 적용되지 않는다.
- R2 state 키는 따로 만든 토큰 `cf-tf-hans-state-r2`(버킷 하나 읽기·쓰기)를 쓴다.

## 4. 되돌리기·급할 때

| 상황 | 방법 |
|---|---|
| 규칙 하나 끄기 | 그 규칙에 `enabled = false` → apply |
| 급하게 차단 규칙 끄기 | 대시보드 Security → WAF 에서 끄기 (다음 apply 때 다시 켜짐) |
| Workers 가 지출 정책으로 멈춤 | 대시보드 Billing → Spend policies 에서 끄거나, `spend_policies` 금액을 올리고 apply |
| 리소스를 관리에서만 빼기 | 코드에서 지우기 전에 `removed { lifecycle { destroy = false } }`. 그냥 지우면 실제로 삭제됨 |

## 5. 할 일

해야 할 일:

- [ ] CI 에서 지출 정책 apply 승인 (무료 플랜이면 Cloudflare 가 거부할 수 있음)
- [ ] Workers Paid 결제 (대시보드)
- [ ] 이전 토큰 폐기. 그 뒤 `.env`의 `OLD_CLOUDFLARE_API_TOKEN` 줄 삭제
- [ ] 토큰 권한을 위 표만큼 줄이기 (지금은 계정 권한이 전부 있음). 바꾸면 GitHub Secret 도 교체
- [ ] Google Search Console, 네이버 서치어드바이저에서 수집 테스트
- [ ] 하루 이틀 뒤 Security Events 에서 막힌 요청 확인

결정 대기:

- **workers.dev 끄기:** 이 주소로 들어오면 차단 규칙을 우회한다. 끄는 것을 추천 (앱 저장소 wrangler 에 `workers_dev = false`)
- **개발 서버 `develop.medifinder.kr` 접근 제한:** robots Disallow / 내 IP만 / Cloudflare Access 중에서
- **다른 검색엔진 허용 여부:** Yandex 등

## 6. 변경 이력

| 날짜 | 내용 |
|---|---|
| 2026-12-24 | 프로젝트 생성. state 는 R2. 예전 초안 두 곳과 hans-assistant 의 `cloudflare/`를 버리고 여기로 합침 |
| 2026-12-24 | 기존 Cloudflare 설정 45개 import (Cloudflare 변경 없음). plzhans.com 개인 레코드 15개는 관리에서 뺌 |
| 2026-12-24 | 구조를 앱별 폴더에서 인프라별 유닛 + `<인프라>_<카테고리>.hcl`로 바꿈 |
| 2026-12-24 | medifinder.kr 봇 차단·속도 제한 적용. 허용 목록 방식을 시도했다가 차단 목록 방식으로 되돌림. SEO 분석 봇도 막기로 함 |
| 2026-12-24 | 봇 차단을 두 존 공통으로 (`ruleset_bots.hcl`) |
| 2026-12-25 | AI 봇은 Cloudflare 관리형 차단으로 (학습·AI 검색·에이전트 모두 block). 직접 규칙은 Exa·meta-webindexer 만 남김 |
| 2026-12-25 | 예산 알림 가져옴: $6 단계 추가, 메일 변경. 지출 정책 기준을 `account.hcl`로 |
| 2026-12-25 | 지출 정책을 스크립트에서 `spend` 유닛으로 옮김 (state 로 관리) |
| 2026-12-25 | 공개 저장소와 GitHub Actions CI 추가. Secrets·Variables·`production` 환경 설정 |
| 2026-12-25 | README 를 읽는 사람 기준으로 다시 정리. RESOURCES.md 삭제 (내용은 README "구성"으로) |

## 7. 현재 상태 (2026-12-25)

| 항목 | 상태 |
|---|---|
| 기존 설정 이관 | 완료. 대시보드에 있던 45개를 import |
| 봇 차단 | 두 존 모두 적용 |
| 속도 제한 | medifinder.kr 적용 |
| 예산 알림 | 적용 ($6, 10, 20, 50, 100) |
| 지출 정책 (초과 요금 차단) | **apply 대기**. CI 에서 `production` 승인을 기다리는 중 |
| 전체 plan | spend 1개 추가 말고는 변경 없음 |
