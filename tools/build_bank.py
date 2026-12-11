from bank_guard import guard, stable_ids  # refuse a build that would lose or rewrite a shipped question
"""Builds assets/questions/*.json from the plain-text bank in tools/bank.

Line format: question || A || B || C || D || answer letter || explanation || source
Lines starting with # and blank lines are ignored.
"""
import random, re, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'assets', 'questions')

CATS = [
    # id, file, track, title, subtitle, icon
    ('sie_markets', 'sie_markets.txt', 'sie', 'Capital Markets', 'Markets, offerings, economics and the 1933 and 1934 Acts', 'account_balance'),
    ('sie_products', 'sie_products.txt', 'sie', 'Products and Their Risks', 'Stocks, bonds, funds, annuities and options basics', 'pie_chart'),
    ('sie_trading', 'sie_trading.txt', 'sie', 'Trading and Customer Accounts', 'Orders, settlement, margin, accounts and prohibited activity', 'swap_vert'),
    ('sie_regs', 'sie_regs.txt', 'sie', 'Regulatory Framework', 'SROs, registration, communications and conduct', 'gavel'),
    ('s7_equity', 's7_equity.txt', 's7', 'Equity Securities', 'Common, preferred, analysis and Rule 144', 'trending_up'),
    ('s7_debt', 's7_debt.txt', 's7', 'Debt Securities', 'Corporate, Treasury, agency and municipal bonds', 'request_quote'),
    ('s7_options', 's7_options.txt', 's7', 'Options', 'Calls, puts, spreads and options rules', 'swap_vert'),
    ('s7_packaged', 's7_packaged.txt', 's7', 'Packaged Products and Retirement', 'Funds, annuities, partnerships, IRAs and 529 plans', 'pie_chart'),
    ('s7_accounts', 's7_accounts.txt', 's7', 'Customer Accounts and Suitability', 'Account types, profiles and recommendations', 'person'),
    ('s7_trading', 's7_trading.txt', 's7', 'Trading, Margin and Settlement', 'Margin math, short sales, markups and settlement', 'receipt_long'),
    ('s7_rules', 's7_rules.txt', 's7', 'Rules and Prohibited Practices', 'Communications, manipulation, insider trading and records', 'gavel'),
    ('s63_ia', 's63_ia.txt', 's63', 'Investment Advisers', 'Definitions, registration, duties and unethical practices', 'person'),
    ('s63_bd', 's63_bd.txt', 's63', 'Broker-Dealers and Agents', 'Definitions, registration and prohibited conduct', 'account_balance'),
    ('s63_secs', 's63_secs.txt', 's63', 'Securities and Exemptions', 'Registration methods, exempt securities and transactions', 'policy'),
    ('s63_remedies', 's63_remedies.txt', 's63', 'Administrator, Remedies and Penalties', 'Powers, orders, civil and criminal liability', 'balance'),
]

def main():
    os.makedirs(OUT, exist_ok=True)
    manifest = []
    total = 0
    for cid, fname, track, title, sub, icon in CATS:
        qs = []
        n = 0
        for raw in open(os.path.join(HERE, 'bank', fname), encoding='utf-8'):
            line = raw.strip()
            if not line or line.startswith('#'):
                continue
            parts = [p.strip() for p in line.split(' || ')]
            if len(parts) != 8:
                sys.exit('%s: bad line (%d parts): %s' % (fname, len(parts), line[:70]))
            q, a, b, c, d, letter, expl, src = parts
            idx = 'ABCD'.index(letter)
            n += 1
            ch = [a, b, c, d]
            def num(x):
                m = re.match(r'[$(]?\s*([\d,]*\.?\d+)', x)
                return float(m.group(1).replace(',', '')) if m else None
            if any(re.search(r'all of the|none of the|both |above', x, re.I) for x in ch):
                pass
            elif all(num(x) is not None for x in ch):
                order = sorted(range(4), key=lambda i: num(ch[i]), reverse=bool(random.Random('%s-%03d' % (cid, n)).getrandbits(1)))
                ch = [ch[i] for i in order]; idx = order.index(idx)
                a, b, c, d = ch
            else:
                rnd = random.Random('%s-%03d' % (cid, n))
                order = list(range(4)); rnd.shuffle(order)
                ch = [ch[i] for i in order]; idx = order.index(idx)
                a, b, c, d = ch
            qs.append({'id': '%s-%03d' % (cid, n), 'q': q, 'choices': [a, b, c, d],
                       'answer': idx, 'explanation': expl, 'source': src})
        qs = stable_ids(os.path.join(OUT, cid + '.json'), qs)
        guard(os.path.join(OUT, cid + '.json'), qs)
        with open(os.path.join(OUT, cid + '.json'), 'w', encoding='utf-8') as f:
            json.dump({'category': cid, 'questions': qs}, f, indent=1, ensure_ascii=False)
        manifest.append({'id': cid, 'title': title, 'subtitle': sub, 'icon': icon, 'track': track})
        total += n
        print(cid, n)
    with open(os.path.join(OUT, 'manifest.json'), 'w', encoding='utf-8') as f:
        json.dump({'categories': manifest}, f, indent=1, ensure_ascii=False)
    print('total', total)

main()
