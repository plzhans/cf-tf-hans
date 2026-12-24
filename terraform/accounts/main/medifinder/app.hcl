locals {
  app = "medifinder"

  # medifinder 전용 존. 존 단위 룰셋(WAF, 속도 제한)을 이 앱이 단독으로 가진다
  zone_name = "medifinder.kr"

  # 봇 차단 예외로 둘 내 API·모니터링 User-Agent (소문자, 부분 일치)
  allowed_user_agents = []

  rate_limit = {
    # 정적 파일(경로에 . 포함)과 검증된 봇은 세지 않는다. Free: 10초 / IP / 10초 차단 고정
    requests_per_10s = 20
  }
}
