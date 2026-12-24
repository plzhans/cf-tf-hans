#!/usr/bin/env bash
# state 용 R2 버킷을 만든다 (이미 있으면 아무것도 안 한다)
# Terraform 으로 만들면 state 를 둘 곳이 없어 API 로 한 번만 만든다
#   scripts/create-state-bucket.sh            # 확인만
#   scripts/create-state-bucket.sh --apply    # 만들기
# 필요: 계정에서 R2 켜기(대시보드), 토큰 권한 Account > Workers R2 Storage > Edit
set -euo pipefail
cd "$(dirname "$0")/../terraform/accounts/main"

APPLY=false
[[ "${1:-}" == "--apply" ]] && APPLY=true

set -a; source .env; set +a
BUCKET="${STATE_BUCKET:-cf-tf-hans-tfstate}"
API="https://api.cloudflare.com/client/v4/accounts/${CLOUDFLARE_ACCOUNT_ID}/r2/buckets"

api() { curl -sS -H "Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" -H "Content-Type: application/json" "$@"; }

resp="$(api "$API/$BUCKET")"
if grep -q '"success":true' <<<"$resp"; then
  echo "이미 있음: $BUCKET"
  exit 0
fi
if grep -q '10042' <<<"$resp"; then
  echo "R2 가 꺼져 있다. 대시보드 → R2 에서 먼저 켠다" >&2
  exit 1
fi

if ! $APPLY; then
  echo "없음: $BUCKET (만들려면 --apply)"
  exit 0
fi

# 한국에서 주로 쓰므로 아시아 태평양
api -X POST "$API" --data "{\"name\":\"$BUCKET\",\"locationHint\":\"apac\"}" | python3 -c '
import json,sys
d=json.load(sys.stdin)
print("생성:", d["result"]["name"], d["result"].get("location")) if d.get("success") else sys.exit("실패: %s" % d.get("errors"))'
