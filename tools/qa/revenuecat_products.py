#!/usr/bin/env python3
"""Ensure RevenueCat project/apps/products for giftplanner (prepared state).

Discovers the project that already holds com.roidnet.giftplanner; creates the
project and Play/App Store apps only in apply mode when none exists.
Products: pro_lifetime (6.99 USD) and pro_lifetime_discount
(4.99 USD), one-time, Apple ids bundle-prefixed, both attached to
entitlement `pro`, offerings default ($rc_lifetime) and discount
(lifetime_discount). Prices live in Play/App Store, not RevenueCat; store
records may not exist yet, so this prepares RC for exact matching at
store creation. Idempotent; plan mode writes nothing. Key from env only.
"""
import json, os, sys, time, urllib.error, urllib.request

PKG = "com.roidnet.giftplanner"
NAME = "Gift Budget Planner"
RC = "https://api.revenuecat.com/v2"
KEY = os.environ.get("REVENUECAT_DEV_KEY", "").strip()
APPLY = len(sys.argv) > 1 and sys.argv[1] == "apply"
_last = [0.0]

PRODUCTS = [("pro_lifetime", "Pro Lifetime"),
            ("pro_lifetime_discount", "Pro Lifetime Discount")]
OFFERINGS = {"default": [("$rc_lifetime", "pro_lifetime")],
             "discount": [("lifetime_discount", "pro_lifetime_discount")]}

def log(*a): print(*a, flush=True)

