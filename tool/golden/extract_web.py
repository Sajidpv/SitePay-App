#!/usr/bin/env python3
"""Run the real web app (patched copy, frozen clock) on every dataset and dump
what it computes to test/golden/<name>.json. The Dart tests compare against it.
usage: extract_web.py [dataset ...]
"""
import json, os, subprocess, sys, time, socket, glob, random
from playwright.sync_api import sync_playwright

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_IN = os.path.join(HERE, 'out', 'inputs')
GOLD = os.path.abspath(os.path.join(HERE, '..', '..', 'test', 'golden'))
SCRATCH = '/home/claude/tmp_golden/app'
TODAY = '2026-12-20'

subprocess.check_call([sys.executable, os.path.join(HERE, 'patch_web.py'), SCRATCH])

FREEZE = """
(() => { const R = Date; const fixed = new R(2026, 11, 20, 10, 30, 0).getTime();
  class FD extends R { constructor(...a) { if (a.length === 0) super(fixed); else super(...a); } static now() { return fixed; } }
  window.Date = FD; })();
"""

# filters used for the pure-function (overall / site / hist) sweeps; dates are relative to TODAY = 2026-12-20 (Sunday)
def filters_for(st):
    sites = [s['id'] for s in st['sites']]
    emps = [e['id'] for e in st['employees']]
    sup = sorted({(e.get('supplier') or '').strip().lower() for e in st['expenses'] if (e.get('supplier') or '').strip()})
    F = [{}, {'period': 'today'}, {'period': 'week'}, {'period': 'lastweek'}, {'period': 'month'}, {'period': 'lastmonth'},
         {'period': 'custom', 'from': '2026-11-05', 'to': '2026-12-02'}, {'period': 'custom', 'from': '2026-12-10', 'to': ''},
         {'period': 'custom', 'from': '2026-12-15', 'to': '2026-12-01'}]
    if sites:
        F += [{'siteIds': [sites[0]]}, {'siteIds': ['none']}, {'siteIds': [sites[-1], 'none'], 'period': 'month'}, {'siteIds': [sites[0]], 'status': 'unpaid'}]
    if emps:
        F += [{'empIds': emps[:2], 'status': 'unpaid'}, {'empIds': emps[-1:], 'period': 'lastmonth', 'status': 'paid'}, {'empIds': emps[:1], 'siteIds': sites[:1]}]
    F += [{'catIds': ['material'], 'payBy': 'credit'}, {'catIds': ['vehicle', 'rent'], 'period': 'month'}, {'payBy': 'cash', 'status': 'paid'}]
    if sup: F += [{'supKeys': sup[:1]}, {'supKeys': sup[:2] + [''], 'period': 'lastmonth'}]
    F += [{'q': 'ra'}]
    return F

def hist_filters_for(st):
    sites = [s['id'] for s in st['sites']]
    emps = [e['id'] for e in st['employees']]
    sup = sorted({(e.get('supplier') or '').strip().lower() for e in st['expenses'] if (e.get('supplier') or '').strip()})
    F = [{}, {'type': 'wage'}, {'type': 'sup'}, {'type': 'recv'}, {'period': 'month'}, {'period': 'lastmonth', 'type': 'all'},
         {'period': 'custom', 'from': '2026-11-20', 'to': '2026-12-10'}, {'q': 'sh'}, {'q': '5'}, {'q': '₹1,'}]
    if sites: F += [{'siteIds': sites[:1]}, {'siteIds': ['none'], 'type': 'recv'}]
    if emps: F += [{'empIds': emps[:2]}, {'empIds': emps[:1], 'period': 'month'}]
    if sup: F += [{'supKeys': sup[:1]}, {'supKeys': sup[:2], 'type': 'sup'}]
    return F

RPT_UI_F = lambda st: [{}, {'period': 'month'}, {'period': 'lastmonth', 'status': 'unpaid'}, {'siteIds': [st['sites'][0]['id']] if st['sites'] else []},
                       {'empIds': [e['id'] for e in st['employees'][:2]], 'period': 'week'}, {'period': 'custom', 'from': '2026-11-01', 'to': '2026-12-31'}]

