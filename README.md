# cf-tf-hans

[![terraform](https://github.com/plzhans/cf-tf-hans/actions/workflows/terraform.yml/badge.svg)](https://github.com/plzhans/cf-tf-hans/actions/workflows/terraform.yml)
[![Terraform](https://img.shields.io/badge/Terraform-1.17.3-844FBA?logo=terraform&logoColor=white)](https://developer.hashicorp.com/terraform)
[![Terragrunt](https://img.shields.io/badge/Terragrunt-1.2.4-5C4EE5)](https://terragrunt.gruntwork.io)
[![Cloudflare provider](https://img.shields.io/badge/cloudflare%2Fcloudflare-5.30.0-F38020?logo=cloudflare&logoColor=white)](https://registry.terraform.io/providers/cloudflare/cloudflare/latest)
[![State: R2](https://img.shields.io/badge/state-Cloudflare%20R2-F38020?logo=cloudflare&logoColor=white)](https://developers.cloudflare.com/r2/)
[![Last commit](https://img.shields.io/github/last-commit/plzhans/cf-tf-hans)](https://github.com/plzhans/cf-tf-hans/commits/main)

개인 사이트의 [Cloudflare](https://www.cloudflare.com) 인프라 설정을 보관하고 관리하기 위한 Terraform 프로젝트다. 아래 웹사이트의 인프라를 Terraform 으로 관리한다.

- [medifinder.kr](https://medifinder.kr)
- [plzhans.com](https://plzhans.com)

## Requirements

| Name | Version |
|---|---|
| [Terraform](https://developer.hashicorp.com/terraform) | 1.17.3 |
| [Terragrunt](https://terragrunt.gruntwork.io) | 1.2.4 |
| [cloudflare/cloudflare](https://registry.terraform.io/providers/cloudflare/cloudflare/latest) | 5.30.0 |
| [hashicorp/external](https://registry.terraform.io/providers/hashicorp/external/latest) | 2.4.2 |

## Structure

`terraform/accounts/main/` 아래 폴더 단위로 관리한다. 계정 공통 값(지출 기준, 알림 금액)은 `account.hcl`에 있다.

| 폴더 | 관리 대상 | 요금 |
|---|---|---|
| `r2` | state 버킷 | 무료 (R2 무료 한도 10GB 안, 넘으면 종량제) |
| `dns` | DNS 레코드 | 무료 |
| `rulesets` | WAF, 속도 제한, 리디렉트 등 룰셋 | 무료 (Free 플랜 한도: WAF 커스텀 5개, 속도 제한 1개) |
| `settings` | 존 설정 | 무료 |
| `bots` | AI 봇 차단 | 무료 |
| `notifications` | 예산 알림 | 무료 |
| `spend` | 지출 정책 | 무료 (Workers Paid 에서 의미 있음) |
| `workers` | Worker 커스텀 도메인, 라우트 | 무료 (하루 10만 요청). Workers Paid 전환 예정: 월 $5 + 초과분 |

모듈은 `terraform/catalog/modules/cloudflare/`에 있다.

## Security Policy

검색엔진, 일반 방문자, 링크 미리보기는 막지 않는다. 기본은 허용하고 아래 대상만 막는다.

| 대상 | 방법 | 범위 |
|---|---|---|
| AI 학습·검색·에이전트 봇 | Cloudflare 관리형 차단 | 전체 |
| Exa, meta-webindexer, SEO 분석 봇, 검색엔진 사칭, 스크래퍼 | WAF 커스텀 규칙 | 전체 |
| 과도한 요청 (IP당 10초 20회 초과) | 속도 제한 | medifinder.kr |
| 비용 초과 | 예산 알림 ($6~100), 지출 정책 (Workers 초과 요금 1센트부터 차단) | 계정 |

## Usage

### Local

`.env` 를 인증에 쓰고 `make` 로 검증과 plan 을 한다. 명령은 모두 `terraform/accounts/main` 에서 실행한다.

```bash
cd terraform/accounts/main
```

최초 1회: `.env` 를 만들고 값을 채운다. `make` 는 `.env` 를 직접 읽지 않으니 환경 변수로 불러온 상태에서 실행한다.

```bash
cp .env.example .env
```

검증 (fmt, validate):

```bash
make tf-validate
```

전체 plan:

```bash
make tf-plan
```

폴더 단위 plan (예: rulesets):

```bash
make tf-plan WORKING_DIR=rulesets
```

### CI/CD

실제 적용은 GitHub Actions 로 한다. 인증은 GitHub Secrets 를 쓴다.

| 트리거 | 작업 |
|---|---|
| push | fmt, validate, test |
| main | plan |
| `production` 승인 | apply |
