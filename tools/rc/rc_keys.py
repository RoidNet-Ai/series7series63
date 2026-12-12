#!/usr/bin/env python3
"""Push store credentials from CI secrets into RevenueCat (never prints values),
create missing iOS discount products, attach to entitlement + welcome offering,
then verify configured flags. Idempotent."""
import json, os, urllib.request, urllib.error

P = "proje0e35229"
IOS = "app643a72a762"
AND = "appc99a9cf495"
ENT = "entlb2bedbd8ad"
KEY = os.environ["REVENUECAT_DEV_KEY"].strip()

def req(method, path, body=None):
    r = urllib.request.Request("https://api.revenuecat.com/v2" + path, method=method,
        data=json.dumps(body).encode() if body is not None else None,
        headers={"Authorization": "Bearer " + KEY, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(r) as resp:
            return resp.status, json.loads(resp.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b"{}")

def flags():
    s, d = req("GET", f"/projects/{P}/apps?limit=100")
    out = {}
    for a in d.get("items", []):
        det = a.get("app_store") or a.get("play_store") or {}
        out[a["id"]] = {k: v for k, v in det.items() if isinstance(v, bool) or v is None}
    return out

print("before:", json.dumps(flags()))
body = {"app_store": {
    "bundle_id": "com.roidnet.series7series63",
    "app_store_connect_api_key": os.environ["ASC_KEY_P8"].strip(),
    "app_store_connect_api_key_id": "XNCL6YSP92",
    "app_store_connect_api_key_issuer": "b2ce6a35-e81a-49bf-8d70-71266b8ae739",
    "subscription_private_key": os.environ["ASC_SUBSCRIPTION_KEY_P8"].strip(),
    "subscription_key_id": os.environ["ASC_SUBSCRIPTION_KEY_ID"].strip(),
    "subscription_key_issuer": os.environ["ASC_SUBSCRIPTION_ISSUER_ID"].strip(),
    "app_store_connect_vendor_number": "91129713",
}}
s, d = req("POST", f"/projects/{P}/apps/{IOS}", body)
print("update ios app ->", s, d.get("type", "ok") if s >= 400 else "ok")
# Play service account if missing
f = flags()
play_ok = any(v.get("play_service_account_credentials_configured") for v in f.values())
print("play configured:", play_ok)
if not play_ok and os.environ.get("PLAY_SA_JSON"):
    s, d = req("POST", f"/projects/{P}/apps/{AND}",
               {"play_store": {"package_name": "com.roidnet.series7series63",
                               "play_service_account_credentials_json": os.environ["PLAY_SA_JSON"]}})
    print("update android app ->", s)
# iOS discount products
s, d = req("GET", f"/projects/{P}/products?limit=100")
have = {(p.get("app_id"), p.get("store_identifier")): p["id"] for p in d.get("items", [])}
new_ids = []
for sid, typ in [("com.roidnet.series7series63.pro_yrdisc", "subscription"),
                 ("com.roidnet.series7series63.pro_lifetime_discount", "non_consumable")]:
    if (IOS, sid) in have:
        print("product exists", sid); new_ids.append(have[(IOS, sid)]); continue
    s, d = req("POST", f"/projects/{P}/products",
               {"store_identifier": sid, "type": typ, "app_id": IOS})
    print("create", sid, "->", s, d.get("id", d.get("type")))
    if d.get("id"): new_ids.append(d["id"])
if new_ids:
    s, d = req("POST", f"/projects/{P}/entitlements/{ENT}/actions/attach_products",
               {"product_ids": new_ids})
    print("attach entitlement ->", s, d.get("type", ""))
    # welcome packages: $rc_annual pkge56dfdf5623, $rc_lifetime pkge0d8e348e0e
    for pkg, pid in [("pkge56dfdf5623", new_ids[0])] + ([("pkge0d8e348e0e", new_ids[1])] if len(new_ids) > 1 else []):
        s, d = req("POST", f"/projects/{P}/packages/{pkg}/actions/attach_products",
                   {"products": [{"product_id": pid, "eligibility_criteria": "all"}]})
        print("attach package", pkg, "->", s, d.get("type", ""))
print("after:", json.dumps(flags()))
