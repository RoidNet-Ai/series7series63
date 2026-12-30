#!/usr/bin/env python3
"""Read/fill App Review Notes (appStoreReviewDetail) for the current version.
Standing rule (Muhammad, 2026-12-13): always fill App Review Notes
proactively on Apple submission. Modes: inspect | apply.
Notes text lives in store/app_review_notes.txt. Never withdraws the version;
prints Apple errors verbatim."""
import os, sys, time, json
import jwt, requests
MODE = sys.argv[1] if len(sys.argv) > 1 else 'inspect'
VERSION = sys.argv[2] if len(sys.argv) > 2 else '1.0.1'
API = 'https://api.appstoreconnect.apple.com'
BUNDLE = os.environ['BUNDLE_ID']

def token():
    now = int(time.time())
    return jwt.encode({'iss': os.environ['ASC_ISSUER_ID'], 'iat': now,
                       'exp': now + 900, 'aud': 'appstoreconnect-v1'},
                      os.environ['ASC_KEY_P8'], algorithm='ES256',
                      headers={'kid': os.environ['ASC_KEY_ID'], 'typ': 'JWT'})

def call(method, path, body=None, **params):
    h = {'Authorization': 'Bearer ' + token()}
    if body is not None:
        h['Content-Type'] = 'application/json'
    r = requests.request(method, API + path, headers=h, params=params, json=body)
    d = r.json() if r.content else {}
    print(method, path, '->', r.status_code)
    if r.status_code >= 300:
        print('ERROR_BODY', json.dumps(d)[:6000])
    return r.status_code, d

def getall(path, **params):
    out, url, first = [], path, True
    while url:
        if first:
            _, d = call('GET', url, **params); first = False
        else:
            d = requests.get(url, headers={'Authorization': 'Bearer ' + token()}).json()
        out += d.get('data', [])
        url = (d.get('links') or {}).get('next')
    return out

app = getall('/v1/apps', **{'filter[bundleId]': BUNDLE})[0]['id']
print('APP', app)
ver = None
for v in getall(f'/v1/apps/{app}/appStoreVersions',
                **{'filter[platform]': 'IOS', 'limit': 20}):
    a = v['attributes']
    print('VERSION', a.get('versionString'), a.get('appStoreState'), v['id'])
    if a.get('versionString') == VERSION:
        ver = v
if not ver:
    print('BLOCKER version not found'); sys.exit(1)

st, d = call('GET', f"/v1/appStoreVersions/{ver['id']}/appStoreReviewDetail")
detail = d.get('data')
if detail:
    a = detail.get('attributes') or {}
    print('REVIEW_DETAIL id=', detail['id'])
    for k in ('contactFirstName', 'contactLastName', 'contactPhone',
              'contactEmail', 'demoAccountName', 'demoAccountRequired'):
        print('FIELD', k, '=', a.get(k))
    notes = a.get('notes') or ''
    print('NOTES_LEN', len(notes))
    print('NOTES_BEGIN'); print(notes); print('NOTES_END')
else:
    print('REVIEW_DETAIL none')

if MODE != 'apply':
    sys.exit(0)

with open('store/app_review_notes.txt', encoding='utf-8') as f:
    new_notes = f.read().strip()
print('NEW_NOTES_LEN', len(new_notes))

if detail:
    if (detail['attributes'].get('notes') or '').strip() == new_notes:
        print('ALREADY_UP_TO_DATE'); sys.exit(0)
    st, d = call('PATCH', f"/v1/appStoreReviewDetails/{detail['id']}",
                 {'data': {'type': 'appStoreReviewDetails', 'id': detail['id'],
                           'attributes': {'notes': new_notes}}})
    print('PATCH_NOTES ->', st)
    if st >= 300:
        sys.exit(2)
else:
    st, d = call('POST', '/v1/appStoreReviewDetails',
                 {'data': {'type': 'appStoreReviewDetails',
                           'attributes': {'notes': new_notes,
                                          'demoAccountRequired': False,
                                          # Review phone = Turkish published store phone,
                                          # store fields only (correction 2026-12-30 21:03).
                                          # In-app Syrian WhatsApp stays button-only.
                                          'contactPhone': '+905510185488',
                                          'contactEmail': 'info@roidnet.com'},
                           'relationships': {'appStoreVersion': {
                               'data': {'type': 'appStoreVersions',
                                        'id': ver['id']}}}}})
    print('CREATE_DETAIL ->', st)
    if st >= 300:
        sys.exit(2)

# Verify by re-read.
st, d = call('GET', f"/v1/appStoreVersions/{ver['id']}/appStoreReviewDetail")
a = (d.get('data') or {}).get('attributes') or {}
notes = a.get('notes') or ''
print('VERIFY_NOTES_LEN', len(notes))
print('VERIFY_MATCH', notes.strip() == new_notes)
print('VERIFY_NOTES_BEGIN'); print(notes); print('VERIFY_NOTES_END')
sys.exit(0 if notes.strip() == new_notes else 3)
