variable "zones" {
  description = "존 이름 => 봇 관리 설정. 안 넣은 항목은 건드리지 않는다"
  type = map(object({
    # Cloudflare 관리형 AI 크롤러 차단: block / disabled / only_on_ad_pages
    ai_bots_protection = optional(string)
    # Bot Fight Mode
    fight_mode = optional(bool)
    # Cloudflare 관리형 robots.txt
    is_robots_txt_managed = optional(bool)
    # 관리형 robots.txt 의 AI 학습 정책: disabled / disallow / block / only_on_ad_pages
    ai_training = optional(string)
  }))
  default  = {}
  nullable = false
}
