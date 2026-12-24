#!/usr/bin/env python3
"""Deterministic (seeded) stress datasets for the golden tests.

Writes tool/golden/out/inputs/<name>.json (a raw web-state, i.e. what the web
app keeps in localStorage 'sitepay_v1'). The expected outputs are produced by
the real web app (extract_web.py), NOT by this script.
"""
import json, os, random, sys
sys.path.insert(0, '/home/claude/tmp')
from datetime import date, timedelta

TODAY = date(2026, 12, 20)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out', 'inputs')
os.makedirs(OUT, exist_ok=True)

def ds(d): return d.isoformat()

SUPPLIERS = ['Sharma Traders', 'sharma traders', 'Nair Hardware', 'Kerala Steel ', 'Ahmed Cements', 'Joseph & Sons', 'ഗ്രീൻ പെയിന്റ്സ്', 'City Sand']
ALLOW_LABELS = ['Food', 'Vehicle', 'Other', 'Night', 'Tools']

def r2(x): return round(x * 100) / 100

def gen(seed, n_sites, n_emps, days, presence=0.6, dirty=False):
    R = random.Random(seed)
    sites = []
    for i in range(n_sites):
        typ = 'contract' if R.random() < 0.6 else 'normal'
        s = {'id': f's{i+1}', 'name': R.choice(['Villa', 'Plaza', 'Temple', 'School', 'Mall', 'Bridge', 'House', 'Clinic']) + f' {chr(65+i)}{R.choice(["", " ", "-"])}',
             'type': typ, 'contractAmount': R.choice([50000, 120000, 250000, 75000.5, 1000000]) if typ == 'contract' else None,
             'createdAt': ds(TODAY - timedelta(days=R.randint(10, 120))), 'clientName': R.choice(['', 'Mr Thomas', 'Mrs Devi', 'A. Khan']),
             'clientPhone': R.choice(['', '9999999999']), 'location': R.choice(['', 'Kochi', 'Thrissur, near temple'])}
        m = R.random()
        if typ == 'contract' and m < 0.7: s['materialIncluded'] = R.random() < 0.5
        elif typ == 'normal' and m < 0.3: s['materialIncluded'] = False
        st = R.choice(['active', 'active', 'active', 'onhold', 'completed', 'cancelled'])
        if st != 'active':
            s['status'] = st; s['statusDate'] = ds(TODAY - timedelta(days=R.randint(1, 30))); s['statusReason'] = R.choice(['', 'client asked', 'monsoon'])
        sites.append(s)
    emps = []
    for i in range(n_emps):
        wage = R.choice([400, 450, 500, 600, 650, 700, 800, 850, 1000, 1200, 333.33, 725.5])
        al = []
        for j in range(R.choice([0, 0, 1, 2, 3])):
            al.append({'id': f'al{i}_{j}', 'label': R.choice(ALLOW_LABELS), 'amount': R.choice([50, 75, 100, 150, 25.5])})
        e = {'id': f'e{i+1}', 'name': R.choice(['Raju', 'Biju', 'Anu', 'Siva', 'Mani', 'Joy', 'Babu', 'Rahim', 'Suresh', 'Latha', 'Vinod', 'Ajay', 'Zainu', 'Édith']) + (f' {i}' if R.random() < 0.7 else ''),
             'role': R.choice(['', 'Mason', 'Helper', 'Carpenter']), 'phone': '', 'dailyWage': wage, 'otRate': R.choice([None, None, 90, 150.75, 0]) ,
             'allowances': al, 'active': R.random() < 0.85}
        if e['otRate'] == 0: e['otRate'] = None
        if not e['active']: e['leftOn'] = ds(TODAY - timedelta(days=R.randint(1, 40))); e['leftNote'] = 'left'
        emps.append(e)
    leaves, att = [], []
    for e in emps:
        for k in range(days):
            d = TODAY - timedelta(days=k - 3)  # includes 3 future days
            r = R.random()
            if r < presence:
                sid = R.choice([None] + [s['id'] for s in sites] * 3)
                a = {'id': f"{ds(d)}_{e['id']}", 'date': ds(d), 'employeeId': e['id'], 'siteId': sid, 'otHours': 0, 'otMode': 'hours', 'otAmount': 0,
                     'allowanceIds': [], 'payoutId': None, 'wage': None, 'otRateUsed': None, 'allowanceAmts': {}}
                if R.random() < 0.7: a['otMode'] = R.choice(['hours', 'amount'])
                elif R.random() < 0.5: del a['otMode']  # legacy: missing otMode = hours
                if R.random() < 0.3: a['otHours'] = R.choice([0.5, 1, 2, 2.5, 3.25, 4, 8])
                if R.random() < 0.2: a['otAmount'] = R.choice([100, 200, 150.5, 75])
                for al in e['allowances']:
                    if R.random() < 0.5: a['allowanceIds'].append(al['id'])
                if a['allowanceIds'] and R.random() < 0.3:
                    a['allowanceAmounts'] = {a['allowanceIds'][0]: R.choice([0, 20, 150, 99.99])}
                if R.random() < 0.15:
                    a['extraAllowances'] = [{'label': R.choice(['Food', 'Vehicle', 'Other', 'Custom']), 'amount': R.choice([75, 30, 12.5])} for _ in range(R.randint(1, 3))]
                att.append(a)
            elif r < presence + 0.12:
                leaves.append({'id': f"lv_{ds(d)}_{e['id']}", 'employeeId': e['id'], 'date': ds(d), 'createdAt': ds(d)})
    # payouts: pay a prefix of days for some employees; partial / extra / carry
    payouts = []
    def calc_total(a, e):
        paid = bool(a.get('payoutId'))
        wage = a['wage'] if paid and a.get('wage') is not None else e['dailyWage']
        rate = e['otRate'] if e['otRate'] is not None else e['dailyWage'] / 8
        al = 0
        for i in a['allowanceIds']:
            d = next((x for x in e['allowances'] if x['id'] == i), None)
            if d: al += a.get('allowanceAmounts', {}).get(i, d['amount'])
        al += sum(x['amount'] for x in a.get('extraAllowances', []))
        ot = a['otAmount'] if a.get('otMode') == 'amount' else a['otHours'] * rate
        return r2(wage + al + ot), r2(wage), r2(al), r2(ot), rate
    pid = 0
    for e in emps:
        if R.random() < 0.7:
            mine = sorted([a for a in att if a['employeeId'] == e['id']], key=lambda a: a['date'])
            if not mine: continue
            bal = 0
            for round_ in range(R.choice([1, 1, 2, 3])):
                unpaid = [a for a in mine if not a['payoutId'] and a['date'] <= ds(TODAY - timedelta(days=R.randint(0, 25)))]
                cut = R.randint(0, len(unpaid)) if unpaid else 0
                chosen = unpaid[:cut] if R.random() < 0.9 else unpaid[:1]
                pid += 1; pidstr = f'p{pid}'
                tot = wag = alw = ot = 0
                for a in chosen:
                    t, w, al, o, rate = calc_total(a, e)
                    tot += t; wag += w; alw += al; ot += o
                    a['payoutId'] = pidstr; a['wage'] = e['dailyWage']; a['otRateUsed'] = rate; a['otAmountPaid'] = o
                    a['allowanceAmts'] = {i: a.get('allowanceAmounts', {}).get(i, next(x for x in e['allowances'] if x['id'] == i)['amount']) for i in a['allowanceIds'] if any(x['id'] == i for x in e['allowances'])}
                tot = r2(tot); due = r2(tot + bal)
                kind = R.choice(['full', 'full', 'partial', 'extra', 'zero'])
                amount = {'full': max(0, due), 'partial': r2(max(0, due) * R.choice([0.25, 0.5, 0.8])), 'extra': r2(max(0, due) + R.choice([100, 500, 1500])), 'zero': 0}[kind]
                if not chosen and kind == 'zero': amount = 100
                p = {'id': pidstr, 'employeeId': e['id'], 'from': chosen[0]['date'] if chosen else ds(TODAY), 'to': chosen[-1]['date'] if chosen else ds(TODAY),
                     'createdAt': ds(TODAY - timedelta(days=R.randint(0, 20))), 'siteIds': [], 'filterNote': 'All sites', 'attendanceIds': [a['id'] for a in chosen],
                     'days': len(chosen), 'wages': r2(wag), 'allowances': r2(alw), 'ot': r2(ot), 'total': tot, 'due': due, 'amount': amount, 'carry': r2(due - amount)}
                payouts.append(p); bal = r2(bal + tot - amount)
    # drop payout records that ended without records (keep them: pay-only advances)
    expenses, receipts, sps = [], [], []
    sup_names = R.sample(SUPPLIERS, 5)
    for i in range(n_sites * 8):
        cat = R.choice(['material', 'material', 'vehicle', 'utility', 'rent', 'other'])
        sup = R.choice(sup_names + ['', '']) if R.random() < 0.8 else ''
        mode = 'credit' if sup and R.random() < 0.55 else 'cash'
        sid = R.choice([s['id'] for s in sites] + [None, None, 'gone1'])
        expenses.append({'id': f'x{i+1}', 'siteId': sid, 'category': cat, 'amount': R.choice([500, 1200, 3000, 12000, 4500.75, 99.5, 25000]), 'date': ds(TODAY - timedelta(days=R.randint(-2, days))),
                         'note': R.choice(['', 'cement bags', 'fuel']), 'billable': R.random() < 0.4, 'supplier': sup, 'payMode': mode})
    for i in range(n_sites * 3):
        receipts.append({'id': f'r{i+1}', 'siteId': R.choice([s['id'] for s in sites] + ['gone2']), 'amount': R.choice([5000, 10000, 25000, 3333.33, 40000]),
                         'date': ds(TODAY - timedelta(days=R.randint(0, days))), 'note': '', 'kind': R.choice(['contract', 'contract', 'extra'])})
    for i in range(len(sup_names) * 2):
        sps.append({'id': f'sp{i+1}', 'supplier': R.choice([n.upper() if R.random() < 0.3 else n for n in sup_names]), 'amount': R.choice([1000, 5000, 20000, 750.5]),
                    'date': ds(TODAY - timedelta(days=R.randint(0, days))), 'note': R.choice(['', 'cheque'])})
    ests = []
    for i in range(R.randint(2, 7)):
        s = R.choice(sites)
        mats = [{'name': R.choice(['Cement', 'Sand', 'Bricks', 'Steel', 'Paint']), 'qty': R.choice([None, 3, 10, 2.5, 100]), 'unit': R.choice(['nos', 'bag', 'kg', 'weird']), 'rate': R.choice([None, 400, 55.5, 7])} for _ in range(R.randint(0, 5))]
        cons = [{'kind': R.choice(['labour', 'work', 'other']), 'name': R.choice(['Plastering', 'Labour', 'Tiling']), 'qty': R.choice([None, 2, 5]), 'amount': R.choice([None, 5000, 1234.5])} for _ in range(R.randint(0, 4))]
        ests.append({'id': f'q{i+1}', 'siteId': s['id'], 'no': R.choice([f'EST-{R.randint(1, 30):04d}', 'MANUAL-1', '']), 'title': R.choice(['', 'Quotation']), 'date': ds(TODAY - timedelta(days=R.randint(0, 30))),
                     'preparedBy': 'Contractor', 'phone': '', 'clientName': 'Client', 'clientPhone': '', 'notes': R.choice(['', 'Valid 15 days\nGST extra']), 'materials': mats,
                     'contractItems': cons, 'contractLump': R.choice([None, None, 8000, 25000.5]), 'createdAt': ds(TODAY - timedelta(days=R.randint(0, 30)))})
    st = {'version': 1, 'sites': sites, 'siteReceipts': receipts, 'employees': emps, 'attendance': att, 'leaves': leaves, 'payouts': payouts, 'expenses': expenses, 'supplierPayments': sps, 'estimates': ests}
    if dirty:
        # numeric strings, duplicates, bad dates, orphans: the sanitiser must repair / drop them
        st['attendance'] += [dict(att[0]), dict(att[1], id='dup-id'), {'id': 'bad', 'date': '2026-02-30', 'employeeId': emps[0]['id']}, {'id': 'orph', 'date': '2026-12-01', 'employeeId': 'nobody'}]
        st['expenses'] += [{'id': 'xs', 'amount': '1500', 'date': '2026-12-05', 'category': 'bogus', 'supplier': '  Padded Name  ', 'payMode': 'credit'}, {'id': 'xneg', 'amount': -5, 'date': '2026-12-05'}, {'id': 'xbig', 'amount': 1e30, 'date': '2026-12-05'}]
        st['employees'] += [{'id': '__proto__', 'name': 'Evil', 'dailyWage': 500}, {'name': 'No id', 'dailyWage': '650'}, {'id': 'e1', 'name': 'Dup', 'dailyWage': 1}]
        st['sites'] += [{'id': 's1', 'name': 'dup site'}, {'id': 'cons', 'name': 'Odd status', 'status': 'constructor_x', 'type': 'weird'}]
        st['supplierPayments'] += [{'id': 'sz', 'supplier': 'x', 'amount': 0, 'date': '2026-12-01'}, {'id': 'sy', 'supplier': ' ', 'amount': 5, 'date': '2026-12-01'}]
        st['payouts'] += [{'id': 'old1', 'employeeId': emps[0]['id'], 'from': '2026-11-01', 'to': '2026-11-03', 'total': 1500}, {'id': 'old2', 'employeeId': emps[1]['id'], 'from': '2026-11-01', 'to': '2026-11-03', 'total': 100, 'amount': 40, 'due': 'abc'}]
    return st

def main():
    from seed import ST
    sets = {'st': ST,
            's1_small': gen(1, 3, 5, 25, 0.7),
            's2_mid': gen(2, 6, 14, 60, 0.55),
            's3_big': gen(3, 12, 30, 90, 0.6),
            's4_sparse': gen(4, 5, 12, 80, 0.2),
            's5_dense': gen(5, 4, 20, 45, 0.9),
            's6_dirty': gen(6, 7, 10, 50, 0.6, dirty=True),
            's7_mixed': gen(7, 9, 22, 75, 0.45)}
    for k, v in sets.items():
        with open(os.path.join(OUT, k + '.json'), 'w') as f: json.dump(v, f, ensure_ascii=False)
        print(k, {a: len(b) for a, b in v.items() if isinstance(b, list)})
main()
