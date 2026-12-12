#!/usr/bin/env python3
"""Read-only RevenueCat check: products/offerings still linked after repricing.
Prices live in the stores, not RevenueCat; this only proves the linkage."""
import os, requests
KEY = os.environ['REVENUECAT_DEV_KEY']
PROJECT = 'proje0e35229'
H = {'Authorization': 'Bearer ' + KEY}
for kind in ('apps', 'products', 'offerings'):
    r = requests.get(f'https://api.revenuecat.com/v2/projects/{PROJECT}/{kind}',
                     headers=H, params={'limit': 100})
    items = (r.json().get('items') or []) if r.ok else []
    print('RC', kind, r.status_code, 'count', len(items))
    for it in items:
        print(' RC', kind, it.get('id'),
              it.get('store_identifier') or it.get('lookup_key') or it.get('type'))
