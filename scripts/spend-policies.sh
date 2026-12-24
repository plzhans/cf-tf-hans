#!/usr/bin/env bash
# Workers 지출 정책. 기준(이름, 금액, 동작)은 terraform/accounts/main/account.hcl 의 spend_policies 에 있다.
# provider 에 리소스가 없어 cf CLI 로 만든다.
# 기본은 dry-run: 기존 정책을 조회하고 만들 명령만 보여 준다. --apply 를 줘야 만든다
#   scripts/spend-policies.sh                 # 메일은 .env 의 SPEND_ALERT_EMAILS (쉼표로 여러 개)
#   scripts/spend-policies.sh --email a@b.c,d@e.f   # 메일 직접 지정
#   scripts/spend-policies.sh --apply
# 기본료($5)를 뺀 초과 요금 기준. Workers, Durable Objects 만 막는다 (KV, R2 등은 못 막는다)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MAIN="$ROOT/terraform/accounts/main"

EMAIL=""
APPLY=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    --email) EMAIL="$2"; shift 2 ;;
    --apply) APPLY=true; shift ;;
    --dry-run) APPLY=false; shift ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac
done

# .env 를 읽는다 (값은 출력하지 않는다)
if [[ -f "$MAIN/.env" ]]; then set -a; . "$MAIN/.env"; set +a; fi

# account.hcl 의 locals 를 terragrunt 로 읽는다 (r2 유닛이 account.hcl 을 읽고 있다)
ACCOUNT_JSON="$(cd "$MAIN/r2" && terragrunt render --format json --out /dev/stdout 2>/dev/null \
  | python3 -c 'import json,sys; t=sys.stdin.read(); print(json.dumps(json.loads(t[t.index("{"):])["locals"]["account"]))')"

[[ -n "$EMAIL" ]] || EMAIL="$(python3 -c 'import json,sys; print(",".join(json.loads(sys.argv[1]).get("spend_alert_emails",[])))' "$ACCOUNT_JSON")"
[[ -n "$EMAIL" ]] || { echo "알림 메일이 없다: .env 의 SPEND_ALERT_EMAILS 또는 --email" >&2; exit 1; }
# 주소마다 --notification-email 을 하나씩 붙인다 (cf CLI 가 여러 개를 받는 방식은 설치 후 확인)
EMAIL_ARGS=()
IFS=',' read -r -a _emails <<<"$EMAIL"
for e in "${_emails[@]}"; do e="${e// /}"; [[ -n "$e" ]] && EMAIL_ARGS+=(--notification-email "$e"); done
command -v cf >/dev/null || { echo "cf CLI 가 없다 (https://developers.cloudflare.com/billing/manage/spend-management/cli/)" >&2; exit 1; }

# 이름|product|금액(센트)|동작
POLICIES=()
while IFS= read -r line; do POLICIES+=("$line"); done < <(python3 -c '
import json,sys
for p in json.loads(sys.argv[1])["spend_policies"]:
    print("|".join([p["name"], p["product"], str(p["threshold_cents"]), p["action"]]))' "$ACCOUNT_JSON")

echo "== account.hcl 기준"
printf '  %s\n' "${POLICIES[@]}"

echo "== 기존 정책"
EXISTING="$(cf billing spend-policies list)"
echo "$EXISTING"

for p in "${POLICIES[@]}"; do
  IFS='|' read -r name product cents action <<<"$p"
  if grep -qF "$name" <<<"$EXISTING"; then
    echo "== 건너뜀 (이미 있음. 금액을 바꾸려면 대시보드나 cf CLI 로 수정): $name"
    continue
  fi
  cmd=(cf billing spend-policies create --name "$name" --product-id "$product" --enabled true
    --threshold-cents "$cents" --action "$action" "${EMAIL_ARGS[@]}")
  if $APPLY; then
    echo "== 생성: $name"
    "${cmd[@]}"
  else
    printf '== dry-run:'; printf ' %q' "${cmd[@]}"; echo
  fi
done
