#!/usr/bin/env python3
"""Play review-state check / send-for-review. API only.
check: validate a fresh edit + read details/listings/images/tracks, delete edit.
send: validate, then commit with changesNotSentForReview=false, re-read tracks."""
import sys
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession
PKG = "com.roidnet.series7series63"
mode = sys.argv[1] if len(sys.argv) > 1 else "check"
c = service_account.Credentials.from_service_account_file(
    "play-sa.json", scopes=["https://www.googleapis.com/auth/androidpublisher"])
s = AuthorizedSession(c)
B = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}"
e = s.post(B + "/edits", json={}); print("EDIT", e.status_code, e.text[:300] if not e.ok else "")
eid = e.json()["id"]
v = s.post(f"{B}/edits/{eid}:validate")
print("VALIDATE", v.status_code, v.text[:3000])
d = s.get(f"{B}/edits/{eid}/details")
print("DETAILS", d.status_code, d.text[:1000])
l = s.get(f"{B}/edits/{eid}/listings")
print("LISTINGS", l.status_code)
for x in l.json().get("listings", []):
    print("LISTING", x.get("language"), "title=", bool(x.get("title")),
          "short=", len(x.get("shortDescription") or ""),
          "full=", len(x.get("fullDescription") or ""), "video=", x.get("video"))
    for t in ("icon", "featureGraphic", "phoneScreenshots", "sevenInchScreenshots", "tenInchScreenshots"):
        r = s.get(f"{B}/edits/{eid}/listings/{x['language']}/{t}")
        print("IMAGES", x["language"], t, r.status_code, len(r.json().get("images", [])) if r.ok else r.text[:200])
t = s.get(f"{B}/edits/{eid}/tracks")
for tr in t.json().get("tracks", []):
    print("TRACK", tr["track"], [(r.get("status"), r.get("versionCodes"), r.get("name")) for r in tr.get("releases", [])])
    for r in tr.get("releases", []):
        for n in r.get("releaseNotes", []):
            print("RELEASE_NOTES", tr["track"], n.get("language"), len(n.get("text") or ""), (n.get("text") or "")[:80].replace("\n", " | "))
if mode == "send":
    r = s.post(f"{B}/edits/{eid}:commit", params={"changesNotSentForReview": "false"})
    print("COMMIT_SEND_FOR_REVIEW", r.status_code, r.text[:2000])
    e2 = s.post(B + "/edits", json={}); eid2 = e2.json()["id"]
    t2 = s.get(f"{B}/edits/{eid2}/tracks")
    for tr in t2.json().get("tracks", []):
        print("AFTER_TRACK", tr["track"], [(r.get("status"), r.get("versionCodes"), r.get("name")) for r in tr.get("releases", [])])
    s.delete(f"{B}/edits/{eid2}")
else:
    print("DELETE_EDIT", s.delete(f"{B}/edits/{eid}").status_code)
