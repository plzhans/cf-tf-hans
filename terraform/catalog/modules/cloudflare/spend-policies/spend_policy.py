#!/usr/bin/env python3
"""Cloudflare 지출 정책(billing spend-policies) 훅. provider 에 리소스가 없어 REST API 를 직접 부른다.

  read    external 데이터 소스용. stdin {"account_id"} -> {"<이름>": "<product>|<cents>|<action>|<enabled>|<email>"}
  upsert  같은 이름이 있으면 고치고(PUT, If-Match), 없으면 만든다(POST)
  delete  같은 이름을 지운다(DELETE, If-Match). 없으면 그냥 넘어간다

토큰은 CLOUDFLARE_API_TOKEN 환경 변수로만 받고 출력하지 않는다. 정책 값은 SP_* 환경 변수로 받는다.
"""
import json
import os
import sys
import urllib.error
import urllib.request

API = "https://api.cloudflare.com/client/v4"


def call(method, path, body=None, headers=None):
    token = os.environ.get("CLOUDFLARE_API_TOKEN")
    if not token:
        sys.exit("CLOUDFLARE_API_TOKEN 이 없다")
    req = urllib.request.Request(API + path, method=method, data=None if body is None else json.dumps(body).encode())
    req.add_header("Authorization", "Bearer " + token)
    req.add_header("Content-Type", "application/json")
    for k, v in (headers or {}).items():
        req.add_header(k, v)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        sys.exit(f"{method} {path.split('/billing/')[-1]} -> {e.code}: {e.read().decode(errors='replace')[:500]}")


def base(account_id):
    return f"/accounts/{account_id}/billing/spend-policies"


def policies(account_id):
    return call("GET", base(account_id)).get("result") or []


def fingerprint(p):
    return "|".join([str(p.get("product_id")), str(p.get("threshold_cents")), str(p.get("action")),
                     str(bool(p.get("enabled"))).lower(), str(p.get("notification_email") or "")])


def find(account_id, name):
    return [p for p in policies(account_id) if p.get("name") == name]


def env(k):
    return os.environ.get("SP_" + k, "")


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "read":
        q = json.load(sys.stdin)
        print(json.dumps({p["name"]: fingerprint(p) for p in policies(q["account_id"]) if p.get("name")}))
        return

    account_id, name = env("ACCOUNT_ID"), env("NAME")
    if not account_id or not name:
        sys.exit("SP_ACCOUNT_ID, SP_NAME 이 필요하다")

    if cmd == "upsert":
        body = {"name": name, "product_id": env("PRODUCT"), "threshold_cents": int(env("THRESHOLD_CENTS")),
                "action": env("ACTION"), "enabled": env("ENABLED") == "true"}
        if env("EMAIL"):
            body["notification_email"] = env("EMAIL")
        found = find(account_id, name)
        if len(found) > 1:
            sys.exit(f"같은 이름의 정책이 {len(found)}개: {name}")
        if found:
            p = found[0]
            call("PUT", f"{base(account_id)}/{p['id']}", body, {"If-Match": str(p["version"])})
            print(f"updated: {name} ({p['id']})")
        else:
            r = call("POST", base(account_id), body)
            print(f"created: {name} ({(r.get('result') or {}).get('id')})")
    elif cmd == "delete":
        for p in find(account_id, name):
            call("DELETE", f"{base(account_id)}/{p['id']}", headers={"If-Match": str(p["version"])})
            print(f"deleted: {name} ({p['id']})")
    else:
        sys.exit("usage: spend_policy.py read|upsert|delete")


if __name__ == "__main__":
    main()