PURE_JS = r"""
(args) => {
  const sp = window.__sp, ctx = window.__ctx, out = {};
  const st = ctx.state;
  out.san = st;
  const calc = ctx.calc;
  const siteSet = new Set(st.sites.map((s) => s.id));
  out.recs = st.attendance.map((r) => { const a = calc(r); return { id: r.id, wage: a.wage, rate: a.rate, allowTotal: a.allowTotal, ot: a.ot, total: a.total, allow: a.allow.map((x) => [x.id, x.label, x.amount, !!x.extra]), paid: ctx.paidOf(r, a) }; });
  out.bals = ctx.bals;
  out.pinfo = sp.payInfo(st);
  const strip = (g) => ({ ...g, site: g.site.id });
  out.overall = args.fs.map((fp) => {
    const f = { ...sp.defaultF('rpt'), ...fp };
    const r = sp.periodRange(f);
    const o = sp.overallFigures(st, calc, f, r, siteSet);
    const res = { ...o, rows: o.rows.map(strip) };
    return { f: fp, r, valid: sp.validRange(r), res,
      recIds: st.attendance.filter((x) => sp.recMatch(x, f, r, siteSet)).map((x) => x.id),
      expIds: st.expenses.filter((x) => sp.expMatch(x, f, r, siteSet)).map((x) => x.id),
      summary: [sp.filterSummary(f, st), sp.filterSummary(f, st, true, true)] };
  });
  out.sitesFig = st.sites.map((s) => ({ id: s.id, figs: args.fs.slice(0, 8).map((fp) => { const f = { ...sp.defaultF('rpt'), ...fp }; return strip(sp.siteFigures(st, calc, s, f, sp.periodRange(f), siteSet)); }) }));
  out.ledger = sp.supplierLedger(st);
  out.sdue = (() => { const d = sp.suppliersDue(st); return { total: d.total, totalCredit: d.totalCredit, totalPaid: d.totalPaid, advance: d.advance, list: d.list.map((x) => x.key), all: d.all.map((x) => x.key) }; })();
  out.supDates = out.ledger.map((x) => [x.key, sp.supDates(st, x.key)]);
  out.hist = args.hfs.map((fp) => {
    const f = { ...sp.defaultF('phist'), ...fp };
    const h = sp.histRows(st, f, ctx.empMap);
    sp.setLang('en'); const en = h.rows.map((x) => sp.receiptText(st, x, ctx.empMap));
    sp.setLang('ml'); const ml = h.rows.map((x) => sp.receiptText(st, x, ctx.empMap)); sp.setLang('en');
    return { f: fp, rows: h.rows.map((x) => [x.id, x.kind, x.date, x.amount, x.name, x.ord]), wages: h.wages, sups: h.sups, recv: h.recv, net: h.net, en, ml };
  });
  out.est = st.estimates.map((e) => {
    const site = st.sites.find((s) => s.id === e.siteId);
    sp.setLang('en'); const en = sp.estText(e, site);
    sp.setLang('ml'); const ml = sp.estText(e, site); sp.setLang('en');
    return { id: e.id, totals: sp.estTotals(e), en, ml, anyPrice: sp.estAnyPrice(e) };
  });
  out.estNext = sp.estNext(st.estimates);
  out.estNextEmpty = sp.estNext([]);
  out.prompt = [sp.shouldPrompt(st)];
  localStorage.setItem('sitepay_prompt_date', '2026-12-20');
  out.prompt.push(sp.shouldPrompt(st));
  out.weekRanges = [0, 1, 2, 7].map((b) => sp.weekRange('2026-12-20', b));
  return out;
}
"""

MISC_JS = r"""
(args) => {
  const sp = window.__sp; const o = {};
  o.parseNum = args.nums.map((x) => { const v = sp.parseNum(x); return Number.isNaN(v) ? 'NaN' : v; });
  o.inr = args.amounts.map((x) => sp.inr(x));
  o.estMoney = args.amounts.map((x) => sp.estMoney(x));
  o.estQty = args.amounts.map((x) => sp.estQty(x));
  o.r2 = args.amounts.map((x) => sp.r2(x));
  o.fmtDate = {}; ['en', 'ml'].forEach((l) => { sp.setLang(l); o.fmtDate[l] = args.dates.map((d) => [sp.fmtDate(d), sp.fmtDate(d, { weekday: true })]); });
  sp.setLang('en');
  o.t = {}; ['en', 'ml'].forEach((l) => { sp.setLang(l); o.t[l] = args.tpls.map(([k, v]) => sp.t(k, v)); }); sp.setLang('en');
  o.missing = (window.__missingML || []).slice();
  o.collate = args.names.slice().sort((a, b) => a.localeCompare(b));
  o.cmp = args.pairs.map(([a, b]) => Math.sign(a.localeCompare(b)));
  o.dateOk = args.dateTests.map((d) => sp.dateOk(d));
  return o;
}
"""

