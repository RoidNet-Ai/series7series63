"""One-off generator for calculation questions. Every answer is computed here,
so the numbers are verified by code, not by recall. Appends to tools/bank/*.txt.
Run once; it refuses to run twice (marker line)."""
import os, random
H = os.path.dirname(os.path.abspath(__file__)); B = os.path.join(H, 'bank')
S = 'FINRA Series 7 outline, Function 3'
out = {'s7_debt': [], 's7_equity': [], 's7_options': [], 's7_trading': []}
rnd = random.Random(7)

def fmt(x, dec=2):
    return ('{:,.%df}' % dec).format(x)

def add(cat, q, right, wrong, expl, src=S):
    ws = []
    for w in wrong:
        if w != right and w not in ws: ws.append(w)
    assert len(ws) >= 3, q
    out[cat].append(' || '.join([q, right] + ws[:3] + ['A', expl, src]))

# Current yield
for coupon, price in [(5, 800), (6, 1200), (4.5, 900), (7, 1050), (3.5, 700), (8, 1250)]:
    cy = coupon * 10 / price * 100
    add('s7_debt', f'A {coupon}% bond with a $1,000 par value is trading at ${price:,}. What is its current yield?',
        f'{cy:.2f}%', [f'{coupon:.2f}%', f'{(coupon*10/1000*100*1000/price*1.1):.2f}%', f'{(price/1000*coupon):.2f}%'],
        f'Current yield = annual interest / market price. Annual interest is ${coupon*10:.2f}, so ${coupon*10:.2f} / ${price:,} = {cy:.2f}%.',
        'FINRA Series 7 outline, Function 3, 3.2 (types of yields)')
# Accrued interest 30/360 corporate
for coupon, par, days in [(6, 1000, 60), (5, 1000, 90), (8, 5000, 45), (4, 1000, 120), (7, 1000, 30), (9, 1000, 75)]:
    ai = par * coupon / 100 * days / 360
    add('s7_debt', f'A corporate bond with a {coupon}% coupon and ${par:,} par has {days} days of accrued interest on a 30/360 basis. What is the accrued interest per bond?',
        f'${ai:,.2f}', [f'${par*coupon/100*days/365:,.2f}', f'${par*coupon/100/2:,.2f}', f'${par*coupon/100*days/180:,.2f}', f'${par*coupon/100*days/30:,.2f}'],
        f'Corporate bonds use a 30-day month and 360-day year. ${par:,} x {coupon}% x {days}/360 = ${ai:,.2f}.',
        'FINRA Series 7 outline, Function 3, 3.2 (accrued interest, 30/360)')
# Convertible parity
for cp, cv in [(1000, 40), (1000, 25), (1000, 20), (1000, 50), (1000, 12.5)]:
    pass
for par, ratio_price, stock in [(1000, 50, 62), (1000, 40, 45), (1000, 20, 31), (1000, 25, 30), (1000, 80, 72)]:
    shares = par / ratio_price; parity = shares * stock
    add('s7_debt', f'A convertible bond is convertible at ${ratio_price} per share (${par:,} par). The stock trades at ${stock}. What is the parity price of the bond?',
        f'${parity:,.2f}', [f'${stock*ratio_price:,.2f}', f'${par*stock/100:,.2f}', f'${par:,.2f}'],
        f'Conversion ratio = ${par:,} / ${ratio_price} = {shares:g} shares. Parity = {shares:g} x ${stock} = ${parity:,.2f}.',
        'FINRA Series 7 outline, Function 3, 3.2 (convertible bonds: conversion ratio, parity price)')
# Taxable equivalent yield
for y, t in [(3.5, 24), (4, 32), (3, 22), (5, 35), (2.8, 24), (4.2, 37)]:
    tey = y / (1 - t / 100)
    add('s7_debt', f'A customer in the {t}% federal bracket is considering a municipal bond yielding {y}%. What is the taxable equivalent yield?',
        f'{tey:.2f}%', [f'{y*(1-t/100):.2f}%', f'{y*(1+t/100):.2f}%', f'{y/(t/100):.2f}%'],
        f'Taxable equivalent yield = tax-free yield / (1 - tax rate) = {y}% / {1-t/100:.2f} = {tey:.2f}%.',
        'FINRA Series 7 outline, Function 3, 3.2 (computation of taxable equivalent yield)')
# Bond price from percent of par
for pct32 in [(98, 16), (101, 8), (97, 24), (102, 4), (99, 12)]:
    whole, t = pct32
    price = (whole + t / 32) * 10
    add('s7_debt', f'A Treasury bond is quoted at {whole}-{t} (32nds) per $100. What is the dollar price per $1,000 par?',
        f'${price:,.2f}', [f'${whole*10 + t:,.2f}', f'${whole*10 + t/10:,.2f}', f'${whole*10 + t/32:,.2f}'],
        f'Each 32nd is 1/32 of a point. {whole} + {t}/32 = {whole + t/32:.5f} points, so ${price:,.4f} per $1,000, ${price:,.2f} rounded.',
        'FINRA Series 7 outline, Function 3, 3.2 (Treasury quotations)')
