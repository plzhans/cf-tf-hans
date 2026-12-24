# cf-tf-hans

내 Cloudflare 계정을 Terragrunt로 관리한다. 인프라 종류(dns, rulesets, settings, workers, r2)마다 유닛 하나를 두고, 그 안에서 앱 카테고리별 파일(`<인프라>_<카테고리>.hcl`)로 나눈다. 두 존(`medifinder.kr`, `plzhans.com`)의 DNS, 룰셋, 존 설정, Worker 주소 연결을 관리하고, medifinder 봇 차단과 속도 제한을 더한다. 구조와 관례는 `~/projects/vpn-infra`를 따른다 (구현 설명은 [DEVELOP.md](DEVELOP.md), 만드는 리소스는 [RESOURCES.md](RESOURCES.md)).

## 폴더 구분

`terraform/accounts/main/` 아래에 인프라 종류마다 유닛(폴더, state 하나)을 둔다. 유닛의 `terragrunt.hcl`이 같은 폴더의 `<접두사>_<카테고리>.hcl`을 모두 읽어 합친다. 카테고리는 앱 단위이고, 존은 각 파일의 `zone`에 적는다.

| 유닛 | 모듈 | 파일 |
|---|---|---|
| `r2` | r2-bucket | state 버킷 (prevent_destroy). `terragrunt.hcl`만 |
| `dns` | dns-records | `dns_hansapp` (plzhans.com: api, admin, batch, local, docs-api), `dns_medifinder` (medifinder.kr: api, local, 인증 TXT) |
| `rulesets` | rulesets | `ruleset_hansapp`, `ruleset_landing`, `ruleset_telegram-exporter` (plzhans.com), `ruleset_medifinder` (medifinder.kr: waf, ratelimit, config, redirect) |
| `settings` | zone-settings | `setting_global` (plzhans.com: always_use_https, ipv6, replace_insecure_js, ssl), `setting_medifinder` (ipv6, replace_insecure_js) |
| `workers` | workers-domains | `worker_hansapp` (auth, console, docs, sitemap), `worker_landing` (plzhans.com 랜딩), `worker_medifinder` (web, sitemap) |

카테고리:

| 카테고리 | 내용 |
|---|---|
| `global` | 여러 앱이 같이 쓰는 존 전체 설정 (plzhans.com 존 설정) |
| `hansapp` | hansapp 호스트 (api, admin, batch, auth, console, docs) |
| `landing` | plzhans.com 랜딩과 blog.plzhans.com (코드: `~/projects/hans/hans-blog`) |
| `telegram-exporter` | telegram-exporter.plzhans.com (GitHub Pages) |
| `medifinder` | medifinder.kr 존 전체 |

덮어쓰기: 존 단위로 하나뿐인 것(phase 별 룰셋, 존 설정)은 유닛이 존·phase 별로 합쳐 하나로 만들므로 여러 카테고리 파일에 나눠 써도 서로 덮어쓰지 않는다. 같은 존의 존 설정은 한 파일에만 둔다 (plzhans.com 은 `setting_global`).

## 원칙

- 검색엔진(Googlebot, Bingbot, 네이버 Yeti, Daum)과 일반 방문자는 막지 않는다. 링크 미리보기(카카오톡, 페이스북, 슬랙 등)도 허용한다.
- AI 학습·AI 검색 봇, SEO 도구 봇, 스크래퍼 UA, 검색엔진 사칭 봇은 막는다. 애매하면 막지 않고 먼저 결정한다.
- `apply`와 지출 정책 생성은 plan과 차단 대상을 확인하고 승인한 뒤에만 한다. plan에 destroy나 replace가 있으면 멈춘다.
- Bot Fight Mode는 켜지 않는다 (WAF 규칙으로 예외를 줄 수 없다).

## 계정 현황 (2026-12-24 조사)

