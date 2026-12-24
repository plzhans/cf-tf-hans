#!/usr/bin/env bash
# Workers 지출 정책 (한도 $10 차단, $3 메일 알림). provider 에 리소스가 없어 cf CLI 로 만든다
# 기본은 dry-run: 기존 정책을 조회하고 만들 명령만 보여 준다. --apply 를 줘야 만든다
#   scripts/spend-policies.sh --email me@example.com
#   scripts/spend-policies.sh --email me@example.com --apply
# 기본료($5)를 뺀 초과 요금 기준. Workers, Durable Objects 만 막는다 (KV, R2 등은 못 막는다)
set -euo pipefail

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

[[ -n "$EMAIL" ]] || { echo "--email 이 필요하다" >&2; exit 1; }
command -v cf >/dev/null || { echo "cf CLI 가 없다 (https://developers.cloudflare.com/billing/manage/spend-management/cli/)" >&2; exit 1; }

# 이름, 금액(센트), 동작
POLICIES=(
  "Workers \$10 limit|1000|usage_block"
  "Workers \$3 alert|300|notification"
)

echo "== 기존 정책"
EXISTING="$(cf billing spend-policies list)"
echo "$EXISTING"

for p in "${POLICIES[@]}"; do
  IFS='|' read -r name cents action <<<"$p"
  if grep -qF "$name" <<<"$EXISTING"; then
    echo "== 건너뜀 (이미 있음): $name"
    continue
  fi
  cmd=(cf billing spend-policies create --name "$name" --product-id workers --enabled true
    --threshold-cents "$cents" --action "$action" --notification-email "$EMAIL")
  if $APPLY; then
    echo "== 생성: $name"
    "${cmd[@]}"
  else
    printf '== dry-run:'; printf ' %q' "${cmd[@]}"; echo
  fi
done
