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


def committed_order(path, qtext):
    """The option order this question already ships in, if the table has it.
    A rebuild that re-orders options is a rebuild whose diff cannot be read, so the
    order a candidate has already seen is kept and only the text can change.

    Why not a seed instead: this file used to shuffle on '%s-%03d' % (cid, row index),
    so inserting one line above a row re-ordered every row below it - a 10-line dedup
    arrived as a 99-row diff. Seeding on the question text fixes that and was measured
    at 979 re-ordered rows of 1,195 in one go, because every row's seed changes. Reading
    the committed slots re-orders nothing: measured 0 re-ordered rows, 1 row whose option
    set really changed. A question with no committed row has nothing to read, so it keeps
    the text-seeded shuffle, which is deterministic and stable once committed."""
    if not os.path.exists(path):
        return None
    with open(path, encoding='utf-8') as f:
        rows = json.load(f).get('questions', [])
    for r in rows:
        if str(r.get('q', '')).strip() == str(qtext).strip() and isinstance(r.get('choices'), list) and len(r['choices']) == 4:
            return [str(x) for x in r['choices']]
    return None


def apply_committed_order(ch, idx, want):
    """Put the options back in the shipped slots. When one string changed, the new
    string takes the slot of the one it replaced."""
    if not want or sorted(want) != sorted(ch) and not (len(set(ch) - set(want)) == 1 and len(set(want) - set(ch)) == 1):
        return ch, idx
    keyed = ch[idx]
    if sorted(want) == sorted(ch):
        out = list(want)
    else:
        gone = [x for x in want if x not in ch][0]
        new = [x for x in ch if x not in want][0]
        out = [new if x == gone else x for x in want]
    if keyed not in out:
        return ch, idx
    return out, out.index(keyed)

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
            want = committed_order(os.path.join(OUT, cid + '.json'), q)
            if want:
                keep, kidx = apply_committed_order([a, b, c, d], idx, want)
                a, b, c, d = keep
                idx = kidx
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