| 항목 | 값 |
|---|---|
| 계정 | (Free). Workers Paid 구독 없음 |
| 존 | `medifinder.kr`, `plzhans.com` (둘 다 Free) |
| medifinder.kr 서비스 | Workers 커스텀 도메인 (Pages 아님). `medifinder.kr` → `prod-medifinder-web`, `develop.medifinder.kr` → `dev-medifinder-web`, `/sitemap*` 라우트 → `*-medifinder-sitemap` |
| Pages / KV / D1 / Queues | 없음 |
| R2 | 2026-12-24 켬. state 버킷 `cf-tf-hans-tfstate` (APAC) |
| 지출 정책 | 없음 |
| 기존 WAF | `http_request_firewall_custom`, `http_ratelimit` 룰셋 없음 (import 대상 없음). 리디렉션 규칙(http→https, www→apex), robots.txt BIC 끄기 설정 규칙만 있음 |
| robots.txt | Cloudflare 관리형 robots.txt 켜짐 (Content-Signal, AI 봇 Disallow) |
| workers.dev | `prod-/dev-medifinder-web`, `prod-/dev-medifinder-sitemap` 모두 켜짐. 존 WAF를 거치지 않는 우회 경로 |

Workers 무료 한도(하루 10만, UTC 자정 초기화)는 계정 전체가 같이 쓴다. medifinder.kr이 넘기면 plzhans.com Worker(landing, blog, auth, console)도 같이 막힌다.

### 트래픽 원인 (확인됨)

Worker 실행 요청은 정적 파일(`/assets/...`)을 뺀 페이지 요청과 거의 같다 (12-23 기준 Worker 약 5.6만, 페이지 요청 약 5.5만).

12-23 07:00 ~ 12-24 07:00 UTC, medifinder.kr 페이지 요청:

| 봇 | 요청 | 비율 | 분류 (`cf.verified_bot_category`) |
|---|---|---|---|
| meta-webindexer (Meta AI 검색 색인) | 약 2.2만 | 40% | Page Preview |
| ExaUser / ExaSearchBot (Exa AI) | 약 2.0만 | 36% | AI Assistant / Search Engine Crawler |
| SEO 봇 (Semrush, SERanking, Ahrefs, DataForSeo) | 약 0.9만 | 16% | Search Engine Optimization |
| AI 검색 (Claude-SearchBot, OAI-SearchBot, Amzn-SearchBot) | 약 0.16만 | 3% | AI Search |
| 검색엔진 (Yandex, Bing 등) | 약 0.25만 | 4% | Search Engine Crawler |
| 분류 없음 (사람 포함) | 약 0.15만 | 3% | |

- 한도를 넘긴 12-19는 ExaSearchBot 하루 12.6만 요청이 원인이었다 (페이지 기준 전체 17.8만 중).
- Exa와 meta-webindexer는 카테고리가 검색엔진·미리보기로 잡혀서 카테고리만으로는 못 막는다. UA로 막는다.
- 개발 서버 `develop.medifinder.kr` 요청(하루 약 1.1만)의 95%가 meta-webindexer다. `x-robots-tag: noindex`는 있지만 robots.txt가 `Allow: /`라서 계속 수집한다.
- Yeti, Daum은 Cloudflare 봇 목록에 검색엔진 크롤러로 등록되어 있다. Googlebot, Bingbot은 AI Crawler 분류도 같이 달고 있다.

## 이관 현황 (2026-12-24)

예전 초안 프로젝트 두 곳(`~/projects/hans-api/terraform/cloudflare`, `~/projects/hans/plzhans-infra/terraform/plzhans`)은 쓰다가 버렸다. Cloudflare 관리는 이 프로젝트에서만 한다. 데이터는 초안을 참고해 실제 Cloudflare 값과 맞춰 옮겼다.

- 이관 때는 각 모듈이 이미 있는 리소스를 찾아 자동으로 import 했다 (DNS: name/type/content, 룰셋: phase, 커스텀 도메인: hostname, 라우트: pattern, 존 설정: 항상). 1단계 apply 뒤 그 코드는 지웠다. 앞으로 기존 리소스를 추가할 때는 `terragrunt import` (DEVELOP.md).
- 실제 state(R2)로 `make tf-plan`을 돌린 결과 (2026-12-24): **import 45, 새로 만듦 2(medifinder 봇 차단·속도 제한), 변경 0, 삭제 0**. 초안 값과 실제 값이 모두 같았다.
- **1단계 apply 완료 (2026-12-24)**: import 45건을 state 에 등록 (추가·변경·삭제 0). 이후 plan: r2, dns, settings, workers 는 변경 없음, rulesets 는 medifinder.kr waf·ratelimit 생성 2건만 남음 (2단계, 승인 대기).
- **2단계 apply 완료 (2026-12-24)**: medifinder.kr 봇 차단(firewall_custom 3규칙)·속도 제한(ratelimit) 룰셋 생성. 이후 전체 plan 변경 없음. 확인: 일반 브라우저·Daum 앱·카카오톡 미리보기 200, Googlebot/애드센스 사칭·GPTBot·curl·빈 UA 403.

