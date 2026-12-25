# resource-tags

Cloudflare [Resource Tagging](https://developers.cloudflare.com/resource-tagging/) 으로 리소스에 태그를 단다. 대시보드 Manage Account > Resource Tagging 에서 태그로 걸러 볼 수 있다.

provider 에 리소스가 없어 `terraform_data` + `local-exec` 로 REST API 를 직접 부른다 (#1 참고). 다른 모듈이 안에서 부른다.

- 만들 때 PUT (태그를 통째로 바꿈), 지울 때 DELETE.
- 태그나 대상이 바뀌면 replace (지우고 다시 단다).
- 대시보드에서 따로 단 태그는 다음 apply 때 덮어쓴다. 대시보드에서 바꾼 것은 감지하지 않는다.
- 실행하는 곳에 python3 와 `CLOUDFLARE_API_TOKEN` 이 있어야 한다.

| 입력 | 설명 |
|---|---|
| `tags` | 모든 대상에 다는 공통 태그 |
| `resources` | `{ <key> = { scope = zones\|accounts, scope_id, type, id, tags? } }` |