# Current ratio / working capital / quick ratio / debt-to-equity
for ca, cl, inv in [(500, 250, 100), (360, 120, 60), (900, 300, 150), (420, 280, 140), (750, 500, 250)]:
    cr = ca / cl; wc = ca - cl; qr = (ca - inv) / cl
    add('s7_equity', f'A company has current assets of ${ca:,}K, current liabilities of ${cl:,}K and inventory of ${inv:,}K. What is its current ratio?',
        f'{cr:.2f} to 1', [f'{qr:.2f} to 1', f'{cl/ca:.2f} to 1', f'{wc/cl:.2f} to 1'],
        f'Current ratio = current assets / current liabilities = {ca} / {cl} = {cr:.2f}.',
        'FINRA Series 7 outline, Function 3, 3.1 (current ratio, working capital)')
    add('s7_equity', f'A company has current assets of ${ca:,}K, current liabilities of ${cl:,}K and inventory of ${inv:,}K. What is its acid-test (quick) ratio?',
        f'{qr:.2f} to 1', [f'{cr:.2f} to 1', f'{inv/cl:.2f} to 1', f'{(ca+inv)/cl:.2f} to 1'],
        f'Acid-test ratio = (current assets - inventory) / current liabilities = ({ca} - {inv}) / {cl} = {qr:.2f}.',
        'FINRA Series 7 outline, Function 3, 3.1 (quick assets, acid test ratio)')
for ca, cl in [(500, 250), (360, 120), (900, 300), (420, 280)]:
    add('s7_equity', f'A company has current assets of ${ca:,}K and current liabilities of ${cl:,}K. What is its working capital?',
        f'${ca-cl:,}K', [f'${ca+cl:,}K', f'${ca:,}K', f'${(ca+cl)/2:,.0f}K', f'${cl:,}K'],
        f'Working capital = current assets - current liabilities = {ca} - {cl} = ${ca-cl:,}K.',
        'FINRA Series 7 outline, Function 3, 3.1 (working capital)')
# P/E and dividend yield, EPS
for price, eps in [(60, 4), (45, 3), (90, 6), (28, 2), (75, 5)]:
    pe = price / eps
    add('s7_equity', f'A stock trades at ${price} and earned ${eps:.2f} per share over the past year. What is its price-to-earnings ratio?',
        f'{pe:g}', [f'{eps/price:.3f}', f'{price*eps:g}', f'{price-eps:g}'],
        f'P/E = price / earnings per share = {price} / {eps} = {pe:g}.',
        'FINRA Series 7 outline, Function 3, 3.1 (fundamental analysis)')
for price, div in [(50, 2), (80, 3.2), (40, 1.6), (25, 1.5), (120, 3.6)]:
    dy = div / price * 100
    add('s7_equity', f'A stock paying a ${div:.2f} annual dividend trades at ${price}. What is its dividend yield?',
        f'{dy:.2f}%', [f'{div:.2f}%', f'{price/div:.2f}%', f'{dy*2:.2f}%'],
        f'Dividend yield = annual dividend / price = {div} / {price} = {dy:.2f}%.',
        'FINRA Series 7 outline, Function 3, 3.2 (stock yield)')
# EBIT / net income chain
for rev, cogs, opx, intr, tax in [(1000, 600, 150, 50, 30), (800, 500, 100, 40, 25), (2000, 1200, 300, 100, 40)]:
    ebit = rev - cogs - opx; ebt = ebit - intr; ni = ebt * (1 - tax / 100)
    add('s7_equity', f'A company has revenue of ${rev:,}K, cost of goods sold ${cogs:,}K, operating expenses ${opx:,}K, interest expense ${intr:,}K and a {tax}% tax rate. What is its net income?',
        f'${ni:,.1f}K', [f'${ebit:,.1f}K', f'${ebt:,.1f}K', f'${ebit*(1-tax/100):,.1f}K'],
        f'EBIT = {rev} - {cogs} - {opx} = {ebit}. EBT = {ebit} - {intr} = {ebt}. Net income = {ebt} x (1 - {tax/100:.2f}) = {ni:,.1f}.',
        'FINRA Series 7 outline, Function 3, 3.1 (income statement: EBIT, EBT, net profit)')
# Options: breakeven, max gain, max loss
for k, p in [(50, 3), (40, 2.5), (60, 4), (35, 1.5), (80, 5)]:
    be = k + p
    add('s7_options', f'A customer buys 1 XYZ {k} call for {p}. What is the break-even price at expiration?',
        f'${be:g}', [f'${k-p:g}', f'${k:g}', f'${p:g}'],
        f'Call buyer break-even = strike + premium = {k} + {p} = {be:g}.',
        'FINRA Series 7 outline, Function 3, 3.2 (break-even points)')
    be = k - p
    add('s7_options', f'A customer buys 1 XYZ {k} put for {p}. What is the maximum possible gain per contract?',
        f'${(k-p)*100:,.0f}', [f'${p*100:,.0f}', f'${(k+p)*100:,.0f}', 'Unlimited'],
        f'A put gains most if the stock goes to zero: ({k} - {p}) x 100 = ${(k-p)*100:,.0f}. The premium paid is the maximum loss.',
        'FINRA Series 7 outline, Function 3, 3.2 (profit and loss calculations)')