| 유닛 | plan |
|---|---|
| `r2` | import 1 |
| `dns` | import 15 |
| `rulesets` | import 7 + 생성 2 (medifinder.kr waf, ratelimit) |
| `settings` | import 6 |
| `workers` | import 16 |

- DNS: 실제 레코드 중 코드에 없는 것은 Worker 커스텀 도메인 레코드(`AAAA 100::`, 읽기 전용), 그리고 아래 "관리하지 않는 것"의 plzhans.com 개인 레코드 15개다.

관리하지 않는 것:

| 대상 | 이유 / 관리하는 곳 |
|---|---|
| Worker 코드, workers.dev, `blog.plzhans.com` 커스텀 도메인 | 각 앱 저장소의 wrangler |
| Worker 커스텀 도메인이 만드는 `AAAA 100::` 레코드 | 커스텀 도메인이 관리 |
| `*.hvpn.plzhans.com` 레코드 | `~/projects/vpn-infra`(노드 Lambda)가 만들고 지운다 |
| plzhans.com 개인 레코드 15개: www, 메일(SPF·DMARC·DKIM), NAS, GitHub Pages, 인증 TXT(google-site-verification, GitHub Pages challenge 2개) | 2026-12-24 사용자 결정으로 Terraform 에서 뺐다. Cloudflare 에는 그대로 있고 대시보드에서 관리한다 |
| 존 자체 | 지우면 사이트가 모두 사라져 조회(data)만 한다 |
| workers.dev 서브도메인, 기본 알림 정책 | 기본값. 필요하면 유닛을 추가 |
| 지출 정책 | provider 미지원, `scripts/spend-policies.sh` |

## 차단 규칙

http_request_firewall_custom: [ruleset_medifinder.hcl](terraform/accounts/main/rulesets/ruleset_medifinder.hcl)의 `waf` (Free 최대 5개 중 3개 사용):

| 순서 | ref | 대상 | 동작 |
|---|---|---|---|
| 1 | `block_verified_bots` | Cloudflare 검증 봇(`cf.client.bot`) 중 허용 목록에 없는 것 전부 (AI, SEO, 모니터링, Exa, meta-webindexer 등) | block |
| 2 | `block_unverified_bots` | 검증 안 된 요청 중 UA에 bot / crawl / spider / scrap / slurp, 이름 목록(ExaUser, ChatGPT-User, Perplexity-User, anthropic-ai 등), 또는 검색엔진·애드센스 이름이 있는 것(사칭). 링크 미리보기와 `cubot`(휴대폰) 제외 | block |
| 3 | `block_scrapers` | python-requests, curl, wget, Go-http-client, okhttp, HeadlessChrome 등, 빈 UA | block |

허용 목록 (2026-12-24 사용자 결정: 검색엔진과 애드센스만 허용, 나머지 봇은 거절):
- 검색엔진: Googlebot, Google-InspectionTool(Search Console), Bingbot, Yeti(네이버), Daum (`daum/`, `daumoa`. Daum 앱 인앱 브라우저 `DaumApps`와 겹치지 않게)
- 애드센스: Mediapartners-Google, AdsBot-Google, Google-Display-Ads-Bot
- 링크 미리보기: facebookexternalhit, kakaotalk-scrap, Twitterbot, Slackbot, Discordbot, TelegramBot, LinkedInBot, WhatsApp
- 내 API·모니터링: `allowed_user_agents` (지금 비어 있음)

http_ratelimit: 같은 파일의 `ratelimit` (Free 1개): 검증된 봇이 아니고 경로에 `.`이 없는(페이지) 요청을 IP당 10초 20회 넘으면 10초 차단.

