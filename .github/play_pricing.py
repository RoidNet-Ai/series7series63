#!/usr/bin/env python3
"""Inspect or apply unified USD pricing on Google Play (API only).

Regional prices are scaled by target/current-US ratio and snapped to the
local price-point style the product already uses (x.99 where it had cents).
Idempotent: when the US price already equals the target, factor is 1 and
nothing is written. Never submits anything for review by itself; product
price updates go through the Play Developer API product endpoints.
"""
import math, sys
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession

PKG = 'com.roidnet.series7series63'
MODE = sys.argv[1] if len(sys.argv) > 1 else 'inspect'
TARGET = {'pro_weekly': 3.99, 'pro_monthly': 9.99, 'pro_yearly': 39.99,
          'pro_yrdisc': 29.99, 'pro_lifetime': 79.99,
          'pro_lifetime_discount': 59.99}
SUBS = ['pro_weekly', 'pro_monthly', 'pro_yearly', 'pro_yrdisc']
OTPS = ['pro_lifetime', 'pro_lifetime_discount']

c = service_account.Credentials.from_service_account_file(
    'play-sa.json', scopes=['https://www.googleapis.com/auth/androidpublisher'])
s = AuthorizedSession(c)
B = f'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}'

def val(p):
    return int(p.get('units', '0')) + p.get('nanos', 0) / 1e9

def snap(v, orig):
    frac = orig - math.floor(orig)
    if frac > 0.9 and v >= 1:
        v = math.ceil(v) - 0.01
    elif frac == 0:
        step = 100 if v >= 10000 else 10 if v >= 1000 else 1
        v = round(v / step) * step
    else:
        v = round(v, 2)
    u = int(math.floor(v)); n = int(round((v - u) * 1e9))
    if n == 1000000000:
        u += 1; n = 0
    q = {'units': str(u)}
    if n:
        q['nanos'] = n
    return q

def scale(p, f):
    q = snap(val(p) * f, val(p))
    q['currencyCode'] = p['currencyCode']
    return q

def us_price_sub(sub):
    for bp in sub.get('basePlans', []):
        for rc in bp.get('regionalConfigs', []):
            if rc.get('regionCode') == 'US':
                return val(rc['price'])
    return None

def us_price_otp(otp):
    for po in otp.get('purchaseOptions', []):
        for rc in po.get('regionalPricingAndAvailabilityConfigs', []):
            if rc.get('regionCode') == 'US':
                return val(rc['price'])
    return None

for name in SUBS:
    pid = f'{PKG}.{name}'
    r = s.get(f'{B}/subscriptions/{pid}')
    print(name, 'READ', r.status_code)
    if not r.ok:
        print(r.text[:300]); continue
    sub = r.json(); cur = us_price_sub(sub)
    print(name, 'US before', cur, 'target', TARGET[name])
    if MODE != 'apply' or cur is None or abs(cur - TARGET[name]) < 0.005:
        continue
    f = TARGET[name] / cur
    for bp in sub.get('basePlans', []):
        bp.pop('state', None)
        for rc in bp.get('regionalConfigs', []):
            rc['price'] = scale(rc['price'], f)
        o = bp.get('otherRegionsConfig') or {}
        for k in ('usdPrice', 'eurPrice'):
            if k in o:
                o[k] = scale(o[k], f)
    rv = (sub.get('regionsVersion') or {}).get('version', '2026/01')
    r = s.patch(f'{B}/subscriptions/{pid}',
                params={'updateMask': 'basePlans',
                        'regionsVersion.version': rv}, json=sub)
    print(name, 'PATCH', r.status_code, r.text[:300] if not r.ok else '')
    r = s.get(f'{B}/subscriptions/{pid}')
    print(name, 'US after', us_price_sub(r.json()) if r.ok else r.status_code)

for name in OTPS:
    pid = f'{PKG}.{name}'
    r = s.get(f'{B}/oneTimeProducts/{pid}')
    print(name, 'READ', r.status_code)
    if not r.ok:
        print(r.text[:300]); continue
    otp = r.json(); cur = us_price_otp(otp)
    print(name, 'US before', cur, 'target', TARGET[name])
    if MODE != 'apply' or cur is None or abs(cur - TARGET[name]) < 0.005:
        continue
    f = TARGET[name] / cur
    for po in otp.get('purchaseOptions', []):
        po.pop('state', None)
        for rc in po.get('regionalPricingAndAvailabilityConfigs', []):
            if 'price' in rc:
                rc['price'] = scale(rc['price'], f)
        n = po.get('newRegionsConfig') or {}
        for k in ('usdPrice', 'eurPrice'):
            if k in n:
                n[k] = scale(n[k], f)
    rv = (otp.get('regionsVersion') or {}).get('version', '2026/01')
    r = s.post(f'{B}/oneTimeProducts:batchUpdate', json={'requests': [{
        'oneTimeProduct': otp, 'updateMask': 'purchaseOptions',
        'regionsVersion': {'version': rv},
        'latencyTolerance': 'PRODUCT_UPDATE_LATENCY_TOLERANCE_LATENCY_TOLERANT'}]})
    print(name, 'UPDATE', r.status_code, r.text[:300] if not r.ok else '')
    r = s.get(f'{B}/oneTimeProducts/{pid}')
    print(name, 'US after', us_price_otp(r.json()) if r.ok else r.status_code)