for lo, hi, plo, phi in [(40, 50, 6, 2), (30, 35, 4, 1.5), (60, 70, 8, 3), (20, 25, 3.5, 1)]:
    debit = plo - phi
    add('s7_options', f'A customer buys 1 XYZ {lo} call at {plo} and sells 1 XYZ {hi} call at {phi}. What is the maximum loss?',
        f'${debit*100:,.0f}', [f'${(hi-lo)*100:,.0f}', f'${plo*100:,.0f}', f'${phi*100:,.0f}', 'Unlimited'],
        f'This is a debit call spread. Maximum loss is the net debit: ({plo} - {phi}) x 100 = ${debit*100:,.0f}.',
        'FINRA Series 7 outline, Function 3, 3.2 (spreads)')
    add('s7_options', f'A customer buys 1 XYZ {lo} call at {plo} and sells 1 XYZ {hi} call at {phi}. What is the break-even point?',
        f'${lo+debit:g}', [f'${lo+plo:g}', f'${lo:g}', f'${hi+debit:g}', f'${hi-debit:g}'],
        f'Debit call spread break-even = lower strike + net debit = {lo} + {debit:g} = {lo+debit:g}.',
        'FINRA Series 7 outline, Function 3, 3.2 (spreads, break-even)')
for k, c, p in [(50, 3, 2), (40, 2, 1.5), (70, 4, 3), (25, 1.5, 1)]:
    tot = c + p
    add('s7_options', f'A customer buys 1 XYZ {k} straddle: a {k} call at {c} and a {k} put at {p}. What are the two break-even prices?',
        f'${k+tot:g} and ${k-tot:g}', [f'${k+c:g} and ${k-p:g}', f'${k+tot:g} only', f'${k:g} and ${tot:g}'],
        f'Total premium is {tot:g}. Upside break-even = {k} + {tot:g} = {k+tot:g}. Downside break-even = {k} - {tot:g} = {k-tot:g}.',
        'FINRA Series 7 outline, Function 3, 3.2 (straddles)')
for k, p, mkt in [(50, 8, 56), (40, 6.5, 45), (60, 9, 67), (30, 4, 33)]:
    intr = mkt - k; tv = p - intr
    add('s7_options', f'An XYZ {k} call trades at {p} while XYZ stock is at {mkt}. What is the time value of the option?',
        f'{tv:g}', [f'{intr:g}', f'{p:g}', f'{p+intr:g}'],
        f'Intrinsic value = {mkt} - {k} = {intr}. Time value = premium - intrinsic = {p} - {intr} = {tv:g}.',
        'FINRA Series 7 outline, Function 3, 3.2 (values: premium, intrinsic and time)')
for mv, pct in [(20000, 50), (30000, 50), (50000, 50), (10000, 50)]:
    pass
for price, shares, init in [(40, 1000, 50), (25, 2000, 50), (60, 500, 50), (80, 400, 50)]:
    mv = price * shares; eq = mv * init / 100
    add('s7_trading', f'A customer buys {shares:,} shares of a marginable stock at ${price} in a new margin account under Regulation T. What is the minimum initial deposit?',
        f'${eq:,.0f}', [f'${mv:,.0f}', f'${mv*0.25:,.0f}', f'${mv*0.3:,.0f}'],
        f'Market value = {shares:,} x ${price} = ${mv:,}. Regulation T initial requirement is 50%, so ${eq:,.0f}.',
        'Federal Reserve Regulation T and Series 7 outline, Function 4')
for mv, deb in [(60000, 20000), (40000, 12000), (80000, 30000)]:
    eq = mv - deb
    add('s7_trading', f'A long margin account holds securities worth ${mv:,} with a debit balance of ${deb:,}. What is the equity?',
        f'${eq:,}', [f'${mv+deb:,}', f'${deb:,}', f'${mv:,}'],
        f'In a long margin account, equity = market value - debit balance = {mv:,} - {deb:,} = ${eq:,}.',
        'Federal Reserve Regulation T and Series 7 outline, Function 4')
n = 0
for cat, lines in out.items():
    p = os.path.join(B, cat + '.txt')
    s = open(p, encoding='utf-8').read()
    if '# gen_calc' in s: raise SystemExit('already applied')
    with open(p, 'a', encoding='utf-8') as f:
        f.write('\n# gen_calc: answers computed in tools/gen_calc.py\n' + '\n'.join(lines) + '\n')
    n += len(lines); print(cat, len(lines))
print('added', n)