허용 규칙은 따로 두지 않는다. 위 규칙에 안 걸리면 통과한다.

## 사용법

### 준비 (처음 한 번)

```bash
brew install tfenv terragrunt direnv
tfenv install
cd terraform/accounts/main
cp .env.example .env   # 값 넣기
direnv allow
```

| 변수 | 용도 |
|---|---|
| `CLOUDFLARE_API_TOKEN` | provider, API 조회 |
| `CLOUDFLARE_ACCOUNT_ID` | R2 주소, 조회 |
| `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` | R2 state 버킷 키 |
| `STATE_BUCKET` | (선택) 버킷 이름, 기본 `cf-tf-hans-tfstate` |

### API 토큰 최소 권한

| 대상 | 권한 |
|---|---|
| Zone (medifinder.kr, plzhans.com) | Zone Read, Zone Settings Edit, DNS Edit, Workers Routes Edit, Zone WAF Edit, Config Rules Edit, Dynamic Redirect Edit, Cache Rules Edit, Transform Rules Edit, Origin Rules Edit, Analytics Read |
| Account | Workers Scripts Edit (커스텀 도메인), Account Settings Read |
| 지출 정책 | Account > Billing > Edit (정책을 만들 때만) |

2026-12-24 계정 토큰 2개를 API 로 만들어 `.env`에 넣었다 (값은 화면에 내지 않음):

| 토큰 (계정 소유) | 권한 | `.env` |
|---|---|---|
| `cf-tf-hans-terraform` | 두 존: Zone Read, Zone Settings / DNS / Workers Routes / Zone WAF / Config Settings / Dynamic URL Redirects / Cache Settings / Origin / Zone Transform Rules Write, Analytics Read, Bot Management Read. 계정: Workers Scripts Write, Account Settings Read, Workers R2 Storage Write, Account Analytics Read, Billing Read | `CLOUDFLARE_API_TOKEN` |
| `cf-tf-hans-state-r2` | 버킷 `cf-tf-hans-tfstate`의 Workers R2 Storage Bucket Item Write | `AWS_ACCESS_KEY_ID` = 토큰 ID, `AWS_SECRET_ACCESS_KEY` = 토큰 값의 SHA-256 |

이전 토큰(권한이 넓음)은 `.env`의 `OLD_CLOUDFLARE_API_TOKEN`에 남겨 두었다. 새 토큰으로 문제없으면 대시보드에서 폐기하고 그 줄을 지운다. 지출 정책을 만들 때는 Billing Edit 이 따로 필요하다.

### R2 state 버킷 (처음 한 번)

1. 대시보드 → R2 → 켜기 (API 로는 못 켠다. 2026-12-24 켬)
2. `scripts/create-state-bucket.sh --apply` → 버킷 `cf-tf-hans-tfstate` (apac). 이미 있으면 아무것도 안 한다. 토큰에 Account > Workers R2 Storage > Edit 필요 (2026-12-24 만듦). 이후에는 `r2` 유닛이 관리한다 (import 완료)
3. R2 → Manage API Tokens → Object Read & Write, 대상 버킷 하나 → `.env`에 키 2개

### 실행

```bash
cd terraform/accounts/main
make tf-plan                                  # 전체
make tf-plan WORKING_DIR=rulesets
make tf-apply WORKING_DIR=rulesets   # 승인 후
```

### 지출 정책 (Workers Paid 결제 후)

```bash
scripts/spend-policies.sh --email <메일>          # dry-run
scripts/spend-policies.sh --email <메일> --apply  # 승인 후
```

기본료 $5에 포함된 사용량을 넘어 요금이 1센트라도 붙으면 Workers를 차단하고 메일을 보낸다 (2026-12-24 사용자 결정, 방문자는 1103 오류). Workers, Durable Objects만 막는다 (KV, R2 등은 못 막는다). medifinder 는 Pages 가 아니라 Workers 라 Workers Paid 가 대상.

## 되돌리기

