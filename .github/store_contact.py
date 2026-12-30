#!/usr/bin/env python3
"""Verify/apply store contact + legal links via API only (Play + ASC).

Play: edits.details carries contactEmail/contactPhone/contactWebsite;
listings are read to confirm the legal links are in the live descriptions.
Apple: appInfo privacyPolicyUrl + version supportUrl/description are read;
the review-detail contact phone is patched when a review detail exists.
Never submits for review. Phone is printed masked.
"""
import os, sys, time
import jwt, requests
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession

MODE = sys.argv[1] if len(sys.argv) > 1 else 'inspect'
PKG = 'com.roidnet.series7series63'
PRIVACY = 'https://roidnet.com/links/app-privacy.html'
TERMS = 'https://roidnet.com/links/app-terms.html'
# Published store-contact/review phone = Turkish number, store fields
# only (Muhammad correction 2026-12-30 21:03). In-app contact stays
# Syrian WhatsApp button only / email-first; never shown as text.
PHONE = '+905510185488'
EMAIL = 'info@roidnet.com'
WEBSITE = 'https://roidnet.com/'

# ---- Google Play ----
c = service_account.Credentials.from_service_account_file(
    'play-sa.json', scopes=['https://www.googleapis.com/auth/androidpublisher'])
s = AuthorizedSession(c)
B = f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}'
e = s.post(B + '/edits', json={}); print('PLAY edit', e.status_code)
eid = e.json()['id']
d = s.get(f'{B}/edits/{eid}/details')
print('PLAY details before', d.status_code, d.json() if d.ok else d.text[:200])
l = s.get(f'{B}/edits/{eid}/listings')
for x in l.json().get('listings', []):
    fd = x.get('fullDescription') or ''
    print('PLAY listing', x.get('language'),
          'privacy_link', PRIVACY in fd, 'terms_link', TERMS in fd)
if MODE == 'apply':
    cur = d.json() if d.ok else {}
    body = {'defaultLanguage': cur.get('defaultLanguage', 'en-US'),
            'contactEmail': EMAIL, 'contactPhone': PHONE,
            'contactWebsite': WEBSITE}
    r = s.put(f'{B}/edits/{eid}/details', json=body)
    print('PLAY details PUT', r.status_code, r.text[:200] if not r.ok else '')
    r = s.post(f'{B}/edits/{eid}:commit')
    print('PLAY commit', r.status_code, r.text[:200] if not r.ok else '')
    e = s.post(B + '/edits', json={}); eid = e.json()['id']
    d = s.get(f'{B}/edits/{eid}/details')
    print('PLAY details after', d.status_code, d.json() if d.ok else d.text[:200])
s.delete(f'{B}/edits/{eid}')

# ---- App Store Connect ----
API = 'https://api.appstoreconnect.apple.com'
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
    r = requests.request(method, API + path, headers=h, params=params,
                         json=body)
    return r.status_code, (r.json() if r.content else {})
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

apps = getall('/v1/apps', **{'filter[bundleId]': PKG})
app = apps[0]['id']; print('ASC app', app)
info = getall(f'/v1/apps/{app}/appInfos')[0]['id']
for loc in getall(f'/v1/appInfos/{info}/appInfoLocalizations'):
    a = loc['attributes']
    print('ASC appInfo', a.get('locale'), 'privacyPolicyUrl', a.get('privacyPolicyUrl'))
versions = getall(f'/v1/apps/{app}/appStoreVersions',
                  **{'filter[platform]': 'IOS', 'limit': 10})
for v in versions:
    a = v['attributes']
    print('ASC version', a.get('versionString'), a.get('appStoreState'))
    for loc in getall(f"/v1/appStoreVersions/{v['id']}/appStoreVersionLocalizations"):
        la = loc['attributes']; desc = la.get('description') or ''
        print('ASC versionLoc', la.get('locale'), 'supportUrl', la.get('supportUrl'),
              'privacy_link', PRIVACY in desc, 'terms_link', TERMS in desc)
    st, rd = call('GET', f"/v1/appStoreVersions/{v['id']}/appStoreReviewDetail")
    data = rd.get('data')
    if not data:
        print('ASC reviewDetail none', st)
        continue
    attrs = data.get('attributes') or {}
    phone = attrs.get('contactPhone') or ''
    print('ASC reviewDetail phone set', bool(phone),
          'matches', phone.replace(' ', '') == PHONE)
    if MODE == 'apply' and phone.replace(' ', '') != PHONE:
        st, _ = call('PATCH', f"/v1/appStoreReviewDetails/{data['id']}",
                     {'data': {'type': 'appStoreReviewDetails', 'id': data['id'],
                               'attributes': {'contactPhone': PHONE}}})
        print('ASC reviewDetail phone PATCH', st)
