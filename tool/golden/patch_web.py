#!/usr/bin/env python3
"""Copy the web app to a scratch dir and add read-only capture hooks.

Never modifies /home/claude/app. The hooks only *record* values the web code
already computes (window.__cap.*) or expose its pure functions (window.__sp).
"""
import os, shutil, sys

SRC = '/home/claude/app'
DST = sys.argv[1] if len(sys.argv) > 1 else '/home/claude/tmp_golden/app'

# (anchor, mode, injected code). mode: 'before' | 'after' (insert after the anchor text) | 'replace'
PATCHES = [
 ("ReactDOM.createRoot(document.getElementById('root'))", 'before', """
  window.__sp = { calcRec, recordOt, effOt, balanceMap, payInfo, siteFigures, overallFigures, supplierLedger, suppliersDue, supDates, supDisplay,
    histRows, estTotals, estNext, estText, receiptText, periodRange, validRange, recMatch, expMatch, filterSummary, defaultF, sanitizeState, validState,
    parseNum, fmtDate, inr, t, estMoney, estQty, num0, r2, supKey, expPay, siteStatus, isRecover, matIncluded, defaultBillable, weekRange, hasLeave,
    dateOk, dayText, balText, catLabel, payAmt, payoutsBySite, payoutSiteOk, shouldPrompt, load, estAmt, estAnyPrice, recSite, addDays, parseDate, dstr,
    setLang: (l) => { curLang = l; }, getLang: () => curLang };
  window.__cap = {};
  """),
 ("const mkClose = (id) => () =>", 'before', "window.__ctx = ctx;\n    "),
 ("const insights = ins.slice(0, 5);", 'before', "window.__cap.home = { insights: ins.map((x) => [x.k, x.text]), days30, paid, dueIds, dueTotal, sitesBy: sitesBy.map((x) => x.site.id), usual, todayCount, hasMoney, hasAny, spent: cur.spent, labour: cur.labour, sup: { total: sup.total, n: sup.list.length }, slices: slices.map((s) => [s.label, s.value]) };\n    "),
 ("const items = attn.slice(0, 3);", 'before', "window.__cap.homeSummary = { attn: attn.map((a) => [a.k, a.text]), nProfit, nLoss, nSites, cur: { received: cur.received, spent: cur.spent, profit: cur.profit, wages: cur.wages, owe: cur.owe, collect: cur.collect, stillRecv: cur.stillRecv }, all: { received: all.received, spent: all.spent, profit: all.profit, wages: all.wages, owe: all.owe, collect: all.collect, stillRecv: all.stillRecv } };\n    "),
 ("const people = d.recs.map(", 'before', "window.__cap.today = { recs: d.recs.map((r) => r.id), wages: d.wages, ot: d.ot, active: d.active, absent: d.absent, unmarked: d.unmarked };\n    "),
 ("const badge = { attendance:", 'before', "window.__cap.nav = { unmarked, payN, supN, wagesDue };\n    "),
 ("const dayTotal = useMemo(() => r2(recs.reduce((s, r) => s + calc(r).total, 0)), [recs, calc]);", 'after',
  "\n    window.__cap.att = { date, emps: emps.map((e) => e.id), allEmps: allEmps.map((e) => e.id), nAbsent, nUnmarked, dayTotal, activeCount, nRecs: recs.length };"),
 ("const single = f.empIds.length === 1;", 'before', "window.__cap.cal = { y: ym.y, m: ym.m, cells: cells.map((c) => [c.ds, c.n, c.cur, c.sites]), month: { n: month.n, amt: month.amt, used: month.used }, colorOf };\n    "),
 ("const counts = useMemo(() => { const c = { all: state.sites.length", 'before', "window.__cap.sites = { shown: shown.map((s) => s.id), totals };\n    "),
 ("const emp = sel && empMap[sel];", 'before', "window.__cap.staff = { list: list.map((e) => e.id), sm };\n    "),
 ("const bal = bals[emp.id] || 0;", 'before', "window.__cap.emp = { id: emp.id, rows: d.rows.map(({ rec, a }) => [rec.id, a.total, a.wage, a.allowTotal, a.ot]), bySite: d.bySite.map((x) => [x.key, x.label, x.days, x.total]), pays: d.pays.map((p) => p.id), paid: d.paid, earned: d.earned, wages: d.wages, allow: d.allow, ot: d.ot, unpaidDays: d.unpaidDays, totalAll: d.totalAll, leaves: d.leaves.map((l) => l.id) };\n    "),
 ("const supTotal = r2(supDue.reduce((s, x) => s + x.still, 0));", 'after',
  "\n    window.__cap.topay = { groups: groups.map((g) => ({ id: g.emp.id, n: g.recs.length, wages: g.wages, allowTotal: g.allowTotal, ot: g.ot, otHours: g.otHours, otFixed: g.otFixed, nHrs: g.nHrs, nAmt: g.nAmt, total: g.total, from: g.from, to: g.to, bal: g.bal, due: g.due, allow: g.allow })), dueList: dueList.map((g) => g.emp.id), doneList: doneList.map((g) => g.emp.id), paidOnly: paidOnly.map((x) => [x.emp.id, x.amt]), unpaidAll, paidBy, grand, advTotal, advN, anyUnpaid, nDone, supDue: supDue.map((x) => x.key), supAdv: supAdv.map((x) => x.key), supTotal, supHidden };"),
 ("const s0 = filterSummary(fw, state);", 'before', "window.__cap.weekly = weeks.map((w) => ({ from: w.r.from, to: w.r.to, n: w.n, nPaid: w.nPaid, earned: w.earned, paid: w.paid, balance: w.balance }));\n    "),
 ("const ft = filterSummary(f, state) + ' · ' + t('Grouped by {g}', { g: GROUP_LABELS[group] });", 'before', "window.__cap.work = { group, d: { rows: d.rows, tot: d.tot, nFull: d.nFull, nEmps: d.nEmps, chart: d.chart, count: d.count } };\n    "),
 ("const ft = filterSummary(f, state, true, true) + ' · ' + t('Grouped by {g}', { g: EXP_GROUPS[group] });", 'before', "window.__cap.exp = { group, d: { rows: d.rows, tot: d.tot, out: d.out.map((x) => [x.site.id, x.amt]), outTotal: d.outTotal, recovered: d.recovered, count: d.count } };\n    "),
 ("const max = Math.max(1, g.received, g.cost, Math.abs(g.profit));", 'before', "window.__cap.siteRep = { id: site.id, g: { ...g, site: site.id }, receipts: receipts.map((x) => x.id), exps: exps.map((x) => x.id), workers: workers.rows, wDays: workers.days, wTotal: workers.total, shops: shops.rows, sTotal: shops.total };\n    "),
 ("const buysTotal = r2(buys.reduce", 'before', "window.__cap.supDetail = { k, sup: sup && { key: sup.key, still: sup.still, credit: sup.credit, paid: sup.paid, advance: sup.advance }, buys: buys.map((x) => x.id), pays: pays.map((x) => x.id) };\n    "),
 ("const [group, setGroup] = useState('emp');", 'replace', "const [group, setGroup] = useState(window.__grp_work || 'emp');"),
 ("const [group, setGroup] = useState('cat');", 'replace', "const [group, setGroup] = useState(window.__grp_exp || 'cat');"),
]

def main():
    if os.path.exists(DST): shutil.rmtree(DST)
    shutil.copytree(SRC, DST)
    p = os.path.join(DST, 'app.js')
    s = open(p, encoding='utf-8').read()
    for anchor, mode, code in PATCHES:
        n = s.count(anchor)
        assert n == 1, f'anchor count {n}: {anchor[:60]}'
        if mode == 'before': s = s.replace(anchor, code + anchor)
        elif mode == 'after': s = s.replace(anchor, anchor + code)
        else: s = s.replace(anchor, code)
    open(p, 'w', encoding='utf-8').write(s)
    # no service worker in the scratch copy (stale caches)
    sw = os.path.join(DST, 'sw.js'); open(sw, 'w').write('/* disabled */\n')
    print('patched', DST)
main()
