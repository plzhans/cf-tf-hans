# _global

여러 앱이 같이 쓰는 단일 설정. 통으로 동작해서 앱마다 만들면 서로 덮어쓰는 것은 여기 한 곳에서만 관리한다.

- 넣는 것
  - 여러 앱이 같이 쓰는 존의 존 단위 설정: 룰셋(WAF, 속도 제한, 리디렉션 등, phase마다 하나), 존 설정, Bot Management 설정
    - 예: `plzhans.com` (hansapp, plzhans-landing, hans-blog가 같이 씀) → `_global/plzhans.com/<유닛>/`
  - 계정에 하나뿐인 설정: 알림 정책, 계정 멤버, state 버킷
- 넣지 않는 것
  - 한 앱만 쓰는 존의 설정 (예: `medifinder.kr` → `medifinder/`)
  - 레코드·호스트 단위로 따로 관리되어 서로 덮어쓰지 않는 것: DNS 레코드, Worker 커스텀 도메인·라우트 → 그 레코드를 쓰는 앱 폴더 (공용 존이어도)
- 존별 값은 `_global/<존>/zone.hcl`
- 지출 정책은 provider에 리소스가 없어 `scripts/spend-policies.sh`로 관리한다

유닛:

| 유닛 | 내용 |
|---|---|
| `state-bucket` | state 버킷 `cf-tf-hans-tfstate`. `scripts/create-state-bucket.sh`로 먼저 만들고 여기서 import (prevent_destroy) |
| `plzhans.com/` | 공용 존 plzhans.com 의 존 단위 설정 (rulesets, settings) |
