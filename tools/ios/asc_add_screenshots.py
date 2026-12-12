#!/usr/bin/env python3
"""Additively top up Apple screenshots to 10 per set; never deletes.

iPhone (APP_IPHONE_67, 1290x2796) from store/frames/apple/<lang>/NN.png,
iPad (APP_IPAD_PRO_3GEN_129, 2064x2752) letterboxed from the same frames.
Also reports appPreviewSets (header/search preview assets) per locale.
If the version in review rejects writes, the exact Apple error is printed
and existing screenshots are left untouched."""
import io, os, sys, time, json
import jwt, requests
from PIL import Image
API = 'https://api.appstoreconnect.apple.com'
BUNDLE = os.environ['BUNDLE_ID']
VERSION = sys.argv[1] if len(sys.argv) > 1 else '1.0.1'
TARGET = 10
SETS = {'APP_IPHONE_67': (1290, 2796), 'APP_IPAD_PRO_3GEN_129': (2064, 2752)}
LANG = {'en-US': 'en', 'ar-SA': 'ar'}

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
    print(method, path, '->', r.status_code, flush=True)
    if r.status_code >= 300:
        print('APPLE_ERROR', json.dumps(d)[:4000], flush=True)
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
def canvas_bytes(src, size):
    im = Image.open(src).convert('RGB')
    if im.size == size:
        buf = io.BytesIO(); im.save(buf, 'PNG'); return buf.getvalue()
    scale = min(size[0] / im.width, size[1] / im.height)
    resized = im.resize((round(im.width * scale), round(im.height * scale)),
                        Image.LANCZOS)
    out = Image.new('RGB', size, im.getpixel((0, 0)))
    out.paste(resized, ((size[0] - resized.width) // 2,
                        (size[1] - resized.height) // 2))
    buf = io.BytesIO(); out.save(buf, 'PNG'); return buf.getvalue()
def upload(set_id, name, data):
    st, body = call('POST', '/v1/appScreenshots', {'data': {
        'type': 'appScreenshots',
        'attributes': {'fileName': name, 'fileSize': len(data)},
        'relationships': {'appScreenshotSet': {
            'data': {'type': 'appScreenshotSets', 'id': set_id}}}}})
    if st >= 300:
        return False
    shot_id = body['data']['id']
    for op in body['data']['attributes']['uploadOperations']:
        headers = {h['name']: h['value'] for h in op.get('requestHeaders', [])}
        r = requests.request(op['method'], op['url'], headers=headers,
                             data=data[op['offset']:op['offset'] + op['length']])
        if r.status_code >= 300:
            print('PART_FAILED', r.status_code, r.text[:500]); return False
    st, _ = call('PATCH', f'/v1/appScreenshots/{shot_id}', {'data': {
        'type': 'appScreenshots', 'id': shot_id,
        'attributes': {'uploaded': True}}})
    return st < 300

app = getall('/v1/apps', **{'filter[bundleId]': BUNDLE})[0]['id']
ver = None
for v in getall(f'/v1/apps/{app}/appStoreVersions',
                **{'filter[platform]': 'IOS', 'limit': 20}):
    print('VERSION', v['attributes'].get('versionString'),
          v['attributes'].get('appStoreState'))
    if v['attributes'].get('versionString') == VERSION:
        ver = v
if not ver:
    print('BLOCKER version not found'); sys.exit(1)
problems = []
for loc in getall(f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations",
                  **{'limit': 50}):
    locale = loc['attributes'].get('locale')
    lang = LANG.get(locale)
    previews = getall(
        f"/v1/appStoreVersionLocalizations/{loc['id']}/appPreviewSets",
        **{'limit': 50})
    for pv in previews:
        items = getall(f"/v1/appPreviewSets/{pv['id']}/appPreviews",
                       **{'limit': 50})
        print('PREVIEW_SET', locale,
              pv['attributes'].get('previewType'), 'count=', len(items),
              [(i['attributes'].get('fileName'),
                (i['attributes'].get('assetDeliveryState') or {}).get('state'))
               for i in items])
    if not previews:
        print('PREVIEW_SET', locale, 'none (optional; search uses screenshots)')
    sets = {s['attributes']['screenshotDisplayType']: s for s in getall(
        f"/v1/appStoreVersionLocalizations/{loc['id']}/appScreenshotSets",
        **{'limit': 50})}
    for dtype, size in SETS.items():
        sset = sets.get(dtype)
        if not sset:
            print('SET_MISSING', locale, dtype)
            problems.append(f'{locale} {dtype} set missing')
            continue
        shots = getall(f"/v1/appScreenshotSets/{sset['id']}/appScreenshots",
                       **{'limit': 50})
        print('BEFORE', locale, dtype, len(shots))
        for n in range(len(shots) + 1, TARGET + 1):
            src = f'store/frames/apple/{lang}/{n:02d}.png'
            if not lang or not os.path.exists(src):
                print('SOURCE_MISSING', src)
                problems.append(f'{locale} {dtype} source {src} missing')
                continue
            ok = upload(sset['id'], f'{n:02d}.png', canvas_bytes(src, size))
            print('ADD', locale, dtype, f'{n:02d}.png', 'ok' if ok else 'FAILED')
            if not ok:
                problems.append(f'{locale} {dtype} add {n:02d} failed')
        shots = getall(f"/v1/appScreenshotSets/{sset['id']}/appScreenshots",
                       **{'limit': 50})
        states = [(s['attributes'].get('fileName'),
                   (s['attributes'].get('assetDeliveryState') or {}).get('state'))
                  for s in shots]
        print('AFTER', locale, dtype, len(shots), states)
print('PROBLEMS', problems if problems else 'none')
sys.exit(1 if problems else 0)