- 규칙 하나 끄기: 해당 규칙에 `enabled = false` → apply
- 봇 차단·속도 제한 전부 되돌리기: `ruleset_medifinder.hcl`에서 `rules.waf`, `rules.ratelimit`(와 `rulesets`의 같은 키)를 지우고 apply (원래 없던 룰셋이라 삭제된다)
- import 한 리소스를 관리에서만 빼기: 코드에서 지우기 전에 `removed { lifecycle { destroy = false } }`. 그냥 지우고 apply 하면 실제 리소스가 삭제된다
- 급할 때: 대시보드 → Security → WAF → Custom rules / Rate limiting rules에서 규칙 끄기 (다음 apply 때 다시 켜진다)
- 지출 정책: `cf billing spend-policies delete`

## 직접 해야 할 일

- [x] R2 켜기, 버킷 만들기
- [x] R2 API 토큰, Terraform 토큰 (API 로 만듦)
- [ ] 이전 토큰 폐기 (`OLD_CLOUDFLARE_API_TOKEN`)
- [ ] Workers Paid 결제 (대시보드)
- [ ] `cf` CLI 설치 (지출 정책)
- [ ] 적용 후 Google Search Console, 네이버 서치어드바이저에서 병원 상세 페이지 수집 테스트

## 결정 대기

- 개발 서버 `develop.medifinder.kr` 처리 (robots Disallow / 내 IP만 / Cloudflare Access)
- AI Assistant 분류(ChatGPT-User 같은 사용자 요청형) 차단 여부. ExaUser는 UA로 이미 막는다
- workers.dev 끄기 (사이트 저장소 wrangler 설정 `workers_dev = false`)
- `ai_bots_protection`: 공식 문서에 Googlebot·Bingbot 영향이 명시되지 않아 켜지 않음

## 변경 이력

