#!/usr/bin/env python3
"""Preventive live check (Muhammad, 2026-12-15): lessons from learnarabic/yds
EULA rejection and ehliyetsinav/turkishforarabic/ekpssprep missing
appAvailability. Verifies on the current version, via ASC API only:
1) en-US/ar-SA descriptions contain labeled Terms of Use (EULA) + Privacy
   Policy links; 2) appAvailability exists, all territories available
   (incl. TUR/USA); 3) releaseType == MANUAL.
Modes: inspect | apply. Apply fixes only those gaps, never withdraws the
version, never touches prices/products; prints Apple errors verbatim."""
import os, sys, time, json, base64
import jwt, requests
MODE = sys.argv[1] if len(sys.argv) > 1 else 'inspect'
VERSION = sys.argv[2] if len(sys.argv) > 2 else '1.0.1'
API = 'https://api.appstoreconnect.apple.com'
BUNDLE = os.environ['BUNDLE_ID']
TERMS = 'https://roidnet.com/links/app-terms.html'
PRIVACY = 'https://roidnet.com/links/app-privacy.html'
FOOTER = {
    'en-US': f'Terms of Use (EULA): {TERMS}\nPrivacy Policy: {PRIVACY}',
    'ar-SA': f'شروط الاستخدام (EULA): {TERMS}\nسياسة الخصوصية: {PRIVACY}',
}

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
        print('ERROR_BODY', json.dumps(d, ensure_ascii=False)[:4000])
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

def desc_ok(locale, desc):
    d = desc or ''
    terms_label = ('Terms of Use' in d) or ('شروط الاستخدام' in d)
    privacy_label = ('Privacy Policy' in d) or ('سياسة الخصوصية' in d)
    return {
        'terms_url': TERMS in d, 'privacy_url': PRIVACY in d,
        'terms_label': terms_label, 'eula_label': '(EULA)' in d,
        'privacy_label': privacy_label,
    }

def availability(app):
    """Return (exists, total, available, tur, usa, new_territories)."""
    data = None
    for path in (f'/v2/appAvailabilities/{app}',
                 f'/v1/apps/{app}/appAvailabilityV2',
                 f'/v2/apps/{app}/appAvailability'):
        st, d = call('GET', path)
        if st == 200 and d.get('data'):
            data = d['data']; print('AVAILABILITY_PATH', path); break
    if not data:
        return (False, 0, 0, False, False, None)
    attrs = data.get('attributes') or {}
    print('AVAILABILITY id=', data['id'], 'attrs=', attrs)
    tas = []
    for path in (f"/v2/appAvailabilities/{data['id']}/territoryAvailabilities",
                 f"/v1/appAvailabilities/{data['id']}/territoryAvailabilities"):
        tas = getall(path, limit=200)
        if tas:
            print('TA_PATH', path); break
    total = len(tas)
    avail = [t for t in tas if (t.get('attributes') or {}).get('available')]
    codes = set()
    for t in avail:
        rel = ((t.get('relationships') or {}).get('territory') or {}).get('data') or {}
        if rel.get('id'):
            codes.add(rel['id'])
        else:  # id is base64 JSON {s: appId, t: territory}
            try:
                pad = '=' * (-len(t['id']) % 4)
                codes.add(json.loads(base64.b64decode(t['id'] + pad))['t'])
            except Exception:
                pass
    if tas:
        print('TA_SAMPLE', json.dumps(tas[0])[:600])
    return (True, total, len(avail), 'TUR' in codes, 'USA' in codes,
            attrs.get('availableInNewTerritories'))

app = getall('/v1/apps', **{'filter[bundleId]': BUNDLE})[0]['id']
print('APP', app)
ver = None
for v in getall(f'/v1/apps/{app}/appStoreVersions',
                **{'filter[platform]': 'IOS', 'limit': 20}):
    a = v['attributes']
    print('VERSION', a.get('versionString'), a.get('appStoreState'),
          'releaseType=', a.get('releaseType'), v['id'])
    if a.get('versionString') == VERSION:
        ver = v
if not ver:
    print('BLOCKER version not found'); sys.exit(1)
release_type = ver['attributes'].get('releaseType')

locs = getall(f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations",
              limit=50)
