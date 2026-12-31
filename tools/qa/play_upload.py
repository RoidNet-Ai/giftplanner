import os, json, sys
import requests
from google.oauth2 import service_account
import google.auth.transport.requests as gtr
PKG=os.environ["PKG"]; SEND=os.environ.get("SEND","false")=="true"; TAG=os.environ.get("TAG","v1.1.0-2")
def log(*a): print(*a,flush=True)
slug=PKG.split(".")[-1]
gh={"Authorization":"Bearer "+os.environ["GH_TOKEN"],"Accept":"application/vnd.github+json"}
r=requests.get(f"https://api.github.com/repos/RoidNet-Ai/{slug}/releases/tags/{TAG}",headers=gh,timeout=60)
log("RELEASE",TAG,r.status_code)
aab=None
for a in r.json().get("assets",[]):
 if a["name"].endswith(".aab"):
  rr=requests.get(a["url"],headers={**gh,"Accept":"application/octet-stream"},timeout=600)
  log("AAB_DL",a["name"],rr.status_code,len(rr.content))
  if rr.status_code==200: aab=rr.content
if not aab: log("NO_AAB"); sys.exit(1)
sa=json.loads(os.environ["PLAY_SA_JSON"])
creds=service_account.Credentials.from_service_account_info(sa,scopes=["https://www.googleapis.com/auth/androidpublisher"])
creds.refresh(gtr.Request()); PH={"Authorization":"Bearer "+creds.token}
PB=f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}"
def play(m,path,body=None,raw=None,ctype=None,base=PB):
 h=dict(PH)
 if ctype: h["Content-Type"]=ctype
 r=requests.request(m,base+path,headers=h,json=body,data=raw,timeout=600)
 try: d=r.json()
 except: d={"raw":r.text[:600]}
 log("PLAY",m,path.split("?")[0],r.status_code,json.dumps(d)[:600])
 return r.status_code,d
s,d=play("POST","/edits",{}); eid=d["id"]
s,d=play("POST",f"/edits/{eid}/bundles?uploadType=media",raw=aab,ctype="application/octet-stream",base=f"https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/{PKG}")
vc=d.get("versionCode"); log("BUNDLE_VC",vc)
if not vc: sys.exit(1)
notes=[{"language":"en-US","text":"✨ First release, in English and Arabic."},
       {"language":"ar","text":"✨ الإصدار الأول، بالعربية والإنجليزية."}]
status="completed" if SEND else "draft"
play("PUT",f"/edits/{eid}/tracks/production",{"track":"production","releases":[{"name":"1.1.0","versionCodes":[str(vc)],"status":status,"releaseNotes":notes}]})
s,d=play("POST",f"/edits/{eid}:validate",{}); log("VALIDATE",s)
s,d=play("POST",f"/edits/{eid}:commit",{})
log("COMMIT_SEND" if SEND else "COMMIT_DRAFT",s)
s,d=play("POST","/edits",{}); eid2=d["id"]
play("GET",f"/edits/{eid2}/tracks/production")
play("GET",f"/edits/{eid2}/bundles")
play("DELETE",f"/edits/{eid2}")
log("PLAY_UPLOAD_DONE",PKG,"send",SEND,"vc",vc)
