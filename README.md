# cf-tf-hans

개인 사이트의 [Cloudflare](https://www.cloudflare.com) 인프라 설정을 보관하고 관리하기 위한 Terraform 프로젝트다.

- **대상:** [medifinder.kr](https://medifinder.kr), [plzhans.com](https://plzhans.com)
- **로컬:** `.env` + `make`로 검증·plan
- **적용:** GitHub Actions CI

| 도구 | 버전 |
|---|---|
| Terraform | 1.17.3 (`.terraform-version`) |
| Terragrunt | 1.2.4 (`.terragrunt-version`) |
| Cloudflare provider | 5.30.0 |
| external provider | 2.4.2 (지출 정책 조회용) |

## 1. 구성

| 폴더 (`terraform/accounts/main/`) | 관리하는 것 |
|---|---|
| `r2` | state 버킷 |
| `dns` | DNS 레코드 |
| `rulesets` | WAF, 속도 제한, 리디렉트 등 룰셋 |
| `settings` | 존 설정 |
| `bots` | AI 봇 차단 설정 |
| `notifications` | 예산 알림 |
| `spend` | 지출 정책 |
| `workers` | Worker 커스텀 도메인, 라우트 |

지출 기준, 알림 금액은 [account.hcl](terraform/accounts/main/account.hcl)에서 바꾼다.

## 2. 보호 정책

검색엔진, 일반 방문자, 링크 미리보기는 막지 않는다. 기본은 허용하고 아래만 막는다.

| 대상 | 방법 |
|---|---|
| AI 학습·검색·에이전트 봇 | Cloudflare 관리형 차단 |
| Exa, meta-webindexer, SEO 분석 봇, 검색엔진 사칭, 스크래퍼 | 직접 만든 WAF 규칙 (두 존 공통) |
| 과도한 요청 (IP당 10초 20회 초과) | 속도 제한 (medifinder.kr) |
| 비용 | 예산 알림 ($6~100 메일), 지출 정책 (Workers 초과 요금 1센트부터 차단) |

> 지출 정책은 Cloudflare provider 에 리소스가 없다 ([이슈 #7473](https://github.com/cloudflare/terraform-provider-cloudflare/issues/7473)). 그래서 `terraform_data` + `local-exec` 훅으로 REST API 를 직접 불러 만들고, state 에 남겨 중복 생성을 막는다 ([spend-policies 모듈](terraform/catalog/modules/cloudflare/spend-policies/README.md)).

## 3. 검증 및 배포

### 로컬

```bash
cd terraform/accounts/main
cp .env.example .env && direnv allow   # 처음 한 번

make tf-validate                        # 문법·fmt 검사
make tf-plan                            # 전체 plan
make tf-plan WORKING_DIR=rulesets       # 유닛 하나
make tf-apply WORKING_DIR=rulesets      # 급할 때만
```

### CI

push 하면 검증, main 이면 plan, GitHub `production` 환경에서 승인하면 apply.
인증은 GitHub Secrets 에 넣은 토큰을 쓴다 (`.env`의 토큰을 바꾸면 같이 바꾼다).