def rc(method, path, body=None):
    wait = 0.35 - (time.time() - _last[0])
    if wait > 0: time.sleep(wait)
    _last[0] = time.time()
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(RC + path, data=data, method=method, headers={
        "Authorization": f"Bearer {KEY}", "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=90) as resp:
            return resp.status, json.loads(resp.read().decode() or "{}")
    except urllib.error.HTTPError as e:
        payload = e.read().decode(errors="replace")
        try: return e.code, json.loads(payload or "{}")
        except json.JSONDecodeError: return e.code, {"raw": payload[:600]}

def items(path):
    out, url = [], path
    while url:
        st, data = rc("GET", url)
        if st >= 400:
            log("GET_FAIL", url, st, json.dumps(data)[:300]); return out
        out += data.get("items", [])
        url = data.get("next_page")
    return out

def main():
    if not KEY:
        log("FATAL REVENUECAT_DEV_KEY missing"); return 2
    projects = items("/projects?limit=100")
    log("PROJECTS", len(projects))
    found = None
    for p in projects:
        for a in items(f"/projects/{p['id']}/apps?limit=100"):
            ident = ((a.get("play_store") or {}).get("package_name")
                     or (a.get("app_store") or {}).get("bundle_id") or "")
            if ident == PKG:
                found = (p, a)
                log("FOUND", p["id"], p.get("name"), a.get("type"), a["id"], ident)
    if not found:
        log("NO_PROJECT_FOR", PKG)
        if not APPLY:
            log("PLAN would create project/apps/entitlement/products/offerings")
            return 0
        st, p = rc("POST", "/projects", {"name": NAME})
        log("CREATE_PROJECT", st, p.get("id"))
        if st >= 400: return 2
        pid = p["id"]
    else:
        pid = found[0]["id"]
    log("PROJECT_ID", pid)
    apps = items(f"/projects/{pid}/apps?limit=100")
    store_app = {}
    for a in apps:
        typ = a.get("type")
        ident = ((a.get("play_store") or {}).get("package_name")
                 or (a.get("app_store") or {}).get("bundle_id") or "")
        log("APP", typ, a["id"], ident)
        if typ in ("play_store", "app_store"):
            if ident != PKG:
                log("FATAL identity mismatch", typ, ident); return 2
            store_app[typ] = a
    for typ, body in [
        ("play_store", {"name": f"{NAME} (Play)", "type": "play_store",
                        "play_store": {"package_name": PKG}}),
        ("app_store", {"name": f"{NAME} (App Store)", "type": "app_store",
                       "app_store": {"bundle_id": PKG}})]:
        if typ not in store_app:
            log("MISSING_APP", typ)
            if APPLY:
                st, a = rc("POST", f"/projects/{pid}/apps", body)
                log("CREATE_APP", typ, st, a.get("id"))
                if st >= 400: return 2
                store_app[typ] = a
    if set(store_app) != {"play_store", "app_store"}:
        log("PLAN incomplete apps", sorted(store_app)); return 0 if not APPLY else 2

    ents = items(f"/projects/{pid}/entitlements?limit=100")
    ent = next((e for e in ents if e.get("lookup_key") == "pro"), None)
    log("ENTITLEMENT", bool(ent), (ent or {}).get("id"))
    if not ent and APPLY:
        st, ent = rc("POST", f"/projects/{pid}/entitlements",
                     {"lookup_key": "pro", "display_name": "Pro"})
        log("CREATE_ENTITLEMENT", st, ent.get("id"))
        if st >= 400: return 2

    products = items(f"/projects/{pid}/products?limit=100")
    def find(store, sid):
        return next((x for x in products
                     if x.get("app_id") == store_app[store]["id"]
                     and x.get("store_identifier") == sid), None)
    created = {}
    for logical, display in PRODUCTS:
        for store in ("play_store", "app_store"):
            sid = logical if store == "play_store" else f"{PKG}.{logical}"
            typ = "one_time" if store == "play_store" else "non_consumable"
            existing = find(store, sid)
            log("PRODUCT", store, sid, "exists" if existing else "missing")
            if existing:
                created[(store, logical)] = existing
            elif APPLY:
                st, prod = rc("POST", f"/projects/{pid}/products", {
                    "store_identifier": sid, "app_id": store_app[store]["id"],
                    "type": typ, "display_name": display, "title": "Pro"})
                log("CREATE_PRODUCT", store, sid, st, prod.get("id"))
                if st >= 400: return 2
                created[(store, logical)] = prod
    if APPLY and ent:
        ids = [p["id"] for p in created.values()]
        st, r = rc("POST", f"/projects/{pid}/entitlements/{ent['id']}/actions/attach_products",
                   {"product_ids": ids})
        log("ATTACH_ENTITLEMENT", st, json.dumps(r)[:200])

    offerings = items(f"/projects/{pid}/offerings?limit=100")
    for lookup, pkgs in OFFERINGS.items():
        off = next((o for o in offerings if o.get("lookup_key") == lookup), None)
        log("OFFERING", lookup, bool(off), (off or {}).get("id"))
        if not off and APPLY:
            st, off = rc("POST", f"/projects/{pid}/offerings",
                         {"lookup_key": lookup, "display_name": lookup.title()})
            log("CREATE_OFFERING", lookup, st, off.get("id"))
            if st >= 400: return 2
        if not off:
            continue
        existing_pkgs = items(f"/projects/{pid}/offerings/{off['id']}/packages?limit=100")
        for pkg_key, logical in pkgs:
            pkg = next((x for x in existing_pkgs if x.get("lookup_key") == pkg_key), None)
            log("PACKAGE", lookup, pkg_key, bool(pkg), (pkg or {}).get("id"))
            if not pkg and APPLY:
                st, pkg = rc("POST", f"/projects/{pid}/offerings/{off['id']}/packages",
                             {"lookup_key": pkg_key, "display_name": "Pro Lifetime"})
                log("CREATE_PACKAGE", pkg_key, st, pkg.get("id"))
                if st >= 400: return 2
            if pkg and APPLY:
                attach = [{"product_id": created[(s, logical)]["id"],
                           "eligibility_criteria": "all"}
                          for s in ("play_store", "app_store")
                          if (s, logical) in created]
                st, r = rc("POST", f"/projects/{pid}/packages/{pkg['id']}/actions/attach_products",
                           {"products": attach})
                log("ATTACH_PACKAGE", pkg_key, st, json.dumps(r)[:200])
    # Read-back
    log("READBACK products", [(x.get("store_identifier"), x.get("type"))
        for x in items(f"/projects/{pid}/products?limit=100")])
    log("READBACK offerings", [o.get("lookup_key")
        for o in items(f"/projects/{pid}/offerings?limit=100")])
    for typ, a in store_app.items():
        keys = items(f"/projects/{pid}/apps/{a['id']}/public_api_keys")
        log("PUBLIC_KEY", typ, "present" if keys else "missing",
            ("..." + keys[0].get("key", "")[-4:]) if keys else "")
    log("DONE", "apply" if APPLY else "plan")
    return 0

if __name__ == "__main__":
    sys.exit(main())
