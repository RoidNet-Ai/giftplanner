# Fetch giftplanner AdMob app/unit IDs by exact name + platform and pin them in
# code/config. Logs show only last 4 digits. Secrets from env, never printed.
# Fails closed: missing/ambiguous records or incomplete units stop the run
# and nothing is written.
import os, json, urllib.request, urllib.parse, collections, pathlib, re, sys

NAMES = {"giftplanner", "Gift Budget Planner"}
data = urllib.parse.urlencode({
    "client_id": os.environ["ADMOB_CLIENT_ID"],
    "client_secret": os.environ["ADMOB_CLIENT_SECRET"],
    "refresh_token": os.environ["ADMOB_REFRESH_TOKEN"],
    "grant_type": "refresh_token",
}).encode()
tok = json.load(urllib.request.urlopen("https://oauth2.googleapis.com/token", data=data))["access_token"]

def get(path):
    r = urllib.request.Request("https://admob.googleapis.com" + path,
                               headers={"Authorization": "Bearer " + tok})
    return json.load(urllib.request.urlopen(r))

acc = get("/v1/accounts")["account"][0]["name"]

def listall(kind, key):
    out, page = [], ""
    while True:
        q = "?pageSize=1000" + (("&pageToken=" + urllib.parse.quote(page)) if page else "")
        d = get(f"/v1/{acc}/{kind}{q}")
        out += d.get(key, [])
        page = d.get("nextPageToken", "")
        if not page:
            return out

apps = listall("apps", "apps")
units = listall("adUnits", "adUnits")
byapp = collections.defaultdict(list)
for u in units:
    byapp[u.get("appId")].append(u)

found = {}
for a in apps:
    man = a.get("manualAppInfo") or {}
    name = (a.get("displayName") or man.get("displayName") or "").strip()
    if name.lower() not in {n.lower() for n in NAMES}:
        continue
    platform = a.get("platform")
    if platform in found:
        print(f"AMBIGUOUS platform={platform} name={name!r}")
        sys.exit(1)
    found[platform] = a
    print(f"FOUND platform={platform} name={name!r} app_tail=...{a.get('appId','')[-4:]} approval={a.get('appApprovalState')}")

if set(found) != {"ANDROID", "IOS"}:
    print("MISSING", sorted(set(found)))
    sys.exit(1)

fmt_key = {"BANNER": "banner", "INTERSTITIAL": "interstitial", "REWARDED": "rewarded",
           "NATIVE": "native", "APP_OPEN": "appOpen"}
ids = {}
for platform, a in found.items():
    m = {}
    for u in byapp.get(a["appId"], []):
        k = fmt_key.get(u.get("adFormat"))
        if k:
            if k in m:
                print(f"AMBIGUOUS unit platform={platform} format={k}")
                sys.exit(1)
            m[k] = u["adUnitId"]
            print(f"UNIT platform={platform} format={k} tail=...{u['adUnitId'][-4:]}")
    if set(m) != set(fmt_key.values()):
        print(f"UNITS_INCOMPLETE platform={platform} have={sorted(m)}")
        sys.exit(1)
    ids[platform] = {"app": a["appId"], **m}

# Pin into Dart config (pinned constants only).
dart_path = pathlib.Path("lib/core/ads/ad_config.dart")
t = dart_path.read_text()
pin_map = {
    "_pinnedAppAndroid": ids["ANDROID"]["app"],
    "_pinnedAppIos": ids["IOS"]["app"],
    "_pinnedBannerAndroid": ids["ANDROID"]["banner"],
    "_pinnedBannerIos": ids["IOS"]["banner"],
    "_pinnedInterstitialAndroid": ids["ANDROID"]["interstitial"],
    "_pinnedInterstitialIos": ids["IOS"]["interstitial"],
    "_pinnedRewardedAndroid": ids["ANDROID"]["rewarded"],
    "_pinnedRewardedIos": ids["IOS"]["rewarded"],
    "_pinnedNativeAndroid": ids["ANDROID"]["native"],
    "_pinnedNativeIos": ids["IOS"]["native"],
    "_pinnedAppOpenAndroid": ids["ANDROID"]["appOpen"],
    "_pinnedAppOpenIos": ids["IOS"]["appOpen"],
}
for const, value in pin_map.items():
    t, n = re.subn(rf"(static const String {const} = ')[^']*(';)",
                   rf"\g<1>{value}\g<2>", t)
    if n != 1:
        print("PIN_FAIL", const, n); sys.exit(1)
dart_path.write_text(t)

gradle = pathlib.Path("android/app/build.gradle.kts")
t = gradle.read_text()
t, n = re.subn(r'val pinnedAdmobAppId = "[^"]*"',
               f'val pinnedAdmobAppId = "{ids["ANDROID"]["app"]}"', t)
if n != 1:
    print("PIN_FAIL gradle", n); sys.exit(1)
gradle.write_text(t)

xc = pathlib.Path("ios/Flutter/Release.xcconfig")
t = xc.read_text()
if re.search(r"^ADMOB_APP_ID_IOS=", t, re.M):
    t = re.sub(r"^ADMOB_APP_ID_IOS=.*$", f'ADMOB_APP_ID_IOS={ids["IOS"]["app"]}', t, flags=re.M)
else:
    t = t.rstrip() + f'\nADMOB_APP_ID_IOS={ids["IOS"]["app"]}\n'
xc.write_text(t)
print("PINNED giftplanner android+ios, 5 units each")