problems = []
for loc in locs:
    a = loc['attributes']; locale = a.get('locale')
    checks = desc_ok(locale, a.get('description'))
    print('LOC', locale, 'desc_len=', len(a.get('description') or ''), checks)
    tail = (a.get('description') or '')[-400:]
    print('LOC_TAIL', locale, repr(tail))
    if locale in FOOTER and not all(checks.values()):
        problems.append(('description', locale))

exists, total, avail, tur, usa, new_terr = availability(app)
print('AVAILABILITY_SUMMARY exists=%s total=%s available=%s TUR=%s USA=%s '
      'availableInNewTerritories=%s' % (exists, total, avail, tur, usa, new_terr))
if not exists or avail < total or not tur or not usa:
    problems.append(('availability', f'{avail}/{total}'))
if release_type != 'MANUAL':
    problems.append(('releaseType', release_type))
print('PROBLEMS', problems)

if MODE != 'apply':
    print('RESULT', 'OK' if not problems else 'GAPS')
    sys.exit(0 if not problems else 4)

# ---- apply fixes only ----
for kind, detail in problems:
    if kind == 'description':
        loc = next(l for l in locs if l['attributes'].get('locale') == detail)
        desc = (loc['attributes'].get('description') or '').rstrip()
        # Drop existing footer lines with the URLs to avoid duplicates,
        # then append the fully labeled footer.
        lines = [ln for ln in desc.split('\n')
                 if TERMS not in ln and PRIVACY not in ln]
        new_desc = '\n'.join(lines).rstrip() + '\n\n' + FOOTER[detail] + '\n'
        st, _ = call('PATCH', f"/v1/appStoreVersionLocalizations/{loc['id']}",
                     {'data': {'type': 'appStoreVersionLocalizations',
                               'id': loc['id'],
                               'attributes': {'description': new_desc}}})
        print('PATCH_DESC', detail, '->', st)
    elif kind == 'releaseType':
        st, _ = call('PATCH', f"/v1/appStoreVersions/{ver['id']}",
                     {'data': {'type': 'appStoreVersions', 'id': ver['id'],
                               'attributes': {'releaseType': 'AFTER_APPROVAL'}}})
        print('PATCH_RELEASE_TYPE ->', st)
    elif kind == 'availability' and not exists:
        terrs = getall('/v1/territories', limit=200)
        print('TERRITORIES', len(terrs))
        included = []
        rel_data = []
        for t in terrs:
            tid = t['id']
            rel_data.append({'type': 'territoryAvailabilities', 'id': '${' + tid + '}'})
            included.append({
                'type': 'territoryAvailabilities', 'id': '${' + tid + '}',
                'attributes': {'available': True},
                'relationships': {'territory': {
                    'data': {'type': 'territories', 'id': tid}}}})
        st, _ = call('POST', '/v2/appAvailabilities', {
            'data': {'type': 'appAvailabilities',
                     'attributes': {'availableInNewTerritories': True},
                     'relationships': {
                         'app': {'data': {'type': 'apps', 'id': app}},
                         'territoryAvailabilities': {'data': rel_data}}},
            'included': included})
        print('CREATE_AVAILABILITY ->', st)
    elif kind == 'availability':
        print('AVAILABILITY_PARTIAL no auto-fix shape; report only')

# ---- verify by re-read ----
print('--- VERIFY ---')
ver2 = None
for v in getall(f'/v1/apps/{app}/appStoreVersions',
                **{'filter[platform]': 'IOS', 'limit': 20}):
    if v['attributes'].get('versionString') == VERSION:
        ver2 = v
print('VERIFY_VERSION', ver2['attributes'].get('versionString'),
      ver2['attributes'].get('appStoreState'),
      'releaseType=', ver2['attributes'].get('releaseType'))
ok = ver2['attributes'].get('releaseType') == 'MANUAL'
for loc in getall(f"/v1/appStoreVersions/{ver2['id']}/appStoreVersionLocalizations",
                  limit=50):
    a = loc['attributes']; locale = a.get('locale')
    checks = desc_ok(locale, a.get('description'))
    print('VERIFY_LOC', locale, checks)
    if locale in FOOTER and not all(checks.values()):
        ok = False
exists, total, avail, tur, usa, new_terr = availability(app)
print('VERIFY_AVAILABILITY exists=%s total=%s available=%s TUR=%s USA=%s '
      'availableInNewTerritories=%s' % (exists, total, avail, tur, usa, new_terr))
ok = ok and exists and avail == total and tur and usa
print('RESULT', 'OK' if ok else 'STILL_GAPS')
sys.exit(0 if ok else 5)
