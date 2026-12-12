"""Read back the live Play listing images and diff them against the repo.

Read-only: it opens an edit, reads the image URLs, deletes the edit and commits
nothing. Each live feature graphic is fetched at full size (the listing URL
serves a thumbnail unless =s0 is appended) and compared pixel by pixel with the
file at the same path in this checkout. The phone screenshots are not compared
one by one; the run prints one aggregate hash per locale so a before/after pair
proves they were not touched.

  python3 .github/play_images_state.py <pkg>            # every locale
  ONLY_LOCALES=en-US python3 ... <pkg>                  # just one
"""
import hashlib
import io
import os
import sys

import numpy as np
import requests
from google.auth.transport.requests import AuthorizedSession
from google.oauth2 import service_account
from PIL import Image

pkg = sys.argv[1]
only_locales = [x for x in os.environ.get('ONLY_LOCALES', '').split(',') if x]
M = 'fastlane/metadata/android'

c = service_account.Credentials.from_service_account_file(
    'play-sa.json', scopes=['https://www.googleapis.com/auth/androidpublisher'])
s = AuthorizedSession(c)
B = f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{pkg}'
e = s.post(B + '/edits', json={})
e.raise_for_status()
eid = e.json()['id']

ok = bad = 0
for d in sorted(os.listdir(M)):
    code = 'ar' if d == 'ar-SA' else d
    if only_locales and code not in only_locales:
        continue
    local = f'{M}/{d}/images/featureGraphic.png'
    r = s.get(f'{B}/edits/{eid}/listings/{code}/featureGraphic')
    imgs = r.json().get('images', []) if r.ok else []
    print(f'STATE {code} featureGraphic: {len(imgs)} images')
    if not r.ok or not imgs:
        print(f'STATE {code} featureGraphic: MISSING/GET FAIL {r.status_code}')
        bad += 1
    elif not os.path.exists(local):
        print(f'STATE {code} featureGraphic: none in repo')
        bad += 1
    else:
        url = imgs[0]['url']
        live = requests.get(url + '=s0' if '=' not in url.split('/')[-1] else url, timeout=60)
        live.raise_for_status()
        A = np.asarray(Image.open(io.BytesIO(live.content)).convert('RGB'), dtype=float)
        Bp = np.asarray(Image.open(local).convert('RGB'), dtype=float)
        if A.shape != Bp.shape:
            print(f'STATE {code} featureGraphic: SIZE {A.shape[1]}x{A.shape[0]} live vs {Bp.shape[1]}x{Bp.shape[0]} repo')
            bad += 1
        else:
            diff = np.abs(A - Bp).max(axis=2)
            n = int((diff > 0).sum())
            if n == 0:
                ok += 1
                print(f'STATE {code} featureGraphic: pixel-identical 0.0000  {A.shape[1]}x{A.shape[0]}')
            else:
                bad += 1
                print(f'STATE {code} featureGraphic: DIFFERS {n} px')
    for itype in ('icon', 'phoneScreenshots', 'sevenInchScreenshots',
                  'tenInchScreenshots'):
        r = s.get(f'{B}/edits/{eid}/listings/{code}/{itype}')
        if not r.ok:
            print(f'STATE {code} {itype}: GET FAIL {r.status_code}')
            bad += 1
            continue
        imgs2 = r.json().get('images', [])
        agg = hashlib.sha256(
            ''.join(i.get('sha256', '') for i in imgs2).encode()
        ).hexdigest()[:12]
        print(f'STATE {code} {itype}: {len(imgs2)} images sha {agg}')
        if itype == 'icon' and len(imgs2) < 1:
            bad += 1
        if itype == 'phoneScreenshots' and len(imgs2) < 8:
            bad += 1

s.delete(f'{B}/edits/{eid}')
print(f'SUMMARY: {ok} of {ok + bad} live feature graphics pixel-identical')
sys.exit(0 if bad == 0 else 1)

