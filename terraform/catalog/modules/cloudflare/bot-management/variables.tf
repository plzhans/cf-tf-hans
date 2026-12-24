variable "zones" {
  description = "존 이름 => 봇 관리 설정. 안 넣은 항목은 건드리지 않는다"
  type = map(object({
    # AI 크롤러·에이전트 접근 정책 (행동별). block / only_on_ad_pages / disabled(허용), ai_training 은 disallow(robots.txt)도
    ai_training = optional(string) # 학습 (GPTBot, ClaudeBot, CCBot, Bytespider, Amazonbot, meta-externalagent 등)
    aisearch    = optional(string) # AI 검색 (OAI-SearchBot, Claude-SearchBot, PerplexityBot, Applebot 등)
    ai_user     = optional(string) # AI 에이전트 (ChatGPT-User, Claude-User, Perplexity-User 등)
    # Bot Fight Mode
    fight_mode = optional(bool)
    # Cloudflare 관리형 robots.txt
    is_robots_txt_managed = optional(bool)
  }))
  default  = {}
  nullable = false
}
