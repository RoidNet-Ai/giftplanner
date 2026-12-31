#!/usr/bin/env python3
"""RevenueCat store-credentials push for giftplanner (audit|apply).

Pushes ASC API key + subscription key + vendor number to the RevenueCat
App Store app and the Play service account to the Play app, from CI
secrets only, only when RevenueCat reports them unconfigured. Secret
values are never printed; only configured-flag booleans before/after.
Guarded to com.roidnet.giftplanner in project proja30411c0. Idempotent.
"""
import json, os, sys, urllib.error, urllib.request
MODE = (sys.argv[1] if len(sys.argv) > 1 else "audit").lower()
APPLY = MODE == "apply"
giftplanner = "giftplanner"; PKG = "com.roidnet.giftplanner"; PID = "proja30411c0"; VENDOR = "91129713"
RC = "https://api.revenuecat.com/v2"
KEY = os.environ.get("REVENUECAT_DEV_KEY", "").strip()
ASC_KEY_ID = os.environ.get("ASC_KEY_ID", "XNCL6YSP92")
ASC_ISSUER_ID = os.environ.get("ASC_ISSUER_ID", "b2ce6a35-e81a-49bf-8d70-71266b8ae739")
def log(*a): print(*a, flush=True)
def http(method, path, body=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(RC + path, data=data, method=method,
        headers={"Authorization": "Bearer " + KEY, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            raw = r.read(); return r.status, (json.loads(raw) if raw else {})
    except urllib.error.HTTPError as e:
        if e.code == 429: log("THROTTLE 429 revenuecat hard stop"); sys.exit(3)
        try: return e.code, json.loads(e.read().decode("utf-8", "replace") or "{}")
        except Exception: return e.code, {}
def items(path):
    out, url = [], path
    while url:
        st, d = http("GET", url)
        if st >= 400: log("GET_FAIL", url, st); return out
        out += d.get("items", []); nxt = d.get("next_page")
        url = nxt.replace(RC, "") if nxt else None
    return out
def pem(raw):
    raw = (raw or "").strip()
    if raw and "BEGIN" not in raw:
        raw = "-----BEGIN PRIVATE KEY-----\n" + raw + "\n-----END PRIVATE KEY-----"
    return raw
def flags(app):
    det = app.get(app["type"]) or {}
    return {**{k: v for k, v in det.items() if isinstance(v, bool)},
            "vendor_set": bool(det.get("app_store_connect_vendor_number"))}
def main():
    if not KEY: log("FATAL REVENUECAT_DEV_KEY empty"); return 2
    log("SECRETS_PRESENT", {n: bool(os.environ.get(n, "").strip()) for n in
        ["ASC_KEY_P8", "ASC_SUBSCRIPTION_KEY_P8", "ASC_SUBSCRIPTION_KEY_ID",
         "ASC_SUBSCRIPTION_ISSUER_ID", "GOOGLE_PLAY_SERVICE_ACCOUNT_JSON"]})
    apps = items(f"/projects/{PID}/apps?limit=100")
    by = {}
    for a in apps:
        det = a.get(a["type"]) or {}
        ident = det.get("package_name") or det.get("bundle_id")
        log("APP", a["type"], a["id"], ident, flags(a))
        if a["type"] in ("play_store", "app_store"):
            if ident != PKG: log("FATAL identity mismatch", a["type"], ident); return 2
            by[a["type"]] = a
    if set(by) != {"play_store", "app_store"}:
        log("FATAL store apps incomplete", sorted(by)); return 2
    errors = []
    apple, play = by["app_store"], by["play_store"]
    af = flags(apple)
    body = {"bundle_id": PKG}
    if not af.get("app_store_connect_api_key_configured"):
        body.update({"app_store_connect_api_key": pem(os.environ.get("ASC_KEY_P8", "")),
                     "app_store_connect_api_key_id": ASC_KEY_ID,
                     "app_store_connect_api_key_issuer": ASC_ISSUER_ID})
    if not af.get("subscription_key_configured"):
        body.update({"subscription_private_key": pem(os.environ.get("ASC_SUBSCRIPTION_KEY_P8", "")),
                     "subscription_key_id": os.environ.get("ASC_SUBSCRIPTION_KEY_ID", "").strip(),
                     "subscription_key_issuer": os.environ.get("ASC_SUBSCRIPTION_ISSUER_ID", "").strip()})
    if not af.get("vendor_set"):
        body["app_store_connect_vendor_number"] = VENDOR
    body = {k: v for k, v in body.items() if v}
    if len(body) > 1:
        log("CREDENTIALS_IOS_PLAN", sorted(body))
        if APPLY:
            if any(not os.environ.get(n, "").strip() for n in
                   ["ASC_KEY_P8", "ASC_SUBSCRIPTION_KEY_P8",
                    "ASC_SUBSCRIPTION_KEY_ID", "ASC_SUBSCRIPTION_ISSUER_ID"]):
                log("FATAL iOS credential secret empty in CI"); return 2
            st, _ = http("POST", f"/projects/{PID}/apps/{apple['id']}", {"app_store": body})
            log("CREDENTIALS_IOS_PUSH", st)
            if st >= 400: errors.append(f"ios push {st}")
            else:
                for env_name in ("production", "sandbox"):
                    st2, _ = http("POST", f"/projects/{PID}/apps/{apple['id']}/actions/configure_app_store_server_notifications",
                                  {"environment": env_name, "overwrite": False})
                    log("ASN", env_name, st2)
    else:
        log("CREDENTIALS_IOS_OK")
    pf = flags(play)
    if not pf.get("play_service_account_credentials_configured"):
        sa = os.environ.get("GOOGLE_PLAY_SERVICE_ACCOUNT_JSON", "").strip()
        log("CREDENTIALS_PLAY_PLAN sa_present", bool(sa))
        if APPLY:
            if not sa: errors.append("no Play SA secret")
            else:
                st, _ = http("POST", f"/projects/{PID}/apps/{play['id']}",
                             {"play_store": {"package_name": PKG,
                                             "play_service_account_credentials_json": sa}})
                log("CREDENTIALS_PLAY_PUSH", st)
                if st >= 400: errors.append(f"play push {st}")
    else:
        log("CREDENTIALS_PLAY_OK")
    # Independent read-back
    for a in items(f"/projects/{PID}/apps?limit=100"):
        if a["type"] in ("play_store", "app_store"):
            log("READBACK", a["type"], a["id"], flags(a))
            keys = items(f"/projects/{PID}/apps/{a['id']}/public_api_keys")
            log("PUBLIC_KEY", a["type"], "present" if keys else "missing")
    log("ERRORS", errors, "MODE", MODE)
    return 1 if errors else 0
if __name__ == "__main__":
    sys.exit(main())