def free_port():
    s = socket.socket(); s.bind(('', 0)); p = s.getsockname()[1]; s.close(); return p

def main():
    parts = os.environ.get('PARTS')
    names = sys.argv[1:] or sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(OUT_IN, '*.json')))
    port = free_port()
    srv = subprocess.Popen(['python3', '-m', 'http.server', str(port)], cwd=SCRATCH, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1)
    URL = f'http://localhost:{port}/index.html'
    os.makedirs(GOLD, exist_ok=True)
    try:
        with sync_playwright() as p:
            br = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
            for name in ([] if parts == 'corpus' else names):
                t0 = time.time()
                state = json.load(open(os.path.join(OUT_IN, name + '.json')))
                ctx = br.new_context(viewport={'width': 420, 'height': 900}, timezone_id='Asia/Kolkata', locale='en-US')
                ctx.add_init_script(FREEZE)
                ctx.add_init_script(f"""localStorage.clear(); localStorage.setItem('sitepay_v1', {json.dumps(json.dumps(state))});
                  localStorage.setItem('sitepay_setup_done','1'); localStorage.setItem('sitepay_prompt_date','{TODAY}'); localStorage.setItem('sitepay_lang','en');""")
                pg = ctx.new_page(); errs = []
                pg.on('pageerror', lambda e: errs.append(str(e)))
                pg.goto(URL); pg.wait_for_selector('.bottom-nav', timeout=20000)
                if parts:
                    res = json.load(open(os.path.join(GOLD, name + '.json')))
                    st_dummy = pg.evaluate('window.__ctx.state')
                    if 'siteRep' in parts: res['ui']['siteRep'] = ui_siterep(pg, st_dummy)
                    with open(os.path.join(GOLD, name + '.json'), 'w') as f:
                        json.dump(res, f, ensure_ascii=False, separators=(',', ':'))
                    print(name, 'parts', parts, flush=True); ctx.close(); continue
                res = {'name': name, 'today': TODAY}
                st_dummy = pg.evaluate('window.__ctx.state')
                res['web'] = pg.evaluate(PURE_JS, {'fs': filters_for(st_dummy), 'hfs': hist_filters_for(st_dummy)})
                res['filters'] = filters_for(st_dummy); res['histFilters'] = hist_filters_for(st_dummy)
                res['ui'] = ui_capture(pg, st_dummy)
                res['errors'] = errs
                with open(os.path.join(GOLD, name + '.json'), 'w') as f:
                    json.dump(res, f, ensure_ascii=False, separators=(',', ':'))
                print(f'{name}: {os.path.getsize(os.path.join(GOLD, name + ".json"))//1024} KB, {time.time()-t0:.1f}s, errors={errs[:2]}')
                ctx.close()
            if parts and 'corpus' not in parts:
                br.close(); return
            # global misc fixture (formatting, parse, collation)
            ctx = br.new_context(timezone_id='Asia/Kolkata', locale='en-US'); ctx.add_init_script(FREEZE)
            ctx.add_init_script("localStorage.clear(); localStorage.setItem('sitepay_setup_done','1'); localStorage.setItem('sitepay_prompt_date','2026-12-20');")
            pg = ctx.new_page(); pg.goto(URL); pg.wait_for_selector('.bottom-nav', timeout=20000)
            misc_in = misc_inputs()
            misc = pg.evaluate(MISC_JS, misc_in)
            json.dump({'in': misc_in, 'out': misc}, open(os.path.join(GOLD, '_misc.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
            print('misc written')
            # sanitizer corpus
            corpus = json.load(open(os.path.join(HERE, 'corpus.json')))
            outc = []
            for c in corpus:
                if c.get('gen') == 'over_cap':
                    base = json.load(open(os.path.join(OUT_IN, 'st.json')))
                    base['expenses'] = [{'id': f'x{i}', 'siteId': 's1', 'category': 'material', 'amount': 1, 'date': '2026-12-01'} for i in range(20100)]
                    c = dict(c, raw=json.dumps(base))
                ctx2 = br.new_context(timezone_id='Asia/Kolkata', locale='en-US'); ctx2.add_init_script(FREEZE)
                ctx2.add_init_script("localStorage.clear(); localStorage.setItem('sitepay_setup_done','1'); localStorage.setItem('sitepay_prompt_date','2026-12-20');")
                pg2 = ctx2.new_page(); pg2.goto(URL); pg2.wait_for_selector('.bottom-nav', timeout=20000)
                r = pg2.evaluate("""(raw) => { const sp = window.__sp; let parsed; try { parsed = JSON.parse(raw); } catch (e) { return { parseError: true }; }
                    if (!sp.validState(parsed)) return { invalid: true };
                    const s = sp.sanitizeState(parsed); return { state: s, dropped: sp.sanitizeState.info.dropped }; }""", c['raw'])
                if c.get('gen'):
                    st2 = r['state']
                    r = {'summary': {'expensesLen': len(st2['expenses']), 'first': st2['expenses'][0]['id'], 'last': st2['expenses'][-1]['id'],
                                     'sum': sum(x['amount'] for x in st2['expenses']), 'sites': len(st2['sites'])}, 'dropped': r['dropped']}
                    outc.append({'name': c['name'], 'gen': c['gen'], 'web': r})
                else:
                    outc.append({'name': c['name'], 'raw': c['raw'], 'web': r})
                ctx2.close()
            json.dump(outc, open(os.path.join(GOLD, '_corpus.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
            print('corpus', len(outc))
            br.close()
    finally:
        srv.terminate()

def misc_inputs():
    amounts = [0, 1, 0.5, 2.5, 99.99, 100, 1234, 12345.6, 99999, 100000, 105000, 1234567.891, 12345678, 123456789.5, -1, -0.4, -0.5, -5.5, -1050, -123456.7, 0.004, 0.005, 1.005, 2.675, 8.345, 1e9, 33333.335, 0.1 + 0.2, 7.0000001]
    nums = ['5', '5.', '.5', '.', '', ' 12 ', '1,200', '1,20,000.50', '12345678901', '1234567890', '1000000000', '1000000000.5', '1e3', '-5', '+5', '0x10', 'abc', '1.23456', '1.2345', '１２', '5 5', '5\n', '\u00a05\u00a0', '.12345', '0', '00', '000000000000', 'Infinity', 'NaN', '1..2']
    dates = ['2026-02-25', '2026-12-01', '2000-01-01', '2026-02-30', '2026-2-3', '', '2026-12-31', '2024-02-29', 'garbage', '2026-13-01', '2026-00-10']
    tpls = [['Mark absent?', None], ['{name} will be marked absent on {date}.', {'name': 'Raju', 'date': '25 Feb 2026'}], ['{n} days', {'n': 3}], ['{n} days', {'n': 1.5}], ['{n} days', {'n': 0}],
            ['Not in dictionary xyz', None], ['Wages to pay {amt}', {'amt': '₹100'}], ['{a} {b}', {'a': 1}], ['{amt}', {'amt': None}], ['{x} and {x}', {'x': 'y'}], ['Save', None], ['Attendance', None]]
    names = ['apple', 'Apple', 'APPLE', 'banana', 'Banana', 'Zebra', 'zebra', 'éclair', 'Eclair', 'eclair', 'Édith', 'edith', 'Joy 1', 'Joy 10', 'Joy 2', 'joy', ' lead', 'a b', 'ab', 'a-b', 'a_b', '1', '10', '2', '_x', '(x)', '#hash', 'Ünal', 'unal', 'Uzi', 'ഗ്രീൻ', 'മഴ', 'അ', 'ഇ', 'Ānand', 'Anand', 'anand', 'Raju', 'raju ', 'Raju  2', 'Raju 2', 'Sharma Traders', 'sharma traders', 'Nair Hardware', 'ñandu', 'nandu', 'Oscar', 'Óscar', 'oscar', 'zz', 'Zz', 'ZZ', 'a.b', 'a,b', 'A1', 'a1', 'a10', 'a2', 'B', 'b', '', '$', '€', 'ß', 'ss', 'ø', 'o', 'Æ', 'ae']
    import itertools
    pairs = [[a, b] for a, b in itertools.combinations(names[:30], 2)]
    return {'amounts': amounts, 'nums': nums, 'dates': dates, 'tpls': tpls, 'names': names, 'pairs': pairs,
            'dateTests': ['2026-02-28', '2026-02-29', '2024-02-29', '1999-12-31', '2101-01-01', '2000-01-01', '2100-12-31', '2026-04-31', '2026-4-3', 'x', '', '2026-12-20 ']}

def ui_siterep(pg, st):
    """Site P/L report: goReport(siteId) seeds rpt={siteIds:[id]}; we reset and re-apply so the filter is known."""
    out = []
    setF = lambda k, patch: (pg.evaluate('([k, p]) => window.__ctx.setF(k, p)', [k, patch]), pg.wait_for_timeout(110))
    cap = lambda k: pg.evaluate('(k) => JSON.parse(JSON.stringify(window.__cap[k] === undefined ? null : window.__cap[k]))', k)
    for s in st['sites'][:5]:
        for fp in [{}, {'period': 'month'}, {'period': 'lastmonth'}, {'empIds': [e['id'] for e in st['employees'][:2]]}]:
            pg.locator('.bottom-nav .nav-btn').nth(0).click(); pg.wait_for_timeout(100)
            pg.evaluate('() => { window.__cap.siteRep = undefined; }')
            pg.evaluate('(id) => window.__ctx.goReport(id)', s['id']); pg.wait_for_timeout(200)
            f = dict(fp, siteIds=[s['id']])
            setF('rpt', None); setF('rpt', f)
            out.append({'id': s['id'], 'f': f, 'cap': cap('siteRep')})
    return out


def ui_capture(pg, st):
    """Drive the real screens and record what they computed (window.__cap.*)."""
    U = {}
    nav = lambda i: (pg.locator('.bottom-nav .nav-btn').nth(i).click(), pg.wait_for_timeout(120))
    setF = lambda k, patch: (pg.evaluate('([k, p]) => window.__ctx.setF(k, p)', [k, patch]), pg.wait_for_timeout(110))
    cap = lambda k: pg.evaluate('(k) => JSON.parse(JSON.stringify(window.__cap[k] === undefined ? null : window.__cap[k]))', k)
    clear = lambda ks: pg.evaluate('(ks) => ks.forEach((k) => { window.__cap[k] = undefined; })', ks)
    # nav badges + home
    U['nav'] = cap('nav')
    U['home'] = []
    for rng in ['month', 'all']:
        clear(['home', 'homeSummary', 'today']); nav(1); nav(0); setF('home', {'range': rng})
        U['home'].append({'range': rng, 'home': cap('home'), 'summary': cap('homeSummary'), 'today': cap('today')})
    # attendance day view
    U['att'] = []
    dates = ['2026-12-20', '2026-12-19', '2026-12-10', '2026-11-25', '2026-12-22']
    clear(['att']); nav(0); nav(1)
    for d in dates:
        pg.fill('input[type=date][aria-label=Date]', d); pg.wait_for_timeout(100)
        for fp in [{}, {'show': 'unmarked'}, {'show': 'present'}, {'show': 'absent'}, {'q': 'a'}, ({'siteIds': [st['sites'][0]['id']]} if st['sites'] else {})]:
            setF('att', None); setF('att', fp)
            U['att'].append({'date': d, 'f': fp, 'cap': cap('att')})
    # calendar
    U['cal'] = []
    pg.get_by_role('button', name='Calendar', exact=True).click(); pg.wait_for_timeout(150)
    setF('cal', None)
    for back in range(4):
        for fp in [{}, ({'siteIds': [st['sites'][0]['id']]} if st['sites'] else {}), ({'empIds': [st['employees'][0]['id']]} if st['employees'] else {})]:
            setF('cal', None); setF('cal', fp)
            U['cal'].append({'back': back, 'f': fp, 'cap': cap('cal')})
        pg.locator('[aria-label="Previous month"]').click(); pg.wait_for_timeout(120)
    # sites list
    U['sites'] = []
    nav(2)
    for fp in [{'status': 'all'}, {'status': 'active'}, {'status': 'completed'}, {'status': 'all', 'type': 'contract'}, {'status': 'all', 'due': True}, {'status': 'all', 'q': 'a'}, {'status': 'onhold', 'type': 'normal'}]:
        setF('sites', None); setF('sites', fp); U['sites'].append({'f': fp, 'cap': cap('sites')})
    # staff list
    U['staff'] = []
    nav(3)
    for fp in [{}, {'show': 'active'}, {'show': 'inactive'}, {'hasUnpaid': True}, {'sort': 'unpaid'}, {'q': 'a', 'sort': 'unpaid', 'show': 'all'}]:
        setF('staff', None); setF('staff', fp); U['staff'].append({'f': fp, 'cap': cap('staff')})
    # employee reports
    U['emp'] = []
    for e in st['employees'][:6]:
        for fp in [{}, {'period': 'month'}, {'period': 'lastmonth'}, {'period': 'custom', 'from': '2026-11-10', 'to': '2026-12-05'}]:
            clear(['emp']); pg.evaluate('(id) => window.__ctx.goEmp(id)', e['id']); pg.wait_for_timeout(120)
            setF('empd', None); setF('empd', fp)
            U['emp'].append({'id': e['id'], 'f': fp, 'cap': cap('emp')})
    # pay
    U['topay'] = []
    nav(0); nav(4)
    pay_f = [{}, {'period': 'week'}, {'period': 'lastmonth'}, {'period': 'all'}, {'q': 'a'}, {'empIds': [e['id'] for e in st['employees'][:2]]}]
    if st['sites']: pay_f.append({'siteIds': [st['sites'][0]['id']], 'period': 'all'})
    for fp in pay_f:
        setF('pay', None); setF('pay', fp); U['topay'].append({'f': fp, 'cap': cap('topay')})
    # reports
    rpt = RPT_UI_F(st)
    U['work'] = []; U['exp'] = []; U['weekly'] = []; U['siteRep'] = []; U['supDetail'] = []
    for grp in ['emp', 'site', 'day']:
        pg.evaluate('(g) => { window.__grp_work = g; }', grp)
        for fp in rpt:
            nav(0); nav(5); clear(['work']); pg.get_by_role('button', name='Labour', exact=True).click(); pg.wait_for_timeout(100)
            setF('rpt', None); setF('rpt', fp)
            U['work'].append({'group': grp, 'f': fp, 'cap': cap('work')})
    for grp in ['cat', 'site', 'month', 'supplier']:
        pg.evaluate('(g) => { window.__grp_exp = g; }', grp)
        for fp in rpt:
            nav(0); nav(5); clear(['exp']); pg.get_by_role('button', name='Materials & costs', exact=True).click(); pg.wait_for_timeout(100)
            setF('rpt', None); setF('rpt', fp)
            U['exp'].append({'group': grp, 'f': fp, 'cap': cap('exp')})
    for fp in rpt + [{'siteIds': ['none']}]:
        nav(0); nav(5); clear(['weekly']); pg.get_by_role('button', name='Weekly', exact=True).click(); pg.wait_for_timeout(100)
        setF('rpt', None); setF('rpt', fp)
        U['weekly'].append({'f': fp, 'cap': cap('weekly')})
    U['siteRep'] = ui_siterep(pg, st)
    # supplier detail
    nav(0); nav(5)
    pg.get_by_role('button', name='Suppliers', exact=True).click(); pg.wait_for_timeout(150)
    rows = pg.locator('.sup-row'); n = min(3, rows.count())
    for i in range(n):
        clear(['supDetail']); setF('rpt', None)
        pg.locator('.sup-row').nth(i).click(); pg.wait_for_timeout(200)
        U['supDetail'].append({'f': {}, 'cap': cap('supDetail')})
        for fp in [{'period': 'month'}]:
            pass
        pg.get_by_role('button', name='Done', exact=True).last.click(); pg.wait_for_timeout(120)
    return U

main()