- 2026-12-24: 프로젝트 생성. vpn-infra 구조(catalog/accounts, root.hcl, provider hcl, direnv, Makefile)를 따름. state는 R2로 결정. 1단계 조사 결과 기록, waf-custom / rate-limit 유닛 작성 (`make tf-validate` 통과, plan·apply 안 함).
- 2026-12-24: hans-assistant의 `cloudflare/`(plzhans.com용 Terraform, apply한 적 없음)를 지우고 이 프로젝트로 합침. `.env`는 이 프로젝트 `terraform/accounts/main/.env` 하나만 남김.
- 2026-12-24: Terraform/Terragrunt 공식 가이드(HashiCorp, Google Cloud, terraform-best-practices.com, Gruntwork)와 구조 비교. 모든 가이드가 요구하는 모듈 README 추가.
- 2026-12-24: 폴더를 계정 전역(`main/_global`)과 앱별(`main/medifinder`, `main/hansapp`)로 나눔. `medifinder.kr/zone.hcl` → `medifinder/app.hcl`. apply 전이라 state 이동 없음.
- 2026-12-24: `_global` 기준을 "여러 앱이 같이 쓰는 단일 설정(앱마다 만들면 덮어쓰는 것)"으로 정함. plzhans.com 존 설정은 `_global/plzhans.com/`에 둔다.
- 2026-12-24: 기존 Cloudflare 설정 조사. hans-api, plzhans-infra 두 프로젝트가 대부분을 이미 관리 중인 것을 확인해 기록. 이관은 결정 대기.
- 2026-12-24: 기존 Cloudflare 설정을 이 프로젝트로 이관 (예전 초안 두 곳은 폐기). 모듈 4개(rulesets, dns-records, zone-settings, workers-domains, 각각 자동 import), 유닛 10개. waf-custom / rate-limit 유닛은 `medifinder/rulesets/phases/`로 합침. 설정·Worker·headers 룰셋은 읽기 전용 plan 에서 변경 0 확인, DNS·나머지 룰셋은 토큰 권한 부족으로 미확인. apply 안 함.
- 2026-12-24: state 버킷 생성 스크립트 `scripts/create-state-bucket.sh` 추가. 계정에서 R2 가 꺼져 있어 아직 못 만듦.
- 2026-12-24: R2 켬(사용자). 스크립트로 state 버킷 `cf-tf-hans-tfstate`(APAC) 생성. `r2-bucket` 모듈과 `_global/state-bucket` 유닛 추가 (읽기 전용 plan: import 1, 변경 0).
- 2026-12-24: 계정 토큰 `cf-tf-hans-terraform`, `cf-tf-hans-state-r2`를 API 로 만들어 `.env`에 넣음. plzhans.com origin 룰셋(hansapp API 포트 7443/8443) 추가. 실제 state 로 전체 plan: import 64, 생성 2, 변경·삭제 0. apply 안 함.
- 2026-12-24: plzhans.com DNS 와 랜딩 Worker 도메인을 `_global/plzhans.com/`에서 새 앱 폴더 `plzhans/`로 옮김 (레코드 단위라 덮어쓰기가 없어 `_global` 대상이 아님). 옮긴 뒤 plan 동일 (import 16 / 2, 변경 0).
- 2026-12-24: `docs-api.plzhans.com`을 `hansapp/dns`로 옮기고 `plzhans/dns` 유닛을 지움. 나머지 개인 레코드 15개는 Terraform 관리에서 빼고 Cloudflare 에 그대로 둠 (apply 전이라 state 정리 없음).
- 2026-12-24: 앱 폴더 `plzhans/`를 `landing/`으로 이름 바꿈 (남은 게 hans-blog 랜딩 Worker 도메인뿐). plan 영향 없음.
- 2026-12-24: git 저장소로 만들고 첫 커밋. 룰셋 유닛 구조 변경: `phases/<phase>.hcl` 대신 유닛 폴더의 `<인프라>_<용도>.hcl`(waf, ratelimit, redirect, transform, cache, config, origin)을 공용 `terraform/accounts/rulesets.hcl`이 읽어 phase 별로 합친다. 합친 입력이 이전과 완전히 같고 plan 동일 (변경 0).
- 2026-12-24: 룰셋 파일을 앱 카테고리 단위 `ruleset_<카테고리>.hcl`로 다시 나눔 (plzhans.com: hansapp, landing, telegram-exporter / medifinder.kr: medifinder). 파일 안에서 phase 키로 규칙을 나눈다. 합친 입력이 이전과 같고 plan 동일 (변경 0).
- 2026-12-24: 폴더 구조를 앱별(`_global`, `hansapp`, `landing`, `medifinder`)에서 인프라별 유닛 5개(`r2`, `dns`, `rulesets`, `settings`, `workers`)로 바꿈. 각 유닛이 `<인프라>_<카테고리>.hcl`을 읽고, 존은 파일 안 `zone`에 적는다. 모듈 4개가 여러 존을 받도록 고침 (state 주소: `<카테고리>.<이름>`, 룰셋·설정은 `<존>/<phase|setting>`). `app.hcl`, `zone.hcl` 삭제 (medifinder 예외 UA·속도 제한 기준은 `ruleset_medifinder.hcl`로). apply 전이라 state 이동 없음. plan 합계 동일 (import 45, 생성 2, 변경·삭제 0).
- 2026-12-24: 1단계 apply. r2 1, dns 15, settings 6, workers 16, rulesets 7(기존 룰셋만 -target) import. Cloudflare 설정 변경 없음. 남은 plan 은 medifinder.kr 룰셋 생성 2건.
- 2026-12-24: import 정리. 모듈 5개에서 자동 import 블록과 기존 리소스 조회 data source 를 지움 (r2 `import_existing` 변수도). 정리 뒤 plan: r2·dns·settings·workers 변경 없음, rulesets 는 생성 2건 그대로.
- 2026-12-24: 봇 차단 방식을 허용 목록으로 바꿈 (검색엔진·애드센스·링크 미리보기만 허용, 검증 봇은 나머지 전부 차단, 미검증 봇 UA·사칭·스크래퍼 차단). Daum 패턴을 `daum/`, `daumoa`로 좁힘 (Daum 앱 사용자 오차단 방지). 지출 정책을 "초과 요금 1센트부터 차단" 하나로 바꿈 (스크립트만, 실행 안 함).
- 2026-12-24: 2단계 apply. medifinder.kr 에 봇 차단·속도 제한 룰셋 생성 (2 added). 외부에서 UA 별 요청으로 동작 확인. 개발 서버 접근 제한은 나중에 (사용자 결정). Sentry 는 브라우저가 sentry.io 로 직접 보내고 Uptime 모니터도 안 써서 예외 불필요.
