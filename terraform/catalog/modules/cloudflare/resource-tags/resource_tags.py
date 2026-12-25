#!/usr/bin/env python3
"""Cloudflare Resource Tagging 훅. provider 에 리소스가 없어 REST API 를 직접 부른다.

  put     리소스의 태그를 통째로 바꾼다 (PUT). 대시보드에서 단 태그도 덮어쓴다
  delete  리소스의 태그를 모두 지운다 (DELETE). 리소스가 이미 없으면 그냥 넘어간다

토큰은 CLOUDFLARE_API_TOKEN 환경 변수로만 받고 출력하지 않는다. 대상은 RT_* 환경 변수로 받는다.
"""
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request

API = "https://api.cloudflare.com/client/v4"


def env(k):
    v = os.environ.get("RT_" + k, "")
    if not v:
        sys.exit(f"RT_{k} 가 없다")
    return v


def call(method, path, body=None):
    token = os.environ.get("CLOUDFLARE_API_TOKEN")
    if not token:
        sys.exit("CLOUDFLARE_API_TOKEN 이 없다")
    req = urllib.request.Request(API + path, method=method, data=None if body is None else json.dumps(body).encode())
    req.add_header("Authorization", "Bearer " + token)
    req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode(errors="replace")[:500]


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    scope, scope_id, rtype, rid = env("SCOPE"), env("SCOPE_ID"), env("TYPE"), env("ID")
    path = f"/{scope}/{scope_id}/tags"
    if cmd == "put":
        res = call("PUT", path, {"resource_id": rid, "resource_type": rtype, "tags": json.loads(env("TAGS"))})
        if res != 200:
            sys.exit(f"PUT tags {rtype} -> {res}")
    elif cmd == "delete":
        q = urllib.parse.urlencode({"resource_id": rid, "resource_type": rtype})
        res = call("DELETE", f"{path}?{q}")
        # 리소스가 먼저 지워졌으면 태그도 같이 없다
        if res != 204 and not (isinstance(res, tuple) and res[0] == 404):
            sys.exit(f"DELETE tags {rtype} -> {res}")
    else:
        sys.exit("usage: resource_tags.py put|delete")


if __name__ == "__main__":
    main()
