/* SitePay - simple jobs/staff/wages tracker. Data lives in localStorage only. */
(function () {
  'use strict';
  const { useState, useMemo, useEffect, useRef, useContext, createContext, useCallback } = React;
  let html = null; /* bound after the UX layer below */

  /* ---------- UX layer: one consistent button / section / empty-state look (icons + tone), applied centrally ---------- */
  const BIP = {
    plus: '<path d="M12 5v14M5 12h14"/>', check: '<path d="M5 12.5l4.5 4.5L19 7.5"/>', save: '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
    mIn: '<path d="M18 6L7 17"/><path d="M7 8v9h9"/><path d="M4 21h16"/>', mOut: '<path d="M6 18L17 7"/><path d="M8 7h9v9"/><path d="M4 21h16"/>',
    store: '<path d="M4 10l1.5-5h13L20 10"/><path d="M4 10a2.7 2.7 0 005.3 0 2.7 2.7 0 005.4 0 2.7 2.7 0 005.3 0"/><path d="M5.5 13v7h13v-7"/>',
    user: '<circle cx="12" cy="8" r="3.6"/><path d="M5 20c.8-3.6 3.6-5.4 7-5.4s6.2 1.8 7 5.4"/>',
    users: '<circle cx="9" cy="8.5" r="3.2"/><path d="M3.5 19.5c.7-3.2 3-4.8 5.5-4.8s4.8 1.6 5.5 4.8"/><path d="M16 5.6a3.2 3.2 0 010 6M17.5 14.9c1.8.5 3.1 2 3.5 4.6"/>',
    trash: '<path d="M4 7h16"/><path d="M9 7V4h6v3"/><path d="M6 7l1 13h10l1-13"/><path d="M10 11v6M14 11v6"/>',
    pencil: '<path d="M4 20h4L19 9a2.1 2.1 0 00-3-3L5 17v3z"/><path d="M14 8l3 3"/>',
    copy: '<rect x="8.5" y="8.5" width="11" height="11" rx="2.5"/><path d="M15.5 8.5V6a2 2 0 00-2-2H6a2 2 0 00-2 2v7.5a2 2 0 002 2h2.5"/>',
    undo: '<path d="M9 14L4 9l5-5"/><path d="M4 9h10a6 6 0 010 12h-3"/>', x: '<path d="M6 6l12 12M18 6L6 18"/>',
    down: '<path d="M12 4v11"/><path d="M7.5 10.5L12 15l4.5-4.5"/><path d="M5 20h14"/>', up: '<path d="M12 16V5"/><path d="M7.5 9.5L12 5l4.5 4.5"/><path d="M5 20h14"/>',
    share: '<circle cx="6" cy="12" r="2.4"/><circle cx="17.5" cy="6" r="2.4"/><circle cx="17.5" cy="18" r="2.4"/><path d="M8.2 10.9l7.1-3.8M8.2 13.1l7.1 3.8"/>',
    doc: '<path d="M7 3h7l4 4v14H7z"/><path d="M14 3v4h4"/><path d="M9.5 12h6M9.5 15.5h6"/>',
    chevL: '<path d="M15 5l-7 7 7 7"/>', chevR: '<path d="M9 5l7 7-7 7"/>', chevD: '<path d="M6 9l6 6 6-6"/>', arrowR: '<path d="M5 12h14"/><path d="M13 6l6 6-6 6"/>',
    phone: '<rect x="7" y="2.5" width="10" height="19" rx="2.5"/><path d="M11 18.5h2"/>', power: '<path d="M12 3v8"/><path d="M7 6.5a7 7 0 1010 0"/>',
    home: '<path d="M4 21V9l8-5 8 5v12"/><path d="M2.5 21h19"/><path d="M9.5 21v-6h5v6"/>', wallet: '<path d="M4 7.5A2.5 2.5 0 016.5 5H18v3"/><path d="M4 7.5V17a2 2 0 002 2h13a1 1 0 001-1V9a1 1 0 00-1-1H6.5A2.5 2.5 0 014 7.5z"/><circle cx="16" cy="13.5" r="1.1"/>',
    bars: '<path d="M4 20h16"/><rect x="5.5" y="11" width="3" height="6" rx="1"/><rect x="10.5" y="6" width="3" height="11" rx="1"/><rect x="15.5" y="9" width="3" height="8" rx="1"/>',
    pie: '<path d="M12 3a9 9 0 109 9h-9z"/><path d="M15 3.6A9 9 0 0120.4 9H15z"/>', bulb: '<path d="M9 18h6M10 21h4"/><path d="M12 3a6 6 0 00-3.5 10.9c.6.5 1 1.2 1 2.1h5c0-.9.4-1.6 1-2.1A6 6 0 0012 3z"/>',
    receipt: '<path d="M6 3h12v18l-3-2-3 2-3-2-3 2z"/><path d="M9 8h6M9 12h6"/>', clip: '<rect x="5" y="4" width="14" height="17" rx="2.5"/><path d="M9 4V3h6v1"/><path d="M9 13l2.2 2.2L15.5 11"/>',
    clock: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>', globe: '<circle cx="12" cy="12" r="8.5"/><path d="M3.5 12h17"/><path d="M12 3.5c2.4 2.4 3.6 5.2 3.6 8.5s-1.2 6.100-3.600 8.500c-2.400-2.400-3.600-5.200-3.600-8.500S9.600 5.900 12 3.500z"/>',
    sun: '<circle cx="12" cy="12" r="4"/><path d="M12 3v2M12 19v2M3 12h2M19 12h2M5.600 5.600L7 7M17 17l1.400 1.400M5.600 18.400L7 17M17 7l1.400-1.400"/>',
    help: '<circle cx="12" cy="12" r="8.5"/><path d="M9.600 9.500a2.500 2.500 0 114 2c-.9.600-1.600 1.100-1.600 2.200"/><circle cx="12" cy="16.800" r=".6"/>',
    alert: '<path d="M12 4l9 16H3z"/><path d="M12 10v4.500"/><circle cx="12" cy="17.300" r=".6"/>', flag: '<path d="M5 21V4"/><path d="M5 5h12l-2 4 2 4H5"/>',
    inbox: '<path d="M4 13l2.500-7.500h11L20 13v6H4z"/><path d="M4 13h4.500a3.500 3.500 0 007 0H20"/>', gear: '<circle cx="12" cy="12" r="3"/><path d="M12 3v2.500M12 18.500V21M3 12h2.500M18.500 12H21M5.600 5.600l1.800 1.800M16.600 16.600l1.800 1.800M5.600 18.400l1.800-1.800M16.600 7.400l1.800-1.800"/>',
    spark: '<path d="M12 3l2 6 6 2-6 2-2 6-2-6-6-2 6-2z"/>', refresh: '<path d="M20 11a8 8 0 00-14-4L4 9"/><path d="M4 4v5h5"/><path d="M4 13a8 8 0 0014 4l2-2"/><path d="M20 20v-5h-5"/>' };
  const icoCache = {};
  const bico = (n, cls) => {
    const k = n + '|' + (cls || '');
    return icoCache[k] || (icoCache[k] = React.createElement('svg', { className: 'bi' + (cls ? ' ' + cls : ''), viewBox: '0 0 24 24', width: 18, height: 18, fill: 'none', stroke: 'currentColor', strokeWidth: 2, strokeLinecap: 'round', strokeLinejoin: 'round', 'aria-hidden': 'true', focusable: 'false', dangerouslySetInnerHTML: { __html: BIP[n] || BIP.inbox } }));
  };
  /* English label -> [icon, tone]. tone: in (money in), out (money out), dsoft (delete trigger), ''. */
  const UX_BTN = { 'Save': ['save'], 'Save estimate': ['save'], 'Save & next': ['arrowR'], 'Done': ['check'], 'OK': ['check'], 'Finish': ['check'], 'Next': ['arrowR'], 'Start': ['arrowR'],
    'Cancel': ['x'], 'Close': ['x'], 'Mark paid': ['check'], 'Pay part…': ['pencil'], 'Back up now': ['down'], 'Download backup file': ['down'], 'How to install': ['phone'],
    'Delete': ['trash', 'dsoft'], 'Delete site': ['trash', 'dsoft'], 'Delete estimate': ['trash', 'dsoft'], 'Erase all data': ['trash', 'dsoft'], 'Undo payment': ['undo', 'dsoft'],
    'Edit': ['pencil'], 'Edit this day': ['pencil'], 'Duplicate': ['copy'], 'Make inactive': ['power'], 'Make active': ['power'], 'Reopen': ['refresh'],
    'Copy text': ['copy'], 'PDF': ['doc'], 'WhatsApp': ['share'], 'Share backup (save to Google Drive, WhatsApp…)': ['share'],
    '+ Add site': ['home'], '+ Add employee': ['user'], '+ Add expense': ['mOut', 'out'], '+ Payment received': ['mIn', 'in'], '+ Expense': ['mOut', 'out'],
    '+ Pay supplier': ['store', 'out'], '+ Pay a supplier': ['store', 'out'], '+ Pay employee': ['user', 'out'], 'Show more': ['chevD'], 'Clear filters': ['x'], 'Clear all': ['x'],
    'Go to Sites': ['home'], 'Copy backup as text': ['copy'], 'Restore from pasted text': ['up'], 'Restore': ['up'], 'Skip setup': [''], 'Go to Staff': ['users'], 'Add another site': ['plus'], 'Mark attendance for this day': ['clip'], 'Not now': [''], 'Later': [''] };
  const UX_SEC = { 'Insights': ['bulb'], 'Where the money went': ['pie'], 'Labour cost per day': ['bars'], 'Sites by spending': ['home'], 'Wages: paid and to pay': ['wallet'],
    'Expenses': ['receipt', 'out'], 'Payments received': ['mIn', 'in'], 'By site': ['home'], 'Attendance history': ['clip'], 'Payments': ['wallet'], 'Payment history': ['clock'],
    'Language': ['globe'], 'Theme': ['sun'], 'Backup': ['down'], 'Restore': ['up'], 'Help': ['help'], 'Danger zone': ['alert', 'bad'], 'Closing summary': ['flag'],
    'Received vs spent': ['bars'], 'To recover': ['wallet', 'out'], 'Site reports': ['bars'], 'Add or pay': ['wallet'], 'Quotes & reports': ['doc'], 'Your sites': ['home'], 'Your staff': ['users'] };
  const UX_TITLE = { 'Payment received': ['mIn', 'in'], 'Edit payment': ['mIn', 'in'], 'Add expense': ['mOut', 'out'], 'Edit expense': ['mOut', 'out'], 'Pay supplier': ['store', 'out'], 'Edit payment to supplier': ['store', 'out'],
    'Pay employee': ['user', 'out'], 'Mark as paid?': ['wallet', 'out'], 'Site status': ['flag'], 'More': ['gear'], 'Add attendance': ['clip'], 'How to install SitePay': ['phone'],
    'Add site': ['home'], 'Edit site': ['home'], 'Add employee': ['user'], 'Edit employee': ['user'], 'Quotation / Estimate': ['doc'], "Today's attendance": ['clip'], 'Restore backup?': ['up', 'out'], 'Cannot restore': ['alert', 'bad'] };
  const UX_EMPTY = { 'No sites yet.': 'home', 'No employees yet.': 'user', 'No staff yet.': 'user', 'No expenses yet.': 'receipt', 'No payments yet.': 'wallet', 'No estimates for this site yet.': 'doc',
    'Add your staff first.': 'users', 'No one is marked on this day.': 'clip', 'No attendance yet.': 'clip', 'Nothing unpaid.': 'check', 'No suppliers yet. Add a shop / supplier name when you record an expense, and choose Credit if you will pay later.': 'store' };
  const UX_BAD_TOAST = ['Could not create PDF', 'Could not save the PDF', 'Could not save the backup', 'Copy failed — select the text and copy manually', 'You already have 200 saved estimates. Delete some old ones first.'];
  let uxLang = null, uxMaps = null;
  function uxBuild() {
    const strip = (s) => s.replace(/^[+‹]\s*/, '');
    const mk = (src) => { const m = {}; Object.keys(src).forEach((k) => { m[strip(t(k))] = src[k]; }); return m; };
    uxMaps = { btn: mk(UX_BTN), sec: mk(UX_SEC), title: mk(UX_TITLE), empty: mk(UX_EMPTY), bad: UX_BAD_TOAST.map((k) => t(k)) };
    uxLang = curLang;
  }
  const uxM = () => { if (uxLang !== curLang || !uxMaps) uxBuild(); return uxMaps; };
  const hasCls = (c, k) => (' ' + c + ' ').indexOf(' ' + k + ' ') >= 0;
  function uxH(type, props, ...kids) {
    try {
      if (typeof type === 'string' && props && typeof props.className === 'string' && kids.length >= 1) {
        const cn = props.className;
        const k0 = kids[0];
        if ((type === 'button' || type === 'a') && kids.length === 1 && typeof k0 === 'string' && cn.indexOf('btn') >= 0 && !hasCls(cn, 'btn-confirm')) {
          const lab = k0.replace(/^[+‹]\s*/, '');
          const v = uxM().btn[lab];
          if (v) {
            let c = cn;
            if (v[1] === 'in' || v[1] === 'out') c = c.replace(/\bbtn-(primary|soft|ghost)\b/g, '').replace(/\s+/g, ' ').trim() + ' btn-' + v[1];
            else if (v[1] === 'dsoft') c = c.replace(/\bbtn-(danger|ghost)\b/g, '').replace(/\s+/g, ' ').trim() + ' btn-danger-soft';
            return React.createElement(type, Object.assign({}, props, { className: c + ' btn-ico' }), v[0] ? bico(v[0]) : null, lab);
          }
          if (/^‹\s*\S/.test(k0)) return React.createElement(type, Object.assign({}, props, { className: cn + ' btn-ico' }), bico('chevL'), lab);
        }
        if (type === 'div' && typeof k0 === 'string' && kids.length === 1) {
          if (hasCls(cn, 'card-title') || hasCls(cn, 'sec-label')) {
            const m = uxM(), v = m.sec[k0];
            if (v) return React.createElement(type, Object.assign({}, props, { className: cn + ' sec-t' + (v[1] ? ' sec-' + v[1] : '') }), React.createElement('span', { className: 'sec-i', 'aria-hidden': 'true' }, bico(v[0], 'sm')), React.createElement('span', { className: 'sec-tx' }, k0));
          } else if (hasCls(cn, 'dialog-title')) {
            const v = uxM().title[k0];
            if (v) return React.createElement(type, Object.assign({}, props, { className: cn + ' dlg-t' + (v[1] ? ' dlg-' + v[1] : '') }), React.createElement('span', { className: 'dlg-i', 'aria-hidden': 'true' }, bico(v[0])), React.createElement('span', { className: 'dlg-tx' }, k0));
          } else if (hasCls(cn, 'empty')) {
            const ic = uxM().empty[k0] || 'inbox';
            return React.createElement(type, Object.assign({}, props, { className: cn + ' empty-ux' }), React.createElement('div', { className: 'empty-ico', 'aria-hidden': 'true' }, bico(ic, 'lg')), React.createElement('div', { className: 'empty-tx' }, k0));
          }
        }
        if (type === 'div' && hasCls(cn, 'empty') && kids.length >= 1 && kids[0] && kids[0].type === 'div' && typeof (kids[0].props && kids[0].props.children) === 'string') {
          const k = kids[0].props.children;
          const ic = uxM().empty[k] || 'inbox';
          return React.createElement(type, Object.assign({}, props, { className: cn + ' empty-ux' }), React.createElement('div', { className: 'empty-ico', 'aria-hidden': 'true' }, bico(ic, 'lg')), ...kids);
        }
      }
    } catch (e) { /* fall through to a plain element */ }
    return React.createElement(type, props, ...kids);
  }
  html = (window.htm.default || window.htm).bind(uxH);

  const KEY = 'sitepay_v1';
  const BACKUP_KEY = 'sitepay_lastbackup';

  /* ---------- helpers ---------- */
  const uid = () => {
    try { if (window.crypto && typeof window.crypto.randomUUID === 'function') return window.crypto.randomUUID(); } catch (e) { /* ignore */ }
    return Date.now().toString(36) + Math.random().toString(36).slice(2, 10) + Math.random().toString(36).slice(2, 6);
  };
  const r2 = (x) => Math.round(x * 100) / 100;
  const pad = (n) => String(n).padStart(2, '0');
  const dstr = (d) => d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate());
  const todayStr = () => dstr(new Date());
  const parseDate = (s) => { const p = s.split('-').map(Number); return new Date(p[0], p[1] - 1, p[2]); };
  const addDays = (s, n) => { const d = parseDate(s); d.setDate(d.getDate() + n); return dstr(d); };

  /* ---------- i18n (English text is the key; Malayalam lives in window.ML, see i18n-ml.js) ---------- */
  const LANG_KEY = 'sitepay_lang';
  function initialLang() {
    try { const v = localStorage.getItem(LANG_KEY); if (v === 'en' || v === 'ml') return v; } catch (e) { /* ignore */ }
    return String((typeof navigator !== 'undefined' && navigator.language) || '').toLowerCase().indexOf('ml') === 0 ? 'ml' : 'en';
  }
  let curLang = initialLang();
  try { document.documentElement.lang = curLang; } catch (e) { /* ignore */ }
  /* ---------- theme: system (no attribute) | light | dark; applied before first render ---------- */
  const THEME_KEY = 'sitepay_theme';
  const THEME_COLORS = { light: '#eef6f2', dark: '#0a1a16' };
  function initialTheme() {
    try { const v = localStorage.getItem(THEME_KEY); if (v === 'light' || v === 'dark') return v; } catch (e) { /* ignore */ }
    return 'system';
  }
  function applyTheme(v) {
    try {
      const root = document.documentElement;
      if (v === 'light' || v === 'dark') root.setAttribute('data-theme', v); else root.removeAttribute('data-theme');
      let eff = v;
      if (v !== 'light' && v !== 'dark') eff = window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
      let m = document.querySelector('meta[name="theme-color"]');
      if (!m) { m = document.createElement('meta'); m.setAttribute('name', 'theme-color'); document.head.appendChild(m); }
      m.setAttribute('content', THEME_COLORS[eff]);
    } catch (e) { /* ignore */ }
  }
  applyTheme(initialTheme());
  try {
    const mq = window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)');
    if (mq && mq.addEventListener) mq.addEventListener('change', () => { if (initialTheme() === 'system') applyTheme('system'); });
  } catch (e) { /* ignore */ }
  window.__missingML = window.__missingML || [];
  /* t('Save'), t('{n} days', { n: 3 }). Placeholders {name} are filled in both languages. */
  function t(en, vars) {
    let s = en;
    if (curLang === 'ml') {
      const dict = window.ML;
      if (dict && Object.prototype.hasOwnProperty.call(dict, en) && dict[en]) s = dict[en];
      else if (window.__missingML.indexOf(en) < 0) window.__missingML.push(en);
    }
    if (vars) s = s.replace(/\{(\w+)\}/g, (m, k) => (vars[k] != null ? String(vars[k]) : m));
    return s;
  }
  const MONTHS = { en: ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
    ml: ['ജനു', 'ഫെബ്', 'മാർ', 'ഏപ്രി', 'മേയ്', 'ജൂൺ', 'ജൂലൈ', 'ഓഗ', 'സെപ്റ്റം', 'ഒക്ടോ', 'നവം', 'ഡിസം'] };
  const WEEKDAYS = { en: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'],
    ml: ['ഞായർ', 'തിങ്കൾ', 'ചൊവ്വ', 'ബുധൻ', 'വ്യാഴം', 'വെള്ളി', 'ശനി'] };
  /* the ONE date formatter: '25 Feb 2026' / 'Wed, 25 Feb 2026' (ml: '25 ഫെബ് 2026' / 'ബുധൻ, 25 ഫെബ് 2026') */
  const fmtDate = (s, o) => {
    if (!s) return '';
    const d = parseDate(String(s));
    if (isNaN(d.getTime())) return String(s);
    const L = curLang === 'ml' ? 'ml' : 'en';
    const base = d.getDate() + ' ' + MONTHS[L][d.getMonth()] + ' ' + d.getFullYear();
    return o && o.weekday ? WEEKDAYS[L][d.getDay()] + ', ' + base : base;
  };
  const nf = new Intl.NumberFormat('en-IN', { maximumFractionDigits: 0 });
  const inr = (n) => (n < 0 ? '-₹' : '₹') + nf.format(Math.abs(n));
  /* strict: digits with one optional decimal point, at most 1e9; no exponent, sign, Infinity or trailing junk */
  const NUM_RE = /^(\d{1,10}(\.\d{0,4})?|\.\d{1,4})$/;
  const parseNum = (t) => { const x = String(t == null ? '' : t).replace(/,/g, '').trim(); if (!NUM_RE.test(x)) return NaN; const v = Number(x); return v <= 1e9 ? v : NaN; };
  const emptyState = () => ({ version: 1, sites: [], siteReceipts: [], employees: [], attendance: [], leaves: [], payouts: [], expenses: [], supplierPayments: [], estimates: [] });
  const effOt = (e) => (e.otRate != null ? e.otRate : e.dailyWage / 8);
  const str = (x, n) => (typeof x === 'string' ? x.slice(0, n) : '');
  /* a real calendar date YYYY-MM-DD (year 2000-2100; 2026-02-30 is rejected) */
  const dateOk = (x) => {
    if (typeof x !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(x)) return false;
    const y = +x.slice(0, 4), m = +x.slice(5, 7), d = +x.slice(8, 10);
    if (y < 2000 || y > 2100 || m < 1 || m > 12 || d < 1 || d > 31) return false;
    const dt = new Date(y, m - 1, d);
    return dt.getFullYear() === y && dt.getMonth() === m - 1 && dt.getDate() === d;
  };

  /* ---------- site status ---------- */
  /* [[value, label], ...] whose label is translated on every read (so module-level constants follow the language) */
  const lazyPairs = (list) => list.map(([k, l]) => { const a = [k]; Object.defineProperty(a, 1, { get: () => t(l), enumerable: true }); return a; });
  const SITE_STATUS = lazyPairs([['active', 'Active'], ['onhold', 'On hold'], ['completed', 'Completed'], ['cancelled', 'Cancelled']]);
  const STATUS_LABEL = {}; SITE_STATUS.forEach((c) => { Object.defineProperty(STATUS_LABEL, c[0], { get: () => c[1], enumerable: true }); });
  const siteStatus = (s) => (s && STATUS_LABEL[s.status] ? s.status : 'active');
  const isOpenSite = (s) => siteStatus(s) === 'active';
  const STATUS_PROMPT = {}; [['active', 'Note (optional)'], ['onhold', 'Why is it on hold? When will it resume?'], ['completed', 'Closing note (optional)'], ['cancelled', 'Why was it dropped?']]
    .forEach(([k, l]) => { Object.defineProperty(STATUS_PROMPT, k, { get: () => t(l), enumerable: true }); });
  const StatusBadge = ({ site }) => (isOpenSite(site) ? null
    : html`<span className=${'badge badge-st-' + siteStatus(site)}>${STATUS_LABEL[siteStatus(site)]}</span>`);
  const siteTag = (s) => (isOpenSite(s) ? s.name : s.name + ' · ' + STATUS_LABEL[siteStatus(s)]);

  /* ---------- expenses ---------- */
  const EXP_CAT_EN = [['material', 'Material'], ['vehicle', 'Vehicle'], ['utility', 'Utility'], ['rent', 'Rent'], ['other', 'Other']];
  const EXP_CATS = lazyPairs(EXP_CAT_EN);
  const CAT_LABEL = {}; EXP_CAT_EN.forEach((c) => { CAT_LABEL[c[0]] = c[1]; });
  const catLabel = (c) => t(CAT_LABEL[c] || 'Other');
  /* does the contract price include materials we buy? missing => true for contract sites, false for normal */
  const matIncluded = (site) => (site.materialIncluded != null ? !!site.materialIncluded : site.type === 'contract');
  /* default billable flag for a new expense */
  const defaultBillable = (cat, site) => (!!site && cat === 'material' ? !matIncluded(site) : false);
  const rcKind = (r) => (r.kind === 'extra' ? 'extra' : 'contract');
  /* an expense counts as 'to recover' only if it is billable and its site still exists */
  const isRecover = (e, siteSet) => !!e.billable && !!e.siteId && (!siteSet || siteSet.has(e.siteId));
  const num0 = (x) => (typeof x === 'number' && isFinite(x) ? x : 0);
  /* ---------- suppliers ---------- */
  const supKey = (n) => String(n == null ? '' : n).trim().toLowerCase();
  const expPay = (e) => (e && e.payMode === 'credit' ? 'credit' : 'cash');
  /* every supplier seen in expenses/payments: Bought on credit, Paid so far, Still to pay (all time, all sites).
     Same name in any letter case = one supplier; the first spelling seen is shown. */
  function supplierLedger(state) {
    const m = new Map();
    const get = (name) => {
      const k = supKey(name);
      if (!k) return null;
      if (!m.has(k)) m.set(k, { key: k, name: String(name).trim(), bought: 0, credit: 0, paid: 0, nBuy: 0, nPay: 0 });
      return m.get(k);
    };
    (state.expenses || []).forEach((e) => {
      const s = get(e.supplier); if (!s) return;
      const a = num0(e.amount); s.bought += a; s.nBuy++;
      if (expPay(e) === 'credit') s.credit += a;
    });
    (state.supplierPayments || []).forEach((p) => { const s = get(p.supplier); if (!s) return; s.paid += num0(p.amount); s.nPay++; });
    return Array.from(m.values()).map((s) => {
      const credit = r2(s.credit), paid = r2(s.paid), due = r2(credit - paid);
      return { key: s.key, name: s.name, bought: r2(s.bought), credit, paid, nBuy: s.nBuy, nPay: s.nPay, still: Math.max(0, due), advance: Math.max(0, -due) };
    }).sort((a, b) => b.still - a.still || a.name.localeCompare(b.name));
  }
  /* for the Home overview: total still to pay, plus the suppliers we owe (sorted, biggest first).
     all = every supplier; totalCredit/totalPaid are across all suppliers; advance = money paid ahead. */
  function suppliersDue(state) {
    const all = supplierLedger(state);
    const sum = (k) => r2(all.reduce((t, x) => t + x[k], 0));
    return { total: sum('still'), totalCredit: sum('credit'), totalPaid: sum('paid'), advance: sum('advance'), list: all.filter((x) => x.still > 0), all };
  }
  /* display only: oldest credit purchase still unpaid (payments are taken to clear the oldest purchases first) and the latest purchase date */
  function supDates(state, key) {
    const buys = (state.expenses || []).filter((e) => supKey(e.supplier) === key && expPay(e) === 'credit').slice().sort((a, b) => (a.date || '').localeCompare(b.date || ''));
    let rem = (state.supplierPayments || []).reduce((s, p) => (supKey(p.supplier) === key ? s + num0(p.amount) : s), 0);
    let oldest = '';
    for (const e of buys) { const a = num0(e.amount); if (rem >= a) { rem = r2(rem - a); continue; } oldest = e.date || ''; break; }
    const all = (state.expenses || []).filter((e) => supKey(e.supplier) === key).map((e) => e.date || '').sort();
    return { oldest, last: all.length ? all[all.length - 1] : '' };
  }
  /* lower-case key -> first-seen name */
  function supDisplay(state) {
    const o = Object.create(null);
    supplierLedger(state).forEach((x) => { o[x.key] = x.name; });
    return o;
  }
  /* ---------- sanitiser: rebuilds a state object from an allow-list; used by load() and restore ---------- */
  const MAX_ROWS = 20000;
  const MAX_RESTORE_BYTES = 5 * 1024 * 1024;
  const CORRUPT_KEY = 'sitepay_v1_corrupt';
  const BAD_IDS = Object.create(null); ['__proto__', 'constructor', 'prototype', 'hasOwnProperty', 'toString', 'valueOf'].forEach((k) => { BAD_IDS[k] = 1; });
  const isObj = (x) => !!x && typeof x === 'object' && !Array.isArray(x);
  const safeId = (x) => (typeof x === 'string' && /^[\w.:-]{1,100}$/.test(x) && !BAD_IDS[x] ? x : null);
  /* number: finite, 0..max (numeric strings like "500" accepted); anything else -> null */
  const numOrNull = (x, max) => {
    if (typeof x === 'string' && /^\d{1,10}(\.\d{1,6})?$/.test(x.trim())) x = Number(x);
    return typeof x === 'number' && isFinite(x) && x >= 0 && x <= (max || 1e9) ? r2(x) : null;
  };
  const N = (x, max) => { const v = numOrNull(x, max); return v == null ? 0 : v; };
  const trimS = (x, n) => str(x, n).trim();
  /* ----- saved estimates / quotations: never part of any accounting figure ----- */
  const EST_MAX = 200, EST_ROWS = 200, EST_KINDS = ['labour', 'work', 'other'];
  function sanEstimate(x, seen, i, siteIds) {
    let id = safeId(x.id); if (!id) id = 'q' + i + '-' + uid();
    const siteId = safeId(x.siteId);
    if (seen.has(id) || !siteId || !siteIds.has(siteId)) return null;
    const rows = (a, mk) => { const o = []; (Array.isArray(a) ? a.slice(0, EST_ROWS) : []).forEach((r) => { const v = isObj(r) ? mk(r) : null; if (v) o.push(v); }); return o; };
    const materials = rows(x.materials, (r) => { const name = trimS(r.name, 100); return name ? { name, qty: numOrNull(r.qty), unit: trimS(r.unit, 20), rate: numOrNull(r.rate) } : null; });
    const contractItems = rows(x.contractItems, (r) => { const name = trimS(r.name, 100); return name ? { kind: EST_KINDS.indexOf(r.kind) >= 0 ? r.kind : 'other', name, qty: numOrNull(r.qty), amount: numOrNull(r.amount) } : null; });
    return { id, siteId, no: trimS(x.no, 30), title: trimS(x.title, 80), date: dateOk(x.date) ? x.date : '', preparedBy: trimS(x.preparedBy, 80), phone: trimS(x.phone, 20),
      clientName: trimS(x.clientName, 80), clientPhone: trimS(x.clientPhone, 20), notes: str(x.notes, 2000), materials, contractItems,
      contractLump: numOrNull(x.contractLump), createdAt: dateOk(x.createdAt) ? x.createdAt : '' };
  }
  function sanitizeState(raw) {
    const info = { dropped: 0 };
    const out = emptyState();
    if (!isObj(raw)) { sanitizeState.info = info; return out; }
    const list = (k) => (Array.isArray(raw[k]) ? raw[k].slice(0, MAX_ROWS) : []);
    const seenGlobal = () => new Set();
    const take = (k, fn) => {
      const seen = seenGlobal(), res = [];
      const src = Array.isArray(raw[k]) ? raw[k] : [];
      if (src.length > MAX_ROWS) info.dropped += src.length - MAX_ROWS;
      list(k).forEach((x, i) => {
        let r = null;
        try { r = isObj(x) ? fn(x, seen, i) : null; } catch (e) { r = null; }
        if (r) { seen.add(r.id); res.push(r); } else info.dropped++;
      });
      return res;
    };
    const idOr = (x, seen, pre, i) => { let id = safeId(x.id); if (!id) id = pre + i + '-' + uid(); return seen.has(id) ? null : id; };
    /* sites */
    out.sites = take('sites', (x, seen, i) => {
      const id = idOr(x, seen, 's', i); const name = trimS(x.name, 80);
      if (!id || !name) return null;
      const type = x.type === 'contract' ? 'contract' : 'normal';
      const r = { id, name, type, contractAmount: type === 'contract' ? numOrNull(x.contractAmount) : null,
        createdAt: dateOk(x.createdAt) ? x.createdAt : '', status: siteStatus(x), statusDate: dateOk(x.statusDate) ? x.statusDate : '',
        statusReason: str(x.statusReason, 500), clientName: trimS(x.clientName, 80), clientPhone: trimS(x.clientPhone, 20), location: str(x.location, 300) };
      if (typeof x.materialIncluded === 'boolean') r.materialIncluded = x.materialIncluded;
      return r;
    });
    const siteIds = new Set(out.sites.map((s) => s.id));
    /* estimates (max 200, each with max 200 rows per list) */
    const estSrc = Array.isArray(raw.estimates) ? raw.estimates : [];
    if (estSrc.length > EST_MAX) info.dropped += estSrc.length - EST_MAX;
    const estSeen = new Set();
    estSrc.slice(0, EST_MAX).forEach((x, i) => {
      let r = null;
      try { r = isObj(x) ? sanEstimate(x, estSeen, i, siteIds) : null; } catch (e) { r = null; }
      if (r) { estSeen.add(r.id); out.estimates.push(r); } else info.dropped++;
    });
    /* employees */
    out.employees = take('employees', (x, seen, i) => {
      const id = idOr(x, seen, 'e', i); const name = trimS(x.name, 80);
      if (!id || !name) return null;
      const aSeen = new Set(); const allowances = [];
      (Array.isArray(x.allowances) ? x.allowances.slice(0, 50) : []).forEach((a, j) => {
        if (!isObj(a)) return;
        let aid = safeId(a.id); if (!aid || aSeen.has(aid)) aid = 'a' + j + '-' + uid();
        const amt = numOrNull(a.amount); const label = trimS(a.label, 60);
        if (amt == null || !label) return;
        aSeen.add(aid); allowances.push({ id: aid, label, amount: amt });
      });
      const active = x.active !== false;
      const ot = numOrNull(x.otRate);
      return { id, name, role: trimS(x.role, 60), phone: trimS(x.phone, 20), active, dailyWage: N(x.dailyWage), otRate: ot, allowances,
        leftOn: dateOk(x.leftOn) ? x.leftOn : '', leftNote: str(x.leftNote, 300) };
    });
    const empIds = new Set(out.employees.map((e) => e.id));
    /* money received */
    out.siteReceipts = take('siteReceipts', (x, seen, i) => {
      const id = idOr(x, seen, 'r', i); const siteId = safeId(x.siteId); const amount = numOrNull(x.amount);
      if (!id || !siteId || !siteIds.has(siteId) || amount == null || !dateOk(x.date)) return null;
      return { id, siteId, amount, date: x.date, note: str(x.note, 500), kind: x.kind === 'extra' ? 'extra' : 'contract' };
    });
    /* expenses */
    out.expenses = take('expenses', (x, seen, i) => {
      const id = idOr(x, seen, 'x', i); const amount = numOrNull(x.amount);
      if (!id || amount == null || !dateOk(x.date)) return null;
      const supplier = trimS(x.supplier, 60);
      return { id, siteId: safeId(x.siteId), category: CAT_LABEL[x.category] && Object.prototype.hasOwnProperty.call(CAT_LABEL, x.category) ? x.category : 'other',
        amount, date: x.date, note: str(x.note, 500), billable: x.billable === true, supplier, payMode: x.payMode === 'credit' && supplier ? 'credit' : 'cash' };
    });
    out.supplierPayments = take('supplierPayments', (x, seen, i) => {
      const id = idOr(x, seen, 'sp', i); const amount = numOrNull(x.amount); const supplier = trimS(x.supplier, 60);
      if (!id || amount == null || !(amount > 0) || !dateOk(x.date) || !supplier) return null;
      return { id, supplier, amount, date: x.date, note: str(x.note, 500) };
    });
    /* payouts (history) */
    out.payouts = take('payouts', (x, seen, i) => {
      const id = idOr(x, seen, 'p', i); const employeeId = safeId(x.employeeId);
      if (!id || !employeeId || !dateOk(x.from) || !dateOk(x.to)) return null;
      const ids = (a) => (Array.isArray(a) ? a.slice(0, MAX_ROWS).map(safeId).filter(Boolean) : []);
      const total = N(x.total);
      /* old payouts have no amount/due: they were paid in full (amount = total, no balance) */
      const amountRaw = numOrNull(x.amount); const amount = amountRaw == null ? total : amountRaw;
      const prevRaw = typeof x.due === 'number' && isFinite(x.due) ? x.due : null;
      const due = prevRaw != null && prevRaw >= -1e9 && prevRaw <= 2e9 ? r2(prevRaw) : total;
      return { id, employeeId, from: x.from, to: x.to, createdAt: dateOk(x.createdAt) ? x.createdAt : x.to, siteIds: ids(x.siteIds),
        filterNote: str(x.filterNote, 500), attendanceIds: ids(x.attendanceIds), days: Math.floor(N(x.days, 100000)),
        wages: N(x.wages), allowances: N(x.allowances), ot: N(x.ot), total, due, amount, carry: r2(due - amount) };
    });
    const payIds = new Set(out.payouts.map((p) => p.id));
    /* attendance */
    const pairSeen = new Set();
    out.attendance = take('attendance', (x, seen) => {
      const employeeId = safeId(x.employeeId);
      if (!employeeId || !empIds.has(employeeId) || !dateOk(x.date)) return null;
      const pair = x.date + '|' + employeeId;
      if (pairSeen.has(pair)) return null;
      const id = safeId(x.id) && !seen.has(x.id) ? x.id : x.date + '_' + employeeId;
      if (seen.has(id)) return null;
      pairSeen.add(pair);
      const payoutId = safeId(x.payoutId) && payIds.has(x.payoutId) ? x.payoutId : null;
      const amts = {};
      if (isObj(x.allowanceAmts)) Object.keys(x.allowanceAmts).slice(0, 50).forEach((k) => { const kid = safeId(k); const v = numOrNull(x.allowanceAmts[k]); if (kid && v != null) amts[kid] = v; });
      const ovr = {};
      if (isObj(x.allowanceAmounts)) Object.keys(x.allowanceAmounts).slice(0, 50).forEach((k) => { const kid = safeId(k); const v = numOrNull(x.allowanceAmounts[k], 1e7); if (kid && v != null) ovr[kid] = v; });
      const extra = [];
      (Array.isArray(x.extraAllowances) ? x.extraAllowances.slice(0, 5) : []).forEach((e) => {
        if (!isObj(e)) return; const lb = trimS(e.label, 40); const am = numOrNull(e.amount, 1e7);
        if (lb && am != null) extra.push({ label: lb, amount: am });
      });
      const sid = safeId(x.siteId);
      return { id, date: x.date, employeeId, siteId: sid && siteIds.has(sid) ? sid : null, otHours: Math.min(24, N(x.otHours, 24)),
        otMode: x.otMode === 'amount' ? 'amount' : 'hours', otAmount: N(x.otAmount), allowanceAmounts: ovr, extraAllowances: extra,
        allowanceIds: (Array.isArray(x.allowanceIds) ? x.allowanceIds.slice(0, 50) : []).map(safeId).filter(Boolean), payoutId,
        wage: payoutId ? numOrNull(x.wage) : null, otRateUsed: payoutId ? numOrNull(x.otRateUsed) : null,
        otAmountPaid: payoutId ? numOrNull(x.otAmountPaid) : null, allowanceAmts: payoutId ? amts : {} };
    });
    /* leaves ('Absent' marks): no money attached; one per employee+date; a present record on that day wins */
    const attPairs = new Set(out.attendance.map((r) => r.date + '|' + r.employeeId));
    const lvSeen = new Set();
    out.leaves = take('leaves', (x, seen) => {
      const employeeId = safeId(x.employeeId);
      if (!employeeId || !empIds.has(employeeId) || !dateOk(x.date)) return null;
      const pair = x.date + '|' + employeeId;
      if (lvSeen.has(pair) || attPairs.has(pair)) return null;
      const id = leaveId(x.date, employeeId);
      if (seen.has(id)) return null;
      lvSeen.add(pair);
      return { id, employeeId, date: x.date, createdAt: dateOk(x.createdAt) ? x.createdAt : x.date };
    });
    sanitizeState.info = info;
    return out;
  }
  /* ---------- partial / extra payments ----------
     A payout pays ALL the records it covers (total), but the money actually handed over is `amount`.
     Employee balance = sum of (total - amount) over the employee's payouts: >0 still owed, <0 advance. Derived, never stored. */
  const payDelta = (p) => r2((p.total || 0) - (p.amount != null ? p.amount : p.total || 0));
  function balanceMap(state) {
    const m = Object.create(null);
    state.payouts.forEach((p) => { m[p.employeeId] = r2((m[p.employeeId] || 0) + payDelta(p)); });
    return m;
  }
  /* how much of a payout's money belongs to each of its records (proportional to the record's wages) */
  function payInfo(state) {
    const m = Object.create(null), cnt = Object.create(null);
    state.attendance.forEach((r) => { if (r.payoutId) cnt[r.payoutId] = (cnt[r.payoutId] || 0) + 1; });
    state.payouts.forEach((p) => { const a = p.amount != null ? p.amount : p.total || 0; m[p.id] = p.total > 0 ? { ratio: a / p.total } : { flat: a / Math.max(1, cnt[p.id] || 0), none: !cnt[p.id] }; });
    return m;
  }
  const balText = (b) => (b > 0 ? t('Balance owed {amt}', { amt: inr(b) }) : t('Advance {amt}', { amt: inr(-b) }));
  /* keep a copy of anything we cannot read, so the owner can still recover it */
  function saveCorrupt(raw) { try { if (typeof raw === 'string' && raw) localStorage.setItem(CORRUPT_KEY, raw); } catch (e) { /* ignore */ } }
  function load() {
    let raw = null;
    try {
      raw = localStorage.getItem(KEY);
      if (!raw) return emptyState();
      const o = JSON.parse(raw);
      if (!validState(o)) { saveCorrupt(raw); return emptyState(); }
      return sanitizeState(o);
    } catch (e) { saveCorrupt(raw); return emptyState(); }
  }
  function validState(o) {
    return isObj(o) && typeof o.version === 'number' && ['sites', 'siteReceipts', 'employees', 'attendance', 'payouts'].every((k) => Array.isArray(o[k]));
  }
  function getLastBackup() { try { return localStorage.getItem(BACKUP_KEY) || ''; } catch (e) { return ''; } }

  /* OT rupees for one record: 'amount' mode = typed amount, otherwise hours x rate (missing otMode = hours) */
  function recordOt(rec, emp) {
    if (rec.otMode === 'amount') return r2(rec.otAmount || 0);
    const paid = !!rec.payoutId;
    const rate = paid && rec.otRateUsed != null ? rec.otRateUsed : emp ? effOt(emp) : 0;
    return r2((rec.otHours || 0) * rate);
  }

  /* stored allowance labels 'Food'/'Vehicle' are shown translated; custom labels stay as typed */
  const alLabel = (l) => (l === 'Food' || l === 'Vehicle' || l === 'Other' ? t(l) : l);

  /* amounts for one attendance record (paid => snapshot, unpaid => current employee data) */
  function calcRec(rec, emp) {
    const paid = !!rec.payoutId;
    const wage = paid && rec.wage != null ? rec.wage : emp ? emp.dailyWage : 0;
    const rate = paid && rec.otRateUsed != null ? rec.otRateUsed : emp ? effOt(emp) : 0;
    const allow = [];
    (rec.allowanceIds || []).forEach((id) => {
      const def = emp && emp.allowances.find((a) => a.id === id);
      let amt = null;
      if (paid && rec.allowanceAmts && rec.allowanceAmts[id] != null) amt = rec.allowanceAmts[id];
      else if (!paid && def) amt = rec.allowanceAmounts && rec.allowanceAmounts[id] != null ? rec.allowanceAmounts[id] : def.amount;
      if (amt != null) allow.push({ id, label: def ? alLabel(def.label) : t('Allowance'), amount: amt });
    });
    (rec.extraAllowances || []).forEach((x, i) => allow.push({ id: 'x' + i, label: alLabel(x.label), amount: x.amount || 0, extra: true }));
    const allowTotal = r2(allow.reduce((s, a) => s + a.amount, 0));
    const ot = recordOt(rec, emp);
    return { wage, rate, allow, allowTotal, ot, total: r2(wage + allowTotal + ot) };
  }

  /* shared attendance record shape + toggle (used by Attendance tab and daily popup) */
  const newAttRec = (date, empId, siteId) => ({
    id: date + '_' + empId, date, employeeId: empId, siteId: siteId || null, otHours: 0, otMode: 'amount', otAmount: 0, allowanceAmounts: {}, extraAllowances: [],
    allowanceIds: [], payoutId: null, wage: null, otRateUsed: null, allowanceAmts: {} });
  const leaveId = (date, empId) => 'lv_' + date + '_' + empId;
  const hasLeave = (s, empId, date) => (s.leaves || []).some((l) => l.employeeId === empId && l.date === date);
  const noLeave = (s, empId, date) => (s.leaves || []).filter((l) => !(l.employeeId === empId && l.date === date));
  /* explicit 'Absent': marked, not working, no wage. Replaces a present record of that day (never a paid one) */
  function markLeave(update, empId, date) {
    update((s) => {
      const r = s.attendance.find((x) => x.date === date && x.employeeId === empId);
      if (r && r.payoutId) return s;
      return { ...s, attendance: r ? s.attendance.filter((x) => x.id !== r.id) : s.attendance,
        leaves: hasLeave(s, empId, date) ? (s.leaves || []) : [...(s.leaves || []), { id: leaveId(date, empId), employeeId: empId, date, createdAt: todayStr() }] };
    });
  }
  const clearLeave = (update, empId, date) => update((s) => (hasLeave(s, empId, date) ? { ...s, leaves: noLeave(s, empId, date) } : s));
  function toggleAttendance(update, rec, empId, date, siteId) {
    if (rec) {
      if (rec.payoutId) return;
      update((s) => ({ ...s, attendance: s.attendance.filter((r) => r.id !== rec.id) }));
    } else {
      update((s) => (s.attendance.some((r) => r.date === date && r.employeeId === empId) ? s
        : { ...s, attendance: [...s.attendance, newAttRec(date, empId, siteId)], leaves: noLeave(s, empId, date) }));
    }
  }

  /* tap on Present: unticking a record that has OT/allowances asks first; a plain empty record is removed directly */
  function requestToggle(c, rec, emp, date, siteId, asAbsent) {
    if (rec && rec.payoutId) return;
    if (asAbsent && !rec) return markLeave(c.update, emp.id, date);
    const extras = rec && ((rec.otHours || 0) > 0 || (rec.otAmount || 0) > 0 || (rec.allowanceIds || []).length > 0 || (rec.extraAllowances || []).length > 0);
    if (!rec) return toggleAttendance(c.update, rec, emp.id, date, siteId);
    /* Absent control: asks, then the day becomes 'Absent'. Un-ticking Present: asks, then the day becomes unmarked */
    const T = asAbsent ? { title: t('Mark absent?'), label: t('Mark absent'), line: t('{name} will be marked absent on {date}.', { name: emp.name, date: fmtDate(date) }) }
      : { title: t('Remove attendance?'), label: t('Remove'), line: t('{name} will be unmarked on {date}.', { name: emp.name, date: fmtDate(date) }) };
    const onYes = () => (asAbsent ? markLeave(c.update, emp.id, date) : toggleAttendance(c.update, rec, emp.id, date, siteId));
    if (!extras) return askConfirm(c.open, { title: T.title, label: T.label, danger: true, body: html`<div>${T.line}</div>`, onYes });
    const a = c.calc(rec);
    askConfirm(c.open, { title: T.title, label: T.label, danger: true,
      body: html`<div><div>${T.line}</div>
        <div className="muted">${t('The attendance record is deleted, including OT {ot} and allowances {allow} entered for that day. To undo, tick Present and enter them again.', { ot: inr(a.ot), allow: inr(a.allowTotal) })}</div></div>`,
      onYes });
  }

  const DIRTY_KEY = 'sitepay_dirty', SNOOZE_KEY = 'sitepay_backup_snooze';

  /* ---------- Android/browser Back button: close the top layer, else previous tab, else Home; Home needs a double Back to exit ---------- */
  const BACK = { layers: [], seq: 0 };
  /* a screen/sheet that Back should close first. prio: 1 tab, 2 detail page, 3 sheet/dialog, 4 first-run overlays */
  function useBack(active, fn, prio) {
    const ref = useRef(fn); ref.current = fn;
    useEffect(() => {
      if (!active) return undefined;
      const l = { prio: prio || 2, id: ++BACK.seq, fn: () => ref.current() };
      BACK.layers.push(l);
      return () => { const i = BACK.layers.indexOf(l); if (i >= 0) BACK.layers.splice(i, 1); };
    }, [active, prio]);
  }
  function handleBack() {
    let top = null;
    BACK.layers.forEach((l) => { if (!top || l.prio > top.prio || (l.prio === top.prio && l.id > top.id)) top = l; });
    if (!top) return false;
    try { top.fn(); } catch (x) { /* ignore */ }
    return true;
  }

  /* ---------- context ---------- */
  const Ctx = createContext(null);
  const useCtx = () => useContext(Ctx);

  /* ---------- filters (state lives in App, memory only) ---------- */
  const FEXTRA = { att: { show: 'all' }, staff: { show: 'all', hasUnpaid: false, sort: 'name' },
    sites: { type: 'all', due: false, status: 'active' }, cal: {}, sexp: {}, pay: { period: 'month', status: 'unpaid' }, rpt: {}, receipts: {}, hist: {}, phist: { type: 'all' }, sview: {}, home: { range: 'month', collapsed: false } };
  const DEFS = {};
  /* default filters for a screen; one shared (never mutated) object per screen so memo deps stay stable */
  const defaultF = (k) => DEFS[k] || (DEFS[k] = { period: 'all', from: '', to: '', siteIds: [], empIds: [], catIds: [], payBy: 'all', supKeys: [], status: 'all', q: '', ...(FEXTRA[k] || {}) });

  const PERIOD_LABELS = {}; [['all', 'All time'], ['today', 'Today'], ['week', 'This week'], ['lastweek', 'Last week'], ['month', 'This month'], ['lastmonth', 'Last month'], ['custom', 'Custom']]
    .forEach(([k, l]) => { Object.defineProperty(PERIOD_LABELS, k, { get: () => t(l), enumerable: true }); });
  const PERIOD_ORDER = ['all', 'today', 'week', 'lastweek', 'month', 'lastmonth', 'custom'];

  /* {from,to} for a filter's period; nulls = no limit. custom returns the raw (maybe empty) dates */
  function periodRange(f) {
    const t = todayStr();
    const dow = (parseDate(t).getDay() + 6) % 7;
    const d = parseDate(t);
    switch (f.period) {
      case 'today': return { from: t, to: t };
      case 'week': return { from: addDays(t, -dow), to: addDays(t, 6 - dow) };
      case 'lastweek': return { from: addDays(t, -dow - 7), to: addDays(t, -dow - 1) };
      case 'month': return { from: dstr(new Date(d.getFullYear(), d.getMonth(), 1)), to: dstr(new Date(d.getFullYear(), d.getMonth() + 1, 0)) };
      case 'lastmonth': return { from: dstr(new Date(d.getFullYear(), d.getMonth() - 1, 1)), to: dstr(new Date(d.getFullYear(), d.getMonth(), 0)) };
      case 'custom': return { from: f.from || '', to: f.to || '' };
      default: return { from: null, to: null };
    }
  }
  const validRange = (r) => (r.from == null && r.to == null) || (!!r.from && !!r.to && r.from <= r.to);
  /* site key of a record: 'none' when it has no site or its site was deleted */
  const recSite = (rec, siteSet) => (!rec.siteId || (siteSet && !siteSet.has(rec.siteId)) ? 'none' : rec.siteId);
  const siteOk = (rec, f, siteSet) => !f.siteIds.length || f.siteIds.includes(recSite(rec, siteSet));
  /* does an attendance record match the filters? r = periodRange(f); siteSet = Set of existing site ids (optional) */
  function recMatch(rec, f, r, siteSet) {
    if (r.from && rec.date < r.from) return false;
    if (r.to && rec.date > r.to) return false;
    if (!siteOk(rec, f, siteSet)) return false;
    if (f.empIds.length && !f.empIds.includes(rec.employeeId)) return false;
    if (f.status === 'paid' && !rec.payoutId) return false;
    if (f.status === 'unpaid' && rec.payoutId) return false;
    return true;
  }
  /* does an expense match the filters (period by date, site incl. 'none', category)? */
  function expMatch(exp, f, r, siteSet) {
    if (r.from && exp.date < r.from) return false;
    if (r.to && exp.date > r.to) return false;
    if (!siteOk(exp, f, siteSet)) return false;
    if (f.catIds && f.catIds.length && !f.catIds.includes(exp.category)) return false;
    if (f.payBy && f.payBy !== 'all' && expPay(exp) !== f.payBy) return false;
    if (f.supKeys && f.supKeys.length && !f.supKeys.includes(supKey(exp.supplier))) return false;
    return true;
  }
  function periodLabel(f) {
    return f.period === 'custom' ? (f.from && f.to ? fmtDate(f.from) + ' – ' + fmtDate(f.to) : t('Custom')) : (PERIOD_LABELS[f.period] || t('All time'));
  }
  function siteNames(ids, state) {
    const m = Object.create(null); state.sites.forEach((s) => { m[s.id] = s.name; });
    return ids.map((id) => (id === 'none' ? t('No site') : m[id])).filter(Boolean);
  }
  function empNames(ids, state) {
    const m = Object.create(null); state.employees.forEach((e) => { m[e.id] = e.name; });
    return ids.map((id) => m[id]).filter(Boolean);
  }
  function filterSummary(f, state, withCat, withPay) {
    const parts = [];
    if (f.period !== 'all') parts.push(periodLabel(f));
    const sn = siteNames(f.siteIds, state); if (sn.length) parts.push(t('Sites: {list}', { list: sn.join(', ') }));
    const en = empNames(f.empIds, state); if (en.length) parts.push(t('Staff: {list}', { list: en.join(', ') }));
    if (withCat && f.catIds && f.catIds.length) parts.push(t('Category: {list}', { list: f.catIds.map(catLabel).join(', ') }));
    if (withPay && f.payBy && f.payBy !== 'all') parts.push(t('Paid by: {v}', { v: f.payBy === 'credit' ? t('Credit') : t('Cash') }));
    if (withPay && f.supKeys && f.supKeys.length) { const dn = supDisplay(state); parts.push(t('Supplier: {list}', { list: f.supKeys.map((k) => (k === '' ? t('No supplier') : dn[k] || k)).join(', ') })); }
    if (f.status === 'unpaid') parts.push(t('Unpaid only')); else if (f.status === 'paid') parts.push(t('Paid only'));
    if (f.q && f.q.trim()) parts.push(t('Search: "{q}"', { q: f.q.trim() }));
    return parts.length ? parts.join(' · ') : t('All sites · All staff · All time');
  }

  function SheetShell({ title, close, children }) {
    return html`<${Modal} sheet=${true} title=${title} onClose=${close}
      actions=${html`<button className="btn btn-primary" onClick=${close}>${t('Done')}</button>`}>${children}<//>`;
  }
  const Check = ({ on, label, onClick }) => html`<label className="sheet-row"><input type="checkbox" checked=${on} onChange=${onClick} /><span>${label}</span></label>`;

  function PeriodSheet({ fkey, close }) {
    const { getF, setF } = useCtx();
    const f = getF(fkey);
    const [mode, setMode] = useState(f.period);
    const [from, setFrom] = useState(f.from || addDays(todayStr(), -6));
    const [to, setTo] = useState(f.to || todayStr());
    const bad = mode === 'custom' && !validRange({ from, to });
    const pick = (k) => {
      if (k === 'custom') { setMode('custom'); if (validRange({ from, to })) setF(fkey, { period: 'custom', from, to }); }
      else { setF(fkey, { period: k, from: '', to: '' }); close(); }
    };
    const chg = (nf, nt) => { setFrom(nf); setTo(nt); if (validRange({ from: nf, to: nt })) setF(fkey, { period: 'custom', from: nf, to: nt }); };
    return html`<${SheetShell} title=${t('Period')} close=${close}>
      <div className="sheet-list">
        ${PERIOD_ORDER.map((k) => html`<button key=${k} className=${mode === k ? 'sheet-row on' : 'sheet-row'} onClick=${() => pick(k)}>
          <span>${PERIOD_LABELS[k]}</span><span>${mode === k ? '✓' : ''}</span></button>`)}
      </div>
      ${mode === 'custom' && html`<div style=${{ marginTop: 8 }}>
        <div className="row">
          <input className="input" type="date" value=${from} onChange=${(e) => chg(e.target.value, to)} />
          <input className="input" type="date" value=${to} onChange=${(e) => chg(from, e.target.value)} />
        </div>
        ${bad && html`<div className="amount amount-neg" style=${{ marginTop: 6 }}>${t('Pick both dates; "from" must not be after "to". Not applied yet.')}</div>`}
      </div>`}
    <//>`;
  }

  function SiteSheet({ fkey, close, label }) {
    const { getF, setF, state } = useCtx();
    const f = getF(fkey);
    const all = ['none'].concat(state.sites.map((s) => s.id));
    const toggle = (id) => setF(fkey, { siteIds: f.siteIds.includes(id) ? f.siteIds.filter((x) => x !== id) : [...f.siteIds, id] });
    return html`<${SheetShell} title=${label} close=${close}>
      <div className="row" style=${{ marginBottom: 6 }}>
        <button className="btn btn-ghost btn-sm" onClick=${() => setF(fkey, { siteIds: all })}>${t('Select all')}</button>
        <button className="btn btn-ghost btn-sm" onClick=${() => setF(fkey, { siteIds: [] })}>${t('None')}</button>
      </div>
      <div className="sheet-list">
        <${Check} on=${f.siteIds.includes('none')} label=${t('No site')} onClick=${() => toggle('none')} />
        ${state.sites.map((s) => html`<${Check} key=${s.id} on=${f.siteIds.includes(s.id)} label=${siteTag(s)} onClick=${() => toggle(s.id)} />`)}
      </div>
      <div className="muted" style=${{ marginTop: 6 }}>${t('Nothing ticked = all sites.')}</div>
    <//>`;
  }

  function StaffSheet({ fkey, close }) {
    const { getF, setF, state } = useCtx();
    const f = getF(fkey);
    const [inactive, setInactive] = useState(false);
    const list = state.employees.filter((e) => e.active || inactive || f.empIds.includes(e.id));
    const toggle = (id) => setF(fkey, { empIds: f.empIds.includes(id) ? f.empIds.filter((x) => x !== id) : [...f.empIds, id] });
    return html`<${SheetShell} title=${t('Staff')} close=${close}>
      <div className="row" style=${{ marginBottom: 6 }}>
        <button className="btn btn-ghost btn-sm" onClick=${() => setF(fkey, { empIds: Array.from(new Set(f.empIds.concat(list.map((e) => e.id)))) })}>${t('Select all')}</button>
        <button className="btn btn-ghost btn-sm" onClick=${() => setF(fkey, { empIds: [] })}>${t('None')}</button>
      </div>
      <div className="sheet-list">
        ${list.map((e) => html`<${Check} key=${e.id} on=${f.empIds.includes(e.id)} label=${e.name + (e.active ? '' : ' (' + t('Inactive') + ')')} onClick=${() => toggle(e.id)} />`)}
        ${list.length === 0 && html`<div className="empty">${t('No staff yet.')}</div>`}
      </div>
      <${Check} on=${inactive} label=${t('Include inactive staff')} onClick=${() => setInactive(!inactive)} />
      <div className="muted" style=${{ marginTop: 6 }}>${t('Nothing ticked = all staff.')}</div>
    <//>`;
  }

  function CatSheet({ fkey, close }) {
    const { getF, setF } = useCtx();
    const f = getF(fkey);
    const toggle = (id) => setF(fkey, { catIds: f.catIds.includes(id) ? f.catIds.filter((x) => x !== id) : [...f.catIds, id] });
    return html`<${SheetShell} title=${t('Category')} close=${close}>
      <div className="row" style=${{ marginBottom: 6 }}>
        <button className="btn btn-ghost btn-sm" onClick=${() => setF(fkey, { catIds: EXP_CATS.map((c) => c[0]) })}>${t('Select all')}</button>
        <button className="btn btn-ghost btn-sm" onClick=${() => setF(fkey, { catIds: [] })}>${t('None')}</button>
      </div>
      <div className="sheet-list">
        ${EXP_CATS.map(([k, l]) => html`<${Check} key=${k} on=${f.catIds.includes(k)} label=${l} onClick=${() => toggle(k)} />`)}
      </div>
      <div className="muted" style=${{ marginTop: 6 }}>${t('Nothing ticked = all categories.')}</div>
    <//>`;
  }

  function SupplierFilterSheet({ fkey, close }) {
    const { getF, setF, state } = useCtx();
    const f = getF(fkey);
    const list = supplierLedger(state).slice().sort((a, b) => a.name.localeCompare(b.name));
    const keys = f.supKeys || [];
    const toggle = (k) => setF(fkey, { supKeys: keys.includes(k) ? keys.filter((x) => x !== k) : [...keys, k] });
    return html`<${SheetShell} title=${t('Supplier')} close=${close}>
      <div className="row" style=${{ marginBottom: 6 }}>
        <button className="btn btn-ghost btn-sm" onClick=${() => setF(fkey, { supKeys: [''].concat(list.map((x) => x.key)) })}>${t('Select all')}</button>
        <button className="btn btn-ghost btn-sm" onClick=${() => setF(fkey, { supKeys: [] })}>${t('None')}</button>
      </div>
      <div className="sheet-list">
        <${Check} on=${keys.includes('')} label=${t('No supplier')} onClick=${() => toggle('')} />
        ${list.map((x) => html`<${Check} key=${x.key} on=${keys.includes(x.key)} label=${x.name} onClick=${() => toggle(x.key)} />`)}
      </div>
      <div className="muted" style=${{ marginTop: 6 }}>${t('Nothing ticked = all suppliers.')}</div>
    <//>`;
  }

  /* single-choice sheet: opts = [[value,label],...] */
  function ChoiceSheet({ fkey, close, field, title, opts }) {
    const { getF, setF } = useCtx();
    const f = getF(fkey);
    return html`<${SheetShell} title=${title} close=${close}>
      <div className="sheet-list">
        ${opts.map(([v, l]) => html`<button key=${v} className=${f[field] === v ? 'sheet-row on' : 'sheet-row'}
          onClick=${() => { setF(fkey, { [field]: v }); close(); }}><span>${l}</span><span>${f[field] === v ? '✓' : ''}</span></button>`)}
      </div>
    <//>`;
  }
  const STATUS_OPTS = lazyPairs([['all', 'All'], ['unpaid', 'Unpaid'], ['paid', 'Paid']]);

  /* show: any of 'period','site','staff','cat','status','q'. extras: [{key,label,opts:[[v,l]..]} | {key,label,toggle:true}]
     NOTE: FilterBar does NOT translate extras labels/opts or siteLabel - callers pass them already through t(). */
  function FilterBar({ fkey, show, extras, siteLabel }) {
    const { getF, setF, state, open } = useCtx();
    const f = getF(fkey), def = defaultF(fkey);
    const has = (k) => show.indexOf(k) >= 0;
    const ex = extras || [];
    const sl = siteLabel || t('Site');
    const [txt, setTxt] = useState(f.q);
    const timer = useRef(null);
    useEffect(() => { setTxt(f.q); }, [f.q]);
    useEffect(() => () => clearTimeout(timer.current), []);
    const onQ = (v) => { setTxt(v); clearTimeout(timer.current); timer.current = setTimeout(() => setF(fkey, { q: v }), 200); };
    const sn = siteNames(f.siteIds, state), en = empNames(f.empIds, state);
    const shortList = (n, all) => (n.length === 0 ? all : n.length === 1 ? n[0] : String(n.length));
    const sheet = (render) => open((close) => render(close));
    const chips = [];
    if (has('period')) chips.push({ k: 'period', label: t('Period: {v}', { v: periodLabel(f) }), on: f.period !== def.period,
      go: () => sheet((c) => html`<${PeriodSheet} fkey=${fkey} close=${c} />`), clear: { period: def.period, from: '', to: '' } });
    if (has('site')) chips.push({ k: 'site', label: t('{label}: {v}', { label: sl, v: shortList(sn, t('All')) }), on: f.siteIds.length > 0,
      go: () => sheet((c) => html`<${SiteSheet} fkey=${fkey} close=${c} label=${sl} />`), clear: { siteIds: [] }, text: t('{label}: {v}', { label: sl, v: sn.join(', ') }) });
    if (has('staff')) chips.push({ k: 'staff', label: t('Staff: {list}', { list: shortList(en, t('All')) }), on: f.empIds.length > 0,
      go: () => sheet((c) => html`<${StaffSheet} fkey=${fkey} close=${c} />`), clear: { empIds: [] }, text: t('Staff: {list}', { list: en.join(', ') }) });
    if (has('cat')) chips.push({ k: 'cat', label: t('Category: {list}', { list: shortList(f.catIds.map(catLabel), t('All')) }), on: f.catIds.length > 0,
      go: () => sheet((c) => html`<${CatSheet} fkey=${fkey} close=${c} />`), clear: { catIds: [] }, text: t('Category: {list}', { list: f.catIds.map(catLabel).join(', ') }) });
    if (has('supplier')) {
      const sk = f.supKeys || [], dn = supDisplay(state), nm = sk.map((k) => (k === '' ? t('No supplier') : dn[k] || k));
      chips.push({ k: 'supplier', label: t('Supplier: {list}', { list: shortList(nm, t('All')) }), on: sk.length > 0,
        go: () => sheet((c) => html`<${SupplierFilterSheet} fkey=${fkey} close=${c} />`), clear: { supKeys: [] }, text: t('Supplier: {list}', { list: nm.join(', ') }) });
    }
    if (has('status')) chips.push({ k: 'status', label: f.status === 'all' ? t('Status') : t('Status: {v}', { v: f.status === 'paid' ? t('Paid') : t('Unpaid') }), on: f.status !== def.status,
      go: () => sheet((c) => html`<${ChoiceSheet} fkey=${fkey} close=${c} field="status" title=${t('Status')} opts=${STATUS_OPTS} />`), clear: { status: def.status } });
    ex.forEach((x) => {
      if (x.toggle) chips.push({ k: x.key, label: x.label, on: f[x.key] !== def[x.key], isToggle: true, go: () => setF(fkey, { [x.key]: !f[x.key] }), clear: { [x.key]: def[x.key] } });
      else {
        const cur = x.opts.find((o) => o[0] === f[x.key]);
        chips.push({ k: x.key, label: t('{label}: {v}', { label: x.label, v: cur ? cur[1] : '' }), on: f[x.key] !== def[x.key],
          go: () => sheet((c) => html`<${ChoiceSheet} fkey=${fkey} close=${c} field=${x.key} title=${x.label} opts=${x.opts} />`), clear: { [x.key]: def[x.key] } });
      }
    });
    const active = chips.filter((c) => c.on);
    if (has('q') && f.q) active.push({ k: 'q', label: t('Search: {q}', { q: f.q }), clear: { q: '' } });
    return html`<div className="fbar-wrap">
      ${has('q') && html`<input className="input fsearch" type="search" placeholder=${t('Search')} value=${txt} onChange=${(e) => onQ(e.target.value)} />`}
      <div className="fbar">
        ${chips.map((c) => html`<button key=${c.k} className=${c.on ? 'fchip on' : 'fchip'} onClick=${c.go}>${c.label}${c.isToggle ? '' : ' ▾'}</button>`)}
      </div>
      ${active.length > 0 && html`<div className="factive">
        ${active.map((c) => html`<span key=${c.k} className="factive-chip">${c.text || c.label}
          <button aria-label=${t('Remove filter')} onClick=${() => setF(fkey, c.clear)}>✕</button></span>`)}
        <button className="btn btn-ghost btn-sm" onClick=${() => setF(fkey, null)}>${t('Clear all')}</button>
      </div>`}
    </div>`;
  }

  function NoMatch({ fkey }) {
    const { setF } = useCtx();
    return html`<div className="empty"><div>${t('Nothing matches these filters')}</div>
      <button className="btn btn-ghost" style=${{ marginTop: 8 }} onClick=${() => setF(fkey, null)}>${t('Clear filters')}</button></div>`;
  }

  /* ---------- generic UI ---------- */
  function Modal({ sheet, title, children, actions, onClose }) {
    return html`<div className="overlay" onClick=${(e) => { if (e.target === e.currentTarget) onClose(); }}>
      <div className=${sheet ? 'sheet' : 'dialog'} role="dialog">
        ${title && html`<div className="dialog-title">${title}</div>`}
        <div className="dialog-body">${children}</div>
        ${actions && html`<div className="dialog-actions">${actions}</div>`}
      </div>
    </div>`;
  }

  const REQ_EN = ['Site name', 'Amount (₹)', 'Amount paid (₹)', 'Name', 'Daily wage (₹)', 'Amount paying now (₹)', 'Employee', 'Shop / supplier'];
  function Field({ label, children, req, help }) {
    const isReq = req != null ? req : (typeof label === 'string' && REQ_EN.some((k) => t(k) === label));
    return html`<div className="field"><label className="field-label">${label}${isReq && html`<span className="req" aria-hidden="true"> *</span>`}</label>${children}${help && html`<div className="field-help">${help}</div>`}</div>`;
  }

  function ErrText({ msg }) {
    const ref = useRef(null);
    useEffect(() => { if (msg && ref.current && ref.current.scrollIntoView) { try { ref.current.scrollIntoView({ block: 'nearest', behavior: 'smooth' }); } catch (e) { /* ignore */ } } }, [msg]);
    return msg ? html`<div className="err-text" role="alert" ref=${ref}>${bico('alert')}<span>${msg}</span></div>` : null;
  }

  const PAYBY_EX = { key: 'payBy', get label() { return t('Paid by'); }, opts: lazyPairs([['all', 'All'], ['cash', 'Cash'], ['credit', 'Credit']]) };
  const PayBadge = ({ e }) => (expPay(e) === 'credit' ? html`<span className="badge badge-credit">${t('Credit')}</span>` : html`<span className="badge badge-cash">${t('Cash')}</span>`);

  /* shared confirm dialog: askConfirm(open, {title, body, label, danger, onYes}) */
  function ConfirmDlg({ title, body, label, danger, onYes, close }) {
    return html`<${Modal} title=${title} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Cancel')}</button>
        <button className=${danger ? 'btn btn-danger btn-confirm' : 'btn btn-primary btn-confirm'} onClick=${() => { close(); onYes(); }}>${label}</button>`}>${body}<//>`;
  }
  const askConfirm = (open, o) => open((close) => html`<${ConfirmDlg} ...${o} close=${close} />`);
  const EmptyAct = ({ text, label, onClick }) => html`<div className="empty"><div>${text}</div>
    ${label && html`<button className="btn btn-primary" style=${{ marginTop: 8 }} onClick=${onClick}>${label}</button>`}</div>`;

  /* ---------- Attendance ---------- */
  function OtInput({ value, disabled, onCommit, amount }) {
    const [txt, setTxt] = useState(String(value));
    useEffect(() => { setTxt(String(value)); }, [value]);
    const commit = () => {
      const v = parseNum(txt);
      const n = isNaN(v) || v < 0 ? 0 : (amount ? Math.min(10000000, r2(v)) : Math.min(24, r2(v)));
      setTxt(String(n));
      if (n !== value) onCommit(n);
    };
    return html`<input className="input ot-input" type="number" step=${amount ? 1 : 0.5} min="0" inputMode="decimal" maxLength="12" placeholder=${amount ? '₹' : undefined}
      value=${txt} disabled=${disabled} onChange=${(e) => setTxt(e.target.value)} onBlur=${commit}
      onKeyDown=${(e) => { if (e.key === 'Enter') e.target.blur(); }} />`;
  }

  function AttRow({ emp, rec, leave, date, siteId, openSites }) {
    const ctx = useCtx();
    const { update, calc } = ctx;
    const [own, setOwn] = useState(null);
    useEffect(() => { setOwn(null); }, [siteId]);
    const effSite = own !== null ? own : siteId;
    const paid = !!(rec && rec.payoutId);
    const locked = paid || !emp.active;
    const a = rec ? calc(rec) : null;
    const amtMode = !!(rec && rec.otMode === 'amount');
    const patchRec = (fn) => update((s) => ({ ...s, attendance: s.attendance.map((r) => (r.id === rec.id ? fn(r) : r)) }));
    const toggle = () => {
      if (locked) return;
      requestToggle(ctx, rec, emp, date, effSite);
    };
    const absent = () => {
      if (paid || !emp.active) return;
      if (leave) clearLeave(update, emp.id, date); else requestToggle(ctx, rec, emp, date, effSite, true);
    };
    const onSite = (v) => { if (rec) patchRec((r) => ({ ...r, siteId: v || null })); else setOwn(v); };
    const curSite = rec ? (rec.siteId || '') : effSite;
    const siteOpts = rec && rec.siteId && !openSites.some((x) => x.id === rec.siteId) ? [...openSites, ...ctx.state.sites.filter((x) => x.id === rec.siteId)] : openSites;
    const toggleAllow = (id) => patchRec((r) => {
      const on = r.allowanceIds.includes(id);
      const am = { ...(r.allowanceAmounts || {}) }; if (on) delete am[id];
      return { ...r, allowanceIds: on ? r.allowanceIds.filter((x) => x !== id) : [...r.allowanceIds, id], allowanceAmounts: am };
    });
    const setAllowAmt = (al, n) => patchRec((r) => {
      const am = { ...(r.allowanceAmounts || {}) };
      if (n === al.amount) delete am[al.id]; else am[al.id] = n;
      return { ...r, allowanceAmounts: am };
    });
    const extras = (rec && rec.extraAllowances) || [];
    const [adding, setAdding] = useState(false);
    const [newLbl, setNewLbl] = useState('Food');
    const [newAmt, setNewAmt] = useState('');
    const addExtra = () => {
      const v = parseNum(newAmt);
      if (isNaN(v) || v <= 0 || extras.length >= 5) return;
      patchRec((r) => ({ ...r, extraAllowances: [...(r.extraAllowances || []), { label: newLbl, amount: Math.min(10000000, r2(v)) }].slice(0, 5) }));
      setAdding(false); setNewAmt(''); setNewLbl('Food');
    };
    const setExtraAmt = (i, n) => patchRec((r) => ({ ...r, extraAllowances: (r.extraAllowances || []).map((x, k) => (k === i ? { ...x, amount: n } : x)) }));
    const delExtra = (i) => patchRec((r) => ({ ...r, extraAllowances: (r.extraAllowances || []).filter((x, k) => k !== i) }));
    /* open the details panel automatically when the card turns Present; close it when Absent */
    const [more, setMore] = useState(false);
    const wasPresent = useRef(!!rec);
    useEffect(() => {
      if (!!rec !== wasPresent.current) { wasPresent.current = !!rec; setMore(!!rec); if (!rec) setAdding(false); }
    }, [!!rec]);
    /* tap anywhere on the card header toggles Present/Absent (not on the site picker or other inputs) */
    const onCardTap = (e) => {
      if (e.target.closest && e.target.closest('select, input, textarea, a, .att-more, .att-detail')) return;
      toggle();
    };
    const bits = [];
    if (rec) {
      if (rec.otMode === 'amount' ? (rec.otAmount || 0) > 0 : (rec.otHours || 0) > 0) bits.push(rec.otMode === 'amount' ? t('OT') + ' ' + inr(rec.otAmount) : t('OT') + ' ' + rec.otHours + 'h');
      emp.allowances.filter((al) => rec.allowanceIds.includes(al.id)).forEach((al) => bits.push(alLabel(al.label)));
      extras.forEach((x) => bits.push(alLabel(x.label)));
    }
    const effAmt = (al) => (rec.allowanceAmounts && rec.allowanceAmounts[al.id] != null ? rec.allowanceAmounts[al.id] : al.amount);
    const onAllow = rec ? emp.allowances.filter((al) => rec.allowanceIds.includes(al.id)) : [];
    return html`<div className=${(rec ? 'card att-card on' : leave ? 'card att-card off' : 'card att-card') + (locked ? '' : ' att-tap')}>
      <div className="att-row" onClick=${onCardTap}>
        <div className="att-avatar" aria-hidden="true">${(emp.name || '?').trim().charAt(0).toUpperCase()}</div>
        <div className="att-name">
          <div className="att-nm">${emp.name} ${!emp.active && html`<span className="badge badge-normal">${t('Inactive')}</span>`}${leave && html` <span className="badge badge-absent">${t('Absent')}</span>`}</div>
          <div className="att-sub"><span className="muted">${t('{amt} / day', { amt: inr(emp.dailyWage) })}</span>
            ${emp.active && html`<select className="select att-site" aria-label=${t('Site')} disabled=${paid} value=${curSite} onChange=${(e) => onSite(e.target.value)}>
              <option value="">${t('No site')}</option>
              ${siteOpts.map((x) => html`<option key=${x.id} value=${x.id}>${x.name}</option>`)}
            </select>`}</div>
        </div>
        <div className="att-controls">
          ${paid && html`<span className="badge badge-paid">${t('Paid')}</span>`}
          ${!paid && emp.active && html`<button className=${leave ? 'toggle att-abs on' : 'toggle att-abs'} aria-label=${t('Absent')} aria-pressed=${!!leave} title=${t('Absent')}
            onClick=${(e) => { e.stopPropagation(); absent(); }}>
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" aria-hidden="true"><path d="M6.5 6.5l11 11M17.5 6.5l-11 11"/></svg>
          </button>`}
          <button className=${rec ? 'toggle att-check on' : 'toggle att-check'} disabled=${locked} aria-label=${t('Present')} aria-pressed=${!!rec}>
            <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>
          </button>
        </div>
      </div>
      ${rec && html`<button className="att-more" aria-expanded=${more} onClick=${() => setMore((v) => !v)}>
        <span className="att-sum"><b>${inr(a.total)}</b>${bits.length > 0 && html`<span className="muted"> · ${bits.join(' · ')}</span>`}</span>
        <span className=${more ? 'chev up' : 'chev'} aria-hidden="true">⌄</span>
      </button>`}
      ${rec && more && html`<div className="att-detail">
        ${emp.allowances.length > 0 && html`<div className="chips">
          ${emp.allowances.map((al) => html`<button key=${al.id} disabled=${locked}
            className=${rec.allowanceIds.includes(al.id) ? 'chip on' : 'chip'}
            onClick=${() => toggleAllow(al.id)}>${alLabel(al.label)} ${inr(al.amount)}</button>`)}
        </div>`}
        ${onAllow.map((al) => html`<div key=${al.id} className="row att-line">
          <span className="att-line-l">${alLabel(al.label) || t('Allowance')}</span>
          <${OtInput} amount=${true} value=${effAmt(al)} disabled=${locked} onCommit=${(n) => setAllowAmt(al, n)} />
        </div>`)}
        ${extras.map((x, i) => html`<div key=${'x' + i} className="row att-line">
          <span className="att-line-l">${alLabel(x.label)}</span>
          <${OtInput} amount=${true} value=${x.amount} disabled=${locked} onCommit=${(n) => setExtraAmt(i, n)} />
          <button className="icon-btn att-x" disabled=${locked} aria-label=${t('Remove')} onClick=${() => delExtra(i)}>✕</button>
        </div>`)}
        ${!locked && !adding && extras.length < 5 && html`<div className="row" style=${{ marginTop: 8 }}>
          <button className="chip" onClick=${() => setAdding(true)}>${t('+ Add allowance')}</button></div>`}
        ${!locked && adding && html`<div className="row att-line">
          <select className="select att-lbl" aria-label=${t('Allowance')} value=${newLbl} onChange=${(e) => setNewLbl(e.target.value)}>
            <option value="Food">${t('Food')}</option><option value="Vehicle">${t('Vehicle')}</option><option value="Other">${t('Other')}</option>
          </select>
          <input className="input ot-input" type="number" min="0" inputMode="decimal" placeholder="₹" aria-label=${t('Amount')} value=${newAmt}
            onChange=${(e) => setNewAmt(e.target.value)} onKeyDown=${(e) => { if (e.key === 'Enter') addExtra(); }} />
          <button className="chip on" onClick=${addExtra}>${t('Add')}</button>
          <button className="icon-btn att-x" aria-label=${t('Cancel')} onClick=${() => setAdding(false)}>✕</button>
        </div>`}
        <div className="row att-line" style=${{ marginTop: 8 }}>
          <select className="select att-mode" aria-label=${t('Overtime')} disabled=${locked} value=${amtMode ? 'amount' : 'hours'}
            onChange=${(e) => patchRec((r) => ({ ...r, otMode: e.target.value === 'amount' ? 'amount' : 'hours' }))}>
            <option value="amount">${t('OT ₹ amount')}</option><option value="hours">${t('OT hours')}</option>
          </select>
          ${amtMode
            ? html`<${OtInput} key="amt" amount=${true} value=${rec.otAmount || 0} disabled=${locked} onCommit=${(n) => patchRec((r) => ({ ...r, otAmount: n }))} />`
            : html`<${OtInput} key="hrs" value=${rec.otHours || 0} disabled=${locked} onCommit=${(n) => patchRec((r) => ({ ...r, otHours: n }))} />`}
          ${!amtMode && a.ot > 0 && html`<span className="muted">= ${inr(a.ot)}</span>`}
        </div>
      </div>`}
    </div>`;
  }

  /* ---------- install-as-app prompt (Android/Chrome native prompt; iPhone shows how-to) ---------- */
  try {
    window.addEventListener('beforeinstallprompt', (e) => { e.preventDefault(); window.__installEvt = e; window.dispatchEvent(new Event('sitepay-install')); });
    window.addEventListener('appinstalled', () => { window.__installEvt = null; try { localStorage.setItem('sitepay_installed', '1'); } catch (x) {} window.dispatchEvent(new Event('sitepay-install')); });
    if ('serviceWorker' in navigator && (location.protocol === 'https:' || location.hostname === 'localhost')) {
      window.addEventListener('load', () => { navigator.serviceWorker.register('sw.js').catch(() => {}); });
    }
  } catch (x) { /* ignore */ }
  const isStandalone = () => { try { return (window.matchMedia && window.matchMedia('(display-mode: standalone)').matches) || window.navigator.standalone === true; } catch (x) { return false; } };
  const isIOS = () => /iphone|ipad|ipod/i.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
  /* ---------- backup reminder: shows when there are changes not backed up yet (once a day; stronger after 9 pm) ---------- */
  function BackupBanner() {
    const { state, lastBackup, markBackup, toast, open } = useCtx();
    const [, bump] = useState(0);
    useEffect(() => { const f = () => bump((n) => n + 1); window.addEventListener('sitepay-dirty', f); return () => window.removeEventListener('sitepay-dirty', f); }, []);
    let dirty = 0, snooze = 0;
    try { dirty = parseInt(localStorage.getItem(DIRTY_KEY) || '0', 10) || 0; snooze = parseInt(localStorage.getItem(SNOOZE_KEY) || '0', 10) || 0; } catch (x) { /* ignore */ }
    const hasData = state.sites.length + state.employees.length + state.attendance.length > 0;
    const never = !lastBackup;
    if (!hasData || (!never && (dirty < 1 || lastBackup === todayStr())) || Date.now() < snooze) return null;
    const night = new Date().getHours() >= 21;
    const later = () => { try { localStorage.setItem(SNOOZE_KEY, String(Date.now() + 6 * 3600 * 1000)); } catch (x) { /* ignore */ } bump((n) => n + 1); };
    const now = async () => {
      const data = JSON.stringify(state, null, 2);
      let canShare = false;
      try { canShare = !!(navigator.canShare && navigator.share && navigator.canShare({ files: [new File(['x'], 'x.json', { type: 'application/json' })] })); } catch (x) { /* ignore */ }
      const r = await saveFile('sitepay-backup-' + todayStr() + '.json', data, 'application/json', canShare);
      if (r === 'cancel') return;
      if (r === 'failed') { toast(t('Could not save the backup')); return; }
      markBackup(); toast(r === 'shared' ? t('Backup shared') : t('Backup downloaded — look in your Downloads folder'));
    };
    return html`<div className=${night ? 'backup-card night' : 'backup-card'} role="region" aria-label=${t('Backup reminder')}>
      <div className="backup-text"><b>${never ? t('You have not backed up yet') : night ? t('Time for today’s backup') : t('Your latest changes are not backed up')}</b>
        <div className="muted">${t('Saves a file you can keep in Google Drive or WhatsApp, so your data is safe if the phone is lost.')}</div></div>
      <div className="install-actions">
        <button className="btn btn-primary btn-sm" onClick=${now}>${t('Back up now')}</button>
        <button className="btn btn-ghost btn-sm" onClick=${later}>${t('Later')}</button>
      </div>
    </div>`;
  }

  const IC = (children, sz) => html`<svg viewBox="0 0 24 24" width=${sz || 24} height=${sz || 24} fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true" focusable="false">${children}</svg>`;
  const IC_SHARE = IC(html`<path d="M12 15V3"/><path d="M8 7l4-4 4 4"/><path d="M7 10H6a2 2 0 00-2 2v7a2 2 0 002 2h12a2 2 0 002-2v-7a2 2 0 00-2-2h-1"/>`, 28);
  const IC_ADDHOME = IC(html`<rect x="4" y="4" width="16" height="16" rx="3.5"/><path d="M12 8.5v7M8.5 12h7"/>`, 28);
  const IC_MENU = IC(html`<circle cx="12" cy="5" r="1.4"/><circle cx="12" cy="12" r="1.4"/><circle cx="12" cy="19" r="1.4"/>`, 28);
  const IC_DOWN = IC(html`<path d="M12 4v11"/><path d="M7.5 10.5L12 15l4.5-4.5"/><path d="M5 20h14"/>`, 20);
  const installDismissToday = () => { try { localStorage.setItem('sitepay_install_dismissed', todayStr()); } catch (x) { /* ignore */ } window.dispatchEvent(new Event('sitepay-install')); };

  /* step-by-step help for browsers that cannot show the install prompt by themselves (iPhone Safari, Firefox, ...) */
  function InstallHowTo({ ios, close }) {
    const Step = ({ n, icon, title, sub }) => html`<div className="how-step"><div className="how-n">${n}</div>
      <div className="how-ico">${icon}</div><div className="how-txt"><b>${title}</b>${sub && html`<div className="muted">${sub}</div>`}</div></div>`;
    return html`<${Modal} sheet=${true} title=${t('How to install SitePay')} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${() => { installDismissToday(); close(); }}>${t('Not now')}</button>
        <button className="btn btn-primary" onClick=${close}>${t('Done')}</button>`}>
      <div className="how-steps">
        ${ios ? html`<${React.Fragment}>
          <${Step} n="1" icon=${IC_SHARE} title=${t('Tap the Share button')} sub=${t('The square with an arrow pointing up, at the bottom (or top) of Safari.')} />
          <${Step} n="2" icon=${IC_ADDHOME} title=${t('Scroll down and tap “Add to Home Screen”')} />
          <${Step} n="3" icon=${html`<span className="how-pill">${t('Add')}</span>`} title=${t('Tap “Add” at the top right')} />
        <//>` : html`<${React.Fragment}>
          <${Step} n="1" icon=${IC_MENU} title=${t('Open the browser menu')} sub=${t('The three dots or lines at the top or bottom of the browser.')} />
          <${Step} n="2" icon=${IC_ADDHOME} title=${t('Tap “Install app” or “Add to Home Screen”')} />
          <${Step} n="3" icon=${html`<span className="how-pill">${t('Add')}</span>`} title=${t('Confirm with “Add” or “Install”')} />
        <//>`}
      </div>
      ${ios && html`<div className="how-note">${t('On iPhone this only works in Safari. If you are in another browser, open this page in Safari first.')}</div>`}
      <div className="how-note">${t('After installing, open SitePay from the icon on your home screen.')}</div>
    <//>`;
  }

  function InstallBanner() {
    const { open } = useCtx();
    const [, bump] = useState(0);
    const [late, setLate] = useState(false);
    useEffect(() => { const f = () => bump((n) => n + 1); window.addEventListener('sitepay-install', f); return () => window.removeEventListener('sitepay-install', f); }, []);
    /* Chrome/Android sends its install event a moment after load: wait a little before offering the manual steps */
    useEffect(() => { const id = setTimeout(() => setLate(true), 2500); return () => clearTimeout(id); }, []);
    let installed = false, dismissed = false;
    try { installed = localStorage.getItem('sitepay_installed') === '1'; dismissed = localStorage.getItem('sitepay_install_dismissed') === todayStr(); } catch (x) { /* ignore */ }
    if (installed || dismissed || isStandalone()) return null;
    const evt = window.__installEvt;
    const ios = isIOS();
    if (!evt && !ios && !late) return null;
    const install = async () => {
      try { evt.prompt(); const r = await evt.userChoice; window.__installEvt = null; if (r && r.outcome !== 'accepted') installDismissToday(); else bump((n) => n + 1); } catch (x) { installDismissToday(); }
    };
    return html`<div className="install-banner" role="region" aria-label=${t('Install SitePay')}>
      <div className="install-logo" aria-hidden="true">₹</div>
      <div className="install-text"><b>${t('Install SitePay on your phone')}</b>
        <div className="muted">${evt ? t('Opens full screen like an app, and works without internet.') : t('Add it to your home screen to open it like an app, even without internet.')}</div></div>
      <div className="install-actions">
        ${evt ? html`<button className="btn btn-primary install-main" onClick=${install}>${IC_DOWN}${t('Install')}</button>`
          : html`<button className="btn btn-primary install-main" onClick=${() => open((close) => html`<${InstallHowTo} ios=${ios} close=${close} />`)}>${t('How to install')}</button>`}
        <button className="btn btn-ghost" onClick=${installDismissToday}>${t('Not now')}</button>
      </div>
    </div>`;
  }

  /* floating 'Add attendance': pick employee + date + site, then the normal attendance card */
  function AddAttSheet({ close, defaultDate, defaultSite }) {
    const { state } = useCtx();
    const emps = useMemo(() => state.employees.filter((e) => e.active), [state.employees]);
    const openSites = useMemo(() => state.sites.filter(isOpenSite), [state.sites]);
    const [empId, setEmpId] = useState('');
    const [date, setDate] = useState(defaultDate || todayStr());
    const [siteId, setSiteId] = useState(defaultSite && openSites.some((x) => x.id === defaultSite) ? defaultSite : '');
    const emp = emps.find((e) => e.id === empId) || null;
    const rec = emp ? state.attendance.find((r) => r.employeeId === emp.id && r.date === date) : null;
    const leave = !!emp && !rec && hasLeave(state, emp.id, date);
    return html`<${Modal} sheet=${true} title=${t('Add attendance')} onClose=${close}
      actions=${html`<button className="btn btn-primary" onClick=${close}>${t('Done')}</button>`}>
      ${emps.length === 0 ? html`<div className="muted">${t('Add your staff first.')}</div>` : html`<div>
        <${Field} label=${t('Employee')}>
          <select className="select" value=${empId} onChange=${(e) => setEmpId(e.target.value)}>
            <option value="">${t('Select employee')}</option>
            ${emps.map((e) => html`<option key=${e.id} value=${e.id}>${e.name}</option>`)}
          </select><//>
        <${Field} label=${t('Date')}><input className="input" type="date" value=${date} onChange=${(e) => e.target.value && setDate(e.target.value)} /><//>
        ${emp && html`<${AttRow} key=${emp.id + date} emp=${emp} rec=${rec} leave=${leave} date=${date} siteId=${siteId} openSites=${openSites} />`}
      </div>`}
    <//>`;
  }

  function Attendance({ goTab, seed }) {
    const { state, calc, getF, open } = useCtx();
    const f = getF('att');
    const [date, setDate] = useState(seed && seed.date ? seed.date : todayStr());
    const [siteId, setSiteId] = useState(seed && seed.siteId ? seed.siteId : '');
    const seedN = seed ? seed.n : 0;
    const [view, setView] = useState('day');
    useBack(view === 'cal', () => setView('day'), 2);
    const goDay = (d) => { setDate(d); setView('day'); };
    useEffect(() => {
      if (seed && seed.n) { setDate(seed.date); setSiteId(seed.siteId || ''); setView('day'); }
    }, [seedN]);
    const recs = useMemo(() => state.attendance.filter((r) => r.date === date), [state.attendance, date]);
    const recByEmp = useMemo(() => { const m = Object.create(null); recs.forEach((r) => { m[r.employeeId] = r; }); return m; }, [recs]);
    const leaveByEmp = useMemo(() => { const m = Object.create(null); (state.leaves || []).forEach((l) => { if (l.date === date) m[l.employeeId] = l; }); return m; }, [state.leaves, date]);
    const allEmps = useMemo(() => state.employees.filter((e) => e.active || recByEmp[e.id] || leaveByEmp[e.id]), [state.employees, recByEmp, leaveByEmp]);
    const siteSet = useMemo(() => new Set(state.sites.map((s) => s.id)), [state.sites]);
    const emps = useMemo(() => {
      const q = f.q.trim().toLowerCase();
      return allEmps.filter((e) => {
        const rec = recByEmp[e.id];
        if (q && e.name.toLowerCase().indexOf(q) < 0) return false;
        if (f.show === 'present' && !rec) return false;
        if (f.show === 'unmarked' && (rec || leaveByEmp[e.id])) return false;
        if (f.show === 'absent' && (rec || !leaveByEmp[e.id])) return false;
        if (f.siteIds.length && !(rec && siteOk(rec, f, siteSet))) return false;
        return true;
      });
    }, [allEmps, recByEmp, leaveByEmp, f, siteSet]);
    const activeCount = state.employees.filter((e) => e.active).length;
    const nAbsent = allEmps.filter((e) => !recByEmp[e.id] && leaveByEmp[e.id]).length;
    const nUnmarked = state.employees.filter((e) => e.active && !recByEmp[e.id] && !leaveByEmp[e.id]).length;
    const openSites = useMemo(() => state.sites.filter(isOpenSite), [state.sites]);
    const siteEff = openSites.some((s) => s.id === siteId) ? siteId : '';
    const dayTotal = useMemo(() => r2(recs.reduce((s, r) => s + calc(r).total, 0)), [recs, calc]);
    return html`<${React.Fragment}><div className="tab-enter">
      <div className="chips cal-switch">
        <button className=${view === 'day' ? 'chip on' : 'chip'} onClick=${() => setView('day')}>${t('Day')}</button>
        <button className=${view === 'cal' ? 'chip on' : 'chip'} onClick=${() => setView('cal')}>${t('Calendar')}</button>
      </div>
      ${view === 'cal' ? html`<${CalendarView} goDay=${goDay} />` : html`<div>
      <div className="row" style=${{ marginBottom: 8 }}>
        <button className="btn btn-ghost btn-sm" aria-label=${t('Previous day')} onClick=${() => setDate(addDays(date, -1))}>‹</button>
        <input className="input" type="date" aria-label=${t('Date')} value=${date} onChange=${(e) => e.target.value && setDate(e.target.value)} />
        <button className="btn btn-ghost btn-sm" aria-label=${t('Next day')} onClick=${() => setDate(addDays(date, 1))}>›</button>
      </div>
      <${FilterBar} fkey="att" show=${['site', 'q']} siteLabel=${t('Marked at')}
        extras=${[{ key: 'show', label: t('Show'), opts: [['all', t('All')], ['unmarked', t('Unmarked')], ['present', t('Present')], ['absent', t('Absent')]] }]} />
      <div className="muted" style=${{ marginBottom: 8 }}>${t('{n} of {total} shown', { n: emps.length, total: allEmps.length })}</div>
      <${Field} label=${t('Site for new ticks')}>
        <select className="select" value=${siteEff} onChange=${(e) => setSiteId(e.target.value)}>
          <option value="">${t('No site')}</option>
          ${openSites.map((s) => html`<option key=${s.id} value=${s.id}>${s.name}</option>`)}
        </select>
      <//>
      <div className="stat-grid att-stats">
        <div className="stat"><div className="stat-label">${t('Present')}</div><div className="stat-value">${recs.length} / ${activeCount}</div></div>
        <div className="stat"><div className="stat-label">${t('Day total')}</div><div className="stat-value">${inr(dayTotal)}</div></div>
        <div className="stat stat-absent"><div className="stat-label">${t('Absent')}</div><div className="stat-value">${nAbsent}</div></div>
        <div className="stat stat-unmarked"><div className="stat-label">${t('Unmarked')}</div><div className="stat-value">${nUnmarked}</div></div>
      </div>
      ${allEmps.length === 0 ? html`<${EmptyAct} text=${state.employees.length ? t('All staff are inactive.') : t('Add your staff first.')} label=${t('Go to Staff')} onClick=${() => goTab('staff')} />`
        : emps.length === 0 ? html`<${NoMatch} fkey="att" />`
        : html`<div className="list">${emps.map((e) => html`<${AttRow} key=${e.id} emp=${e} rec=${recByEmp[e.id]} leave=${!recByEmp[e.id] && !!leaveByEmp[e.id]} date=${date} siteId=${siteEff} openSites=${openSites} />`)}</div>`}
      </div>`}
    </div>${allEmps.length > 0 && html`<button className="fab" onClick=${() => open((close) => html`<${AddAttSheet} close=${close} defaultDate=${date} defaultSite=${siteEff} />`)}>
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><path d="M12 5v14M5 12h14"/></svg>${t('Add attendance')}</button>`}
    <//>`;
  }


  /* ---------- Calendar view (Attendance tab) ---------- */
  const SITE_COLORS = ['#2563eb', '#16a34a', '#d97706', '#9333ea', '#0891b2', '#db2777', '#65a30d', '#dc2626'];
  const NO_SITE_COLOR = '#9ca3af';

  function DayDetailSite({ site, recs, date, close }) {
    const { state, calc, goSite } = useCtx();
    const [more, setMore] = useState(false);
    const st = useSiteStats(site || { id: '__none__', type: 'normal' });
    const sub = r2(recs.reduce((s, r) => s + calc(r).total, 0));
    const sid = site ? site.id : null;
    const exps = (state.expenses || []).filter((e) => (e.siteId || null) === sid && e.date === date);
    const rcs = site ? state.siteReceipts.filter((x) => x.siteId === site.id && x.date === date) : [];
    const stKey = site ? siteStatus(site) : 'active';
    return html`<div className="cal-site">
      <div className="cal-site-h"><b>${site ? site.name : t('No site')}</b> ${site && html`<${StatusBadge} site=${site} />`}</div>
      ${recs.map((r) => {
        const emp = state.employees.find((e) => e.id === r.employeeId);
        const a = calc(r);
        return html`<div key=${r.id} className="cal-rec">
          <div className="card-row"><span>${emp ? emp.name : '—'} ${emp && !emp.active && html`<span className="badge badge-normal">${t('Inactive')}</span>`}
            ${r.payoutId && html` <span className="badge badge-paid">${t('Paid')}</span>`}</span><b className="amount">${inr(a.total)}</b></div>
          <div className="muted">${t('Wage')} ${inr(a.wage)}${a.allow.map((x) => ' · ' + x.label + ' ' + inr(x.amount)).join('')}${a.ot > 0
            ? ' · ' + (r.otMode === 'amount' ? t('OT {amt}', { amt: inr(a.ot) }) : t('OT {h} h = {amt}', { h: r.otHours || 0, amt: inr(a.ot) })) : ''}</div>
        </div>`;
      })}
      <div className="card-row cal-sub"><span className="muted">${t('Site total')}</span><b className="amount">${inr(sub)}</b></div>
      ${exps.length > 0 && html`<div className="cal-block"><div className="muted">${t('Expenses on this day')}</div>
        ${exps.map((e) => html`<div key=${e.id} className="card-row"><span>${catLabel(e.category)}${e.supplier ? ' · ' + e.supplier : ''} <${PayBadge} e=${e} /></span><span className="amount">${inr(e.amount)}</span></div>`)}</div>`}
      ${rcs.length > 0 && html`<div className="cal-block"><div className="muted">${t('Payments received on this day')}</div>
        ${rcs.map((x) => html`<div key=${x.id} className="card-row"><span>${rcKind(x) === 'extra' ? t('Extra') : t('Contract')}</span><span className="amount amount-pos">${inr(x.amount)}</span></div>`)}</div>`}
      ${site && html`<button className="btn btn-ghost btn-sm" aria-expanded=${more} onClick=${() => setMore(!more)}>${more ? '▾ ' : '▸ '}${t('Site details')}</button>`}
      ${site && more && html`<div className="cal-details">
        ${site.clientName && html`<div className="card-row"><span className="muted">${t('Client')}</span><span>${site.clientName}</span></div>`}
        ${site.clientPhone && html`<div className="card-row"><span className="muted">${t('Phone')}</span><span>${site.clientPhone}</span></div>`}
        ${site.location && html`<div className="card-row"><span className="muted">${t('Location')}</span><span>${site.location}</span></div>`}
        <div className="card-row"><span className="muted">${t('Type')}</span><span>${site.type === 'contract' ? t('Contract') : t('Normal')}${site.type === 'contract' ? ' · ' + inr(site.contractAmount || 0) : ''}</span></div>
        <div className="card-row"><span className="muted">${t('Status')}</span><span>${STATUS_LABEL[stKey]}${site.statusDate ? ' · ' + fmtDate(site.statusDate) : ''}</span></div>
        ${site.statusReason && html`<div className="muted">${site.statusReason}</div>`}
        <div className="card-row"><span className="muted">${t('Received so far')}</span><span className="amount amount-pos">${inr(st.received)}</span></div>
        <div className="card-row"><span className="muted">${st.profit >= 0 ? t('Profit') : t('Loss')}</span>
          <span className=${st.profit >= 0 ? 'amount amount-pos' : 'amount amount-neg'}>${inr(Math.abs(st.profit))}</span></div>
        <button className="btn btn-ghost btn-sm" onClick=${() => { close(); goSite(site.id); }}>${t('Open site')}</button>
      </div>`}
    </div>`;
  }

  function DayDetail({ date, close, onEdit }) {
    const { state, calc, getF } = useCtx();
    const f = getF('cal');
    const siteSet = useMemo(() => new Set(state.sites.map((s) => s.id)), [state.sites]);
    const groups = useMemo(() => {
      const none = { from: null, to: null };
      const m = new Map();
      state.attendance.forEach((r) => {
        if (r.date !== date || !recMatch(r, f, none, siteSet)) return;
        const k = recSite(r, siteSet);
        if (!m.has(k)) m.set(k, []);
        m.get(k).push(r);
      });
      return Array.from(m.entries());
    }, [state.attendance, date, f, siteSet]);
    const total = r2(groups.reduce((s, g) => s + g[1].reduce((q, r) => q + calc(r).total, 0), 0));
    const nWork = groups.reduce((s, g) => s + g[1].length, 0);
    /* absent employees that day (no wage); hidden while a site / status filter is on, since an absence has neither */
    const absentList = useMemo(() => (f.siteIds.length || f.status !== 'all' ? [] : (state.leaves || []).filter((l) => l.date === date && (!f.empIds.length || f.empIds.includes(l.employeeId))
      && !state.attendance.some((r) => r.date === date && r.employeeId === l.employeeId)).map((l) => state.employees.find((e) => e.id === l.employeeId)).filter(Boolean)), [state.leaves, state.attendance, state.employees, date, f]);
    return html`<${Modal} sheet=${true} title=${fmtDate(date, { weekday: true })} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Close')}</button>
        <button className="btn btn-primary" onClick=${() => onEdit(date)}>${t('Edit this day')}</button>`}>
      ${groups.length === 0 && absentList.length === 0 ? html`<${EmptyAct} text=${t('No one is marked on this day.')} label=${t('Mark attendance for this day')} onClick=${() => onEdit(date)} />`
        : html`<div>
          ${groups.map(([k, recs]) => html`<${DayDetailSite} key=${k} site=${k === 'none' ? null : state.sites.find((s) => s.id === k)} recs=${recs} date=${date} close=${close} />`)}
          ${groups.length > 0 && html`<div className="card-row cal-total"><span>${nWork === 1 ? t('Day total · 1 worker') : t('Day total · {n} workers', { n: nWork })}</span><b className="amount">${inr(total)}</b></div>`}
          ${absentList.length > 0 && html`<div className="cal-block cal-absent"><div className="muted">${t('Absent')} · ${absentList.length}</div>
            ${absentList.map((e) => html`<div key=${e.id} className="card-row"><span className="muted">${e.name}</span><span className="badge badge-absent">${t('Absent')}</span></div>`)}</div>`}
        </div>`}
    <//>`;
  }

  function CalendarView({ goDay }) {
    const { state, calc, getF, open, lang } = useCtx();
    const f = getF('cal');
    const today = todayStr();
    const [ym, setYm] = useState(() => { const d = new Date(); return { y: d.getFullYear(), m: d.getMonth() }; });
    const siteSet = useMemo(() => new Set(state.sites.map((s) => s.id)), [state.sites]);
    const colorOf = useMemo(() => { const m = Object.assign(Object.create(null), { none: NO_SITE_COLOR }); state.sites.forEach((s, i) => { m[s.id] = SITE_COLORS[i % SITE_COLORS.length]; }); return m; }, [state.sites]);
    /* index filtered records by date once */
    const byDate = useMemo(() => {
      const none = { from: null, to: null };
      const m = new Map();
      state.attendance.forEach((r) => {
        if (!r || !dateOk(r.date) || !recMatch(r, f, none, siteSet)) return;
        if (!m.has(r.date)) m.set(r.date, []);
        m.get(r.date).push(r);
      });
      return m;
    }, [state.attendance, f, siteSet]);
    const L = lang === 'ml' ? 'ml' : 'en';
    const first = new Date(ym.y, ym.m, 1);
    const offset = first.getDay();
    const dim = new Date(ym.y, ym.m + 1, 0).getDate();
    const rows = Math.ceil((offset + dim) / 7);
    const cells = useMemo(() => {
      const out = [];
      for (let i = 0; i < rows * 7; i++) {
        const ds = dstr(new Date(ym.y, ym.m, 1 - offset + i));
        const recs = byDate.get(ds) || [];
        const sites = [];
        recs.forEach((r) => { const k = recSite(r, siteSet); if (sites.indexOf(k) < 0) sites.push(k); });
        out.push({ ds, day: Number(ds.slice(8)), cur: ds.slice(0, 7) === ym.y + '-' + pad(ym.m + 1), n: recs.length, sites });
      }
      return out;
    }, [byDate, ym, rows, offset, siteSet]);
    const month = useMemo(() => {
      let n = 0, amt = 0; const used = [];
      for (let d = 1; d <= dim; d++) {
        const recs = byDate.get(ym.y + '-' + pad(ym.m + 1) + '-' + pad(d));
        if (!recs) continue;
        n += recs.length;
        recs.forEach((r) => { amt += calc(r).total; const k = recSite(r, siteSet); if (used.indexOf(k) < 0) used.push(k); });
      }
      return { n, amt: r2(amt), used };
    }, [byDate, ym, dim, calc, siteSet]);
    const single = f.empIds.length === 1;
    const step = (d) => setYm((p) => { const x = new Date(p.y, p.m + d, 1); return { y: x.getFullYear(), m: x.getMonth() }; });
    const title = MONTHS[L][ym.m] + ' ' + ym.y;
    const openDay = (ds) => open((close) => html`<${DayDetail} date=${ds} close=${close} onEdit=${(d) => { close(); goDay(d); }} />`);
    const legend = state.sites.filter((s) => month.used.indexOf(s.id) >= 0).map((s) => [s.id, s.name]);
    if (month.used.indexOf('none') >= 0) legend.push(['none', t('No site')]);
    const sumText = single
      ? t(month.n === 1 ? '{month}: {n} day · {amt}' : '{month}: {n} days · {amt}', { month: title, n: month.n, amt: inr(month.amt) })
      : t(month.n === 1 ? '{month}: {n} worker-day · {amt}' : '{month}: {n} worker-days · {amt}', { month: title, n: month.n, amt: inr(month.amt) });
    return html`<div className="cal">
      <${FilterBar} fkey="cal" show=${['site', 'staff']} />
      <div className="cal-nav">
        <button className="btn btn-ghost btn-sm" aria-label=${t('Previous month')} onClick=${() => step(-1)}>‹</button>
        <div className="cal-title">${title}</div>
        <button className="btn btn-ghost btn-sm" aria-label=${t('Next month')} onClick=${() => step(1)}>›</button>
        <button className="btn btn-ghost btn-sm" onClick=${() => { const d = new Date(); setYm({ y: d.getFullYear(), m: d.getMonth() }); }}>${t('Today')}</button>
      </div>
      <div className="cal-grid cal-wd">${WEEKDAYS[L].map((w, i) => html`<div key=${i}>${w.slice(0, L === 'en' ? 3 : 2)}</div>`)}</div>
      <div className="cal-grid">
        ${cells.map((c) => html`<button key=${c.ds} onClick=${() => openDay(c.ds)}
          className=${'cal-cell' + (c.cur ? '' : ' out') + (c.ds === today ? ' today' : '') + (c.n > 0 ? ' has' : '')}
          aria-label=${fmtDate(c.ds) + ', ' + (single ? (c.n > 0 ? t('worked') : t('not worked')) : c.n === 1 ? t('1 worker') : c.n > 0 ? t('{n} workers', { n: c.n }) : t('no one'))}>
          <span className="cal-d">${c.day}</span>
          ${c.n > 0 && html`<span className="cal-n">${single ? '✓' : c.n}</span>`}
          ${c.n > 0 && html`<span className="cal-dots">${c.sites.slice(0, 3).map((k) => html`<i key=${k} style=${{ background: colorOf[k] || NO_SITE_COLOR }}></i>`)}</span>`}
        </button>`)}
      </div>
      ${legend.length > 0 && html`<div className="cal-legend">${legend.map(([k, n]) => html`<span key=${k}><i style=${{ background: colorOf[k] || NO_SITE_COLOR }}></i>${n}</span>`)}</div>`}
      <div className="cal-sum">${sumText}</div>
    </div>`;
  }

  /* ---------- Sites ---------- */
  function checkSite(name, type, amt) {
    const n = name.trim();
    if (!n) return { error: t('Site name is required.') };
    let ca = null;
    if (type === 'contract') {
      ca = parseNum(amt);
      if (!(ca > 0)) return { error: t('Enter a contract amount greater than 0.') };
      ca = r2(ca);
    }
    return { name: n, ca };
  }

  /* Yes/No choice shown for contract sites (site form + setup tour) */
  function MatIncludedField({ value, onChange }) {
    return html`<div style=${{ marginBottom: 8 }}>
      <div className="field-label">${t('Materials included in contract price?')}</div>
      <div className="chips">
        <button className=${value ? 'chip on' : 'chip'} onClick=${() => onChange(true)}>${t('Yes')}</button>
        <button className=${!value ? 'chip on' : 'chip'} onClick=${() => onChange(false)}>${t('No')}</button>
      </div>
      <div className="muted">${t('Yes: material you buy is your cost. No: material is charged to the client.')}</div>
    </div>`;
  }

  function SiteForm({ site, close, onDeleted, onCreated }) {
    const { state, update, open } = useCtx();
    const [name, setName] = useState(site ? site.name : '');
    const [type, setType] = useState(site ? site.type : 'contract');
    const [amt, setAmt] = useState(site && site.contractAmount != null ? String(site.contractAmount) : '');
    const [mi, setMi] = useState(site ? matIncluded(site) : true);
    const [client, setClient] = useState(site ? site.clientName || '' : '');
    const [phone, setPhone] = useState(site ? site.clientPhone || '' : '');
    const [loc, setLoc] = useState(site ? site.location || '' : '');
    const [err, setErr] = useState('');
    const save = () => {
      const v = checkSite(name, type, amt);
      if (v.error) return setErr(v.error);
      const n = v.name, ca = v.ca, m = type === 'contract' ? mi : false;
      const extra = { clientName: client.trim().slice(0, 100), clientPhone: phone.trim().slice(0, 30), location: loc.trim().slice(0, 300) };
      const doSave = () => {
        if (site) update((s) => ({ ...s, sites: s.sites.map((x) => (x.id === site.id ? { ...x, name: n, type, contractAmount: ca, materialIncluded: m, ...extra } : x)) }));
        else {
          const nid = uid();
          update((s) => ({ ...s, sites: [...s.sites, { id: nid, name: n, type, contractAmount: ca, materialIncluded: m, createdAt: todayStr(), status: 'active', statusDate: '', statusReason: '', ...extra }] }));
          if (onCreated) onCreated(nid);
        }
        close();
      };
      const nExp = site ? (state.expenses || []).filter((e) => e.siteId === site.id).length : 0;
      if (site && nExp > 0 && m !== matIncluded(site)) {
        return askConfirm(open, { title: t('Change materials setting?'), label: t('Change setting'), danger: false,
          body: html`<div><div>${m ? t('Materials will be marked as included in the contract price for "{name}".', { name: site.name }) : t('Materials will be marked as not included in the contract price for "{name}".', { name: site.name })}</div>
            <div className="muted">${nExp === 1 ? t('The 1 expense already recorded keeps its current Our cost / Recover mark. Only new material expenses use the new default.') : t('The {n} expenses already recorded keep their current Our cost / Recover marks. Only new material expenses use the new default.', { n: nExp })}</div></div>`,
          onYes: doSave });
      }
      doSave();
    };
    return html`<${Modal} title=${site ? t('Edit site') : t('Add site')} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Cancel')}</button><button className="btn btn-primary" onClick=${save}>${t('Save')}</button>`}>
      <${Field} label=${t('Site name')}><input className="input" maxLength="80" value=${name} onChange=${(e) => setName(e.target.value)} /><//>
      <div className="chips" style=${{ marginBottom: 8 }}>
        <button className=${type === 'contract' ? 'chip on' : 'chip'} onClick=${() => setType('contract')}>${t('Contract')}</button>
        <button className=${type === 'normal' ? 'chip on' : 'chip'} onClick=${() => setType('normal')}>${t('Normal')}</button>
      </div>
      ${type === 'contract' && html`<${Field} label=${t('Contract amount (₹)')}>
        <input className="input" type="text" inputMode="decimal" maxLength="12" value=${amt} onChange=${(e) => setAmt(e.target.value)} /><//>`}
      ${type === 'contract' && html`<${MatIncludedField} value=${mi} onChange=${setMi} />`}
      ${site && html`<div className="muted" style=${{ marginBottom: 8 }}>${t('Changing the materials setting does not change expenses you already recorded.')}</div>`}
      <${Field} label=${t('Client name (optional)')}><input className="input" maxLength="80" value=${client} onChange=${(e) => setClient(e.target.value)} /><//>
      <${Field} label=${t('Client phone (optional)')}><input className="input" type="tel" maxLength="20" value=${phone} onChange=${(e) => setPhone(e.target.value)} /><//>
      <${Field} label=${t('Location / notes (optional)')}><textarea className="textarea" maxLength="300" value=${loc} onChange=${(e) => setLoc(e.target.value)} /><//>
      <${ErrText} msg=${err} />
    <//>`;
  }

  function ReceiptForm({ site, pick, rec, close }) {
    const { state, update } = useCtx();
    const [siteId, setSiteId] = useState(site ? site.id : '');
    const st = site || state.sites.find((x) => x.id === siteId) || null;
    const [amt, setAmt] = useState(rec ? String(rec.amount) : '');
    const [date, setDate] = useState(rec ? rec.date : todayStr());
    const [note, setNote] = useState(rec ? rec.note || '' : '');
    const [kind, setKind] = useState(rec ? rcKind(rec) : 'contract');
    const [err, setErr] = useState('');
    const ss = useSiteStats(st || { id: '__none__', type: 'normal' });
    const back = rec && rcKind(rec) === kind ? num0(rec.amount) : 0;
    const pendNote = !st ? '' : kind === 'extra'
      ? (() => { const v = r2(ss.recoverRaw + back); return v > 0 ? t('Still to recover from client: {amt}', { amt: inr(v) }) : v < 0 ? t('Client has paid {amt} more than recoverable', { amt: inr(-v) }) : t('Nothing pending to recover from client.'); })()
      : st.type === 'contract'
        ? (() => { const v = r2(ss.balance + back); return v > 0 ? t('Contract balance still to receive: {amt}', { amt: inr(v) }) : v < 0 ? t('Received {amt} more than the contract amount', { amt: inr(-v) }) : t('Contract fully received.'); })()
        : t('This site has no fixed contract amount.');
    const save = () => {
      const a = parseNum(amt);
      if (!st) return setErr(t('Choose a site.'));
      if (!(a > 0)) return setErr(t('Enter an amount greater than 0.'));
      if (!date) return setErr(t('Pick a date.'));
      const data = { amount: r2(a), date, note: note.trim().slice(0, 300), kind };
      if (rec) update((s) => ({ ...s, siteReceipts: s.siteReceipts.map((x) => (x.id === rec.id ? { ...x, ...data } : x)) }));
      else update((s) => ({ ...s, siteReceipts: [...s.siteReceipts, { id: uid(), siteId: st.id, ...data }] }));
      close();
    };
    return html`<${Modal} sheet=${true} title=${rec ? t('Edit payment') : t('Payment received')} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Cancel')}</button><button className="btn btn-primary" onClick=${save}>${t('Save')}</button>`}>
      ${pick && html`<${Field} label=${t('Site')}>
        <select className="select" value=${siteId} onChange=${(e) => setSiteId(e.target.value)}>
          <option value="">${t('Choose a site.')}</option>
          ${state.sites.map((x) => html`<option key=${x.id} value=${x.id}>${siteTag(x)}</option>`)}
        </select><//>`}
      <div className="chips" style=${{ marginBottom: 8 }}>
        <button className=${kind === 'contract' ? 'chip on' : 'chip'} onClick=${() => setKind('contract')}>${st && st.type === 'contract' ? t('Contract payment') : t('Work payment')}</button>
        <button className=${kind === 'extra' ? 'chip on' : 'chip'} onClick=${() => setKind('extra')}>${t('Extra (material/expenses refund)')}</button>
      </div>
      ${pendNote && html`<div className="pend-note" role="status">${pendNote}</div>`}
      <div className="muted" style=${{ marginBottom: 8 }}>${kind === 'extra' ? t('Money the client paid back for expenses you charged them. It reduces "To recover".') : t('Normal payment for the work.')}</div>
      <${Field} label=${t('Amount (₹)')}><input className="input" type="text" inputMode="decimal" maxLength="12" value=${amt} onChange=${(e) => setAmt(e.target.value)} /><//>
      <${Field} label=${t('Date')}><input className="input" type="date" value=${date} onChange=${(e) => setDate(e.target.value)} /><//>
      <${Field} label=${t('Note')}><input className="input" maxLength="300" value=${note} onChange=${(e) => setNote(e.target.value)} /><//>
      <${ErrText} msg=${err} />
    <//>`;
  }

  /* add/edit expense; site = fixed site object, or null with pick=true to choose from the site list; exp = expense being edited */
  function ExpenseForm({ site, pick, exp, close }) {
    const { state, update } = useCtx();
    const [siteId, setSiteId] = useState(exp ? exp.siteId || '' : site ? site.id : '');
    const [cat, setCat] = useState(exp ? exp.category : 'material');
    const [amt, setAmt] = useState(exp ? String(exp.amount) : '');
    const [date, setDate] = useState(exp ? exp.date : todayStr());
    const [note, setNote] = useState(exp ? exp.note || '' : '');
    const [manual, setManual] = useState(exp ? !!exp.billable : null);
    const [sup, setSup] = useState(exp ? exp.supplier || '' : '');
    const [pay, setPay] = useState(exp ? expPay(exp) : 'cash');
    const [err, setErr] = useState('');
    const supNames = useMemo(() => supplierLedger(state).map((x) => x.name).sort((a, b) => a.localeCompare(b)), [state.expenses, state.supplierPayments]);
    const st = siteId ? state.sites.find((x) => x.id === siteId) : null;
    const auto = defaultBillable(cat, st);
    const bill = !st ? false : manual == null ? auto : manual;
    const reset = () => { if (!exp) setManual(null); };
    const hint = !st ? t('General expenses (no site) are always your cost.')
      : cat === 'material' ? (matIncluded(st) ? t("Materials are included in this site's contract price, so the default is Included in contract (our cost).")
        : t("Materials are not included in this site's contract price, so the default is Charge to client."))
        : t('Default for {cat} is Included in contract (our cost). Switch it if the client should pay.', { cat: catLabel(cat).toLowerCase() });
    const save = () => {
      const a = parseNum(amt);
      if (!(a > 0)) return setErr(t('Enter an amount greater than 0.'));
      if (!date) return setErr(t('Pick a date.'));
      const sn = sup.trim().slice(0, 60);
      if (pay === 'credit' && !sn) return setErr(t('Enter the shop / supplier name for a credit purchase.'));
      const data = { siteId: st ? st.id : null, category: cat, amount: r2(a), date, note: note.trim().slice(0, 300), billable: bill, supplier: sn, payMode: pay };
      if (exp) update((s) => ({ ...s, expenses: (s.expenses || []).map((x) => (x.id === exp.id ? { ...x, ...data } : x)) }));
      else update((s) => ({ ...s, expenses: [...(s.expenses || []), { id: uid(), ...data }] }));
      close();
    };
    return html`<${Modal} sheet=${true} title=${exp ? t('Edit expense') : t('Add expense')} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Cancel')}</button><button className="btn btn-primary" onClick=${save}>${t('Save')}</button>`}>
      ${(pick || exp) && html`<${Field} label=${t('Site')}>
        <select className="select" value=${siteId} onChange=${(e) => { setSiteId(e.target.value); reset(); }}>
          <option value="">${t('General (no site)')}</option>
          ${state.sites.map((x) => html`<option key=${x.id} value=${x.id}>${siteTag(x)}</option>`)}
        </select><//>`}
      <div className="chips" style=${{ marginBottom: 8 }}>
        ${EXP_CATS.map(([k, l]) => html`<button key=${k} className=${cat === k ? 'chip on' : 'chip'} onClick=${() => { setCat(k); reset(); }}>${l}</button>`)}
      </div>
      <${Field} label=${t('Amount (₹)')}><input className="input" type="text" inputMode="decimal" maxLength="12" value=${amt} onChange=${(e) => setAmt(e.target.value)} /><//>
      <${Field} label=${t('Date')}><input className="input" type="date" value=${date} onChange=${(e) => setDate(e.target.value)} /><//>
      <${Field} label=${t('Note')}><input className="input" maxLength="300" value=${note} onChange=${(e) => setNote(e.target.value)} /><//>
      <${Field} label=${pay === 'credit' ? t('Shop / supplier') : t('Shop / supplier (optional)')}>
        <input className="input" maxLength="60" list="sitepay-suppliers" autoComplete="off" value=${sup} onChange=${(e) => setSup(e.target.value)} />
        <datalist id="sitepay-suppliers">${supNames.map((n) => html`<option key=${n} value=${n}></option>`)}</datalist><//>
      <div className="field-label">${t('Paid by')}</div>
      <div className="chips" style=${{ marginBottom: 4 }}>
        <button className=${pay === 'cash' ? 'chip on' : 'chip'} onClick=${() => setPay('cash')}>${t('Cash')}</button>
        <button className=${pay === 'credit' ? 'chip on' : 'chip'} onClick=${() => setPay('credit')}>${t('Credit')}</button>
      </div>
      <div className="muted" style=${{ marginBottom: 8 }}>${pay === 'credit' ? t('You will owe this to the shop until you pay it.') : t('Paid in cash at the time.')}</div>
      ${st && html`<div className="chips" style=${{ marginBottom: 4 }}>
        <button className=${!bill ? 'chip on' : 'chip'} onClick=${() => setManual(false)}>${t('Included in contract (our cost)')}</button>
        <button className=${bill ? 'chip on' : 'chip'} onClick=${() => setManual(true)}>${t('Charge to client (recover)')}</button>
      </div>`}
      <div className="muted" style=${{ marginBottom: 8 }}>${hint}</div>
      <${ErrText} msg=${err} />
    <//>`;
  }

  function useSiteStats(site) {
    const { state, calc } = useCtx();
    return useMemo(() => {
      let contractRecv = 0, extraRecv = 0, exp = 0, bill = 0;
      state.siteReceipts.forEach((r) => { if (r.siteId !== site.id) return; if (rcKind(r) === 'extra') extraRecv += num0(r.amount); else contractRecv += num0(r.amount); });
      (state.expenses || []).forEach((e) => { if (e.siteId !== site.id) return; exp += num0(e.amount); if (e.billable) bill += num0(e.amount); });
      const received = r2(contractRecv + extraRecv);
      const cost = r2(state.attendance.filter((r) => r.siteId === site.id).reduce((s, r) => s + calc(r).total, 0));
      const balance = site.type === 'contract' ? r2((site.contractAmount || 0) - contractRecv) : null;
      exp = r2(exp);
      const recoverRaw = r2(bill - extraRecv);
      return { received, contractRecv: r2(contractRecv), extraRecv: r2(extraRecv), cost, exp, bill: r2(bill), balance,
        recoverRaw, recover: Math.max(0, recoverRaw), over: Math.max(0, -recoverRaw), profit: r2(received - cost - exp) };
    }, [state.siteReceipts, state.expenses, state.attendance, site, calc]);
  }

  function SiteStats({ site, showPl }) {
    const st = useSiteStats(site);
    return html`<div>
      ${site.type === 'contract' && html`<div className="card-row"><span className="muted">${t('Contract amount')}</span><span className="amount">${inr(site.contractAmount || 0)}</span></div>`}
      <div className="card-row"><span className="muted">${t('Received')}</span><span className="amount amount-pos">${inr(st.received)}</span></div>
      ${st.extraRecv > 0 && html`<div className="card-row"><span className="muted">${t('· Contract {c} · Extra {e}', { c: inr(st.contractRecv), e: inr(st.extraRecv) })}</span></div>`}
      ${site.type === 'contract' && html`<div className="card-row"><span className="muted">${t('Balance')}</span>
        <span className=${st.balance < 0 ? 'amount amount-neg' : 'amount'}>${inr(st.balance)}</span></div>`}
      <div className="card-row"><span className="muted">${t('Labour cost booked')}</span><span className="amount">${inr(st.cost)}</span></div>
      <div className="card-row"><span className="muted">${t('Expenses')}</span><span className="amount">${inr(st.exp)}</span></div>
      ${showPl && st.recover > 0 && html`<div className="card-row"><span className="muted">${t('To recover')}</span><span className="amount amount-warn">${inr(st.recover)}</span></div>`}
      ${showPl && st.over > 0 && html`<div className="card-row"><span className="muted">${t('Extra received')}</span><span className="amount amount-pos">${inr(st.over)}</span></div>`}
      ${showPl && html`<div className="card-row"><span className="muted">${st.profit >= 0 ? t('Profit') : t('Loss')}</span>
        <span className=${st.profit >= 0 ? 'amount amount-pos' : 'amount amount-neg'}>${inr(Math.abs(st.profit))}</span></div>`}
    </div>`;
  }

  function RecoverBadge({ site }) {
    const st = useSiteStats(site);
    return st.recover > 0 ? html`<span className="badge badge-recover">${t('To recover {amt}', { amt: inr(st.recover) })}</span>` : null;
  }

  function StatusSheet({ site, close }) {
    const { state, update, open, calc } = useCtx();
    const cur = siteStatus(site);
    const [sel, setSel] = useState(cur);
    const [date, setDate] = useState(site.statusDate || todayStr());
    const [reason, setReason] = useState(site.statusReason || '');
    const [err, setErr] = useState('');
    const pick = (k) => { setSel(k); if (k === cur) { setDate(site.statusDate || todayStr()); setReason(site.statusReason || ''); } else { setDate(todayStr()); setReason(''); } };
    const save = () => {
      if (!date) return setErr(t('Pick a date.'));
      const rs = reason.trim().slice(0, 500);
      if (sel === cur && date === (site.statusDate || '') && rs === (site.statusReason || '')) return close();
      const doSave = () => { update((s) => ({ ...s, sites: s.sites.map((x) => (x.id === site.id ? { ...x, status: sel, statusDate: date, statusReason: rs } : x)) })); close(); };
      let extra = null;
      if (sel === 'completed') {
        const g = siteFigures(state, calc, site, defaultF('rpt'), { from: null, to: null }, new Set(state.sites.map((x) => x.id)));
        const pend = (g.balance != null && g.balance > 0) || g.pending > 0;
        extra = html`<div style=${{ marginTop: 8 }}>
          <div className="card-title">${t('Closing summary')}</div>
          ${g.balance != null && html`<div className="card-row"><span className="muted">${t('Contract balance still to receive')}</span><span className=${g.balance > 0 ? 'amount amount-warn' : 'amount'}>${inr(g.balance)}</span></div>`}
          <div className="card-row"><span className="muted">${t('To recover from client')}</span><span className=${g.pending > 0 ? 'amount amount-warn' : 'amount'}>${inr(g.pending)}</span></div>
          <div className="card-row"><span className="muted">${g.profit >= 0 ? t('Final profit') : t('Final loss')}</span><span className=${g.profit >= 0 ? 'amount amount-pos' : 'amount amount-neg'}>${inr(Math.abs(g.profit))}</span></div>
          ${pend && html`<div className="amount amount-warn" style=${{ marginTop: 6 }}>${t('Warning: money is still pending on this site. You can still mark it completed and record the payments later.')}</div>`}
        </div>`;
      }
      askConfirm(open, { title: sel === cur ? t('Update status details?') : t('Change status to {status}?', { status: STATUS_LABEL[sel] }), label: sel === 'completed' ? t('Mark completed') : sel === cur ? t('Save changes') : t('Change to {status}', { status: STATUS_LABEL[sel] }),
        danger: sel === 'cancelled', onYes: doSave,
        body: html`<div>
          <div>${sel === cur ? t('"{name}": {status} on {date}.', { name: site.name, status: STATUS_LABEL[sel], date: fmtDate(date) }) : t('"{name}": {from} → {to} on {date}.', { name: site.name, from: STATUS_LABEL[cur], to: STATUS_LABEL[sel], date: fmtDate(date) })}</div>
          ${rs && html`<div className="muted">${t('Note: {note}', { note: rs })}</div>`}
          ${sel !== 'active' && html`<div className="muted">${t('This site will no longer be offered for new attendance. Existing attendance, expenses, payments and reports are not changed, and you can still add expenses and payments.')}</div>`}
          ${sel === 'active' && cur !== 'active' && html`<div className="muted">${t('The site becomes available for new attendance again.')}</div>`}
          ${extra}</div>` });
    };
    return html`<${Modal} sheet=${true} title=${t('Site status')} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Cancel')}</button><button className="btn btn-primary" onClick=${save}>${t('Save')}</button>`}>
      <div className="chips" style=${{ marginBottom: 8 }}>
        ${SITE_STATUS.map(([k, l]) => html`<button key=${k} className=${sel === k ? 'chip on' : 'chip'} onClick=${() => pick(k)}>${l}</button>`)}
      </div>
      <${Field} label=${t('Date')}><input className="input" type="date" value=${date} onChange=${(e) => setDate(e.target.value)} /><//>
      <${Field} label=${STATUS_PROMPT[sel]}><textarea className="textarea" maxLength="500" value=${reason} onChange=${(e) => setReason(e.target.value)} /><//>
      <${ErrText} msg=${err} />
    <//>`;
  }

  /* delete a site (and what hangs on it) after a confirm; `after` runs once it is deleted */
  function askDeleteSite({ state, update, open }, site, after) {
    const allReceipts = state.siteReceipts.filter((r) => r.siteId === site.id);
    const allExp = (state.expenses || []).filter((e) => e.siteId === site.id);
    const nAtt = state.attendance.filter((a) => a.siteId === site.id).length;
    const nEst = (state.estimates || []).filter((e) => e.siteId === site.id).length;
    const credExp = allExp.filter((x) => expPay(x) === 'credit');
    const credNames = Array.from(new Set(credExp.map((x) => x.supplier)));
    askConfirm(open, { title: t('Delete site?'), label: t('Delete site'), danger: true,
      body: html`<div>${t('"{name}" will be deleted together with its payments received ({a}) and expenses ({b}).', { name: site.name, a: allReceipts.length, b: allExp.length })}
        ${credExp.length > 0 && html`<div className="muted">${credNames.length === 1
          ? t('Credit purchases ({n}, {amt}) from {names} go too, so what you owe that shop goes down.', { n: credExp.length, amt: inr(r2(credExp.reduce((sum, x) => sum + x.amount, 0))), names: credNames.join(', ') })
          : t('Credit purchases ({n}, {amt}) from {names} go too, so what you owe those shops goes down.', { n: credExp.length, amt: inr(r2(credExp.reduce((sum, x) => sum + x.amount, 0))), names: credNames.join(', ') })}</div>`}
        ${nEst > 0 && html`<div className="muted">${nEst === 1 ? t('Its 1 saved estimate is deleted too.') : t('Its {n} saved estimates are deleted too.', { n: nEst })}</div>`}
        <div className="muted">${t('Attendance records ({n}) stay but are no longer linked to a site. This cannot be undone. Consider marking the site Completed or Cancelled instead.', { n: nAtt })}</div></div>`,
      onYes: () => { update((s) => ({ ...s, sites: s.sites.filter((x) => x.id !== site.id),
        siteReceipts: s.siteReceipts.filter((x) => x.siteId !== site.id),
        expenses: (s.expenses || []).filter((x) => x.siteId !== site.id),
        estimates: (s.estimates || []).filter((x) => x.siteId !== site.id),
        attendance: s.attendance.map((a) => (a.siteId === site.id ? { ...a, siteId: null } : a)) })); if (after) after(); } });
  }

  function SiteDetail({ site, onBack, onEstimates }) {
    const { state, update, open, goReport, getF } = useCtx();
    const [view, setView] = useState('overall');
    const st = useSiteStats(site);
    const rf = getF('receipts');
    const ef = getF('sexp');
    const allReceipts = useMemo(() => state.siteReceipts.filter((r) => r.siteId === site.id).slice().reverse()
      .sort((a, b) => b.date.localeCompare(a.date)), [state.siteReceipts, site.id]);
    const receipts = useMemo(() => {
      const r = periodRange(rf);
      return allReceipts.filter((x) => (!r.from || x.date >= r.from) && (!r.to || x.date <= r.to));
    }, [allReceipts, rf]);
    const receiptsTotal = r2(receipts.reduce((s, x) => s + x.amount, 0));
    const allExp = useMemo(() => (state.expenses || []).filter((e) => e.siteId === site.id).slice().reverse()
      .sort((a, b) => b.date.localeCompare(a.date)), [state.expenses, site.id]);
    const exps = useMemo(() => {
      const r = periodRange(ef), ss = new Set([site.id]);
      return allExp.filter((e) => expMatch(e, ef, r, ss));
    }, [allExp, ef, site.id]);
    const expsTotal = r2(exps.reduce((s, x) => s + x.amount, 0));
    const delReceipt = (r) => askConfirm(open, { title: t('Delete payment?'), label: t('Delete payment'), danger: true,
      body: html`<div>${t('{amt} received on {date}{note} will be deleted from "{name}".', { amt: inr(r.amount), date: fmtDate(r.date), note: r.note ? ' (' + r.note + ')' : '', name: site.name })}
        <div className="muted">${rcKind(r) === 'extra' ? t('"To recover" goes up by this amount.') : t('The contract balance / profit changes accordingly.')} ${t('This cannot be undone.')}</div></div>`,
      onYes: () => update((s) => ({ ...s, siteReceipts: s.siteReceipts.filter((x) => x.id !== r.id) })) });
    const delExp = (x) => askConfirm(open, { title: t('Delete expense?'), label: t('Delete expense'), danger: true,
      body: html`<div>${t('{cat} {amt} on {date}{note} will be deleted from "{name}".', { cat: catLabel(x.category), amt: inr(x.amount), date: fmtDate(x.date), note: x.note ? ' (' + x.note + ')' : '', name: site.name })}
        <div className="muted">${x.billable ? t('Site cost and "To recover" drop accordingly.') : t('Site cost drops accordingly.')}${expPay(x) === 'credit' ? ' ' + t('This was bought on credit from {sup}, so what you owe {sup} goes down by {amt}.', { sup: x.supplier, amt: inr(x.amount) }) : ''} ${t('This cannot be undone.')}</div></div>`,
      onYes: () => update((s) => ({ ...s, expenses: (s.expenses || []).filter((e) => e.id !== x.id) })) });
    const toggleBill = (x) => askConfirm(open, { title: x.billable ? t('Change to Our cost?') : t('Change to Recover?'), label: x.billable ? t('Change to Our cost') : t('Change to Recover'), danger: false,
      body: html`<div>${x.billable ? t('{cat} {amt} ({date}) will be marked as Our cost.', { cat: catLabel(x.category), amt: inr(x.amount), date: fmtDate(x.date) }) : t('{cat} {amt} ({date}) will be marked as Recover (charged to the client).', { cat: catLabel(x.category), amt: inr(x.amount), date: fmtDate(x.date) })}
        <div className="muted">${x.billable ? t('"To recover" goes down by this amount.') : t('"To recover" goes up by this amount until the client pays it back.')}</div></div>`,
      onYes: () => update((s) => ({ ...s, expenses: (s.expenses || []).map((e) => (e.id === x.id ? { ...e, billable: !e.billable } : e)) })) });
    const delSite = () => askDeleteSite({ state, update, open }, site, onBack);
    const reopen = () => askConfirm(open, { title: t('Reopen site?'), label: t('Reopen site'), danger: false,
      body: html`<div>${t('"{name}" will be set back to Active and can take new attendance again.', { name: site.name })}<div className="muted">${t('The status note is cleared.')}</div></div>`,
      onYes: () => update((s) => ({ ...s, sites: s.sites.map((x) => (x.id === site.id ? { ...x, status: 'active', statusDate: todayStr(), statusReason: '' } : x)) })) });
    const stt = siteStatus(site);
    return html`<div className="tab-enter">
      <div className="row" style=${{ marginBottom: 8 }}>
        <button className="btn btn-ghost btn-sm" onClick=${onBack}>${'‹ ' + t('Back')}</button>
        <span className="spacer"></span>
        <span className=${site.type === 'contract' ? 'badge badge-contract' : 'badge badge-normal'}>${site.type === 'contract' ? t('Contract') : t('Normal')}</span>
      </div>
      <${SiteViewChips} view=${view} setView=${setView} />
      ${view !== 'overall' ? html`<${SiteViewBlock} site=${site} view=${view} onBackSite=${() => setView('overall')} />` : html`<div>
      <div className="card"><div className="card-title">${site.name}</div>
        ${(site.clientName || site.clientPhone || site.location) && html`<div className="muted" style=${{ marginBottom: 6, whiteSpace: 'pre-wrap' }}>
          ${site.clientName && html`<div>${t('Client: {v}', { v: site.clientName })}</div>`}
          ${site.clientPhone && html`<div>${t('Phone: {v}', { v: site.clientPhone })}</div>`}
          ${site.location && html`<div>${site.location}</div>`}</div>`}
        <div className="card-row"><span className="muted">${t('Status')}</span>
          <span className=${'badge badge-st-' + stt}>${STATUS_LABEL[stt]}${site.statusDate && stt !== 'active' ? ' · ' + fmtDate(site.statusDate) : ''}</span></div>
        ${site.statusReason && stt !== 'active' && html`<div className="muted" style=${{ whiteSpace: 'pre-wrap' }}>${site.statusReason}</div>`}
        <div className="row" style=${{ margin: '6px 0 8px' }}>
          <button className="btn btn-ghost btn-sm" onClick=${() => open((close) => html`<${StatusSheet} site=${site} close=${close} />`)}>${t('Change status')}</button>
          ${stt !== 'active' && html`<button className="btn btn-ghost btn-sm" onClick=${reopen}>${t('Reopen')}</button>`}
        </div>
        <${SiteStats} site=${site} showPl=${true} /></div>
      <div className="stat-grid">
        <div className="stat"><div className="stat-label">${st.over > 0 ? t('Extra received') : t('To recover')}</div>
          <div className="stat-value" style=${st.recover > 0 ? { color: 'var(--amber)' } : null}>${inr(st.over > 0 ? st.over : st.recover)}</div></div>
        <div className="stat"><div className="stat-label">${t('Expenses total')}</div><div className="stat-value">${inr(st.exp)}</div></div>
      </div>
      <${SiteOverallCharts} site=${site} />
      <div className="row" style=${{ margin: '8px 0' }}>
        <button className="btn btn-soft btn-with-ico" style=${{ flex: 1 }} onClick=${() => goReport(site.id)}>${UI.report}<span>${t('Profit / Loss report')}</span></button>
        <button className="btn btn-soft btn-with-ico" style=${{ flex: 1 }} onClick=${onEstimates}>${UI.quote}<span>${t('Estimates')}${(state.estimates || []).filter((x) => x.siteId === site.id).length > 0 ? ' (' + (state.estimates || []).filter((x) => x.siteId === site.id).length + ')' : ''}</span></button>
      </div>
      <div className="row">
        <button className="btn btn-primary" style=${{ flex: 1 }} onClick=${() => open((close) => html`<${ReceiptForm} site=${site} close=${close} />`)}>${t('+ Payment received')}</button>
        <button className="btn btn-primary" style=${{ flex: 1 }} onClick=${() => open((close) => html`<${ExpenseForm} site=${site} close=${close} />`)}>${t('+ Expense')}</button>
      </div>
      <div className="card-title" style=${{ margin: '12px 0 6px' }}>${t('Expenses')}</div>
      <${FilterBar} fkey="sexp" show=${['period', 'cat']} extras=${[PAYBY_EX]} />
      ${allExp.length > 0 && html`<div className="card-row" style=${{ marginBottom: 6 }}><span className="muted">${t('Showing {n} of {total}', { n: exps.length, total: allExp.length })}</span>
        <span className="amount">${inr(expsTotal)}</span></div>`}
      ${allExp.length === 0 ? html`<${EmptyAct} text=${t('No expenses yet.')} label=${t('+ Add expense')} onClick=${() => open((close) => html`<${ExpenseForm} site=${site} close=${close} />`)} />` : exps.length === 0 ? html`<${NoMatch} fkey="sexp" />` : html`<div className="list">
        ${exps.map((x) => html`<div className="list-item" key=${x.id}>
          <div className="row">
            <div><div><span className="amount">${inr(x.amount)}</span> <span className="muted">${catLabel(x.category)}</span> <${PayBadge} e=${x} /></div>
              <div className="muted">${fmtDate(x.date)}${x.supplier ? ' · ' + x.supplier : ''}${x.note ? ' · ' + x.note : ''}</div></div>
            <span className="spacer"></span>
            ${x.billable ? html`<button className="badge badge-recover badge-btn" aria-label=${t('Recover - tap to change to our cost')} onClick=${() => toggleBill(x)}>${t('Recover')}</button>`
              : html`<button className="badge badge-normal badge-btn" aria-label=${t('Our cost - tap to change to recover')} onClick=${() => toggleBill(x)}>${t('Our cost')}</button>`}
            <button className="btn btn-ghost btn-sm" aria-label=${t('Edit expense')} onClick=${() => open((close) => html`<${ExpenseForm} site=${site} exp=${x} close=${close} />`)}>${t('Edit')}</button>
            <button className="btn btn-ghost btn-sm" aria-label=${t('Delete expense')} onClick=${() => delExp(x)}>✕</button>
          </div></div>`)}</div>`}
      ${allExp.length > 0 && html`<div className="muted" style=${{ marginTop: 4 }}>${t('Tap the Recover / Our cost badge to switch it (you will be asked to confirm).')}</div>`}
      <div className="card-title" style=${{ margin: '12px 0 6px' }}>${t('Payments received')}</div>
      <${FilterBar} fkey="receipts" show=${['period']} />
      ${allReceipts.length > 0 && html`<div className="card-row" style=${{ marginBottom: 6 }}><span className="muted">${t('Showing {n} of {total}', { n: receipts.length, total: allReceipts.length })}</span>
        <span className="amount amount-pos">${inr(receiptsTotal)}</span></div>`}
      ${allReceipts.length === 0 ? html`<${EmptyAct} text=${t('No payments yet.')} label=${t('+ Payment received')} onClick=${() => open((close) => html`<${ReceiptForm} site=${site} close=${close} />`)} />` : receipts.length === 0 ? html`<${NoMatch} fkey="receipts" />` : html`<div className="list">
        ${receipts.map((r) => html`<div className="list-item" key=${r.id}>
          <div className="row">
            <div><div className="amount amount-pos">${inr(r.amount)}${rcKind(r) === 'extra' ? html` <span className="badge badge-paid">${t('Extra')}</span>` : ''}</div><div className="muted">${fmtDate(r.date)}${r.note ? ' · ' + r.note : ''}</div></div>
            <span className="spacer"></span>
            <button className="btn btn-ghost btn-sm" aria-label=${t('Edit payment')} onClick=${() => open((close) => html`<${ReceiptForm} site=${site} rec=${r} close=${close} />`)}>${t('Edit')}</button>
            <button className="btn btn-ghost btn-sm" aria-label=${t('Delete payment')} onClick=${() => delReceipt(r)}>✕</button>
          </div></div>`)}</div>`}
      <div className="row" style=${{ marginTop: 12 }}>
        <button className="btn btn-ghost" onClick=${() => open((close) => html`<${SiteForm} site=${site} close=${close} />`)}>${t('Edit site')}</button>
        <button className="btn btn-danger" onClick=${delSite}>${t('Delete site')}</button>
      </div>
      </div>`}
    </div>`;
  }

  function Sites({ seed }) {
    const { state, open, getF } = useCtx();
    const f = getF('sites');
    const { update, setF, toast } = useCtx();
    const [sel, setSel] = useState(seed && seed.siteId ? seed.siteId : null);
    const [screen, setScreen] = useState(null); /* {k:'rep'|'est', siteId, startNew} */
    const seedN = seed ? seed.n : 0;
    useEffect(() => { if (seed && seed.n) { setSel(seed.siteId); setScreen(null); } }, [seedN]);
    const site = sel && state.sites.find((s) => s.id === sel);
    const screenSite = screen && state.sites.find((s) => s.id === screen.siteId);
    useBack(!!site, () => setSel(null), 2);
    const openSiteReport = (id) => { setF('srep', null); setScreen({ k: 'rep', siteId: id }); };
    const openEstimates = (id, startNew) => setScreen({ k: 'est', siteId: id, startNew: !!startNew });
    const startQuote = () => open((close) => html`<${QuoteStartSheet} close=${close} onSite=${(id) => {
      const has = (state.estimates || []).some((x) => x.siteId === id);
      openEstimates(id, !has);
    }} />`);
    const pickReportSite = () => open((close) => html`<${PickSheet} title=${t('Site report')} hint=${t('Choose a site to see only that site\'s report.')} close=${close}
      items=${state.sites.map((x) => ({ id: x.id, label: x.name, sub: [x.type === 'contract' ? t('Contract') : t('Normal'), isOpenSite(x) ? '' : STATUS_LABEL[siteStatus(x)]].filter(Boolean).join(' · ') }))}
      onPick=${openSiteReport} />`);
    const openSiteMenu = (x) => open((close) => html`<${SiteMenuSheet} site=${x} close=${close} onReport=${() => openSiteReport(x.id)} onEstimates=${() => openEstimates(x.id, false)} />`);
    const { shown, totals } = useMemo(() => {
      const byRec = {}, byExtra = {}, byBill = {};
      state.siteReceipts.forEach((r) => {
        byRec[r.siteId] = (byRec[r.siteId] || 0) + num0(r.amount);
        if (rcKind(r) === 'extra') byExtra[r.siteId] = (byExtra[r.siteId] || 0) + num0(r.amount);
      });
      (state.expenses || []).forEach((e) => { if (e.billable && e.siteId) byBill[e.siteId] = (byBill[e.siteId] || 0) + num0(e.amount); });
      const q = f.q.trim().toLowerCase();
      const cbal = (s) => (s.contractAmount || 0) - ((byRec[s.id] || 0) - (byExtra[s.id] || 0));
      const shown = state.sites.filter((s) => {
        if (f.status !== 'all' && siteStatus(s) !== f.status) return false;
        if (q && s.name.toLowerCase().indexOf(q) < 0) return false;
        if (f.type !== 'all' && s.type !== f.type) return false;
        if (f.due && !(s.type === 'contract' && cbal(s) > 0)) return false;
        return true;
      });
      let received = 0, balance = 0, recover = 0;
      shown.forEach((s) => {
        received += byRec[s.id] || 0;
        if (s.type === 'contract') balance += cbal(s);
        recover += Math.max(0, (byBill[s.id] || 0) - (byExtra[s.id] || 0));
      });
      return { shown, totals: { received: r2(received), balance: r2(balance), recover: r2(recover) } };
    }, [state.sites, state.siteReceipts, state.expenses, f]);
    const counts = useMemo(() => { const c = { all: state.sites.length, active: 0, onhold: 0, completed: 0, cancelled: 0 }; state.sites.forEach((s) => { c[siteStatus(s)]++; }); return c; }, [state.sites]);
    if (screenSite && screen.k === 'rep') return html`<${SiteOnlyReport} site=${screenSite} onBack=${() => setScreen(null)} />`;
    if (screenSite && screen.k === 'est') return html`<${EstimatesScreen} key=${screenSite.id} site=${screenSite} startNew=${screen.startNew} onClose=${() => setScreen(null)} />`;
    if (site) return html`<${SiteDetail} site=${site} onBack=${() => setSel(null)} onEstimates=${() => openEstimates(site.id, false)} />`;
    const statusOpts = [['all', t('All ({n})', { n: counts.all })]].concat(SITE_STATUS.map(([k, l]) => [k, l + ' (' + counts[k] + ')']));
    return html`<div className="tab-enter">
      <${FilterBar} fkey="sites" show=${['q']}
        extras=${[{ key: 'status', label: t('Status'), opts: statusOpts }, { key: 'type', label: t('Type'), opts: [['all', t('All')], ['contract', t('Contract')], ['normal', t('Normal')]] }, { key: 'due', label: t('Balance due'), toggle: true }]} />
      <div className="stat-grid">
        <div className="stat"><div className="stat-label">${t('Total received')}</div><div className="stat-value">${inr(totals.received)}</div></div>
        <div className="stat"><div className="stat-label">${t('Contract balance')}</div><div className="stat-value">${inr(totals.balance)}</div></div>
        ${totals.recover > 0 && html`<div className="stat"><div className="stat-label">${t('To recover')}</div><div className="stat-value" style=${{ color: 'var(--amber)' }}>${inr(totals.recover)}</div></div>`}
      </div>
      <div className="sec-label">${t('Quotes & reports')}</div>
      <div className="row act-row" style=${{ marginBottom: 10 }}>
        <button className="btn btn-quote btn-with-ico" style=${{ flex: 2 }} onClick=${startQuote}>${UI.quote}<span>${t('Quotation / Estimate')}</span></button>
        <button className="btn btn-soft btn-with-ico" style=${{ flex: 1 }} disabled=${state.sites.length === 0} onClick=${pickReportSite}>${UI.report}<span>${t('Report')}</span></button>
      </div>
      <div className="sec-label">${t('Add or pay')}</div>
      <div className="act-grid" style=${{ margin: '0 0 10px' }}>
        <button className="btn btn-primary" onClick=${() => open((close) => html`<${SiteForm} site=${null} close=${close} />`)}>${t('+ Add site')}</button>
        <button className="btn btn-primary" onClick=${() => open((close) => html`<${ExpenseForm} site=${null} pick=${true} close=${close} />`)}>${t('+ Expense')}</button>
        <button className="btn btn-soft" onClick=${() => open((close) => html`<${SupPayForm} close=${close} />`)}>${t('+ Pay supplier')}</button>
        <button className="btn btn-soft" onClick=${() => open((close) => html`<${PayEmpSheet} close=${close} />`)}>${t('+ Pay employee')}</button>
      </div>
      <div className="sec-label">${t('Your sites')}</div>
      ${state.sites.length === 0 ? html`<${EmptyAct} text=${t('No sites yet.')} label=${t('+ Add site')} onClick=${() => open((close) => html`<${SiteForm} site=${null} close=${close} />`)} />` : shown.length === 0 ? html`<${NoMatch} fkey="sites" />` : html`<div className="list">
        ${shown.map((s) => html`<div className="card" key=${s.id} onClick=${() => setSel(s.id)} style=${{ cursor: 'pointer' }}>
          <div className="card-row site-head"><span className="card-title">${s.name}</span>
            <span className="site-head-r"><${StatusBadge} site=${s} /> <span className=${s.type === 'contract' ? 'badge badge-contract' : 'badge badge-normal'}>${s.type === 'contract' ? t('Contract') : t('Normal')}</span>
              <button className="more-btn" aria-label=${t('More options for {name}', { name: s.name })} aria-haspopup="dialog" onClick=${(e) => { e.stopPropagation(); openSiteMenu(s); }}>${UI.more}</button></span></div>
          <div className="site-pills"><${SitePl} site=${s} /></div>
          ${s.clientName && html`<div className="muted">${s.clientName}</div>`}
          <${RecoverBadge} site=${s} />
          <${SiteTape} site=${s} />
          <${SiteStats} site=${s} />
        </div>`)}</div>`}
    </div>`;
  }

  /* ---------- shared pickers / menus (More menu, report pickers, quotation start) ---------- */
  /* searchable list in a bottom sheet; tapping a row closes the sheet and calls onPick(id) */
  function PickSheet({ title, hint, items, onPick, close, top, empty }) {
    const [q, setQ] = useState('');
    const qq = q.trim().toLowerCase();
    const list = items.filter((x) => !qq || x.label.toLowerCase().indexOf(qq) >= 0);
    return html`<${Modal} sheet=${true} title=${title} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Cancel')}</button>`}>
      ${hint && html`<div className="muted" style=${{ marginBottom: 8 }}>${hint}</div>`}
      ${top}
      ${items.length > 0 && html`<input className="input" type="search" style=${{ marginBottom: 8 }} placeholder=${t('Search')} aria-label=${t('Search')} value=${q} onChange=${(e) => setQ(e.target.value)} />`}
      ${items.length === 0 ? html`<div className="empty">${empty || t('Nothing to choose yet.')}</div>` : list.length === 0 ? html`<div className="empty">${t('Nothing matches this search')}</div>` : html`<div className="pick-list">
        ${list.map((x) => html`<button key=${x.id} className="pick-row" onClick=${() => { close(); onPick(x.id); }}>
          <span className="pick-main">${x.label}</span>${x.sub && html`<span className="pick-sub">${x.sub}</span>`}<span className="pick-go" aria-hidden="true">›</span></button>`)}</div>`}
    <//>`;
  }

  /* the ⋯ menu on a site card */
  function SiteMenuSheet({ site, close, onReport, onEstimates }) {
    const { state, update, open } = useCtx();
    const go = (fn) => () => { close(); fn(); };
    const nEst = (state.estimates || []).filter((x) => x.siteId === site.id).length;
    return html`<${Modal} sheet=${true} title=${site.name} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Close')}</button>`}>
      <div className="menu-list">
        <button className="menu-row" onClick=${go(() => open((c) => html`<${SiteForm} site=${site} close=${c} />`))}><span className="menu-ico">${UI.edit}</span><span className="menu-txt">${t('Edit site')}</span></button>
        <button className="menu-row" onClick=${go(() => open((c) => html`<${StatusSheet} site=${site} close=${c} />`))}><span className="menu-ico">${UI.flag}</span><span className="menu-txt">${t('Change status')}</span><span className="menu-sub">${STATUS_LABEL[siteStatus(site)]}</span></button>
        <button className="menu-row" onClick=${go(onReport)}><span className="menu-ico">${UI.report}</span><span className="menu-txt">${t('Report')}</span><span className="menu-sub">${t('This site only')}</span></button>
        <button className="menu-row" onClick=${go(onEstimates)}><span className="menu-ico">${UI.quote}</span><span className="menu-txt">${t('Estimates')}</span>${nEst > 0 && html`<span className="menu-sub">${nEst}</span>`}</button>
        <button className="menu-row menu-danger" onClick=${go(() => askDeleteSite({ state, update, open }, site, null))}><span className="menu-ico">${UI.trash}</span><span className="menu-txt">${t('Delete site')}</span></button>
      </div>
    <//>`;
  }

  /* one site's own report (period filter 'srep'); everything in it is that site only */
  function SiteOnlyReport({ site, onBack }) {
    const { state, getF } = useCtx();
    const f = getF('srep');
    const r = useMemo(() => periodRange(f), [f]);
    const siteSet = useMemo(() => new Set(state.sites.map((s) => s.id)), [state.sites]);
    useBack(true, onBack, 2);
    return html`<div className="tab-enter">
      <div className="screen-title"><span className="screen-ico">${UI.report}</span><div><div className="screen-h">${t('Site report')}</div><div className="muted">${site.name}</div></div></div>
      <${FilterBar} fkey="srep" show=${['period']} />
      ${!validRange(r) ? html`<${ErrText} msg=${BAD_RANGE()} />` : html`<${SiteReport} key=${site.id} site=${site} f=${f} r=${r} siteSet=${siteSet} onBack=${onBack} full=${true} />`}
    </div>`;
  }

  /* ---------- Quotation / Estimate ---------- */
  const EST_PREFS_KEY = 'sitepay_est_prefs';
  function estPrefs() {
    const z = { by: '', phone: '', title: '' };
    try { const o = JSON.parse(localStorage.getItem(EST_PREFS_KEY) || '{}'); return isObj(o) ? { by: str(o.by, 80), phone: str(o.phone, 20), title: str(o.title, 80) } : z; } catch (e) { return z; }
  }
  function saveEstPrefs(p) { try { localStorage.setItem(EST_PREFS_KEY, JSON.stringify({ by: p.by, phone: p.phone, title: p.title })); } catch (e) { /* ignore */ } }
  const EST_UNITS = lazyPairs([['nos', 'nos'], ['kg', 'kg'], ['bag', 'bag'], ['ton', 'ton'], ['m', 'm'], ['sq ft', 'sq ft'], ['cu ft', 'cu ft'], ['load', 'load'], ['litre', 'litre'], ['box', 'box']]);
  const unitKnown = (u) => EST_UNITS.some((x) => x[0] === u);
  const unitLabel = (u) => (unitKnown(u) ? t(u) : u);
  const EST_KIND_OPTS = lazyPairs([['labour', 'Labour charge'], ['work', 'Work item'], ['other', 'Other']]);
  const estKindLabel = (k) => { const x = EST_KIND_OPTS.find((o) => o[0] === k); return x ? x[1] : t('Other'); };
  const estNf = new Intl.NumberFormat('en-IN', { maximumFractionDigits: 2 });
  const estMoney = (n) => '₹' + estNf.format(n);
  const estQty = (n) => new Intl.NumberFormat('en-IN', { maximumFractionDigits: 4 }).format(n);
  const estAmt = (m) => (m.rate != null && m.qty != null ? r2(m.qty * m.rate) : null);
  /* totals of one estimate. Only rows that have a price are added; the rest are listed but not counted. */
  function estTotals(e) {
    let mat = 0, matUn = 0, rows = 0, conUn = 0;
    (e.materials || []).forEach((m) => { const a = estAmt(m); if (a == null) matUn++; else mat += a; });
    (e.contractItems || []).forEach((c) => { if (c.amount == null) conUn++; else rows += c.amount; });
    const hasLump = e.contractLump != null;
    const contract = r2(hasLump ? e.contractLump : rows);
    return { mat: r2(mat), matUn, contractRows: r2(rows), conUn: hasLump ? 0 : conUn, hasLump, contract, grand: r2(mat + contract),
      hasContract: (e.contractItems || []).length > 0 || hasLump };
  }
  const estAnyPrice = (e) => (e.materials || []).some((m) => estAmt(m) != null) || e.contractLump != null || (e.contractItems || []).some((c) => c.amount != null);
  const estNext = (list) => {
    let m = 0;
    (list || []).forEach((e) => { const x = /^EST-(\d{1,9})$/i.exec(e.no || ''); if (x) m = Math.max(m, parseInt(x[1], 10)); });
    return 'EST-' + String(m + 1).padStart(4, '0');
  };
  const unpricedText = (n) => (n === 1 ? t('1 item has no price yet and is not added to the total.') : t('{n} items have no price yet and are not added to the total.', { n }));
  /* plain text of an estimate (WhatsApp / Copy) */
  function estText(e, site) {
    const T = estTotals(e), L = [];
    L.push((e.title || t('Estimate')) + (e.no ? ' · ' + e.no : ''));
    if (e.date) L.push(t('Date: {v}', { v: fmtDate(e.date) }));
    if (e.preparedBy) L.push(t('Prepared by: {v}', { v: e.preparedBy }));
    if (e.phone) L.push(t('Phone: {v}', { v: e.phone }));
    L.push(t('Site: {v}', { v: site ? site.name : '' }));
    if (e.clientName) L.push(t('Client: {v}', { v: e.clientName }));
    if (e.clientPhone) L.push(t('Client phone: {v}', { v: e.clientPhone }));
    if (e.materials.length) {
      L.push('', t('Materials') + ':');
      e.materials.forEach((m, i) => {
        const a = estAmt(m);
        L.push((i + 1) + '. ' + m.name + (m.qty != null ? ' – ' + estQty(m.qty) + (m.unit ? ' ' + unitLabel(m.unit) : '') : '')
          + (m.rate != null ? ' × ' + estMoney(m.rate) : '') + (a != null ? ' = ' + estMoney(a) : ''));
      });
      if (e.materials.some((m) => estAmt(m) != null)) L.push(t('Materials total') + ': ' + estMoney(T.mat));
    }
    if (T.hasContract) {
      L.push('', t('Contract estimate') + ':');
      e.contractItems.forEach((c, i) => {
        L.push((i + 1) + '. ' + estKindLabel(c.kind) + ' – ' + c.name + (c.qty != null ? ' (' + estQty(c.qty) + ')' : '') + (c.amount != null ? ': ' + estMoney(c.amount) : ''));
      });
      if (T.hasLump) L.push(t('Contract total (fixed price)') + ': ' + estMoney(T.contract));
      else if (e.contractItems.some((c) => c.amount != null)) L.push(t('Contract total') + ': ' + estMoney(T.contract));
    }
    const anyPrice = estAnyPrice(e);
    if (anyPrice) { L.push(''); L.push(t('Grand total') + ': ' + estMoney(T.grand)); }
    if (T.matUn + T.conUn > 0 && anyPrice) L.push(unpricedText(T.matUn + T.conUn));
    if (e.notes) L.push('', t('Notes / terms') + ':', e.notes);
    return L.join('\n');
  }

  /* the estimate as a clean document (this element is what the PDF is made from) */
  function EstDoc({ e, site, innerRef }) {
    const T = estTotals(e);
    const anyPrice = estAnyPrice(e);
    return html`<div className="rpt est-doc" ref=${innerRef}>
      <div className="est-head">
        <div className="est-head-l"><div className="est-title">${e.title || t('Estimate')}</div>
          ${e.preparedBy && html`<div className="est-by">${e.preparedBy}</div>`}
          ${e.phone && html`<div className="rpt-sub">${t('Phone: {v}', { v: e.phone })}</div>`}</div>
        <div className="est-head-r">${e.no && html`<div className="est-no">${e.no}</div>`}${e.date && html`<div className="rpt-sub">${fmtDate(e.date)}</div>`}</div>
      </div>
      <div className="est-parties">
        <div><span>${t('Site')}</span><b>${site ? site.name : ''}</b></div>
        ${(e.clientName || e.clientPhone) && html`<div><span>${t('Client')}</span><b>${e.clientName || ''}</b>${e.clientPhone && html`<em>${e.clientPhone}</em>`}</div>`}
      </div>
      ${e.materials.length > 0 && html`<div className="rpt-h">${t('Materials')}</div>
        <table className="table est-table"><thead><tr><th>${t('Item')}</th><th className="num">${t('Qty')}</th><th className="num">${t('Rate')}</th><th className="num">${t('Amount')}</th></tr></thead>
          <tbody>${e.materials.map((m, i) => { const a = estAmt(m); return html`<tr key=${i}><td>${m.name}</td>
            <td className="num">${m.qty != null ? estQty(m.qty) + (m.unit ? ' ' + unitLabel(m.unit) : '') : '–'}</td>
            <td className="num">${m.rate != null ? estMoney(m.rate) : '–'}</td><td className="num">${a != null ? estMoney(a) : '–'}</td></tr>`; })}
            ${e.materials.some((m) => estAmt(m) != null) && html`<tr className="total-row"><td colSpan="3">${t('Materials total')}</td><td className="num">${estMoney(T.mat)}</td></tr>`}</tbody></table>`}
      ${T.hasContract && html`<div className="rpt-h">${t('Contract estimate')}</div>
        <table className="table est-table"><thead><tr><th>${t('Type')}</th><th>${t('Item')}</th><th className="num">${t('Qty')}</th><th className="num">${t('Amount')}</th></tr></thead>
          <tbody>${e.contractItems.map((c, i) => html`<tr key=${i}><td>${estKindLabel(c.kind)}</td><td>${c.name}</td><td className="num">${c.qty != null ? estQty(c.qty) : '–'}</td><td className="num">${c.amount != null ? estMoney(c.amount) : '–'}</td></tr>`)}
            ${(T.hasLump || e.contractItems.some((c) => c.amount != null)) && html`<tr className="total-row"><td colSpan="3">${T.hasLump ? t('Contract total (fixed price)') : t('Contract total')}</td><td className="num">${estMoney(T.contract)}</td></tr>`}</tbody></table>`}
      ${anyPrice && html`<div className="est-grand"><span>${t('Grand total')}</span><b>${estMoney(T.grand)}</b></div>
        ${T.matUn + T.conUn > 0 && html`<div className="rpt-note">${unpricedText(T.matUn + T.conUn)}</div>`}`}
      ${e.notes && html`<div className="rpt-h">${t('Notes / terms')}</div><div className="est-notes">${e.notes}</div>`}
    </div>`;
  }

  /* PDF / WhatsApp / Copy for an element + text (same helpers as the reports) */
  function ShareBar({ elRef, text, fileName }) {
    const { toast, open } = useCtx();
    const [busy, setBusy] = useState(false);
    const wa = text.length > 3500 ? text.slice(0, 3480) + '\n…' : text;
    const pdf = async () => {
      if (busy || !elRef.current) return;
      setBusy(true);
      try { await exportPdf(elRef.current, fileName, toast); }
      catch (e) { if (!(e && e.code === 'declined')) toast(t('Could not create PDF')); }
      setBusy(false);
    };
    const copy = async () => {
      try { await navigator.clipboard.writeText(text); toast(t('Copied')); }
      catch (e) {
        open((c) => html`<${Modal} title=${t('Copy text')} onClose=${c}
          actions=${html`<button className="btn btn-primary" onClick=${c}>${t('Close')}</button>`}>
          <textarea className="textarea" readOnly=${true} value=${text} onFocus=${(ev) => ev.target.select()} /><//>`);
      }
    };
    return html`<div className="row rpt-actions">
      <button className="btn btn-primary" disabled=${busy} onClick=${pdf}>${busy ? t('Preparing…') : t('PDF')}</button>
      <a className="btn btn-soft" href=${'https://wa.me/?text=' + encodeURIComponent(wa)} target="_blank" rel="noopener">${t('WhatsApp')}</a>
      <button className="btn btn-soft" onClick=${copy}>${t('Copy text')}</button>
    </div>`;
  }

  /* first step of the Quotation flow: pick a site or make a new one */
  function QuoteStartSheet({ close, onSite }) {
    const { state, open } = useCtx();
    const cnt = {}; (state.estimates || []).forEach((x) => { cnt[x.siteId] = (cnt[x.siteId] || 0) + 1; });
    const newSite = () => { close(); open((c) => html`<${SiteForm} site=${null} close=${c} onCreated=${(id) => onSite(id)} />`); };
    return html`<${PickSheet} title=${t('Quotation / Estimate')} hint=${t('Step 1: choose the site this estimate is for, or add a new site.')} close=${close}
      top=${html`<button className="btn btn-primary btn-block btn-with-ico" style=${{ marginBottom: 10 }} onClick=${newSite}>${UI.plus}<span>${t('New site')}</span></button>`}
      empty=${t('No sites yet. Tap "New site" above.')}
      items=${state.sites.map((x) => ({ id: x.id, label: x.name, sub: [x.type === 'contract' ? t('Contract') : t('Normal'), cnt[x.id] ? (cnt[x.id] === 1 ? t('1 saved estimate') : t('{n} saved estimates', { n: cnt[x.id] })) : ''].filter(Boolean).join(' · ') }))}
      onPick=${onSite} />`;
  }

  /* estimate editor: header details, materials, optional contract section, notes */
  let estRowSeq = 0;
  const newMatRow = () => ({ k: 'm' + (++estRowSeq), name: '', qty: '', unit: 'nos', other: false, rate: '' });
  const newConRow = (kind) => ({ k: 'c' + (++estRowSeq), kind: kind || 'labour', name: '', qty: '', amount: '' });
  const numVal = (v) => { const x = parseNum(v); return isNaN(x) ? null : x; };
  const numBad = (v) => String(v).trim() !== '' && isNaN(parseNum(v));
  const hasData = (r) => !!(String(r.name).trim() || String(r.qty).trim() || String(r.rate != null ? r.rate : r.amount).trim());
  const SecHead = ({ icon, title, sub }) => html`<div className="sec-head"><span className="sec-ico">${icon}</span><div><div className="sec-title">${title}</div>${sub && html`<div className="muted sec-sub">${sub}</div>`}</div></div>`;
  /* ---- item entry: ONE entry row + a compact list of added items (mat = materials, con = contract items) ---- */
  const EST_LK = { mat: 'mats', con: 'cons' };
  const entBlank = (l, keep) => (l === 'mat' ? { name: '', qty: '', unit: 'nos', other: false, rate: '' } : { kind: 'labour', name: '', qty: '', amount: '' });
  const entFromRow = (l, r) => (l === 'mat' ? { name: r.name, qty: r.qty, unit: r.unit, other: !!r.other, rate: r.rate } : { kind: r.kind, name: r.name, qty: r.qty, amount: r.amount });
  const entErr = (l, x) => (!x.name.trim() ? 'name' : (numBad(x.qty) || numBad(l === 'mat' ? x.rate : x.amount) ? 'num' : ''));
  const entSame = (l, x, r) => JSON.stringify(entFromRow(l, x)) === JSON.stringify(entFromRow(l, r));
  /* is there something typed in the entry row that is not in the list yet (or an edit not applied)? */
  const entPending = (l, dd, x, editK) => {
    if (!hasData(x)) return false;
    if (editK) { const r = dd[EST_LK[l]].find((q) => q.k === editK); return !r || !entSame(l, x, r); }
    return true;
  };
  const entApply = (l, dd, x, editK) => {
    const lk = EST_LK[l];
    if (editK) return { ...dd, [lk]: dd[lk].map((r) => (r.k === editK ? { ...r, ...entFromRow(l, x) } : r)) };
    return { ...dd, [lk]: [...dd[lk], { k: (l === 'mat' ? 'm' : 'c') + (++estRowSeq), ...entFromRow(l, x) }] };
  };
  function EstEntry({ kind, draft, setDraft, editNo, onAdd, onCancel, tried, nameRef, full }) {
    const mat = kind === 'mat';
    const er = tried ? entErr(kind, draft) : '';
    const editing = editNo > 0;
    return html`<div className=${'est-entry' + (editing ? ' est-entry-edit' : '')} onKeyDown=${(e) => { if (e.key === 'Enter' && e.target && e.target.tagName === 'INPUT') { e.preventDefault(); onAdd(); } }}>
      <div className="est-entry-tag">${editing ? html`<span className="est-tag-edit">${UI.edit}<span>${t('Editing item {n}', { n: editNo })}</span></span>` : html`<span>${mat ? t('Add a material') : t('Add a labour / work item')}</span>`}</div>
      <input className=${'input' + (er === 'name' ? ' est-bad' : '')} ref=${nameRef} aria-label=${t('Item name')} placeholder=${t('Item name')} maxLength="100" enterKeyHint="done" value=${draft.name} onChange=${(e) => setDraft({ name: e.target.value })} />
      ${mat ? html`<div className="est-grid3">
        <label><span className="est-mini">${t('Qty')}</span><input className=${'input' + (tried && numBad(draft.qty) ? ' est-bad' : '')} inputMode="decimal" maxLength="14" enterKeyHint="done" value=${draft.qty} onChange=${(e) => setDraft({ qty: e.target.value })} /></label>
        <label><span className="est-mini">${t('Unit')}</span><select className="select" value=${draft.other ? 'other' : draft.unit} onChange=${(e) => (e.target.value === 'other' ? setDraft({ other: true, unit: '' }) : setDraft({ other: false, unit: e.target.value }))}>
          ${EST_UNITS.map(([k, l]) => html`<option key=${k} value=${k}>${l}</option>`)}<option value="other">${t('Other…')}</option></select></label>
        <label><span className="est-mini">${t('Rate ₹ (optional)')}</span><input className=${'input' + (tried && numBad(draft.rate) ? ' est-bad' : '')} inputMode="decimal" maxLength="14" enterKeyHint="done" value=${draft.rate} onChange=${(e) => setDraft({ rate: e.target.value })} /></label>
      </div>
      ${draft.other && html`<input className="input est-other" aria-label=${t('Unit')} placeholder=${t('Type the unit, e.g. coil')} maxLength="20" enterKeyHint="done" value=${draft.unit} onChange=${(e) => setDraft({ unit: e.target.value })} />`}`
      : html`<div className="est-grid3 est-con">
        <label><span className="est-mini">${t('Type')}</span><select className="select" value=${draft.kind} onChange=${(e) => setDraft({ kind: e.target.value })}>${EST_KIND_OPTS.map(([k, l]) => html`<option key=${k} value=${k}>${l}</option>`)}</select></label>
        <label><span className="est-mini">${t('Qty (optional)')}</span><input className=${'input' + (tried && numBad(draft.qty) ? ' est-bad' : '')} inputMode="decimal" maxLength="14" enterKeyHint="done" value=${draft.qty} onChange=${(e) => setDraft({ qty: e.target.value })} /></label>
        <label><span className="est-mini">${t('Amount ₹')}</span><input className=${'input' + (tried && numBad(draft.amount) ? ' est-bad' : '')} inputMode="decimal" maxLength="14" enterKeyHint="done" value=${draft.amount} onChange=${(e) => setDraft({ amount: e.target.value })} /></label>
      </div>`}
      ${er && html`<div className="est-inline-err" role="alert">${bico('alert')}<span>${er === 'name' ? t('Enter the item name.') : t('Quantity and money must be plain numbers (digits and one decimal point).')}</span></div>`}
      <div className="est-entry-btns">
        ${editing && html`<button className="btn btn-ghost btn-with-ico" onClick=${onCancel}>${bico('x')}<span>${t('Cancel edit')}</span></button>`}
        <button className="btn btn-primary btn-with-ico est-add" disabled=${full} onClick=${onAdd}>${editing ? bico('check') : UI.plus}<span>${editing ? t('Update') : t('Add')}</span></button>
      </div>
    </div>`;
  }
  function EstList({ kind, rows, editK, onEdit, onDel }) {
    const mat = kind === 'mat';
    return html`<div className="est-list">
      <div className="est-list-h"><span>${t('Added items')}</span><span className="est-count">${rows.length}</span></div>
      ${rows.length === 0 ? html`<div className="est-hint">${mat ? t('No items added yet. Fill in the row above and tap Add.') : t('No labour or work items added yet. Fill in the row above and tap Add.')}</div>`
      : rows.map((r, i) => {
        const q = numVal(r.qty), pr = numVal(mat ? r.rate : r.amount);
        const a = mat ? estAmt({ qty: q, rate: pr }) : pr;
        const sub = mat ? ([q != null ? estQty(q) + (r.unit ? ' ' + unitLabel(r.unit) : '') : '', pr != null ? (q != null ? '× ' : '@ ') + estMoney(pr) : ''].filter(Boolean).join(' ') || '–')
          : estKindLabel(r.kind) + (q != null ? ' · ' + estQty(q) : '');
        return html`<div className=${'est-li' + (editK === r.k ? ' est-li-edit' : '')} key=${r.k}>
          <span className="est-row-no">${i + 1}</span>
          <div className="est-li-main"><div className="est-li-name">${r.name}</div>
            <div className="est-li-sub"><span className="est-li-q">${sub}</span>${a != null ? html`<b className="est-li-amt">${estMoney(a)}</b>` : html`<span className="est-li-np">${t('No price')}</span>`}</div></div>
          <button className="icon-btn est-li-btn est-li-edit-btn" aria-label=${t('Edit item') + ' ' + (i + 1)} onClick=${() => onEdit(r)}>${UI.edit}</button>
          <button className="icon-btn est-li-btn est-li-del-btn" aria-label=${t('Delete item') + ' ' + (i + 1)} onClick=${() => onDel(r)}>${UI.trash}</button>
        </div>`;
      })}
    </div>`;
  }
  function EstimateEditor({ site, est, onSaved, onCancel }) {
    const { state, update, open, toast } = useCtx();
    const isContract = site.type === 'contract';
    const [d, setD] = useState(() => {
      const p = estPrefs();
      if (est) return { title: est.title, no: est.no, date: est.date || todayStr(), by: est.preparedBy, phone: est.phone, cName: est.clientName, cPhone: est.clientPhone, notes: est.notes,
        lump: est.contractLump != null ? String(est.contractLump) : '',
        mats: est.materials.map((m) => ({ k: 'm' + (++estRowSeq), name: m.name, qty: m.qty != null ? String(m.qty) : '', unit: m.unit || 'nos', other: !!m.unit && !unitKnown(m.unit), rate: m.rate != null ? String(m.rate) : '' })),
        cons: est.contractItems.map((c) => ({ k: 'c' + (++estRowSeq), kind: c.kind, name: c.name, qty: c.qty != null ? String(c.qty) : '', amount: c.amount != null ? String(c.amount) : '' })) };
      return { title: p.title, no: estNext(state.estimates), date: todayStr(), by: p.by, phone: p.phone, cName: site.clientName || '', cPhone: site.clientPhone || '', notes: '', lump: '',
        mats: [], cons: [] };
    });
    const first = useRef(JSON.stringify(d));
    const [err, setErr] = useState('');
    const [tried, setTried] = useState(false);
    const [ent, setEnt] = useState(() => ({ mat: entBlank('mat'), con: entBlank('con') }));
    const [edk, setEdk] = useState({ mat: null, con: null });
    const [etried, setEtried] = useState({ mat: false, con: false });
    const nameRef = useRef({});
    const LS = isContract ? ['mat', 'con'] : ['mat'];
    const dirty = JSON.stringify(d) !== first.current || LS.some((l) => hasData(ent[l]));
    const set = (k, v) => setD((o) => ({ ...o, [k]: v }));
    const setDraft = (l, p) => setEnt((o) => ({ ...o, [l]: { ...o[l], ...p } }));
    const focusName = (l) => { const el = nameRef.current[l]; if (el) { try { el.focus(); } catch (e) { /* ignore */ } } };
    const resetEntry = (l) => { setEnt((o) => ({ ...o, [l]: entBlank(l, o[l]) })); setEdk((o) => ({ ...o, [l]: null })); setEtried((o) => ({ ...o, [l]: false })); };
    const addEntry = (l) => {
      const x = ent[l];
      if (entErr(l, x)) { setEtried((o) => ({ ...o, [l]: true })); if (!x.name.trim()) focusName(l); return; }
      if (!edk[l] && d[EST_LK[l]].length >= EST_ROWS) return;
      setD(entApply(l, d, x, edk[l]));
      resetEntry(l); focusName(l);
    };
    const startEdit = (l, r) => {
      const go = () => {
        setEnt((o) => ({ ...o, [l]: entFromRow(l, r) })); setEdk((o) => ({ ...o, [l]: r.k })); setEtried((o) => ({ ...o, [l]: false }));
        const el = nameRef.current[l];
        if (el) { try { el.focus({ preventScroll: true }); const box = el.closest('.est-entry'); if (box && box.scrollIntoView) box.scrollIntoView({ block: 'center', behavior: 'smooth' }); } catch (e) { /* ignore */ } }
      };
      if (edk[l] === r.k) return go();
      if (entPending(l, d, ent[l], edk[l])) askConfirm(open, { title: t('Discard what you typed?'), label: t('Discard'), danger: true, body: t('What you typed in the entry row has not been added. Discard it and edit this item?'), onYes: go });
      else go();
    };
    const leave = () => {
      if (!dirty) return onCancel();
      askConfirm(open, { title: t('Discard changes?'), label: t('Discard'), danger: true, body: t('The changes you made to this estimate are not saved.'), onYes: onCancel });
    };
    useBack(true, leave, 2.5); /* above the estimates screen that hosts it (children register first) */
    const delRow = (l, r) => {
      const go = () => { setD((o) => ({ ...o, [EST_LK[l]]: o[EST_LK[l]].filter((x) => x.k !== r.k) })); if (edk[l] === r.k) resetEntry(l); };
      askConfirm(open, { title: t('Remove this row?'), label: t('Remove'), danger: true, body: t('"{name}" will be removed from this estimate.', { name: r.name.trim() }), onYes: go });
    };
    /* live totals from what is typed so far (bad numbers count as empty) */
    const live = useMemo(() => estTotals({
      materials: d.mats.map((m) => ({ qty: numVal(m.qty), rate: numVal(m.rate) })),
      contractItems: isContract ? d.cons.map((c) => ({ amount: numVal(c.amount) })) : [], contractLump: isContract ? numVal(d.lump) : null }), [d, isContract]);
    const matAmt = (m) => estAmt({ qty: numVal(m.qty), rate: numVal(m.rate) });
    const addPending = (pl, dd) => {
      const badL = pl.filter((l) => entErr(l, ent[l]));
      if (badL.length) { setEtried((o) => { const n = { ...o }; badL.forEach((l) => { n[l] = true; }); return n; }); focusName(badL[0]); return; }
      let nd = dd;
      pl.forEach((l) => { nd = entApply(l, nd, ent[l], edk[l]); });
      setD(nd); pl.forEach(resetEntry);
      save(nd, true);
    };
    const save = (dd = d, skipPend = false) => {
      if (!skipPend) {
        const pl = LS.filter((l) => entPending(l, dd, ent[l], edk[l]));
        if (pl.length) {
          const allEdit = pl.every((l) => edk[l]);
          open((close) => html`<${Modal} title=${t('Item not added yet')} onClose=${close}
            actions=${html`<button className="btn btn-ghost" onClick=${() => { close(); pl.forEach(resetEntry); save(dd, true); }}>${t('Discard')}</button>
              <button className="btn btn-primary btn-confirm" onClick=${() => { close(); addPending(pl, dd); }}>${allEdit ? t('Update') : t('Add')}</button>`}>
            ${allEdit ? t('You changed an item but did not tap Update — Update it?') : t('You have an item not added yet — Add it?')}<//>`);
          return;
        }
      }
      const d = dd;
      setTried(true);
      const mats = d.mats.filter(hasData), cons = isContract ? d.cons.filter(hasData) : [];
      if (!dateOk(d.date)) return setErr(t('Pick a date.'));
      if (mats.length + cons.length === 0) return setErr(t('Add at least one item.'));
      if (mats.concat(cons).some((r) => !r.name.trim())) return setErr(t('Every row needs an item name.'));
      if (mats.some((m) => numBad(m.qty) || numBad(m.rate)) || cons.some((c) => numBad(c.qty) || numBad(c.amount)) || (isContract && numBad(d.lump))) return setErr(t('Quantity and money must be plain numbers (digits and one decimal point).'));
      if (!est && (state.estimates || []).length >= EST_MAX) return setErr(t('You already have 200 saved estimates. Delete some old ones first.'));
      const out = { id: est ? est.id : uid(), siteId: site.id, no: d.no.trim().slice(0, 30) || estNext(state.estimates), title: d.title.trim().slice(0, 80), date: d.date,
        preparedBy: d.by.trim().slice(0, 80), phone: d.phone.trim().slice(0, 20), clientName: d.cName.trim().slice(0, 80), clientPhone: d.cPhone.trim().slice(0, 20), notes: d.notes.trim().slice(0, 2000),
        materials: mats.map((m) => ({ name: m.name.trim().slice(0, 100), qty: numVal(m.qty), unit: m.unit.trim().slice(0, 20), rate: numVal(m.rate) })),
        contractItems: cons.map((c) => ({ kind: c.kind, name: c.name.trim().slice(0, 100), qty: numVal(c.qty), amount: numVal(c.amount) })),
        contractLump: isContract ? numVal(d.lump) : null, createdAt: est ? est.createdAt || todayStr() : todayStr() };
      saveEstPrefs({ by: out.preparedBy, phone: out.phone, title: out.title });
      update((s) => ({ ...s, estimates: est ? (s.estimates || []).map((x) => (x.id === est.id ? out : x)) : [...(s.estimates || []), out] }));
      toast(t('Estimate saved'));
      onSaved(out.id);
    };
    const bad = (cond) => (tried && cond ? ' est-bad' : '');
    return html`<div className="tab-enter est-editor">
      <div className="row" style=${{ marginBottom: 8 }}><button className="btn btn-ghost btn-sm" onClick=${leave}>${'‹ ' + t('Back')}</button><span className="spacer"></span>
        <span className=${isContract ? 'badge badge-contract' : 'badge badge-normal'}>${isContract ? t('Contract') : t('Normal')}</span></div>
      <div className="screen-title"><span className="screen-ico">${UI.quote}</span><div><div className="screen-h">${est ? t('Edit estimate') : t('New estimate')}</div><div className="muted">${t('For site: {name}', { name: site.name })}</div></div></div>

      <div className="card est-sec"><${SecHead} icon=${UI.doc} title=${t('Estimate details')} sub=${t('All optional. An empty title shows as "Estimate".')} />
        <${Field} label=${t('Title')}><input className="input" maxLength="80" placeholder=${t('Estimate')} value=${d.title} onChange=${(e) => set('title', e.target.value)} /><//>
        <div className="est-grid2">
          <${Field} label=${t('Estimate no.')}><input className="input" maxLength="30" value=${d.no} onChange=${(e) => set('no', e.target.value)} /><//>
          <${Field} label=${t('Date')}><input className=${'input' + bad(!dateOk(d.date))} type="date" value=${d.date} onChange=${(e) => set('date', e.target.value)} /><//>
        </div>
        <${Field} label=${t('Prepared by / team name (optional)')}><input className="input" maxLength="80" value=${d.by} onChange=${(e) => set('by', e.target.value)} /><//>
        <${Field} label=${t('Your phone (optional)')}><input className="input" type="tel" maxLength="20" value=${d.phone} onChange=${(e) => set('phone', e.target.value)} /><//>
        <${Field} label=${t('Client name (optional)')}><input className="input" maxLength="80" value=${d.cName} onChange=${(e) => set('cName', e.target.value)} /><//>
        <${Field} label=${t('Client phone (optional)')}><input className="input" type="tel" maxLength="20" value=${d.cPhone} onChange=${(e) => set('cPhone', e.target.value)} /><//>
      </div>

      <div className="card est-sec"><${SecHead} icon=${UI.box} title=${t('Materials needed')} sub=${t('Item, how much, and the rate if you know it. The amount is worked out for you.')} />
        <${EstEntry} kind="mat" draft=${ent.mat} setDraft=${(p) => setDraft('mat', p)} editNo=${edk.mat ? d.mats.findIndex((r) => r.k === edk.mat) + 1 : 0} onAdd=${() => addEntry('mat')} onCancel=${() => resetEntry('mat')} tried=${etried.mat}
          nameRef=${(el) => { nameRef.current.mat = el; }} full=${!edk.mat && d.mats.length >= EST_ROWS} />
        <${EstList} kind="mat" rows=${d.mats} editK=${edk.mat} onEdit=${(r) => startEdit('mat', r)} onDel=${(r) => delRow('mat', r)} />
      </div>

      ${isContract && html`<div className="card est-sec"><${SecHead} icon=${UI.hammer} title=${t('Contract estimate')} sub=${t('Labour, work items and other charges for this contract. Amounts are optional.')} />
        <${EstEntry} kind="con" draft=${ent.con} setDraft=${(p) => setDraft('con', p)} editNo=${edk.con ? d.cons.findIndex((r) => r.k === edk.con) + 1 : 0} onAdd=${() => addEntry('con')} onCancel=${() => resetEntry('con')} tried=${etried.con}
          nameRef=${(el) => { nameRef.current.con = el; }} full=${!edk.con && d.cons.length >= EST_ROWS} />
        <${EstList} kind="con" rows=${d.cons} editK=${edk.con} onEdit=${(r) => startEdit('con', r)} onDel=${(r) => delRow('con', r)} />
        <div style=${{ marginTop: 10 }}><${Field} label=${t('Fixed contract price ₹ (optional)')}><input className=${'input' + bad(numBad(d.lump))} inputMode="decimal" maxLength="14" value=${d.lump} onChange=${(e) => set('lump', e.target.value)} /><//></div>
        <div className="muted">${t('If you fill this, it is used as the contract total instead of adding up the rows above.')}</div>
      </div>`}

      <div className="card est-sec est-totals"><${SecHead} icon=${UI.sum} title=${t('Totals')} />
        <div className="card-row"><span className="muted">${t('Materials total')}</span><span className="amount">${estMoney(live.mat)}</span></div>
        ${isContract && html`<div className="card-row"><span className="muted">${live.hasLump ? t('Contract total (fixed price)') : t('Contract total')}</span><span className="amount">${estMoney(live.contract)}</span></div>`}
        <div className="card-row est-grand-row"><span>${t('Grand total')}</span><span className="amount">${estMoney(live.grand)}</span></div>
        <div className="muted">${isContract ? t('Grand total = materials (rows with qty and rate) + contract total. Rows without a price are listed but not added.') : t('Grand total = materials with both qty and rate. Rows without a price are listed but not added.')}</div>
        ${live.matUn + live.conUn > 0 && html`<div className="muted">${unpricedText(live.matUn + live.conUn)}</div>`}
        <div className="muted">${t('Estimates are only quotes. They are never counted in your income, expenses or profit.')}</div>
      </div>

      <div className="card est-sec"><${SecHead} icon=${UI.note} title=${t('Notes / terms')} />
        <textarea className="textarea est-notes-in" maxLength="2000" placeholder=${t('Optional: validity, payment terms, what is not included…')} value=${d.notes} onChange=${(e) => set('notes', e.target.value)} />
      </div>
      <${ErrText} msg=${err} />
      <div className="row est-save-row"><button className="btn btn-ghost" onClick=${leave}>${t('Cancel')}</button><button className="btn btn-primary" style=${{ flex: 1 }} onClick=${() => save()}>${t('Save estimate')}</button></div>
    </div>`;
  }

  /* saved estimates of one site + open / edit / duplicate / delete */
  function EstimatesScreen({ site, startNew, onClose }) {
    const { state, update, open, toast } = useCtx();
    const [view, setView] = useState(() => (startNew ? { k: 'edit', id: null } : { k: 'list' }));
    const list = useMemo(() => (state.estimates || []).filter((x) => x.siteId === site.id).slice().reverse().sort((a, b) => (b.createdAt || '').localeCompare(a.createdAt || '')), [state.estimates, site.id]);
    const cur = view.id && (state.estimates || []).find((x) => x.id === view.id);
    const toList = () => setView({ k: 'list' });
    useBack(true, () => (view.k === 'list' ? onClose() : toList()), 2);
    const dup = (e) => {
      if ((state.estimates || []).length >= EST_MAX) return toast(t('You already have 200 saved estimates. Delete some old ones first.'));
      const c = { ...e, id: uid(), no: estNext(state.estimates), date: todayStr(), createdAt: todayStr(), materials: e.materials.map((m) => ({ ...m })), contractItems: e.contractItems.map((x) => ({ ...x })) };
      update((s) => ({ ...s, estimates: [...(s.estimates || []), c] }));
      toast(t('Estimate duplicated as {no}', { no: c.no }));
    };
    const del = (e) => askConfirm(open, { title: t('Delete estimate?'), label: t('Delete estimate'), danger: true,
      body: html`<div>${t('"{name}" will be deleted.', { name: (e.title || t('Estimate')) + (e.no ? ' ' + e.no : '') })}<div className="muted">${t('This cannot be undone. Your accounts are not affected.')}</div></div>`,
      onYes: () => { update((s) => ({ ...s, estimates: (s.estimates || []).filter((x) => x.id !== e.id) })); if (view.id === e.id) toList(); toast(t('Estimate deleted')); } });
    if (view.k === 'edit') {
      const ed = view.id ? cur : null;
      if (!view.id || ed) return html`<${EstimateEditor} key=${view.id || 'new'} site=${site} est=${ed} onCancel=${toList} onSaved=${(id) => setView({ k: 'view', id })} />`;
    }
    if (view.k === 'view' && cur) return html`<${EstimateView} e=${cur} site=${site} onBack=${toList} onEdit=${() => setView({ k: 'edit', id: cur.id })} onDup=${() => dup(cur)} onDel=${() => del(cur)} />`;
    return html`<div className="tab-enter">
      <div className="row" style=${{ marginBottom: 8 }}><button className="btn btn-ghost btn-sm" onClick=${onClose}>${'‹ ' + t('Back')}</button><span className="spacer"></span>
        <span className=${site.type === 'contract' ? 'badge badge-contract' : 'badge badge-normal'}>${site.type === 'contract' ? t('Contract') : t('Normal')}</span></div>
      <div className="screen-title"><span className="screen-ico">${UI.quote}</span><div><div className="screen-h">${t('Estimates')}</div><div className="muted">${site.name}</div></div></div>
      ${list.length > 0 && html`<button className="btn btn-primary btn-block btn-with-ico" style=${{ marginBottom: 12 }} onClick=${() => setView({ k: 'edit', id: null })}>${UI.plus}<span>${t('New estimate')}</span></button>`}
      ${list.length === 0 ? html`<${EmptyAct} text=${t('No estimates for this site yet.')} label=${t('New estimate')} onClick=${() => setView({ k: 'edit', id: null })} />` : html`<div className="list">${list.map((e) => { const T = estTotals(e); const un = T.matUn + T.conUn; return html`<div className="card est-card" key=${e.id}>
        <button className="est-card-main" onClick=${() => setView({ k: 'view', id: e.id })} aria-label=${t('Open estimate {no}', { no: e.no || '' })}>
          <div className="card-row"><span className="card-title">${e.title || t('Estimate')}</span><span className="badge badge-contract">${e.no}</span></div>
          <div className="card-row"><span className="muted">${fmtDate(e.date || e.createdAt)}</span>${estAnyPrice(e) ? html`<span className="amount">${estMoney(T.grand)}</span>` : html`<span className="muted">${t('No prices')}</span>`}</div>
          <div className="muted">${(e.materials.length === 1 ? t('1 material') : t('{n} materials', { n: e.materials.length })) + (e.contractItems.length ? ' · ' + (e.contractItems.length === 1 ? t('1 contract item') : t('{n} contract items', { n: e.contractItems.length })) : '') + (un > 0 ? ' · ' + (un === 1 ? t('1 without price') : t('{n} without price', { n: un })) : '')}</div>
        </button>
        <div className="row est-card-act">
          <button className="btn btn-soft btn-sm" onClick=${() => setView({ k: 'view', id: e.id })}>${t('Open')}</button>
          <button className="btn btn-ghost btn-sm" onClick=${() => setView({ k: 'edit', id: e.id })}>${t('Edit')}</button>
          <button className="btn btn-ghost btn-sm" onClick=${() => dup(e)}>${t('Duplicate')}</button>
          <button className="btn btn-ghost btn-sm est-del" aria-label=${t('Delete estimate')} onClick=${() => del(e)}>${t('Delete')}</button>
        </div></div>`; })}</div>`}
    </div>`;
  }

  function EstimateView({ e, site, onBack, onEdit, onDup, onDel }) {
    const ref = useRef(null);
    const text = estText(e, site);
    return html`<div className="tab-enter">
      <div className="row" style=${{ marginBottom: 8 }}><button className="btn btn-ghost btn-sm" onClick=${onBack}>${'‹ ' + t('Back')}</button><span className="spacer"></span>
        <button className="btn btn-soft btn-sm" onClick=${onEdit}>${t('Edit')}</button></div>
      <${EstDoc} e=${e} site=${site} innerRef=${ref} />
      <${ShareBar} elRef=${ref} text=${text} fileName=${'estimate-' + (e.no || 'quote')} />
      <div className="row est-act-row" style=${{ marginTop: 8 }}>
        <button className="btn btn-ghost" onClick=${onDup}>${t('Duplicate')}</button>
        <button className="btn btn-danger" onClick=${onDel}>${t('Delete estimate')}</button>
      </div>
      <div className="muted" style=${{ marginTop: 8 }}>${t('Estimates are only quotes. They are never counted in your income, expenses or profit.')}</div>
    </div>`;
  }

  /* ---------- Staff ---------- */
  function checkEmp(name, wage, ot, allow) {
    const n = name.trim();
    const w = parseNum(wage);
    if (!n) return { error: t('Name is required.') };
    if (!(w > 0)) return { error: t('Daily wage must be greater than 0.') };
    let otRate = null;
    if (ot.trim() !== '') { otRate = parseNum(ot); if (!(otRate > 0)) return { error: t('OT rate must be greater than 0 (or leave empty).') }; otRate = r2(otRate); }
    const list = [];
    for (const a of allow) {
      const amt = parseNum(a.amount);
      if (!a.label.trim()) return { error: t('Every allowance needs a label.') };
      if (!(amt > 0)) return { error: t('Allowance "{label}" needs an amount greater than 0.', { label: a.label.trim() }) };
      list.push({ id: a.id, label: a.label.trim(), amount: r2(amt) });
    }
    return { data: { name: n, dailyWage: r2(w), otRate, allowances: list } };
  }

  function EmployeeForm({ emp, close }) {
    const { state, update, open, calc } = useCtx();
    const [name, setName] = useState(emp ? emp.name : '');
    const [wage, setWage] = useState(emp ? String(emp.dailyWage) : '');
    const [ot, setOt] = useState(emp && emp.otRate != null ? String(emp.otRate) : '');
    const [allow, setAllow] = useState(emp ? emp.allowances.map((a) => ({ id: a.id, label: a.label, amount: String(a.amount) })) : []);
    const [active, setActive] = useState(emp ? emp.active !== false : true);
    const [role, setRole] = useState(emp ? emp.role || '' : '');
    const [phone, setPhone] = useState(emp ? emp.phone || '' : '');
    const [leftOn, setLeftOn] = useState(emp && emp.leftOn ? emp.leftOn : '');
    const [leftNote, setLeftNote] = useState(emp ? emp.leftNote || '' : '');
    const [err, setErr] = useState('');
    const has = (l) => allow.some((a) => a.label.trim().toLowerCase() === l.toLowerCase());
    const addAllow = (label) => setAllow([...allow, { id: uid(), label, amount: '' }]);
    const setA = (id, k, v) => setAllow(allow.map((a) => (a.id === id ? { ...a, [k]: v } : a)));
    const w = parseNum(wage);
    const unpaidAmt = emp ? r2(state.attendance.reduce((s, r) => (r.employeeId === emp.id && !r.payoutId ? s + calc(r).total : s), 0)) : 0;
    const flip = (v) => { setActive(v); if (!v && !leftOn) setLeftOn(todayStr()); };
    const save = () => {
      const v = checkEmp(name, wage, ot, allow);
      if (v.error) return setErr(v.error);
      const data = { ...v.data, active, role: role.trim().slice(0, 60), phone: phone.trim().slice(0, 30),
        leftOn: active ? '' : leftOn, leftNote: active ? '' : leftNote.trim().slice(0, 300) };
      const doSave = () => {
        if (emp) update((s) => ({ ...s, employees: s.employees.map((e) => (e.id === emp.id ? { ...e, ...data } : e)) }));
        else update((s) => ({ ...s, employees: [...s.employees, { id: uid(), ...data }] }));
        close();
      };
      const wasActive = emp ? emp.active !== false : true;
      const askStatus = () => {
        if (!emp || wasActive === active) return doSave();
        if (!active) {
          return askConfirm(open, { title: t('Make {name} inactive?', { name: emp.name }), label: t('Make inactive'), danger: true, onYes: doSave,
            body: html`<div>${t('{name} will no longer appear in the Attendance list or the daily popup, and cannot be ticked present on new days.', { name: emp.name })}
              <div className="muted">${unpaidAmt > 0
                ? t('Past attendance, payments and reports are kept. They stay in the Staff list and in Pay, where {amt} unpaid is still visible and payable. You can reactivate them any time.', { amt: inr(unpaidAmt) })
                : t('Past attendance, payments and reports are kept. They stay in the Staff list. You can reactivate them any time.')}</div></div>` });
        }
        askConfirm(open, { title: t('Reactivate {name}?', { name: emp.name }), label: t('Reactivate'), danger: false, onYes: doSave,
          body: html`<div>${t('{name} will appear again in the Attendance list and the daily popup.', { name: emp.name })}</div>` });
      };
      const q = data.name.toLowerCase();
      if (!emp && state.employees.some((e) => e.name.trim().toLowerCase() === q)) {
        return askConfirm(open, { title: t('Same name exists'), label: t('Add anyway'), danger: false, onYes: askStatus,
          body: html`<div>${t('An employee named "{name}" is already in your list. Add another one with the same name?', { name: data.name })}<div className="muted">${t('Check the Staff list first if this might be the same person.')}</div></div>` });
      }
      askStatus();
    };
    return html`<${Modal} sheet=${true} title=${emp ? t('Edit employee') : t('Add employee')} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Cancel')}</button><button className="btn btn-primary" onClick=${save}>${t('Save')}</button>`}>
      <${Field} label=${t('Name')}><input className="input" maxLength="80" value=${name} onChange=${(e) => setName(e.target.value)} /><//>
      <${Field} label=${t('Role / trade (optional)')}><input className="input" maxLength="60" placeholder=${t('e.g. Mason')} value=${role} onChange=${(e) => setRole(e.target.value)} /><//>
      <${Field} label=${t('Phone (optional)')}><input className="input" type="tel" maxLength="20" value=${phone} onChange=${(e) => setPhone(e.target.value)} /><//>
      <${Field} label=${t('Daily wage (₹)')}><input className="input" type="text" inputMode="decimal" maxLength="12" value=${wage} onChange=${(e) => setWage(e.target.value)} /><//>
      <${Field} label=${t('OT rate per hour (₹, optional)')}><input className="input" type="text" inputMode="decimal" maxLength="12"
        placeholder=${w > 0 ? String(r2(w / 8)) : t('wage / 8')} value=${ot} onChange=${(e) => setOt(e.target.value)} /><//>
      <div className="field-label">${t('Allowances (per day)')}</div>
      ${allow.map((a) => html`<div className="row" key=${a.id} style=${{ marginBottom: 6 }}>
        <input className="input" maxLength="60" placeholder=${t('Label')} value=${a.label} onChange=${(e) => setA(a.id, 'label', e.target.value)} />
        <input className="input" type="text" inputMode="decimal" maxLength="12" placeholder="₹" value=${a.amount} onChange=${(e) => setA(a.id, 'amount', e.target.value)} />
        <button className="btn btn-ghost btn-sm" aria-label=${t('Remove')} onClick=${() => setAllow(allow.filter((x) => x.id !== a.id))}>✕</button>
      </div>`)}
      <div className="chips" style=${{ marginBottom: 8 }}>
        <button className="chip" disabled=${has('Food')} onClick=${() => addAllow('Food')}>${t('+ Food')}</button>
        <button className="chip" disabled=${has('Vehicle')} onClick=${() => addAllow('Vehicle')}>${t('+ Vehicle')}</button>
        <button className="chip" onClick=${() => addAllow('')}>${t('+ Other')}</button>
      </div>
      <div className="row" style=${{ marginBottom: 6 }}>
        <button className=${active ? 'toggle on' : 'toggle'} onClick=${() => flip(!active)}>${active ? t('Active') : t('Inactive')}</button>
        <span className="muted">${active ? t('Shown in Attendance.') : t('Hidden from Attendance; still in Staff and Pay.')}</span>
      </div>
      ${!active && html`<div>
        <${Field} label=${t('Left on')}><input className="input" type="date" value=${leftOn} onChange=${(e) => setLeftOn(e.target.value)} /><//>
        <${Field} label=${t('Note (optional)')}><input className="input" maxLength="300" value=${leftNote} onChange=${(e) => setLeftNote(e.target.value)} /><//>
      </div>`}
      <${ErrText} msg=${err} />
    <//>`;
  }

  /* wages still to pay per employee id = unpaid days + balance (owed adds, advance reduces), never below 0. Same rule as Pay / Home. */
  function useWagesDue() {
    const { state, calc, empMap, bals } = useCtx();
    return useMemo(() => {
      const m = Object.create(null);
      state.attendance.forEach((r) => { if (!r.payoutId && empMap[r.employeeId]) m[r.employeeId] = r2((m[r.employeeId] || 0) + calc(r).total); });
      new Set(Object.keys(m).concat(Object.keys(bals))).forEach((id) => { if (empMap[id]) m[id] = Math.max(0, r2((m[id] || 0) + (bals[id] || 0))); });
      return m;
    }, [state.attendance, empMap, calc, bals]);
  }

  const EMP_FILTER_KEYS = ['att', 'staff', 'pay', 'rpt', 'hist', 'sview', 'cal', 'sexp', 'receipts', 'home', 'empd', 'phist'];

  /* one employee: details, numbers, history, report. Edit / Inactive / Delete are separate buttons here. */
  function EmpDetail({ emp, onBack, initTab }) {
    const { state, calc, open, update, getF, setF, empMap, bals } = useCtx();
    const due = useWagesDue();
    const f = getF('empd');
    const r = periodRange(f);
    const [lim, setLim] = useState(30);
    const [tab, setTab] = useState(initTab || 'overview');
    const sites = useMemo(() => { const m = Object.create(null); state.sites.forEach((x) => { m[x.id] = x.name; }); return m; }, [state.sites]);
    const siteOf = (rec) => (rec.siteId && sites[rec.siteId]) || t('No site');
    const d = useMemo(() => {
      const mine = state.attendance.filter((a) => a.employeeId === emp.id).sort((a, b) => b.date.localeCompare(a.date));
      const recs = mine.filter((a) => (!r.from || a.date >= r.from) && (!r.to || a.date <= r.to));
      let earned = 0, unpaidDays = 0, wSum = 0, alSum = 0, otSum = 0;
      const bs = Object.create(null);
      const rows = recs.map((rec) => {
        const a = calc(rec);
        earned += a.total; wSum += a.wage; alSum += a.allowTotal; otSum += a.ot; if (!rec.payoutId) unpaidDays += a.total;
        const key = rec.siteId && sites[rec.siteId] ? rec.siteId : 'none';
        const x = bs[key] || (bs[key] = { key, label: key === 'none' ? t('No site') : sites[key], days: 0, total: 0 });
        x.days++; x.total += a.total;
        return { rec, a };
      });
      const bySite = Object.values(bs).map((x) => ({ ...x, total: r2(x.total) })).sort((a, b) => b.total - a.total || a.label.localeCompare(b.label));
      const pays = state.payouts.filter((p) => p.employeeId === emp.id && (!r.from || p.createdAt >= r.from) && (!r.to || p.createdAt <= r.to))
        .slice().reverse().sort((a, b) => b.createdAt.localeCompare(a.createdAt));
      const paid = r2(pays.reduce((sum, p) => sum + (p.amount != null ? p.amount : p.total || 0), 0));
      const leaves = (state.leaves || []).filter((l) => l.employeeId === emp.id && (!r.from || l.date >= r.from) && (!r.to || l.date <= r.to)).sort((a, b) => b.date.localeCompare(a.date));
      return { leaves, rows, bySite, pays, paid, earned: r2(earned), wages: r2(wSum), allow: r2(alSum), ot: r2(otSum), unpaidDays: r2(unpaidDays), totalAll: mine.length };
    }, [state.attendance, state.leaves, state.payouts, sites, calc, emp.id, f]);
    const bal = bals[emp.id] || 0;
    const toPay = due[emp.id] || 0;
    const unpaidAmt = r2(state.attendance.reduce((sum, x) => (x.employeeId === emp.id && !x.payoutId ? sum + calc(x).total : sum), 0));
    const nPay = state.payouts.filter((p) => p.employeeId === emp.id).length;
    const nAtt = state.attendance.filter((a) => a.employeeId === emp.id).length;
    const edit = () => open((close) => html`<${EmployeeForm} emp=${emp} close=${close} />`);
    const deactivate = () => askConfirm(open, { title: t('Make {name} inactive?', { name: emp.name }), label: t('Make inactive'), danger: true,
      body: html`<div>${t('{name} will no longer appear in the Attendance list or the daily popup, and cannot be ticked present on new days.', { name: emp.name })}
        <div className="muted">${unpaidAmt > 0
          ? t('Past attendance, payments and reports are kept. They stay in the Staff list and in Pay, where {amt} unpaid is still visible and payable. You can reactivate them any time.', { amt: inr(unpaidAmt) })
          : t('Past attendance, payments and reports are kept. They stay in the Staff list. You can reactivate them any time.')}</div></div>`,
      onYes: () => update((s) => ({ ...s, employees: s.employees.map((x) => (x.id === emp.id ? { ...x, active: false, leftOn: x.leftOn || todayStr() } : x)) })) });
    const reactivate = () => askConfirm(open, { title: t('Reactivate {name}?', { name: emp.name }), label: t('Reactivate'), danger: false,
      body: html`<div>${t('{name} will appear again in the Attendance list and the daily popup.', { name: emp.name })}</div>`,
      onYes: () => update((s) => ({ ...s, employees: s.employees.map((x) => (x.id === emp.id ? { ...x, active: true, leftOn: '', leftNote: '' } : x)) })) });
    const delEmp = () => askConfirm(open, { title: t('Delete {name}?', { name: emp.name }), label: t('Delete employee'), danger: true,
      body: html`<div>${t('"{name}" will be deleted together with {a} attendance records and {b} payments.', { name: emp.name, a: nAtt, b: nPay })}
        ${toPay > 0 && html`<div className="muted">${t('{amt} wages still to pay to {name} will no longer be tracked.', { amt: inr(toPay), name: emp.name })}</div>`}
        <div className="muted">${t('Site costs, reports and totals change because this work is removed. This cannot be undone. Consider making the employee inactive instead.')}</div></div>`,
      onYes: () => {
        const id = emp.id;
        update((s) => ({ ...s, employees: s.employees.filter((x) => x.id !== id), attendance: s.attendance.filter((a) => a.employeeId !== id), leaves: (s.leaves || []).filter((l) => l.employeeId !== id), payouts: s.payouts.filter((p) => p.employeeId !== id) }));
        EMP_FILTER_KEYS.forEach((k) => { const g = getF(k); if (g.empIds && g.empIds.includes(id)) setF(k, { empIds: g.empIds.filter((x) => x !== id) }); });
        onBack();
      } });
    const undo = (p) => undoPayout({ open, update, empMap }, p, null);
    const max = Math.max(0, ...d.bySite.map((x) => x.total));
    const shownRows = d.rows.slice(0, lim);
    const balLabel = bal < 0 ? t('Advance') : t('Balance owed');
    const per = f.period !== 'all';
    const dayLine = ({ rec, a }) => fmtDate(rec.date) + ' ' + siteOf(rec) + ' ' + inr(a.total) + (rec.payoutId ? ' [' + t('Paid') + ']' : '');
    const summary = headLines(t('SitePay – Employee: {name}', { name: emp.name }), '')
      .concat([periodLabel(f),
        t('Days worked {days}, Total earned {amt}', { days: d.rows.length, amt: inr(d.earned) }),
        t('Wages {wages}, Allowances {allow}, OT {ot}', { wages: inr(d.wages), allow: inr(d.allow), ot: inr(d.ot) }),
        t('Paid so far {amt}', { amt: inr(d.paid) }) + (bal !== 0 ? ', ' + balText(bal) : ''),
        t('Wages to pay {amt}', { amt: inr(toPay) }), ''])
      .concat(d.bySite.map((x) => x.label + ': ' + dayText(x.days) + ', ' + inr(x.total)))
      .concat(d.rows.length ? ['', t('Recent days:')].concat(d.rows.slice(0, 12).map(dayLine)) : []).join('\n');
    const REP_MAX = 100;
    const filt = html`<${FilterBar} fkey="empd" show=${['period']} />`;
    const tiles = html`<div className="stat-grid">
        <div className="stat"><div className="stat-label">${t('Days worked')}</div><div className="stat-value">${d.rows.length}</div></div>
        <div className="stat"><div className="stat-label">${t('Total earned')}</div><div className="stat-value">${inr(d.earned)}</div></div>
        <div className="stat"><div className="stat-label">${t('Paid so far')}</div><div className="stat-value">${inr(d.paid)}</div></div>
        <div className="stat"><div className="stat-label">${balLabel}</div><div className="stat-value" style=${bal > 0 ? { color: 'var(--amber)' } : null}>${inr(Math.abs(bal))}</div></div>
        <div className="stat" style=${{ gridColumn: '1 / -1' }}><div className="stat-label">${t('Wages to pay now')}</div><div className="stat-value" style=${toPay > 0 ? { color: 'var(--amber)' } : null}>${inr(toPay)}</div></div>
      </div>
      ${per && html`<div className="muted" style=${{ margin: '4px 0' }}>${t('Balance and Wages to pay now are always up to today, not by period.')}</div>`}`;
    const TABS_E = [['overview', t('Overview')], ['attendance', t('Attendance')], ['payments', t('Payments')], ['report', t('Report')]];
    return html`<div className="tab-enter">
      <div className="row" style=${{ marginBottom: 8 }}>
        <button className="btn btn-ghost btn-sm" onClick=${onBack}>${'‹ ' + t('Back')}</button>
        <span className="spacer"></span>
        <span className=${emp.active ? 'badge badge-paid' : 'badge badge-normal'}>${emp.active ? t('Active') : t('Inactive')}</span>
      </div>
      <div className="emp-who"><span className="emp-avatar" aria-hidden="true">${(emp.name || '?').trim().charAt(0).toUpperCase()}</span>
        <div><div className="emp-who-name">${emp.name}</div>${(emp.role || emp.phone) && html`<div className="muted">${[emp.role, emp.phone].filter(Boolean).join(' · ')}</div>`}</div></div>
      <div className="seg-tabs cal-switch" role="tablist" aria-label=${t('Employee sections')}>
        ${TABS_E.map(([k, l]) => html`<button key=${k} role="tab" aria-selected=${tab === k} className=${tab === k ? 'chip on' : 'chip'} onClick=${() => setTab(k)}>${l}</button>`)}
      </div>
      ${tab === 'overview' && html`<div className="tab-enter">
      <div className="card">
        <div className="card-row"><span className="muted">${t('Daily wage')}</span><span className="amount">${inr(emp.dailyWage)}</span></div>
        <div className="card-row"><span className="muted">${t('OT rate per hour')}</span><span className="amount">${inr(effOt(emp))}</span></div>
        <div className="card-row"><span className="muted">${t('Allowances')}</span><span>${emp.allowances.length ? emp.allowances.map((a) => alLabel(a.label) + ' ' + inr(a.amount)).join(', ') : t('No allowances')}</span></div>
        ${!emp.active && (emp.leftOn || emp.leftNote) && html`<div className="muted">${emp.leftOn ? t('Left {date}', { date: fmtDate(emp.leftOn) }) : ''}${emp.leftOn && emp.leftNote ? ' · ' : ''}${emp.leftNote}</div>`}
        <div className="row" style=${{ marginTop: 8, flexWrap: 'wrap' }}>
          <button className="btn btn-ghost btn-sm" onClick=${edit}>${t('Edit')}</button>
          ${emp.active ? html`<button className="btn btn-ghost btn-sm" onClick=${deactivate}>${t('Make inactive')}</button>`
            : html`<button className="btn btn-ghost btn-sm" onClick=${reactivate}>${t('Make active')}</button>`}
          <button className="btn btn-danger btn-sm" onClick=${delEmp}>${t('Delete')}</button>
        </div>
      </div>
      ${filt}
      ${tiles}
      <div className="card-title" style=${{ margin: '12px 0 6px' }}>${t('By site')}</div>
      ${d.bySite.length === 0 ? html`<div className="empty">${t('No work recorded in this period.')}</div>` : html`<div className="card">
        ${d.bySite.map((x) => html`<${Bar} key=${x.key} label=${x.label} value=${x.total} max=${max} color=${C_GREEN} text=${dayText(x.days) + ' · ' + inr(x.total)} />`)}</div>`}
      <button className="btn btn-soft btn-block" style=${{ marginTop: 4 }} onClick=${() => setTab('report')}>${t('Open full report')}</button>
      </div>`}
      ${tab === 'attendance' && html`<div className="tab-enter">
      ${filt}
      <div className="stat-grid att-stats">
        <div className="stat"><div className="stat-label">${t('Days worked')}</div><div className="stat-value">${d.rows.length}</div></div>
        <div className="stat stat-absent"><div className="stat-label">${t('Days absent')}</div><div className="stat-value">${d.leaves.length}</div></div>
      </div>
      <div className="card-title" style=${{ margin: '12px 0 6px' }}>${t('Attendance history')}</div>
      ${d.rows.length > 0 && html`<div className="card-row" style=${{ marginBottom: 6 }}><span className="muted">${t('Showing {n} of {total}', { n: shownRows.length, total: d.rows.length })}</span></div>`}
      ${d.rows.length === 0 && d.leaves.length === 0 ? html`<div className="empty">${d.totalAll === 0 ? t('No attendance yet.') : t('No work recorded in this period.')}</div>` : html`<div className="list">
        ${shownRows.map(({ rec, a }) => html`<div className="list-item" key=${rec.id}>
          <div className="card-row"><span>${fmtDate(rec.date)} · ${siteOf(rec)}</span><span><span className="amount">${inr(a.total)}</span>${rec.payoutId ? html` <span className="badge badge-paid">${t('Paid')}</span>` : ''}</span></div>
          <div className="muted">${[t('Wage {amt}', { amt: inr(a.wage) })].concat(a.allow.map((x) => x.label + ' ' + inr(x.amount))).concat(a.ot > 0 ? [t('OT {amt}', { amt: inr(a.ot) })] : []).join(' · ')}</div>
        </div>`)}</div>`}
      ${d.rows.length > lim && html`<button className="btn btn-ghost btn-block" style=${{ marginTop: 8 }} onClick=${() => setLim(lim + 30)}>${t('Show more')}</button>`}
      ${d.leaves.length > 0 && html`<div className="card-title" style=${{ margin: '12px 0 6px' }}>${t('Absent days')}</div>
        <div className="list">${d.leaves.slice(0, lim).map((l) => html`<div className="list-item att-leave-row" key=${l.id}>
          <div className="card-row"><span className="muted">${fmtDate(l.date, { weekday: true })}</span><span className="badge badge-absent">${t('Absent')}</span></div></div>`)}</div>`}
      </div>`}
      ${tab === 'payments' && html`<div className="tab-enter">
      ${filt}
      <div className="stat-grid">
        <div className="stat"><div className="stat-label">${t('Paid so far')}</div><div className="stat-value">${inr(d.paid)}</div></div>
        <div className="stat"><div className="stat-label">${balLabel}</div><div className="stat-value" style=${bal > 0 ? { color: 'var(--amber)' } : null}>${inr(Math.abs(bal))}</div></div>
        <div className="stat" style=${{ gridColumn: '1 / -1' }}><div className="stat-label">${t('Wages to pay now')}</div><div className="stat-value" style=${toPay > 0 ? { color: 'var(--amber)' } : null}>${inr(toPay)}</div></div>
      </div>
      ${per && html`<div className="muted" style=${{ margin: '4px 0' }}>${t('Balance and Wages to pay now are always up to today, not by period.')}</div>`}
      <div className="card-title" style=${{ margin: '12px 0 6px' }}>${t('Payments')}</div>
      ${d.pays.length === 0 ? html`<div className="empty">${t('No payments in this period.')}</div>` : html`<div className="list">
        ${d.pays.map((p) => html`<div className="list-item" key=${p.id}>
          <div className="card-row"><span className="amount">${t('Paid {amt}', { amt: inr(p.amount) })}</span><span className="muted">${fmtDate(p.createdAt)}</span></div>
          <div className="muted">${t('{from} – {to} · {days}', { from: fmtDate(p.from), to: fmtDate(p.to), days: dayText(p.days) })}</div>
          ${p.carry !== 0 && html`<div className="card-row"><span className="muted">${p.due !== p.total ? t('Due {amt}', { amt: inr(p.due) }) : ''}</span>
            <span className=${p.carry > 0 ? 'amount amount-warn' : 'amount'}>${p.carry > 0 ? t('Balance left {amt}', { amt: inr(p.carry) }) : t('Extra {amt}', { amt: inr(-p.carry) })}</span></div>`}
          <button className="btn btn-ghost btn-sm" style=${{ marginTop: 6 }} onClick=${() => undo(p)}>${t('Undo payment')}</button>
        </div>`)}</div>`}
      </div>`}
      ${tab === 'report' && html`<div className="tab-enter">
      ${filt}
      <div className="muted" style=${{ margin: '4px 0 8px' }}>${t('This report is only for {name}.', { name: emp.name })}</div>
      <${Rpt} title=${t('Employee report – {name}', { name: emp.name })} period=${periodLabel(f)} fileName=${'employee-' + emp.name} summary=${summary}>
        <div className="rpt-stats">
          <${Stat} l=${t('Days worked')} v=${String(d.rows.length)} />
          <${Stat} l=${t('Total earned')} v=${inr(d.earned)} />
          <${Stat} l=${t('Wages')} v=${inr(d.wages)} />
          <${Stat} l=${t('Allowances')} v=${inr(d.allow)} />
          <${Stat} l=${t('Overtime')} v=${inr(d.ot)} />
          <${Stat} l=${t('Paid so far')} v=${inr(d.paid)} />
          <${Stat} l=${balLabel} v=${inr(Math.abs(bal))} c=${bal > 0 ? C_AMBER : null} />
          <${Stat} l=${t('Wages to pay now')} v=${inr(toPay)} c=${toPay > 0 ? C_AMBER : null} />
        </div>
        ${d.bySite.length > 0 && html`<div className="rpt-h">${t('By site')}</div>
          <table className="table"><thead><tr><th>${t('Site')}</th><th className="num">${t('Days')}</th><th className="num">${t('Total')}</th></tr></thead>
            <tbody>${d.bySite.map((x) => html`<tr key=${x.key}><td>${x.label}</td><td className="num">${x.days}</td><td className="num">${inr(x.total)}</td></tr>`)}
              <tr className="total-row"><td>${t('Total')}</td><td className="num">${d.rows.length}</td><td className="num">${inr(d.earned)}</td></tr></tbody></table>`}
        ${d.rows.length > 0 && html`<div className="rpt-h">${t('Attendance history')}</div>
          <table className="table"><thead><tr><th>${t('Date')}</th><th>${t('Site')}</th><th className="num">${t('Total')}</th><th></th></tr></thead>
            <tbody>${d.rows.slice(0, REP_MAX).map(({ rec, a }) => html`<tr key=${rec.id}><td>${fmtDate(rec.date)}</td><td>${siteOf(rec)}</td><td className="num">${inr(a.total)}</td><td>${rec.payoutId ? t('Paid') : ''}</td></tr>`)}</tbody></table>
          ${d.rows.length > REP_MAX && html`<div className="rpt-note">${t('Latest {n} days shown.', { n: REP_MAX })}</div>`}`}
        ${d.pays.length > 0 && html`<div className="rpt-h">${t('Payments')}</div>
          <table className="table"><thead><tr><th>${t('Date')}</th><th className="num">${t('Paid')}</th><th className="num">${t('Balance')}</th></tr></thead>
            <tbody>${d.pays.map((p) => html`<tr key=${p.id}><td>${fmtDate(p.createdAt)}</td><td className="num">${inr(p.amount)}</td><td className="num">${p.carry === 0 ? '–' : p.carry > 0 ? inr(p.carry) : t('Extra {amt}', { amt: inr(-p.carry) })}</td></tr>`)}</tbody></table>`}
      <//>
      </div>`}
    </div>`;
  }

  function Staff({ seed }) {
    const { state, open, getF, setF, empMap, bals } = useCtx();
    const f = getF('staff');
    const unpaid = useWagesDue();
    const [sel, setSel] = useState(seed && seed.empId ? seed.empId : null);
    const [empTab, setEmpTab] = useState('overview');
    const seedN = seed ? seed.n : 0;
    useEffect(() => { if (seed && seed.n) { setF('empd', null); setEmpTab(seed.tab || 'overview'); setSel(seed.empId); } }, [seedN]);
    const pick = (id, tab) => { setF('empd', null); setEmpTab(tab || 'overview'); setSel(id); };
    const list = useMemo(() => {
      const q = f.q.trim().toLowerCase();
      const out = state.employees.filter((e) => {
        if (f.show === 'active' && !e.active) return false;
        if (f.show === 'inactive' && e.active) return false;
        if (q && e.name.toLowerCase().indexOf(q) < 0) return false;
        if (f.hasUnpaid && !((unpaid[e.id] || 0) > 0)) return false;
        return true;
      });
      out.sort((a, b) => (b.active ? 1 : 0) - (a.active ? 1 : 0) || (f.sort === 'unpaid' ? (unpaid[b.id] || 0) - (unpaid[a.id] || 0) : 0) || a.name.localeCompare(b.name));
      return out;
    }, [state.employees, unpaid, f]);
    const sm = useMemo(() => {
      let wages = 0, adv = 0;
      state.employees.forEach((e) => { wages += unpaid[e.id] || 0; if ((bals[e.id] || 0) < 0) adv += -bals[e.id]; });
      const td = todayStr(), w = new Set();
      state.attendance.forEach((a) => { if (a.date === td && empMap[a.employeeId]) w.add(a.employeeId); });
      return { wages: r2(wages), adv: r2(adv), today: w.size };
    }, [state.employees, state.attendance, unpaid, bals, empMap]);
    const emp = sel && empMap[sel];
    useBack(!!emp, () => setSel(null), 2);
    if (emp) return html`<${EmpDetail} key=${emp.id + ':' + empTab} emp=${emp} initTab=${empTab} onBack=${() => setSel(null)} />`;
    const nIn = state.employees.filter((e) => !e.active).length;
    const addEmp = () => open((close) => html`<${EmployeeForm} emp=${null} close=${close} />`);
    return html`<div className="tab-enter">
      <div className="row act-row" style=${{ marginBottom: 8 }}>
        <button className="btn btn-primary" style=${{ flex: 1 }} onClick=${addEmp}>${t('+ Add employee')}</button>
        <button className="btn btn-soft btn-with-ico" disabled=${state.employees.length === 0} onClick=${() => open((close) => html`<${PickSheet} title=${t('Employee report')} hint=${t('Choose an employee to see only their report.')} close=${close}
          items=${state.employees.slice().sort((a, b) => (b.active ? 1 : 0) - (a.active ? 1 : 0) || a.name.localeCompare(b.name)).map((e) => ({ id: e.id, label: e.name, sub: [e.role, e.active ? '' : t('Inactive')].filter(Boolean).join(' · ') }))}
          onPick=${(id) => pick(id, 'report')} />`)}>${UI.report}<span>${t('Report')}</span></button>
      </div>
      ${state.employees.length > 0 && html`<div className="stat-grid">
        <div className="stat"><div className="stat-label">${t('Total employees')}</div><div className="stat-value">${state.employees.length}</div></div>
        <div className="stat"><div className="stat-label">${t('Worked today')}</div><div className="stat-value">${sm.today}</div></div>
        <div className="stat"><div className="stat-label">${t('Active')}</div><div className="stat-value">${state.employees.length - nIn}</div></div>
        <div className="stat"><div className="stat-label">${t('Inactive')}</div><div className="stat-value">${nIn}</div></div>
        <div className="stat"><div className="stat-label">${t('Wages to pay')}</div><div className="stat-value" style=${sm.wages > 0 ? { color: 'var(--amber)' } : null}>${inr(sm.wages)}</div></div>
        <div className="stat"><div className="stat-label">${t('Advance given')}</div><div className="stat-value">${inr(sm.adv)}</div></div>
      </div>`}
      <${FilterBar} fkey="staff" show=${['q']} extras=${[
        { key: 'show', label: t('Status'), opts: [['active', t('Active ({n})', { n: state.employees.length - nIn })], ['inactive', t('Inactive ({n})', { n: nIn })], ['all', t('All ({n})', { n: state.employees.length })]] },
        { key: 'hasUnpaid', label: t('Has unpaid'), toggle: true },
        { key: 'sort', label: t('Sort'), opts: [['name', t('Name')], ['unpaid', t('Unpaid amount')]] }]} />
      ${state.employees.length > 0 && html`<div className="sec-label">${t('Your staff')}</div>`}
      ${state.employees.length === 0 ? html`<${EmptyAct} text=${t('No employees yet.')} label=${t('+ Add employee')} onClick=${addEmp} />` : list.length === 0 ? html`<${NoMatch} fkey="staff" />` : html`<div className="list">
        ${list.map((e) => html`<div className="card card-tap" key=${e.id} style=${{ cursor: 'pointer' }} role="button" tabIndex="0" onClick=${() => pick(e.id)}
          onKeyDown=${(ev) => { if (ev.key === 'Enter') pick(e.id); }}>
          <div className="card-row"><span className="card-title row-who"><span className="av-sm" aria-hidden="true">${(e.name || '?').trim().charAt(0).toUpperCase()}</span><span>${e.name}</span> ${!e.active && html`<span className="badge badge-normal">${t('Inactive')}</span>`}</span><span className="amount">${t('{amt} / day', { amt: inr(e.dailyWage) })}</span></div>
          ${(e.role || e.phone) && html`<div className="muted">${[e.role, e.phone].filter(Boolean).join(' · ')}</div>`}
          <div className="card-row"><span className="muted">${t('Unpaid')}</span><span className=${(unpaid[e.id] || 0) > 0 ? 'amount amount-warn' : 'amount'}>${inr(unpaid[e.id] || 0)}</span></div>
          ${(bals[e.id] || 0) !== 0 && html`<div className="muted">${balText(bals[e.id])}</div>`}
        </div>`)}</div>`}
    </div>`;
  }

  /* ---------- Pay ---------- */
  const dayText = (n) => (n === 1 ? t('1 day') : t('{n} days', { n }));
  /* amount dialog for one employee: full / partial / extra */
  function PayDialog({ g, note, other, siteIds, partial, close }) {
    const { open, update } = useCtx();
    const toPay = Math.max(0, g.due);
    const [amt, setAmt] = useState(partial ? '' : String(toPay));
    useEffect(() => { if (partial) { const el = document.getElementById('pay-amount'); if (el) el.focus(); } }, []);
    const [err, setErr] = useState('');
    const v = parseNum(amt);
    const ok = isFinite(v) && (v > 0 || (toPay === 0 && v === 0 && g.recs.length > 0));
    const left = ok ? r2(g.due - v) : null;
    const markPaid = (paid) => update((s) => {
      const pid = uid();
      const ids = new Set(g.recs.map((r) => r.id));
      const emp = s.employees.find((e) => e.id === g.emp.id);
      if (!emp) return s;
      const attendance = s.attendance.map((r) => {
        if (!ids.has(r.id)) return r;
        const am = {};
        r.allowanceIds.forEach((id) => { const d = emp.allowances.find((a) => a.id === id); if (d) am[id] = r.allowanceAmounts && r.allowanceAmounts[id] != null ? r.allowanceAmounts[id] : d.amount; });
        return { ...r, payoutId: pid, wage: emp.dailyWage, otRateUsed: effOt(emp), otAmountPaid: recordOt(r, emp), allowanceAmts: am };
      });
      const prev = balanceMap(s)[emp.id] || 0;
      const due = r2(g.total + prev);
      const td = todayStr();
      const payout = { id: pid, employeeId: emp.id, from: g.recs.length ? g.from : td, to: g.recs.length ? g.to : td, createdAt: td,
        siteIds: siteIds.slice(), filterNote: note, attendanceIds: g.recs.map((r) => r.id), days: g.recs.length, wages: g.wages, allowances: g.allowTotal, ot: g.ot,
        total: g.total, due, amount: paid, carry: r2(due - paid) };
      return { ...s, attendance, payouts: [...s.payouts, payout] };
    });
    const go = () => {
      if (!ok) return setErr(t('Enter an amount more than 0 (up to 1,000,000,000).'));
      const paid = r2(v), rest = r2(g.due - paid);
      askConfirm(open, { title: t('Mark as paid?'), label: t('Mark paid'), danger: false, onYes: () => { markPaid(paid); close(); },
        body: html`<div>${t('Pay {name} {amt}.', { name: g.emp.name, amt: inr(paid) })}
          <div className="muted">${rest > 0 ? t('{amt} will stay due to {name}.', { amt: inr(rest), name: g.emp.name })
            : rest < 0 ? t('{amt} extra will be kept as advance and deducted from the next payment.', { amt: inr(-rest) }) : t('This clears everything due.')}</div>
          ${g.recs.length > 0 && html`<div className="muted">${t('{days} · {from} – {to}', { days: dayText(g.recs.length), from: fmtDate(g.from), to: fmtDate(g.to) })}</div>`}
          <div className="muted">${t('Filters: {note}', { note })}</div>
          ${other > 0 && html`<div className="muted">${other === 1 ? t('1 other unpaid day stays unpaid.') : t('{n} other unpaid days stay unpaid.', { n: other })}</div>`}
          <div className="muted">${t('This only records the payment here; it does not transfer money.')}</div></div>` });
    };
    return html`<${Modal} title=${t('Mark as paid?')} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Cancel')}</button><button className="btn btn-primary" onClick=${go}>${t('Mark paid')}</button>`}>
      <div className="card-title">${g.emp.name}</div>
      <div className="card-row"><span className="muted">${t('Wages for the period')}</span><span className="amount">${inr(g.total)}</span></div>
      ${g.bal !== 0 && html`<div className="card-row"><span className="muted">${g.bal > 0 ? t('Previous balance owed') : t('Previous advance')}</span><span className="amount">${g.bal > 0 ? inr(g.bal) : '-' + inr(-g.bal)}</span></div>`}
      <div className="card-row"><span className="muted">${t('Total due')}</span><strong className="amount">${inr(toPay)}</strong></div>
      ${g.due < 0 && html`<div className="muted">${t('Advance left after these days: {amt}', { amt: inr(-g.due) })}</div>`}
      <${Field} label=${t('Amount paying now (₹)')}>
        <input className="input" id="pay-amount" type="text" inputMode="decimal" maxLength="14" value=${amt} onChange=${(e) => { setAmt(e.target.value); setErr(''); }} />
      <//>
      <div className="chips" style=${{ marginBottom: 8 }}>
        <button className=${ok && r2(v) === toPay ? 'chip on' : 'chip'} onClick=${() => { setAmt(String(toPay)); setErr(''); }}>${t('Full')}</button>
        <button className="chip" onClick=${() => { setAmt(''); setErr(''); const el = document.getElementById('pay-amount'); if (el) el.focus(); }}>${t('Partial')}</button>
      </div>
      ${ok && html`<div className=${left > 0 ? 'amount amount-warn' : 'amount'} style=${{ marginBottom: 8 }}>${left > 0 ? t('Balance {amt} will stay due', { amt: inr(left) })
        : left < 0 ? t('Extra {amt} will be deducted from next pay', { amt: inr(-left) }) : t('Fully paid')}</div>`}
      <${ErrText} msg=${err} />
      ${g.recs.length > 0 && html`<div className="muted">${t('{days} · {from} – {to}', { days: dayText(g.recs.length), from: fmtDate(g.from), to: fmtDate(g.to) })}</div>`}
    <//>`;
  }

  /* Home: pay any employee (active or inactive). Builds the same group the Pay tab uses (all unpaid days), then reuses PayDialog. */
  function PayEmpSheet({ close }) {
    const { state, calc, open, empMap, bals } = useCtx();
    const due = useWagesDue();
    const [id, setId] = useState('');
    const emps = useMemo(() => state.employees.slice().sort((a, b) => (b.active ? 1 : 0) - (a.active ? 1 : 0) || a.name.localeCompare(b.name)), [state.employees]);
    const emp = id ? empMap[id] : null;
    const grp = useMemo(() => {
      if (!emp) return null;
      const g = { emp, recs: [], wages: 0, allow: {}, allowTotal: 0, ot: 0, otHours: 0, otFixed: 0, nHrs: 0, nAmt: 0, total: 0, from: todayStr(), to: todayStr() };
      state.attendance.forEach((rec) => {
        if (rec.payoutId || rec.employeeId !== emp.id) return;
        const a = calc(rec);
        if (!g.recs.length || rec.date < g.from) g.from = rec.date;
        if (!g.recs.length || rec.date > g.to) g.to = rec.date;
        g.recs.push(rec); g.wages += a.wage; g.ot += a.ot; if (rec.otMode === 'amount') { g.nAmt++; g.otFixed += rec.otAmount || 0; } else { g.nHrs++; g.otHours += rec.otHours || 0; }
        a.allow.forEach((x) => { g.allow[x.label] = r2((g.allow[x.label] || 0) + x.amount); g.allowTotal += x.amount; });
      });
      g.bal = bals[emp.id] || 0;
      g.wages = r2(g.wages); g.ot = r2(g.ot); g.allowTotal = r2(g.allowTotal); g.otHours = r2(g.otHours); g.otFixed = r2(g.otFixed);
      g.total = r2(g.wages + g.allowTotal + g.ot);
      g.due = r2(g.total + g.bal);
      return g;
    }, [emp, state.attendance, calc, bals]);
    const owed = emp ? due[emp.id] || 0 : 0;
    const adv = emp && (bals[emp.id] || 0) < 0 ? -bals[emp.id] : 0;
    const go = () => { if (!grp) return; close(); open((c) => html`<${PayDialog} g=${grp} note=${t('All unpaid days')} other=${0} siteIds=${[]} close=${c} />`); };
    return html`<${Modal} sheet=${true} title=${t('Pay employee')} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Cancel')}</button><button className="btn btn-primary" id="payemp-next" disabled=${!emp} onClick=${go}>${t('Next')}</button>`}>
      ${state.employees.length === 0 ? html`<div className="empty">${t('No employees yet.')}</div>` : html`<${Field} label=${t('Employee')}>
        <select className="select" id="payemp-pick" value=${id} onChange=${(e) => setId(e.target.value)}>
          <option value="">${t('Select employee')}</option>
          ${emps.map((e) => html`<option key=${e.id} value=${e.id}>${e.name}${e.active ? '' : ' (' + t('Inactive') + ')'}</option>`)}
        </select><//>`}
      ${emp && html`<div className="card" style=${{ marginBottom: 8 }}>
        ${owed > 0 ? html`<div className="card-row"><span className="muted">${t('Still to pay')}</span><strong className="amount amount-warn">${inr(owed)}</strong></div>
            <div className="muted">${grp.recs.length > 0 ? dayText(grp.recs.length) + ' · ' + inr(grp.total) : ''}${grp.bal > 0 ? (grp.recs.length > 0 ? ' · ' : '') + t('Balance owed {amt}', { amt: inr(grp.bal) }) : ''}</div>`
          : html`<div className="card-row"><span className="muted">${t('Nothing due to {name}', { name: emp.name })}</span></div>`}
        ${adv > 0 && html`<div className="card-row"><span className="muted">${t('Advance already given')}</span><span className="amount">${inr(adv)}</span></div>`}
        ${owed === 0 && html`<div className="muted">${t('Anything you pay now will be kept as advance.')}</div>`}
      </div>`}
    <//>`;
  }

  /* ---------- Pay: To pay + Payment history ---------- */
  const payAmt = (p) => num0(p.amount != null ? p.amount : p.total);
  const phMonth = (k) => MONTHS[curLang === 'ml' ? 'ml' : 'en'][parseInt(k.slice(5, 7), 10) - 1] + ' ' + k.slice(0, 4);
  const rangeText = (r) => (r.from && r.to ? fmtDate(r.from) + ' – ' + fmtDate(r.to) : t('All dates'));
  const PH_TYPES = [['all', 'All'], ['wage', 'Wages'], ['sup', 'Suppliers'], ['recv', 'Received']];
  const PH_LABEL = { wage: () => t('Wages'), sup: () => t('Supplier'), recv: () => t('Received') };
  const PH_ICON = { wage: 'user', sup: 'store', recv: 'mIn' };

  /* does a wage payout belong to the chosen sites? (same rule the old history used) */
  function payoutSiteOk(p, f, siteSet, byPayout) {
    if (!f.siteIds.length) return true;
    const recs = byPayout[p.id];
    return recs && recs.length ? recs.some((x) => siteOk(x, f, siteSet)) : (p.siteIds || []).some((id) => f.siteIds.includes(id));
  }
  function payoutsBySite(state, f) {
    const m = {};
    if (f.siteIds.length) state.attendance.forEach((x) => { if (x.payoutId) (m[x.payoutId] || (m[x.payoutId] = [])).push(x); });
    return m;
  }

  /* every money payment in one list: wage payouts, supplier payments, payments received from clients. Newest first. */
  function histRows(state, f, empMap) {
    const r = periodRange(f);
    const inR = (d) => (!r.from || d >= r.from) && (!r.to || d <= r.to);
    const siteSet = new Set(state.sites.map((x) => x.id));
    const siteName = Object.create(null); state.sites.forEach((s) => { siteName[s.id] = s.name; });
    const dn = supDisplay(state);
    const q = (f.q || '').trim().toLowerCase();
    const type = f.type || 'all';
    const hasEmp = f.empIds.length > 0, hasSite = f.siteIds.length > 0, sk = f.supKeys || [], hasSup = sk.length > 0;
    const byPayout = payoutsBySite(state, f);
    const rows = [];
    let ord = 0;
    const qOk = (...parts) => !q || parts.some((x) => String(x == null ? '' : x).toLowerCase().indexOf(q) >= 0);
    if ((type === 'all' || type === 'wage') && !hasSup) {
      state.payouts.forEach((p) => {
        ord++;
        if (!inR(p.createdAt)) return;
        if (hasEmp && !f.empIds.includes(p.employeeId)) return;
        if (!payoutSiteOk(p, f, siteSet, byPayout)) return;
        const emp = empMap[p.employeeId];
        const name = emp ? emp.name : t('Unknown');
        const amount = payAmt(p);
        if (!qOk(name, amount, inr(amount))) return;
        rows.push({ id: 'w' + p.id, kind: 'wage', date: p.createdAt, amount, name, p, emp, ord });
      });
    }
    if ((type === 'all' || type === 'sup') && !hasEmp && !hasSite) {
      (state.supplierPayments || []).forEach((p) => {
        ord++;
        if (!inR(p.date)) return;
        if (hasSup && !sk.includes(supKey(p.supplier))) return;
        const name = dn[supKey(p.supplier)] || String(p.supplier);
        const amount = num0(p.amount);
        if (!qOk(name, p.note, amount, inr(amount))) return;
        rows.push({ id: 's' + p.id, kind: 'sup', date: p.date, amount, name, p, ord });
      });
    }
    if ((type === 'all' || type === 'recv') && !hasEmp && !hasSup) {
      state.siteReceipts.forEach((x) => {
        ord++;
        if (!inR(x.date)) return;
        if (hasSite && !siteOk(x, f, siteSet)) return;
        const name = (x.siteId && siteName[x.siteId]) || t('No site');
        const amount = num0(x.amount);
        if (!qOk(name, x.note, amount, inr(amount))) return;
        rows.push({ id: 'r' + x.id, kind: 'recv', date: x.date, amount, name, p: x, ord });
      });
    }
    rows.sort((a, b) => b.date.localeCompare(a.date) || b.ord - a.ord);
    const sum = (k) => r2(rows.reduce((s, x) => (x.kind === k ? s + x.amount : s), 0));
    const wages = sum('wage'), sups = sum('sup'), recv = sum('recv');
    return { rows, wages, sups, recv, net: r2(recv - wages - sups) };
  }
  function histFilterText(f, state) {
    const base = filterSummary({ ...f, status: 'all' }, state, false, true);
    const ty = (f.type || 'all') !== 'all' ? [t('Type: {v}', { v: PH_LABEL[f.type]() })] : [];
    return ty.concat(base).join(' · ');
  }
  const rowSign = (x) => (x.kind === 'recv' ? '+' : '−') + inr(x.amount);

  /* receipt-style text for one payment */
  function receiptText(state, x, empMap) {
    const lines = [];
    if (x.kind === 'wage') {
      const p = x.p;
      lines.push(t('SitePay – Payment receipt'), t('Employee: {name}', { name: x.name }), t('Paid on: {date}', { date: fmtDate(p.createdAt) }),
        t('Period: {from} – {to} ({days})', { from: fmtDate(p.from), to: fmtDate(p.to), days: dayText(p.days) }));
      if (p.due !== p.total) lines.push(t('Wages for the period: {amt}', { amt: inr(p.total) }));
      lines.push(t('Total due: {amt}', { amt: inr(p.due != null ? p.due : p.total) }), t('Amount paid: {amt}', { amt: inr(x.amount) }));
      lines.push(p.carry > 0 ? t('Balance left: {amt}', { amt: inr(p.carry) }) : p.carry < 0 ? t('Extra paid (advance): {amt}', { amt: inr(-p.carry) }) : t('Fully paid'));
    } else if (x.kind === 'sup') {
      lines.push(t('SitePay – Payment receipt'), t('Supplier: {name}', { name: x.name }), t('Paid on: {date}', { date: fmtDate(x.date) }), t('Amount paid: {amt}', { amt: inr(x.amount) }));
      if (x.p.note) lines.push(t('Note: {note}', { note: x.p.note }));
    } else {
      lines.push(t('SitePay – Payment received'), t('Site: {name}', { name: x.name }), t('Received on: {date}', { date: fmtDate(x.date) }), t('Amount received: {amt}', { amt: inr(x.amount) }));
      if (x.p.note) lines.push(t('Note: {note}', { note: x.p.note }));
    }
    return lines.join('\n');
  }
  function useCopyText() {
    const { toast, open } = useCtx();
    return async (text) => {
      try { await navigator.clipboard.writeText(text); toast(t('Copied')); }
      catch (e) {
        open((c) => html`<${Modal} title=${t('Copy text')} onClose=${c}
          actions=${html`<button className="btn btn-primary" onClick=${c}>${t('Close')}</button>`}>
          <textarea className="textarea" readOnly=${true} value=${text} onFocus=${(ev) => ev.target.select()} /><//>`);
      }
    };
  }

  /* clean white receipt of one payment: kept off-screen inside the sheet and turned into the PDF (always white, even in dark mode) */
  function PayReceipt({ x, rref }) {
    const { state } = useCtx();
    const p = x.p;
    const row = (l, v, cls) => html`<tr><td className="rcpt-k">${l}</td><td className=${'rcpt-v ' + (cls || '')}>${v}</td></tr>`;
    const typ = x.kind === 'wage' ? t('Wages paid') : x.kind === 'sup' ? t('Suppliers paid') : t('Received') + ' · ' + (rcKind(p) === 'extra' ? t('Extra work') : t('Contract'));
    const party = x.kind === 'wage' ? t('Employee') : x.kind === 'sup' ? t('Supplier') : t('Site');
    const sup = x.kind === 'sup' ? supplierLedger(state).find((y) => y.key === supKey(p.supplier)) : null;
    const date = x.kind === 'wage' ? p.createdAt : x.date;
    return html`<div className="rpt rcpt" ref=${rref}>
      <div className="rcpt-brand">SitePay</div>
      <div className="rpt-title">${t('Payment receipt')}</div>
      <div className="rcpt-amt">${inr(x.amount)}</div>
      <div className="rcpt-amt-l">${x.kind === 'recv' ? t('Amount received') : t('Amount paid')}</div>
      <table className="rcpt-tab"><tbody>
        ${row(t('Date'), fmtDate(date))}
        ${row(t('Type'), typ)}
        ${row(party, x.name)}
        ${x.kind === 'wage' && row(t('Period'), fmtDate(p.from) + ' – ' + fmtDate(p.to) + ' (' + dayText(p.days) + ')')}
        ${x.kind === 'wage' && p.due !== p.total && row(t('Wages for the period'), inr(p.total))}
        ${x.kind === 'wage' && row(t('Total due'), inr(p.due != null ? p.due : p.total))}
        ${x.kind === 'wage' && row(p.carry > 0 ? t('Balance left') : p.carry < 0 ? t('Extra paid (advance)') : t('Balance'), p.carry === 0 ? t('Fully paid') : inr(Math.abs(p.carry)), p.carry > 0 ? 'rcpt-warn' : '')}
        ${sup && row(sup.still > 0 ? t('Still to pay now') : sup.advance > 0 ? t('Advance paid') : t('Balance'), sup.still > 0 ? inr(sup.still) : sup.advance > 0 ? inr(sup.advance) : t('Settled ✓'), sup.still > 0 ? 'rcpt-warn' : '')}
        ${p.note && row(t('Note'), p.note)}
      </tbody></table>
      <div className="rcpt-foot">${t('Generated by SitePay')} · ${fmtDate(todayStr())}</div>
    </div>`;
  }

  /* detail sheet of one history row: figures, share, open the related page, undo (wages) */
  function PayRowSheet({ x, close }) {
    const { state, update, open, empMap, goEmp, goSite, calc } = useCtx();
    const rcRef = useRef(null);
    const text = receiptText(state, x, empMap);
    const go = (fn) => () => { close(); fn(); };
    const p = x.p;
    const days = x.kind === 'wage' ? state.attendance.filter((r) => r.payoutId === p.id).sort((a, b) => a.date.localeCompare(b.date)) : [];
    const line = (l, v, cls) => html`<div className="card-row"><span className="muted">${l}</span><span className=${cls || 'amount'}>${v}</span></div>`;
    const sk = x.kind === 'sup' ? supKey(p.supplier) : '';
    const openSup = () => open((c) => html`<${SupplierDetail} k=${sk} f=${defaultF('rpt')} r=${{ from: null, to: null }} siteSet=${new Set(state.sites.map((s) => s.id))} close=${c} />`);
    return html`<${Modal} sheet=${true} title=${x.name} onClose=${close} actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Close')}</button>`}>
      <div className=${'ph-detail ph-d-' + x.kind}>
        <span className=${'badge ph-b ph-b-' + x.kind}>${PH_LABEL[x.kind]()}</span>
        <div className=${'ph-big ph-amt-' + x.kind}>${rowSign(x)}</div>
        ${line(x.kind === 'recv' ? t('Received on') : t('Paid on'), fmtDate(x.date), 'muted')}
        ${x.kind === 'wage' && html`<div>
          ${line(t('Period'), fmtDate(p.from) + ' – ' + fmtDate(p.to), 'muted')}
          ${line(t('Days'), dayText(p.days), 'muted')}
          ${p.due !== p.total && line(t('Wages for the period'), inr(p.total))}
          ${line(t('Total due'), inr(p.due != null ? p.due : p.total))}
          ${line(t('Paid'), inr(x.amount))}
          ${p.carry !== 0 && line(p.carry > 0 ? t('Balance left') : t('Extra paid (advance)'), inr(Math.abs(p.carry)), p.carry > 0 ? 'amount amount-warn' : 'amount')}
          ${p.filterNote && html`<div className="muted">${p.filterNote}</div>`}
          ${days.length > 0 && html`<div className="ph-days">${days.map((r) => html`<div className="card-row" key=${r.id}><span>${fmtDate(r.date)}</span><span className="amount">${inr(calc(r).total)}</span></div>`)}</div>`}
        </div>`}
        ${x.kind === 'recv' && html`<div>${line(t('Site'), x.name, 'muted')}${line(t('Type'), rcKind(p) === 'extra' ? t('Extra work') : t('Contract'), 'muted')}</div>`}
        ${p.note && html`<div className="muted">${p.note}</div>`}
      </div>
      <div className="sec-label" style=${{ margin: '12px 0 6px' }}>${t('Share')}</div>
      <${ShareBar} elRef=${rcRef} text=${text} fileName=${'receipt-' + x.name} />
      <div className="rcpt-off" aria-hidden="true"><${PayReceipt} x=${x} rref=${rcRef} /></div>
      <div className="menu-list" style=${{ marginTop: 12 }}>
        ${x.kind === 'wage' && x.emp && html`<button className="menu-row" onClick=${go(() => goEmp(x.emp.id, 'payments'))}><span className="menu-ico">${bico('user')}</span><span className="menu-txt">${t('Open employee payments')}</span></button>`}
        ${x.kind === 'sup' && html`<button className="menu-row" onClick=${go(openSup)}><span className="menu-ico">${bico('store')}</span><span className="menu-txt">${t('Open supplier ledger')}</span></button>`}
        ${x.kind === 'recv' && p.siteId && state.sites.some((s) => s.id === p.siteId) && html`<button className="menu-row" onClick=${go(() => goSite(p.siteId))}><span className="menu-ico">${bico('home')}</span><span className="menu-txt">${t('Open site')}</span></button>`}
        ${x.kind === 'wage' && html`<button className="menu-row menu-danger" onClick=${go(() => undoPayout({ open, update, empMap }, p, null))}><span className="menu-ico">${bico('undo')}</span><span className="menu-txt">${t('Undo payment')}</span></button>`}
      </div>
    <//>`;
  }

  function PayRow({ x }) {
    const { open } = useCtx();
    const p = x.p;
    const sub = x.kind === 'wage' ? [t('{from} – {to}', { from: fmtDate(p.from), to: fmtDate(p.to) }), dayText(p.days)]
      : [x.kind === 'recv' ? (rcKind(p) === 'extra' ? t('Extra work') : t('Contract')) : '', p.note || ''];
    return html`<button className=${'ph-row ph-r-' + x.kind} onClick=${() => open((c) => html`<${PayRowSheet} x=${x} close=${c} />`)}>
      <span className=${'ph-ico ph-i-' + x.kind}>${bico(PH_ICON[x.kind], 'sm')}</span>
      <span className="ph-main">
        <span className="ph-name">${x.name}</span>
        <span className="ph-sub"><span className=${'badge ph-b ph-b-' + x.kind}>${PH_LABEL[x.kind]()}</span><span>${fmtDate(x.date)}</span></span>
        ${sub.filter(Boolean).length > 0 && html`<span className="ph-sub2">${sub.filter(Boolean).join(' · ')}</span>`}
        ${x.kind === 'wage' && p.carry !== 0 && html`<span className=${p.carry > 0 ? 'ph-sub2 ph-warn' : 'ph-sub2'}>${p.carry > 0 ? t('Balance left {amt}', { amt: inr(p.carry) }) : t('Extra {amt}', { amt: inr(-p.carry) })}</span>`}
      </span>
      <span className=${'ph-amt ph-amt-' + x.kind}>${rowSign(x)}</span>
    </button>`;
  }

  /* the printable / shareable report of the filtered history */
  function PayHistReport({ h, f, onBack }) {
    const { state } = useCtx();
    useBack(true, onBack, 2.5);
    const [by, setBy] = useState('type');
    const ref = useRef(null);
    const ft = histFilterText(f, state);
    const per = rangeText(periodRange(f));
    const MAXL = 60;
    const lineOf = (x) => fmtDate(x.date) + ' · ' + PH_LABEL[x.kind]() + ' · ' + x.name + ' · ' + rowSign(x);
    const text = [t('SitePay – Payment history'), per, ft, t('Generated {date}', { date: fmtDate(todayStr()) }), '',
      t('Wages paid {amt}', { amt: inr(h.wages) }), t('Suppliers paid {amt}', { amt: inr(h.sups) }), t('Received {amt}', { amt: inr(h.recv) }), t('Net {amt}', { amt: inr(h.net) }), '']
      .concat(h.rows.slice(0, MAXL).map(lineOf)).concat(h.rows.length > MAXL ? [t('+ {n} more (see the PDF)', { n: h.rows.length - MAXL })] : []).join('\n');
    const bal = (p) => (p.carry > 0 ? t('Left {amt}', { amt: inr(p.carry) }) : p.carry < 0 ? t('Extra {amt}', { amt: inr(-p.carry) }) : '—');
    const kinds = ['wage', 'sup', 'recv'].filter((k) => h.rows.some((x) => x.kind === k));
    const tot = { wage: h.wages, sup: h.sups, recv: h.recv };
    const detail = (x) => (x.kind === 'wage' ? t('{from} – {to}', { from: fmtDate(x.p.from), to: fmtDate(x.p.to) }) + ' · ' + dayText(x.p.days) : x.p.note || '');
    const byDate = useMemo(() => { const m = []; h.rows.forEach((x) => { const l = m[m.length - 1]; if (l && l.date === x.date) l.rows.push(x); else m.push({ date: x.date, rows: [x] }); }); return m; }, [h]);
    return html`<div className="tab-enter">
      <div className="row" style=${{ marginBottom: 8 }}>
        <button className="btn btn-ghost btn-sm" onClick=${onBack}>${'‹ ' + t('Back')}</button>
        <span className="spacer"></span>
        <span className="muted">${t('{n} payments', { n: h.rows.length })}</span>
      </div>
      <div className="seg-tabs cal-switch" role="tablist" aria-label=${t('Group report')}>
        ${[['type', t('By type')], ['date', t('By date')]].map(([k, l]) => html`<button key=${k} role="tab" aria-selected=${by === k} className=${by === k ? 'chip on' : 'chip'} onClick=${() => setBy(k)}>${l}</button>`)}
      </div>
      <div className="rpt-wrap"><div className="rpt" ref=${ref}>
        <div className="rpt-title">${t('Payment history')}</div>
        <div className="rpt-sub">${per}</div>
        <div className="rpt-sub rpt-filters">${ft}</div>
        <div className="rpt-sub">${t('Generated {date}', { date: fmtDate(todayStr()) })}</div>
        <div className="rpt-stats">
          <${Stat} l=${t('Wages paid')} v=${inr(h.wages)} c=${C_AMBER} />
          <${Stat} l=${t('Suppliers paid')} v=${inr(h.sups)} c=${C_AMBER} />
          <${Stat} l=${t('Received')} v=${inr(h.recv)} c=${C_GREEN} />
          <${Stat} l=${t('Net (received − paid)')} v=${inr(h.net)} c=${h.net >= 0 ? C_GREEN : C_RED} />
        </div>
        ${h.rows.length === 0 ? html`<div className="rpt-note">${t('No payments for these filters.')}</div>`
          : by === 'type' ? kinds.map((k) => html`<div key=${k}>
              <div className="rpt-h">${k === 'wage' ? t('Wages paid') : k === 'sup' ? t('Suppliers paid') : t('Received')}</div>
              <table className="table"><thead><tr><th>${t('Date')}</th><th>${k === 'wage' ? t('Employee') : k === 'sup' ? t('Supplier') : t('Site')}</th>${k === 'wage' && html`<th className="num">${t('Balance')}</th>`}<th className="num">${t('Amount')}</th></tr></thead>
                <tbody>${h.rows.filter((x) => x.kind === k).map((x) => html`<tr key=${x.id}><td>${fmtDate(x.date)}</td><td>${x.name}${detail(x) && html`<div className="rpt-cell-sub">${detail(x)}</div>`}</td>${k === 'wage' && html`<td className="num">${bal(x.p)}</td>`}<td className="num">${inr(x.amount)}</td></tr>`)}
                  <tr className="total-row"><td>${t('Total')}</td><td></td>${k === 'wage' && html`<td></td>`}<td className="num">${inr(tot[k])}</td></tr></tbody></table></div>`)
          : html`<table className="table"><thead><tr><th>${t('Date')}</th><th>${t('Payment')}</th><th className="num">${t('Amount')}</th></tr></thead>
              <tbody>${byDate.map((g) => g.rows.map((x, i) => html`<tr key=${x.id}><td>${i === 0 ? fmtDate(g.date) : ''}</td><td><b>${x.name}</b> · ${PH_LABEL[x.kind]()}${detail(x) && html`<div className="rpt-cell-sub">${detail(x)}${x.kind === 'wage' && x.p.carry !== 0 ? ' · ' + bal(x.p) : ''}</div>`}</td><td className="num" style=${{ color: x.kind === 'recv' ? C_GREEN : C_AMBER, fontWeight: 700 }}>${rowSign(x)}</td></tr>`))}</tbody></table>`}
      </div></div>
      <${ShareBar} elRef=${ref} text=${text} fileName="payment-history" />
    </div>`;
  }

  function PayHistory() {
    const { state, getF, setF, empMap } = useCtx();
    const f = getF('phist');
    const [rep, setRep] = useState(false);
    const [lim, setLim] = useState(40);
    useEffect(() => { setLim(40); }, [f]);
    const h = useMemo(() => histRows(state, f, empMap), [state.payouts, state.supplierPayments, state.siteReceipts, state.attendance, state.sites, state.employees, empMap, f]);
    const total = state.payouts.length + (state.supplierPayments || []).length + state.siteReceipts.length;
    if (rep) return html`<${PayHistReport} h=${h} f=${f} onBack=${() => setRep(false)} />`;
    const groups = [];
    h.rows.slice(0, lim).forEach((x) => { const k = x.date.slice(0, 7); const g = groups[groups.length - 1]; if (g && g.k === k) g.rows.push(x); else groups.push({ k, rows: [x] }); });
    const narrowed = f.empIds.length > 0 || f.siteIds.length > 0 || (f.supKeys || []).length > 0;
    const net = (h.net < 0 ? '−' : '') + inr(Math.abs(h.net));
    return html`<div className="tab-enter">
      ${total === 0 ? html`<div className="empty">${t('No payments yet. Wages, supplier payments and money received will show here.')}</div>` : html`<div>
        <div className="ph-tiles">
          <div className="ph-tile ph-t-out"><span>${t('Wages paid')}</span><b>${inr(h.wages)}</b></div>
          <div className="ph-tile ph-t-out"><span>${t('Suppliers paid')}</span><b>${inr(h.sups)}</b></div>
          <div className="ph-tile ph-t-in"><span>${t('Received')}</span><b>${inr(h.recv)}</b></div>
          <div className=${'ph-tile ' + (h.net >= 0 ? 'ph-t-in' : 'ph-t-out')}><span>${t('Net (received − paid)')}</span><b>${net}</b></div>
        </div>
        <div className="ph-types" role="tablist" aria-label=${t('Payment type')}>
          ${PH_TYPES.map(([k, l]) => html`<button key=${k} role="tab" aria-selected=${(f.type || 'all') === k} className=${(f.type || 'all') === k ? 'chip on ph-ty-' + k : 'chip ph-ty-' + k} onClick=${() => setF('phist', { type: k })}>${t(l)}</button>`)}
        </div>
        <${FilterBar} fkey="phist" show=${['period', 'site', 'staff', 'supplier', 'q']} />
        ${narrowed && html`<div className="muted" style=${{ margin: '0 0 6px' }}>${t('Staff, supplier and site filters hide the payment types they do not apply to.')}</div>`}
        <div className="row" style=${{ margin: '4px 0 8px', justifyContent: 'space-between' }}>
          <span className="muted">${t('Showing {n} of {total}', { n: h.rows.length, total })}</span>
          <button className="btn btn-outline btn-sm" onClick=${() => setRep(true)}>${bico('doc')}${t('Report & share')}</button>
        </div>
        ${h.rows.length === 0 ? html`<${NoMatch} fkey="phist" />` : html`<div className="ph-list">
          ${groups.map((g) => html`<div key=${g.k} className="ph-group">
            <div className="ph-month"><span>${phMonth(g.k)}</span></div>
            ${g.rows.map((x) => html`<${PayRow} key=${x.id} x=${x} />`)}</div>`)}
          ${h.rows.length > lim && html`<button className="btn btn-ghost btn-block" onClick=${() => setLim(lim + 40)}>${t('Show more')}</button>`}
        </div>`}
      </div>`}
    </div>`;
  }

  /* one employee card in To pay */
  function PayCard({ g, note, other, siteIds, paidIn, compact }) {
    const { open } = useCtx();
    const [det, setDet] = useState(false);
    const labels = Object.keys(g.allow);
    const toPay = Math.max(0, g.due);
    const dlg = (partial) => open((close) => html`<${PayDialog} g=${g} note=${note} other=${other} siteIds=${siteIds} partial=${partial} close=${close} />`);
    const badges = [];
    if (g.due <= 0) badges.push(['ok', t('Nothing due')]);
    else if (g.bal > 0) badges.push(['warn', t('Partly paid')]);
    else badges.push(['warn', t('Unpaid')]);
    if (g.bal < 0) badges.push(['adv', t('Advance {amt}', { amt: inr(-g.bal) })]);
    if (!g.emp.active) badges.push(['', t('Inactive')]);
    return html`<div className=${'pc' + (toPay > 0 ? ' pc-due' : ' pc-done')}>
      <div className="pc-head">
        <span className="emp-avatar" aria-hidden="true">${(g.emp.name || '?').trim().charAt(0).toUpperCase()}</span>
        <div className="pc-who"><div className="pc-name">${g.emp.name}</div>
          <div className="pc-badges">${badges.map(([c, l]) => html`<span key=${l} className=${'badge pc-b pc-b-' + (c || 'n')}>${l}</span>`)}</div></div>
        <div className="pc-due-box"><div className="pc-due-l">${toPay > 0 ? t('To pay') : t('Nothing due')}</div><div className="pc-due-v">${inr(toPay)}</div></div>
      </div>
      <div className="pc-stats">
        <div><span>${t('Days worked')}</span><b>${g.recs.length}</b></div>
        <div><span>${t('Earned')}</span><b>${inr(g.total)}</b></div>
        <div><span>${t('Paid this period')}</span><b>${inr(paidIn)}</b></div>
        <div><span>${g.bal < 0 ? t('Advance carried') : t('Balance carried')}</span><b>${inr(Math.abs(g.bal))}</b></div>
      </div>
      <div className="pc-actions">
        ${toPay > 0 ? html`<button className="btn btn-primary pc-pay" onClick=${() => dlg(false)}>${bico('wallet')}${t('Pay {amt}', { amt: inr(toPay) })}</button>
          <button className="btn btn-soft pc-part" onClick=${() => dlg(true)}>${t('Pay part…')}</button>`
          : g.recs.length > 0 ? html`<button className="btn btn-soft pc-pay" onClick=${() => dlg(false)}>${bico('check')}${t('Mark paid')}</button>` : null}
      </div>
      <button className="pc-toggle" aria-expanded=${det} onClick=${() => setDet(!det)}>${det ? t('Hide breakdown') : t('Show breakdown')}<span className=${det ? 'pc-chev up' : 'pc-chev'}>${bico('chevD', 'sm')}</span></button>
      ${det && html`<div className="table-wrap"><table className="table"><tbody>
        <tr><td>${t('Days')}</td><td className="num">${g.recs.length}</td></tr>
        <tr><td>${t('Wages')}</td><td className="num">${inr(g.wages)}</td></tr>
        <tr><td>${t('Allowances')}</td><td className="num">${labels.length === 0 ? inr(0) : labels.length === 1 ? inr(g.allowTotal)
          : labels.map((l) => html`<div key=${l}>${alLabel(l)}: ${inr(g.allow[l])}</div>`)}</td></tr>
        <tr><td>${g.nAmt === 0 ? t('OT ({h} h)', { h: g.otHours }) : g.nHrs === 0 ? t('OT (fixed amounts)') : t('OT ({h} h + {amt} fixed)', { h: g.otHours, amt: inr(g.otFixed) })}</td><td className="num">${inr(g.ot)}</td></tr>
        <tr className="total-row"><td>${t('Total')}</td><td className="num">${inr(g.total)}</td></tr>
        ${g.bal !== 0 && html`<tr><td>${g.bal > 0 ? t('Previous balance owed') : t('Previous advance')}</td><td className="num">${g.bal > 0 ? inr(g.bal) : '-' + inr(-g.bal)}</td></tr>
          <tr className="total-row"><td>${t('Total due')}</td><td className="num">${inr(toPay)}</td></tr>`}
      </tbody></table></div>`}
      ${g.due < 0 && html`<div className="muted">${t('Advance left after these days: {amt}', { amt: inr(-g.due) })}</div>`}
    </div>`;
  }

  /* undo one payment: its days become unpaid again (shared by Pay history and the employee page) */
  function undoPayout({ open, update, empMap }, p, after) {
    const nm = empMap[p.employeeId] ? empMap[p.employeeId].name : t('this employee');
    askConfirm(open, { title: t('Undo payment?'), label: t('Undo payment'), danger: true,
      body: html`<div>${t('The payment of {amt} to {name} ({from} – {to}, {days}) will be removed from history.', { amt: inr(p.amount), name: nm, from: fmtDate(p.from), to: fmtDate(p.to), days: dayText(p.days) })}
        <div className="muted">${t("Those days become unpaid again and show in Pay. Wages are recalculated from the employee's current rates. If you really paid cash, it is not returned by this app.")}</div>
        ${p.carry !== 0 && html`<div className="muted">${t('The balance of {name} goes back to what it was before this payment.', { name: nm })}</div>`}</div>`,
      onYes: () => { update((s) => ({ ...s, payouts: s.payouts.filter((x) => x.id !== p.id),
        attendance: s.attendance.map((r) => (r.payoutId === p.id ? { ...r, payoutId: null, wage: null, otRateUsed: null, otAmountPaid: null, allowanceAmts: {} } : r)) })); if (after) after(); } });
  }

  function PayPeriodPills({ fkey }) {
    const { getF, setF, open } = useCtx();
    const f = getF(fkey);
    const P = [['week', 'This week'], ['month', 'This month'], ['lastmonth', 'Last month'], ['all', 'All time']];
    const std = P.some(([k]) => k === f.period);
    return html`<div className="pp-wrap">
      <div className="pp" role="group" aria-label=${t('Period')}>
        ${P.map(([k, l]) => html`<button key=${k} className=${f.period === k ? 'pp-b on' : 'pp-b'} aria-pressed=${f.period === k} onClick=${() => setF(fkey, { period: k, from: '', to: '' })}>${t(l)}</button>`)}
        <button className=${!std ? 'pp-b on' : 'pp-b'} aria-pressed=${!std} onClick=${() => open((c) => html`<${PeriodSheet} fkey=${fkey} close=${c} />`)}>${!std ? periodLabel(f) : t('Other…')}</button>
      </div>
      <div className="pp-range">${bico('clock', 'sm')}<span>${rangeText(periodRange(f))}</span></div>
    </div>`;
  }

  function ToPay() {
    const { state, calc, getF, empMap, lang, bals } = useCtx();
    const f = getF('pay');
    const [sort, setSort] = useState('due');
    const [showDone, setShowDone] = useState(false);
    const { groups, unpaidAll, paidBy, paidOnly } = useMemo(() => {
      const ff = { ...f, status: 'unpaid' };
      const r = periodRange(ff);
      const siteSet = new Set(state.sites.map((x) => x.id));
      const q = f.q.trim().toLowerCase();
      const m = {}, all = {};
      const mk = (emp, d) => ({ emp, recs: [], wages: 0, allow: {}, allowTotal: 0, ot: 0, otHours: 0, otFixed: 0, nHrs: 0, nAmt: 0, total: 0, from: d, to: d });
      state.attendance.forEach((rec) => {
        if (rec.payoutId) return;
        const emp = empMap[rec.employeeId];
        if (!emp) return;
        all[emp.id] = (all[emp.id] || 0) + 1;
        if (q && emp.name.toLowerCase().indexOf(q) < 0) return;
        if (!recMatch(rec, ff, r, siteSet)) return;
        const g = m[emp.id] || (m[emp.id] = mk(emp, rec.date));
        const a = calc(rec);
        g.recs.push(rec); g.wages += a.wage; g.ot += a.ot; if (rec.otMode === 'amount') { g.nAmt++; g.otFixed += rec.otAmount || 0; } else { g.nHrs++; g.otHours += rec.otHours || 0; }
        a.allow.forEach((x) => { g.allow[x.label] = r2((g.allow[x.label] || 0) + x.amount); g.allowTotal += x.amount; });
        if (rec.date < g.from) g.from = rec.date;
        if (rec.date > g.to) g.to = rec.date;
      });
      /* staff who are only owed an old balance (no unpaid days) still show, so it can be settled */
      if (!f.siteIds.length) {
        Object.keys(bals).forEach((id) => {
          const emp = empMap[id];
          if (!emp || m[id] || !(bals[id] > 0)) return;
          if (q && emp.name.toLowerCase().indexOf(q) < 0) return;
          if (f.empIds.length && !f.empIds.includes(id)) return;
          const d = todayStr(); m[id] = mk(emp, d);
          all[id] = all[id] || 0;
        });
      }
      const groups = Object.values(m).map((g) => {
        g.bal = bals[g.emp.id] || 0; if (!g.recs.length && !(g.bal > 0)) g.bal = 0;
        g.wages = r2(g.wages); g.ot = r2(g.ot); g.allowTotal = r2(g.allowTotal); g.otHours = r2(g.otHours); g.otFixed = r2(g.otFixed);
        g.total = r2(g.wages + g.allowTotal + g.ot);
        g.due = r2(g.total + g.bal);
        return g;
      });
      /* money already paid inside the chosen period (wage payouts by payment date), per employee */
      const pr = periodRange(f);
      const byPayout = payoutsBySite(state, f);
      const paidBy = {};
      state.payouts.forEach((p) => {
        if (pr.from && p.createdAt < pr.from) return;
        if (pr.to && p.createdAt > pr.to) return;
        if (!payoutSiteOk(p, f, siteSet, byPayout)) return;
        paidBy[p.employeeId] = r2((paidBy[p.employeeId] || 0) + payAmt(p));
      });
      const paidOnly = Object.keys(paidBy).filter((id) => {
        const emp = empMap[id];
        if (!emp || m[id]) return false;
        if (q && emp.name.toLowerCase().indexOf(q) < 0) return false;
        if (f.empIds.length && !f.empIds.includes(id)) return false;
        return true;
      }).map((id) => ({ emp: empMap[id], amt: paidBy[id] })).sort((a, b) => a.emp.name.localeCompare(b.emp.name));
      return { groups, unpaidAll: all, paidBy, paidOnly };
    }, [state.attendance, state.payouts, state.sites, empMap, calc, f, bals]);
    const note = useMemo(() => filterSummary({ ...f, status: 'unpaid' }, state), [f, state.sites, state.employees, lang]);
    const byName = (a, b) => a.emp.name.localeCompare(b.emp.name);
    const dueList = groups.filter((g) => g.due > 0).sort(sort === 'due' ? (a, b) => b.due - a.due || byName(a, b) : byName);
    const doneList = groups.filter((g) => g.due <= 0).sort(byName);
    const grand = r2(groups.reduce((s, g) => s + Math.max(0, g.due), 0));
    const advTotal = r2(Object.keys(bals).reduce((s, id) => (empMap[id] && bals[id] < 0 ? s - bals[id] : s), 0));
    const advN = Object.keys(bals).filter((id) => empMap[id] && bals[id] < 0).length;
    const anyUnpaid = Object.keys(unpaidAll).length > 0 || Object.keys(bals).some((id) => empMap[id] && bals[id] > 0) || Object.keys(paidBy).length > 0;
    const nDone = doneList.length + paidOnly.length;
    const hasF = f.q.trim() || f.siteIds.length || f.empIds.length;
    /* suppliers: same ledger numbers as Home 'Owe to shops' and the Suppliers report (all time); only the search box filters them */
    const supHidden = f.empIds.length > 0;
    const sq = f.q.trim().toLowerCase();
    const supAll = useMemo(() => suppliersDue(state), [state.expenses, state.supplierPayments]);
    const supMatch = (x) => !sq || x.name.toLowerCase().indexOf(sq) >= 0;
    const supDue = supHidden ? [] : supAll.list.filter(supMatch);
    const supAdv = supHidden ? [] : supAll.all.filter((x) => x.advance > 0 && supMatch(x)).sort((a, b) => b.advance - a.advance || a.name.localeCompare(b.name));
    const supTotal = r2(supDue.reduce((s, x) => s + x.still, 0));
    const [showAdv, setShowAdv] = useState(false);
    return html`<div className="tab-enter">
      <div className="pay-hero">
        <div className="pay-hero-top">
          <div className="pay-hero-main">
            <div className="pay-hero-l">${bico('user', 'sm')}<span>${t('Wages to pay')}</span></div>
            <div className="pay-hero-v">${inr(grand)}</div>
            <div className="pay-hero-sub">${dueList.length === 1 ? t('1 person to pay') : t('{n} people to pay', { n: dueList.length })}</div>
          </div>
          <div className="pay-hero-main pay-hero-shop">
            <div className="pay-hero-l">${bico('store', 'sm')}<span>${t('Shops to pay')}</span></div>
            <div className="pay-hero-v">${supHidden ? '—' : inr(supTotal)}</div>
            <div className="pay-hero-sub">${supHidden ? t('Hidden by staff filter') : supDue.length === 1 ? t('1 shop to pay') : t('{n} shops to pay', { n: supDue.length })}</div>
          </div>
        </div>
        ${!supHidden && supTotal > 0 && grand > 0 && html`<div className="pay-hero-both">${t('Both together {amt}', { amt: inr(r2(grand + supTotal)) })}</div>`}
        <div className="pay-hero-row">
          <div><span>${t('Advances given')}</span><b>${inr(advTotal)}</b>${advN > 0 && html`<i>${advN === 1 ? t('1 person') : t('{n} people', { n: advN })}</i>`}</div>
          <div><span>${t('Done')}</span><b>${nDone}</b><i>${t('Nothing left to pay')}</i></div>
        </div>
      </div>
      <${PayPeriodPills} fkey="pay" />
      <${FilterBar} fkey="pay" show=${['site', 'staff', 'q']} />
      <div className="pay-hint">${bico('alert', 'sm')}<span>${t('Mark paid only records the payment here; it does not transfer money. Only the days shown on a card are paid.')}</span></div>
      <div className="pay-sec pay-sec-w"><span className="pay-sec-ic">${bico('user')}</span><span className="pay-sec-t">${t('Wages')}</span><span className="pay-sec-n">${dueList.length}</span></div>
      ${groups.length === 0 && paidOnly.length === 0 ? (anyUnpaid || hasF ? html`<${NoMatch} fkey="pay" />` : html`<div className="empty">${t('Nothing unpaid.')}</div>`) : html`<div>
        ${dueList.length > 1 && html`<div className="pay-sort"><span className="muted">${t('Sort')}</span>
          ${[['due', t('Most due first')], ['name', t('Name A–Z')]].map(([k, l]) => html`<button key=${k} className=${sort === k ? 'chip on' : 'chip'} aria-pressed=${sort === k} onClick=${() => setSort(k)}>${l}</button>`)}</div>`}
        ${dueList.length === 0 ? html`<div className="empty">${t('Everyone is paid up for this period.')}</div>` : html`<div className="pc-list">
          ${dueList.map((g) => html`<${PayCard} key=${g.emp.id} g=${g} note=${note} other=${(unpaidAll[g.emp.id] || 0) - g.recs.length} siteIds=${f.siteIds} paidIn=${paidBy[g.emp.id] || 0} />`)}</div>`}
        ${nDone > 0 && html`<div className="pay-done">
          <button className="pay-done-head" aria-expanded=${showDone} onClick=${() => setShowDone(!showDone)}>
            <span className="pay-done-ic">${bico('check')}</span><span className="pay-done-t">${t('Done')} (${nDone})</span><span className=${showDone ? 'pc-chev up' : 'pc-chev'}>${bico('chevD')}</span></button>
          ${showDone && html`<div className="pc-list">
            ${doneList.map((g) => html`<${PayCard} key=${g.emp.id} g=${g} note=${note} other=${(unpaidAll[g.emp.id] || 0) - g.recs.length} siteIds=${f.siteIds} paidIn=${paidBy[g.emp.id] || 0} />`)}
            ${paidOnly.map((x) => html`<${PaidRow} key=${x.emp.id} emp=${x.emp} amt=${x.amt} />`)}</div>`}
        </div>`}
      </div>`}
      <div className="pay-sec pay-sec-s"><span className="pay-sec-ic">${bico('store')}</span><span className="pay-sec-t">${t('Shops & suppliers')}</span><span className="pay-sec-n">${supDue.length}</span></div>
      ${supHidden ? html`<div className="pay-hint">${bico('alert', 'sm')}<span>${t('Shop dues are not linked to staff, so they are hidden while a staff filter is on.')}</span></div>`
        : html`<div>
          ${f.siteIds.length > 0 && html`<div className="pay-hint">${bico('alert', 'sm')}<span>${t('Shop dues are for all sites together; the site filter does not change them.')}</span></div>`}
          ${supDue.length === 0 ? html`<div className="empty">${sq && supAll.list.length > 0 ? t('No shop matches your search.') : t('No supplier dues')}</div>`
            : html`<div className="pc-list">${supDue.map((x) => html`<${SupDueCard} key=${x.key} x=${x} />`)}</div>`}
          ${supAdv.length > 0 && html`<div className="pay-done">
            <button className="pay-done-head" aria-expanded=${showAdv} onClick=${() => setShowAdv(!showAdv)}>
              <span className="pay-done-ic">${bico('check')}</span><span className="pay-done-t">${t('Advance given to shops')} (${supAdv.length})</span><span className=${showAdv ? 'pc-chev up' : 'pc-chev'}>${bico('chevD')}</span></button>
            ${showAdv && html`<div className="pc-list">${supAdv.map((x) => html`<${SupDueCard} key=${x.key} x=${x} adv=${true} />`)}</div>`}
          </div>`}
        </div>`}
    </div>`;
  }
  /* one shop / supplier we still owe (or paid ahead): tap the card for the ledger, Pay for the payment form */
  function SupDueCard({ x, adv }) {
    const { state, open } = useCtx();
    const dt = useMemo(() => supDates(state, x.key), [state.expenses, state.supplierPayments, x.key]);
    const ledger = () => open((c) => html`<${SupplierDetail} k=${x.key} f=${defaultF('rpt')} r=${{ from: null, to: null }} siteSet=${new Set(state.sites.map((s) => s.id))} close=${c} />`);
    const payForm = () => open((c) => html`<${SupPayForm} supplier=${x.name} close=${c} />`);
    const bits = adv ? [t('Paid {paid} of {credit} bought on credit', { paid: inr(x.paid), credit: inr(x.credit) })]
      : [dt.oldest ? t('Oldest unpaid: {date}', { date: fmtDate(dt.oldest) }) : '', dt.last ? t('Last purchase: {date}', { date: fmtDate(dt.last) }) : ''].filter(Boolean);
    return html`<div className=${'pc sd' + (adv ? ' sd-adv' : ' pc-due')}>
      <button className="sd-main" onClick=${ledger} aria-label=${t('Open supplier ledger') + ': ' + x.name}>
        <span className="sd-ic" aria-hidden="true">${bico('store')}</span>
        <span className="pc-who"><span className="pc-name">${x.name}</span>
          ${bits.map((b) => html`<span key=${b} className="sd-sub">${b}</span>`)}</span>
        <span className="pc-due-box"><span className="pc-due-l">${adv ? t('Advance paid') : t('Still to pay')}</span><span className=${adv ? 'pc-due-v sd-adv-v' : 'pc-due-v'}>${inr(adv ? x.advance : x.still)}</span></span>
      </button>
      <div className="pc-actions">
        <button className=${adv ? 'btn btn-soft pc-pay' : 'btn btn-primary pc-pay'} onClick=${payForm}>${bico('wallet')}${adv ? t('Pay supplier') : t('Pay {amt}', { amt: inr(x.still) })}</button>
        <button className="btn btn-soft pc-part" onClick=${ledger}>${t('Ledger')}</button>
      </div>
    </div>`;
  }
  function PaidRow({ emp, amt }) {
    const { goEmp } = useCtx();
    return html`<button className="pc pc-paid" onClick=${() => goEmp(emp.id, 'payments')}>
      <span className="emp-avatar" aria-hidden="true">${(emp.name || '?').trim().charAt(0).toUpperCase()}</span>
      <span className="pc-who"><span className="pc-name">${emp.name}</span><span className="pc-badges"><span className="badge pc-b pc-b-ok">${t('Paid')}</span></span></span>
      <span className="pc-due-box"><span className="pc-due-l">${t('Paid this period')}</span><span className="pc-due-v">${inr(amt)}</span></span></button>`;
  }

  function Pay() {
    const [view, setView] = useState('pay');
    useBack(view === 'hist', () => setView('pay'), 2);
    return html`<div className="tab-enter">
      <div className="seg-tabs cal-switch pay-seg" role="tablist" aria-label=${t('Pay sections')}>
        <button role="tab" aria-selected=${view === 'pay'} className=${view === 'pay' ? 'chip on' : 'chip'} onClick=${() => setView('pay')}>${bico('wallet')}<span>${t('To pay')}</span></button>
        <button role="tab" aria-selected=${view === 'hist'} className=${view === 'hist' ? 'chip on' : 'chip'} onClick=${() => setView('hist')}>${bico('clock')}<span>${t('History')}</span></button>
      </div>
      ${view === 'pay' ? html`<${ToPay} />` : html`<${PayHistory} />`}
    </div>`;
  }

  /* ---------- First-run setup tour ---------- */
  const SETUP_KEY = 'sitepay_setup_done';
  function setupDone() { try { return !!localStorage.getItem(SETUP_KEY); } catch (e) { return false; } }
  function markSetupDone() { try { localStorage.setItem(SETUP_KEY, '1'); } catch (e) { /* ignore */ } }

  function Setup({ step, setStep, onSkip, onFinish }) {
    const { update } = useCtx();
    const [name, setName] = useState('');
    const [type, setType] = useState('contract');
    const [amt, setAmt] = useState('');
    const [mi, setMi] = useState(true);
    const [wage, setWage] = useState('');
    const [ot, setOt] = useState('');
    const [allow, setAllow] = useState([]);
    const [err, setErr] = useState('');
    const [added, setAdded] = useState('');
    useEffect(() => { setErr(''); setAdded(''); }, [step]);
    const has = (l) => allow.some((a) => a.label.trim().toLowerCase() === l.toLowerCase());
    const addAllow = (label) => setAllow([...allow, { id: uid(), label, amount: '' }]);
    const setA = (id, k, v) => setAllow(allow.map((a) => (a.id === id ? { ...a, [k]: v } : a)));
    const next = () => setStep(step + 1);
    const saveSite = () => {
      const v = checkSite(name, type, amt);
      if (v.error) return setErr(v.error);
      update((s) => ({ ...s, sites: [...s.sites, { id: uid(), name: v.name, type, contractAmount: v.ca, materialIncluded: type === 'contract' ? mi : false, createdAt: todayStr() }] }));
      setAdded(v.name); setErr(''); setName(''); setAmt(''); setMi(true);
    };
    const saveEmp = () => {
      const v = checkEmp(name, wage, ot, allow);
      if (v.error) return setErr(v.error);
      update((s) => ({ ...s, employees: [...s.employees, { id: uid(), ...v.data, active: true }] }));
      setAdded(v.data.name); setErr(''); setName(''); setWage(''); setOt(''); setAllow([]);
    };
    const titles = [t('Welcome to SitePay'), t('Add your first site'), t('Add your first employee'), t('Daily attendance'), t('Backup')];
    const w = parseNum(wage);
    let body = null, actions = null;
    if (step === 1) {
      body = html`<div>${t('Track your sites, staff attendance and wages in one place. Your data stays in this browser. Setup takes about 2 minutes.')}</div>`;
      actions = html`<button className="btn btn-primary" onClick=${next}>${t('Start')}</button>`;
    } else if (step === 2) {
      body = html`<div>
        ${added && html`<div className="muted" style=${{ marginBottom: 8 }}>${t('Added: {name}', { name: added })}</div>`}
        <${Field} label=${t('Site name')}><input className="input" maxLength="80" value=${name} onChange=${(e) => setName(e.target.value)} /><//>
        <div className="chips" style=${{ marginBottom: 8 }}>
          <button className=${type === 'contract' ? 'chip on' : 'chip'} onClick=${() => setType('contract')}>${t('Contract')}</button>
          <button className=${type === 'normal' ? 'chip on' : 'chip'} onClick=${() => setType('normal')}>${t('Normal')}</button>
        </div>
        ${type === 'contract' && html`<${Field} label=${t('Contract amount (₹)')}>
          <input className="input" type="text" inputMode="decimal" maxLength="12" value=${amt} onChange=${(e) => setAmt(e.target.value)} /><//>`}
        ${type === 'contract' && html`<${MatIncludedField} value=${mi} onChange=${setMi} />`}
        <${ErrText} msg=${err} />
      </div>`;
      if (!added) actions = html`<button className="btn btn-ghost" onClick=${() => setStep(step - 1)}>${t('Back')}</button>
        <button className="btn btn-ghost" onClick=${next}>${t('Skip this step')}</button>
        <button className="btn btn-primary" onClick=${() => { saveSite(); }}>${t('Save & next')}</button>`;
      else actions = html`<button className="btn btn-ghost" onClick=${() => setStep(step - 1)}>${t('Back')}</button>
        <button className="btn btn-ghost" onClick=${() => setAdded('')}>${t('Add another site')}</button>
        <button className="btn btn-primary" onClick=${next}>${t('Next')}</button>`;
    } else if (step === 3) {
      body = html`<div>
        ${added && html`<div className="muted" style=${{ marginBottom: 8 }}>${t('Added: {name}', { name: added })}</div>`}
        <${Field} label=${t('Name')}><input className="input" maxLength="80" value=${name} onChange=${(e) => setName(e.target.value)} /><//>
        <${Field} label=${t('Daily wage (₹)')}><input className="input" type="text" inputMode="decimal" maxLength="12" value=${wage} onChange=${(e) => setWage(e.target.value)} /><//>
        <${Field} label=${t('OT rate per hour (₹, optional)')}><input className="input" type="text" inputMode="decimal" maxLength="12"
          placeholder=${w > 0 ? String(r2(w / 8)) : t('wage / 8')} value=${ot} onChange=${(e) => setOt(e.target.value)} /><//>
        <div className="field-label">${t('Allowances (per day)')}</div>
        ${allow.map((a) => html`<div className="row" key=${a.id} style=${{ marginBottom: 6 }}>
          <input className="input" maxLength="60" placeholder=${t('Label')} value=${a.label} onChange=${(e) => setA(a.id, 'label', e.target.value)} />
          <input className="input" type="text" inputMode="decimal" maxLength="12" placeholder="₹" value=${a.amount} onChange=${(e) => setA(a.id, 'amount', e.target.value)} />
          <button className="btn btn-ghost btn-sm" aria-label=${t('Remove')} onClick=${() => setAllow(allow.filter((x) => x.id !== a.id))}>✕</button>
        </div>`)}
        <div className="chips" style=${{ marginBottom: 8 }}>
          <button className="chip" disabled=${has('Food')} onClick=${() => addAllow('Food')}>${t('+ Food')}</button>
          <button className="chip" disabled=${has('Vehicle')} onClick=${() => addAllow('Vehicle')}>${t('+ Vehicle')}</button>
          <button className="chip" onClick=${() => addAllow('')}>${t('+ Other')}</button>
        </div>
        <${ErrText} msg=${err} />
      </div>`;
      if (!added) actions = html`<button className="btn btn-ghost" onClick=${() => setStep(step - 1)}>${t('Back')}</button>
        <button className="btn btn-ghost" onClick=${next}>${t('Skip this step')}</button>
        <button className="btn btn-primary" onClick=${() => { saveEmp(); }}>${t('Save & next')}</button>`;
      else actions = html`<button className="btn btn-ghost" onClick=${() => setStep(step - 1)}>${t('Back')}</button>
        <button className="btn btn-ghost" onClick=${() => setAdded('')}>${t('Add another employee')}</button>
        <button className="btn btn-primary" onClick=${next}>${t('Next')}</button>`;
    } else if (step === 4) {
      body = html`<div>
        <ol style=${{ paddingLeft: 20, margin: '0 0 8px' }}>
          <li>${t('Open the Attendance tab.')}</li><li>${t('Pick the date.')}</li><li>${t('Tap Present.')}</li>
          <li>${t('Tick Food/Vehicle if given that day.')}</li><li>${t('Enter OT hours.')}</li>
        </ol>
        <div className="muted">${t('The Pay tab shows the weekly/monthly wages to pay. Mark paid resets it, history stays.')}</div>
      </div>`;
      actions = html`<button className="btn btn-ghost" onClick=${() => setStep(step - 1)}>${t('Back')}</button><button className="btn btn-primary" onClick=${next}>${t('Next')}</button>`;
    } else {
      body = html`<div>${t('Your data lives only in this browser. Tap ⚙ → Backup regularly and keep the file somewhere safe.')}</div>`;
      actions = html`<button className="btn btn-ghost" onClick=${() => setStep(step - 1)}>${t('Back')}</button><button className="btn btn-primary" onClick=${onFinish}>${t('Finish')}</button>`;
    }
    return html`<div className="overlay">
      <div className="sheet" role="dialog">
        <div className="muted">${t('Step {n} of 5', { n: step })}</div>
        <div className="steps">${[1, 2, 3, 4, 5].map((n) => html`<span key=${n} className=${n === step ? 'step-dot on' : 'step-dot'}></span>`)}</div>
        <div className="dialog-title">${titles[step - 1]}</div>
        <div className="dialog-body">${body}</div>
        <div className="dialog-actions">${actions}</div>
        <button className="btn btn-ghost btn-sm" style=${{ opacity: 0.7, marginTop: 6 }} onClick=${onSkip}>${t('Skip setup')}</button>
      </div>
    </div>`;
  }

  /* compact EN | മലയാളം switch (header + More sheet) */
  function LangSwitch() {
    const { lang, setLang } = useCtx();
    return html`<div className="lang-seg" role="group" aria-label=${t('Language')}>
      <button className=${lang === 'en' ? 'on' : ''} aria-pressed=${lang === 'en'} lang="en" onClick=${() => setLang('en')}>EN</button>
      <button className=${lang === 'ml' ? 'on' : ''} aria-pressed=${lang === 'ml'} lang="ml" onClick=${() => setLang('ml')}>മലയാളം</button>
    </div>`;
  }

  function ThemeSwitch() {
    const { theme, setTheme } = useCtx();
    const opts = [['system', t('System')], ['light', t('Light')], ['dark', t('Dark')]];
    return html`<div className="lang-seg theme-seg" role="group" aria-label=${t('Theme')}>
      ${opts.map(([k, l]) => html`<button key=${k} className=${theme === k ? 'on' : ''} aria-pressed=${theme === k} onClick=${() => setTheme(k)}>${l}</button>`)}
    </div>`;
  }

  /* Save a file on any platform: claude.ai download -> iPhone/iPad share sheet ("Save to Files") -> normal browser download (Android/desktop).
     Returns 'saved' | 'shared' | 'cancel' | 'failed'. Call straight from a tap. */
  async function saveFile(filename, data, mime, preferShare) {
    const blob = data instanceof Blob ? data : new Blob([data], { type: mime || 'application/octet-stream' });
    try {
      const d = await (window.claude && window.claude.use ? window.claude.use('downloads') : null);
      if (d && d.save) { await d.save({ filename, data }); return 'saved'; }
    } catch (e) { if (e && e.code === 'declined') return 'cancel'; }
    try {
      const ios = /iphone|ipad|ipod/i.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
      if ((ios || preferShare) && navigator.canShare && navigator.share) {
        const file = new File([blob], filename, { type: blob.type || mime || 'application/octet-stream' });
        if (navigator.canShare({ files: [file] })) {
          try { await navigator.share({ files: [file], title: filename }); return 'shared'; }
          catch (e) { if (e && e.name === 'AbortError') return 'cancel'; }
        }
      }
    } catch (e) { /* fall through to a normal download */ }
    try {
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url; a.download = filename; a.rel = 'noopener'; a.style.display = 'none';
      document.body.appendChild(a); a.click(); a.remove();
      setTimeout(() => URL.revokeObjectURL(url), 30000);
      return 'saved';
    } catch (e) { return 'failed'; }
  }

  /* ---------- More sheet (backup / restore) ---------- */
  function MoreSheet({ close }) {
    const { state, replaceState, open, toast, lastBackup, markBackup, startSetup, eraseAll } = useCtx();
    const askErase = () => askConfirm(open, { title: t('Erase all data?'), label: t('Continue'), danger: true,
      body: html`<div>${t('This will delete everything stored in this browser: {sites} sites, {emps} employees, {att} attendance records, {pays} payments, {exps} expenses and {sups} supplier payments.', { sites: state.sites.length, emps: state.employees.length, att: state.attendance.length, pays: state.payouts.length, exps: (state.expenses || []).length, sups: (state.supplierPayments || []).length }) + ((state.estimates || []).length ? ' ' + t('Saved estimates ({n}) are deleted too.', { n: state.estimates.length }) : '')}
        <div className="muted">${t('Take a Backup first if you may need this data again.')}</div></div>`,
      onYes: () => open((c2) => html`<${ConfirmDlg} title=${t('Really erase everything?')} label=${t('Yes, erase everything')} danger=${true} close=${c2}
        body=${html`<div><strong>${t('This cannot be undone.')}</strong> ${t('All sites, staff, attendance, payments, expenses and settings will be permanently deleted, and the app will restart with the setup guide.')}
          <div className="muted">${lastBackup ? t('Last backup: {date}.', { date: fmtDate(lastBackup) }) : t('Last backup: never.')}</div></div>`}
        onYes=${() => { eraseAll(); close(); toast(t('All data erased')); }} />`) });
    const [paste, setPaste] = useState('');
    const errDlg = (msg) => open((c) => html`<${Modal} title=${t('Cannot restore')} onClose=${c}
      actions=${html`<button className="btn btn-primary" onClick=${c}>${t('OK')}</button>`}>${msg}<//>`);

    const showJson = (data) => open((c) => html`<${Modal} title=${t('Copy your backup')} onClose=${c}
      actions=${html`<button className="btn btn-ghost" onClick=${c}>${t('Close')}</button>
        <button className="btn btn-primary" onClick=${async () => {
          try { await navigator.clipboard.writeText(data); markBackup(); toast(t('Copied')); }
          catch (e) { toast(t('Copy failed — select the text and copy manually')); }
        }}>${t('Copy')}</button>`}>
      <div className="muted" style=${{ marginBottom: 6 }}>${t('Save this text in a safe place (notes, email to yourself).')}</div>
      <textarea className="textarea" readOnly=${true} value=${data} onFocus=${(e) => e.target.select()} />
    <//>`);

    const canShareFiles = (() => { try { return !!(navigator.canShare && navigator.share && navigator.canShare({ files: [new File(['x'], 'x.json', { type: 'application/json' })] })); } catch (e) { return false; } })();
    const shareBackup = async () => {
      const data = JSON.stringify(state, null, 2);
      const r = await saveFile('sitepay-backup-' + todayStr() + '.json', data, 'application/json', true);
      if (r === 'cancel') return;
      if (r === 'failed') return showJson(data);
      markBackup(); toast(r === 'shared' ? t('Backup shared') : t('Backup downloaded — look in your Downloads folder'));
    };
    const backup = async () => {
      const data = JSON.stringify(state, null, 2);
      const r = await saveFile('sitepay-backup-' + todayStr() + '.json', data, 'application/json');
      if (r === 'cancel') return;
      if (r === 'failed') return showJson(data);
      markBackup();
      toast(r === 'shared' ? t('Backup ready — choose “Save to Files”') : t('Backup downloaded — look in your Downloads folder'));
    };

    const restoreText = (text) => {
      let obj;
      if (typeof text !== 'string' || text.length > MAX_RESTORE_BYTES) return errDlg(t('This file is too big (over 5 MB), nothing was changed.'));
      try { obj = JSON.parse(text); } catch (e) { return errDlg(t('This is not valid JSON, nothing was changed.')); }
      if (!validState(obj)) return errDlg(t('This does not look like a SitePay backup, nothing was changed.'));
      let clean;
      try { clean = sanitizeState(obj); } catch (e) { return errDlg(t('This does not look like a SitePay backup, nothing was changed.')); }
      const dropped = sanitizeState.info ? sanitizeState.info.dropped : 0;
      open((c) => html`<${Modal} title=${t('Restore backup?')} onClose=${c}
        actions=${html`<button className="btn btn-ghost" onClick=${c}>${t('Cancel')}</button>
          <button className="btn btn-danger" onClick=${() => { replaceState(clean); c(); close(); toast(t('Backup restored')); }}>${t('Replace')}</button>`}>
        <div>${t('Replace all current data with this backup?')}</div>
        <div className="muted">${t('{sites} sites · {emps} employees · {att} attendance records · {pays} payments · {exps} expenses', { sites: clean.sites.length, emps: clean.employees.length, att: clean.attendance.length, pays: clean.payouts.length, exps: clean.expenses.length })}</div>
        ${dropped > 0 && html`<div className="muted">${t('{n} damaged records were skipped.', { n: dropped })}</div>`}
      <//>`);
    };

    const onFile = (e) => {
      const f = e.target.files && e.target.files[0];
      e.target.value = '';
      if (!f) return;
      if (f.size > MAX_RESTORE_BYTES) return errDlg(t('This file is too big (over 5 MB), nothing was changed.'));
      const fr = new FileReader();
      fr.onload = () => restoreText(String(fr.result));
      fr.onerror = () => errDlg(t('Could not read that file.'));
      fr.readAsText(f);
    };

    return html`<${Modal} sheet=${true} title=${t('More')} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Close')}</button>`}>
      <div className="card-title">${t('Language')}</div>
      <div style=${{ margin: '6px 0 12px' }}><${LangSwitch} /></div>
      <div className="card-title">${t('Theme')}</div>
      <div style=${{ margin: '6px 0 12px' }}><${ThemeSwitch} /></div>
      <div className="card-title">${t('Backup')}</div>
      <button className="btn btn-primary btn-block" style=${{ margin: '6px 0' }} onClick=${backup}>${t('Download backup file')}</button>
      ${canShareFiles && html`<button className="btn btn-ghost btn-block" style=${{ margin: '0 0 6px' }} onClick=${shareBackup}>${t('Share backup (save to Google Drive, WhatsApp…)')}</button>`}
      <button className="btn btn-ghost btn-block" style=${{ margin: '0 0 6px' }} onClick=${() => showJson(JSON.stringify(state, null, 2))}>${t('Copy backup as text')}</button>
      <div className="muted">${lastBackup ? t('Last backup: {date}', { date: fmtDate(lastBackup) }) : t('Last backup: never')}</div>
      <div className="muted" style=${{ marginBottom: 12 }}>${t('Your data lives only in this browser. Download a backup regularly.')}</div>
      <div className="card-title">${t('Restore')}</div>
      <div className="muted" style=${{ marginBottom: 6 }}>${t('To restore from Google Drive: tap Choose file, then pick Drive in the file list.')}</div>
      <${Field} label=${t('From a backup file')}><input className="input" type="file" accept=".json,application/json,text/plain" onChange=${onFile} /><//>
      <${Field} label=${t('Or paste backup text')}><textarea className="textarea" value=${paste} onChange=${(e) => setPaste(e.target.value)} /><//>
      <button className="btn btn-ghost btn-block" disabled=${!paste.trim()} onClick=${() => restoreText(paste)}>${t('Restore from pasted text')}</button>
      <div className="card-title" style=${{ marginTop: 12 }}>${t('Help')}</div>
      <button className="btn btn-ghost btn-block" style=${{ margin: '6px 0' }} onClick=${() => { close(); startSetup(); }}>${t('Setup guide')}</button>
      <div className="card-title" style=${{ marginTop: 12 }}>${t('Danger zone')}</div>
      <button className="btn btn-danger btn-block" style=${{ margin: '6px 0' }} onClick=${askErase}>${t('Erase all data')}</button>
      <div className="muted">${t('Deletes everything in this browser. You will be asked twice.')}</div>
    <//>`;
  }

  /* ---------- Daily attendance popup ---------- */
  const PROMPT_KEY = 'sitepay_prompt_date';
  function promptSeenToday() { try { return localStorage.getItem(PROMPT_KEY) === todayStr(); } catch (e) { return false; } }
  function markPromptSeen() { try { localStorage.setItem(PROMPT_KEY, todayStr()); } catch (e) { /* ignore */ } }
  function shouldPrompt(state) {
    const t = todayStr();
    const act = state.employees.filter((e) => e.active);
    if (act.length === 0 || promptSeenToday()) return false;
    return !act.every((e) => state.attendance.some((r) => r.date === t && r.employeeId === e.id) || hasLeave(state, e.id, t));
  }

  function DailyPrompt({ onClose, onFull }) {
    const ctx = useCtx();
    const { state } = ctx;
    const today = todayStr();
    const allSites = state.sites;
    const sites = allSites.filter(isOpenSite);
    const [sel, setSel] = useState('');
    const siteId = sites.some((s) => s.id === sel) ? sel : '';
    const siteName = (id) => { const s = allSites.find((x) => x.id === id); return s ? s.name : ''; };
    const emps = state.employees.filter((e) => e.active);
    const recByEmp = {};
    state.attendance.forEach((r) => { if (r.date === today) recByEmp[r.employeeId] = r; });
    const present = emps.filter((e) => recByEmp[e.id]).length;
    const absentN = emps.filter((e) => !recByEmp[e.id] && hasLeave(state, e.id, today)).length;
    const dateLabel = fmtDate(today, { weekday: true });
    return html`<${Modal} sheet=${true} title=${t("Today's attendance")} onClose=${onClose}
      actions=${html`<${React.Fragment}>
        <button className="btn btn-ghost" onClick=${onClose}>${t('Later')}</button>
        <button className="btn btn-ghost" onClick=${() => onFull(siteId)}>${t('Open full attendance')}</button>
        <button className="btn btn-primary" onClick=${onClose}>${t('Done')}</button>
      <//>`}>
      <div className="muted" style=${{ marginBottom: 8 }}>${dateLabel}</div>
      ${allSites.length > 0 && sites.length === 0 && html`<div className="muted" style=${{ marginBottom: 8 }}>${t('No active sites. Ticks will have no site.')}</div>`}
      ${sites.length > 0 && html`<${Field} label=${t('Working at')}>
        <select className="select" value=${siteId} onChange=${(e) => setSel(e.target.value)}>
          <option value="">${t('No site')}</option>
          ${sites.map((s) => html`<option key=${s.id} value=${s.id}>${s.name}</option>`)}
        </select>
      <//>`}
      <div className="list">
        ${emps.map((e) => {
          const rec = recByEmp[e.id];
          const locked = !!(rec && rec.payoutId);
          const leave = !rec && hasLeave(state, e.id, today);
          const other = rec && rec.siteId && rec.siteId !== siteId ? siteName(rec.siteId) : '';
          return html`<div className=${leave ? 'card att-card off' : 'card'} key=${e.id}><div className="att-row">
            <div className="att-name"><div>${e.name} ${leave && html`<span className="badge badge-absent">${t('Absent')}</span>`}</div><div className="muted">${t('{amt} / day', { amt: inr(e.dailyWage) })}</div></div>
            <div className="att-controls">
              ${other && html`<span className="muted">${t('At {site}', { site: other })}</span>`}
              ${locked && html`<span className="badge badge-paid">${t('Paid')}</span>`}
              ${!locked && html`<button className=${leave ? 'toggle att-abs on' : 'toggle att-abs'} aria-label=${t('Absent')} aria-pressed=${leave} title=${t('Absent')}
                onClick=${() => (leave ? clearLeave(ctx.update, e.id, today) : requestToggle(ctx, rec, e, today, siteId, true))}>
                <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" aria-hidden="true"><path d="M6.5 6.5l11 11M17.5 6.5l-11 11"/></svg></button>`}
              <button className=${rec ? 'toggle on' : 'toggle'} disabled=${locked}
                onClick=${() => requestToggle(ctx, rec, e, today, siteId)}>${t('Present')}</button>
            </div>
          </div></div>`;
        })}
      </div>
      <div className="muted" style=${{ marginTop: 8 }}>${t('{n} present', { n: present })}${absentN > 0 ? ' · ' + t('{n} absent', { n: absentN }) : ''}</div>
    <//>`;
  }

  /* ---------- Reports ---------- */
  const scriptCache = {};
  function loadScript(src) {
    if (!scriptCache[src]) {
      scriptCache[src] = new Promise((res, rej) => {
        const s = document.createElement('script');
        s.src = src; s.onload = res; s.onerror = () => { delete scriptCache[src]; rej(new Error('Could not load ' + src)); };
        document.head.appendChild(s);
      });
    }
    return scriptCache[src];
  }
  const safeName = (s) => String(s).replace(/[^A-Za-z0-9]+/g, '-').replace(/^-+|-+$/g, '') || 'report';

  async function exportPdf(el, name, toast) {
    await Promise.all([loadScript('vendor/html2canvas.js'), loadScript('vendor/jspdf.js')]);
    const canvas = await window.html2canvas(el, { scale: 1.5, backgroundColor: '#ffffff', windowWidth: 794 });
    const pdf = new window.jspdf.jsPDF({ orientation: 'portrait', unit: 'mm', format: 'a4' });
    const M = 10, cw = 210 - 2 * M, ch = 297 - 2 * M;
    const mmPerPx = cw / canvas.width;
    const slicePx = Math.floor(ch / mmPerPx);
    for (let y = 0, page = 0; y < canvas.height; y += slicePx, page++) {
      const h = Math.min(slicePx, canvas.height - y);
      const part = document.createElement('canvas');
      part.width = canvas.width; part.height = h;
      const ctx = part.getContext('2d');
      ctx.fillStyle = '#ffffff'; ctx.fillRect(0, 0, part.width, h);
      ctx.drawImage(canvas, 0, y, canvas.width, h, 0, 0, canvas.width, h);
      if (page > 0) pdf.addPage();
      pdf.addImage(part.toDataURL('image/jpeg', 0.85), 'JPEG', M, M, cw, h * mmPerPx);
    }
    const blob = pdf.output('blob');
    const filename = 'sitepay-' + safeName(name) + '-' + todayStr() + '.pdf';
    const res = await saveFile(filename, blob, 'application/pdf');
    if (res === 'cancel') return;
    if (res === 'failed') { toast(t('Could not save the PDF')); return; }
    toast(t('PDF ready'));
  }

  function Rpt({ title, period, filterText, fileName, summary, children }) {
    const { toast, open } = useCtx();
    const ref = useRef(null);
    const [busy, setBusy] = useState(false);
    const text = summary.length > 1500 ? summary.slice(0, 1480) + '\n…' : summary;
    const pdf = async () => {
      if (busy || !ref.current) return;
      setBusy(true);
      try { await exportPdf(ref.current, fileName, toast); }
      catch (e) { if (!(e && e.code === 'declined')) toast(t('Could not create PDF')); }
      setBusy(false);
    };
    const copy = async () => {
      try { await navigator.clipboard.writeText(text); toast(t('Copied')); }
      catch (e) {
        open((c) => html`<${Modal} title=${t('Copy text')} onClose=${c}
          actions=${html`<button className="btn btn-primary" onClick=${c}>${t('Close')}</button>`}>
          <textarea className="textarea" readOnly=${true} value=${text} onFocus=${(ev) => ev.target.select()} /><//>`);
      }
    };
    return html`<div className="rpt-wrap">
      <div className="rpt" ref=${ref}>
        <div className="rpt-title">${title}</div>
        ${period && html`<div className="rpt-sub">${period}</div>`}
        ${filterText && html`<div className="rpt-sub rpt-filters">${filterText}</div>`}
        <div className="rpt-sub">${t('Generated {date}', { date: fmtDate(todayStr()) })}</div>
        ${children}
      </div>
      <div className="row rpt-actions">
        <button className="btn btn-primary" disabled=${busy} onClick=${pdf}>${busy ? t('Preparing…') : t('PDF')}</button>
        <a className="btn btn-soft" href=${'https://wa.me/?text=' + encodeURIComponent(text)} target="_blank" rel="noopener">${t('WhatsApp')}</a>
        <button className="btn btn-soft" onClick=${copy}>${t('Copy text')}</button>
      </div>
    </div>`;
  }

  function Bar({ label, value, max, color, text }) {
    const pct = max > 0 ? Math.max(value > 0 ? 2 : 0, Math.min(100, (value / max) * 100)) : 0;
    return html`<div className="rpt-bar">
      <div className="rpt-bar-label">${label}</div>
      <div className="rpt-bar-track"><div className="rpt-bar-fill" style=${{ width: pct + '%', background: color }}></div></div>
      <div className="rpt-bar-val">${text}</div>
    </div>`;
  }
  const C_GREEN = '#15803d', C_AMBER = '#d97706', C_RED = '#b91c1c';
  const plText = (p) => (p >= 0 ? t('Profit {amt}', { amt: inr(Math.abs(p)) }) : t('Loss {amt}', { amt: inr(Math.abs(p)) }));
  const PlSpan = ({ v }) => html`<span style=${{ color: v >= 0 ? C_GREEN : C_RED, fontWeight: 700 }}>${plText(v)}</span>`;

  /* site money figures for the 'rpt' filters. Received = receipts (all kinds) in the period; labour cost = attendance passing recMatch;
     expenses = expenses of the site passing expMatch (period, category). Pending recover is all time (billable expenses - extra receipts). */
  function siteFigures(state, calc, site, f, r, siteSet) {
    const inPeriod = (d) => (!r.from || d >= r.from) && (!r.to || d <= r.to);
    const mine = state.siteReceipts.filter((x) => x.siteId === site.id);
    const received = r2(mine.filter((x) => inPeriod(x.date)).reduce((s, x) => s + num0(x.amount), 0));
    const allContract = r2(mine.filter((x) => rcKind(x) === 'contract').reduce((s, x) => s + num0(x.amount), 0));
    const allExtra = r2(mine.filter((x) => rcKind(x) === 'extra').reduce((s, x) => s + num0(x.amount), 0));
    const f2 = { ...f, siteIds: [], payBy: 'all', supKeys: [] };
    let wages = 0, allow = 0, ot = 0;
    state.attendance.forEach((rec) => {
      if (rec.siteId !== site.id || !recMatch(rec, f2, r, siteSet)) return;
      const a = calc(rec); wages += a.wage; allow += a.allowTotal; ot += a.ot;
    });
    wages = r2(wages); allow = r2(allow); ot = r2(ot);
    const staff = r2(wages + allow + ot);
    let exp = 0, expBill = 0, allBill = 0;
    const byCat = {}; EXP_CATS.forEach((c) => { byCat[c[0]] = 0; });
    (state.expenses || []).forEach((e) => {
      if (e.siteId !== site.id) return;
      if (e.billable) allBill += num0(e.amount);
      if (!expMatch(e, f2, r, siteSet)) return;
      exp += num0(e.amount); byCat[e.category] = (byCat[e.category] || 0) + num0(e.amount);
      if (e.billable) expBill += num0(e.amount);
    });
    exp = r2(exp); expBill = r2(expBill);
    EXP_CATS.forEach((c) => { byCat[c[0]] = r2(byCat[c[0]]); });
    const cost = r2(staff + exp);
    const pendingRaw = r2(allBill - allExtra);
    const o = { site, received, allContract, allExtra, wages, allow, ot, staff, exp, expBill, byCat, cost, profit: r2(received - cost),
      pendingRaw, pending: Math.max(0, pendingRaw), over: Math.max(0, -pendingRaw) };
    o.collect = r2(o.profit + o.pending);
    if (site.type === 'contract') {
      o.contract = site.contractAmount || 0;
      o.balance = r2(o.contract - allContract);
      o.expected = r2(o.contract + expBill - cost);
    }
    return o;
  }

  const NOTE = () => t('Cost = labour + recorded expenses.');
  const GROUP_LABELS = {}; [['emp', 'Employee'], ['site', 'Site'], ['day', 'Day']].forEach(([k, l]) => { Object.defineProperty(GROUP_LABELS, k, { get: () => t(l), enumerable: true }); });
  const EXP_GROUPS = {}; [['cat', 'Category'], ['site', 'Site'], ['month', 'Month'], ['supplier', 'Supplier']].forEach(([k, l]) => { Object.defineProperty(EXP_GROUPS, k, { get: () => t(l), enumerable: true }); });
  const BAD_RANGE = () => t('Pick a valid date range: both dates are needed and "from" must not be after "to".');
  const headLines = (title, filterText) => [title, filterText, t('Generated {date}', { date: fmtDate(todayStr()) }), ''];
  const Stat = ({ l, v, c }) => html`<div><span>${l}</span><b style=${c ? { color: c } : null}>${v}</b></div>`;

  /* ---------- Overview helpers, small charts, per-site views ---------- */
  const pctOf = (a, b) => (b > 0 ? Math.round((num0(a) / b) * 100) : 0);
  const COST_SLICES = [['labour', 'Labour', '#0369a1'], ['material', 'Materials', '#b45309'], ['vehicle', 'Vehicle', '#0f766e'],
    ['utility', 'Utilities', '#7c3aed'], ['rent', 'Rent', '#be123c'], ['other', 'Other', '#57534e']];
  const costSlices = (labour, byCat) => COST_SLICES.map(([k, l, c]) => ({ label: t(l), color: c, value: k === 'labour' ? num0(labour) : num0(byCat && byCat[k]) }));
  const StatusPill = ({ site }) => html`<span className=${'badge badge-st-' + siteStatus(site)}>${STATUS_LABEL[siteStatus(site)]}</span>`;
  const PlPill = ({ v }) => html`<span className=${v >= 0 ? 'pl-pill pl-pos' : 'pl-pill pl-neg'}>${plText(v)}</span>`;

  /* ring chart: slices [{label,value,color}]; hidden when there is nothing to show (never NaN) */
  function Donut({ slices, total, size }) {
    const list = (slices || []).filter((s) => s && s.value > 0);
    const sum = list.reduce((t, s) => t + s.value, 0);
    const tot = total > 0 ? total : sum;
    if (!(sum > 0) || !(tot > 0)) return null;
    const px = size || 150, R = 15.9155;
    let acc = 0;
    const arcs = list.map((s, i) => {
      const p = (s.value / sum) * 100;
      const el = html`<circle key=${i} cx="21" cy="21" r=${R} fill="none" stroke=${s.color} strokeWidth="5" strokeDasharray=${p.toFixed(3) + ' ' + (100 - p).toFixed(3)} strokeDashoffset=${(25 - acc).toFixed(3)} />`;
      acc += p;
      return el;
    });
    return html`<div className="donut">
      <div className="donut-chart" style=${{ width: px, height: px }}>
        <svg width=${px} height=${px} viewBox="0 0 42 42" xmlns="http://www.w3.org/2000/svg" role="img" aria-label=${t('Chart of where the money went')}>
          <circle cx="21" cy="21" r=${R} fill="none" stroke="#e1ddd0" strokeWidth="5" />
          ${arcs}
        </svg>
        <div className="donut-center"><span>${t('Total')}</span><b>${inr(tot)}</b></div>
      </div>
      <div className="donut-legend">${list.map((s, i) => html`<div className="donut-leg" key=${i}>
        <i style=${{ background: s.color }}></i><span className="donut-leg-name">${s.label}</span>
        <b>${inr(s.value)}</b><span className="donut-leg-pct">${pctOf(s.value, sum)}%</span></div>`)}</div>
    </div>`;
  }

  /* progress bar with ruler-like tick marks (every 10%) */
  function TapeBar({ value, max, label }) {
    const m = max > 0 ? max : 100;
    const pct = Math.max(0, Math.min(100, (num0(value) / m) * 100));
    const ticks = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
    return html`<div className="tape" role="img" aria-label=${label || ''}>
      <div className="tape-track"><div className="tape-fill" style=${{ width: pct + '%' }}></div></div>
      <div className="tape-ticks">${ticks.map((i) => html`<i key=${i} className=${i % 5 === 0 ? 'tick big' : 'tick'} style=${{ left: (i * 10) + '%' }}></i>`)}</div>
    </div>`;
  }

  /* two thin bars: Received vs Spent */
  function RvS({ received, spent }) {
    const a = Math.max(0, num0(received)), b = Math.max(0, num0(spent)), m = Math.max(a, b);
    const w = (v) => (m > 0 ? Math.max(v > 0 ? 3 : 0, (v / m) * 100) : 0) + '%';
    return html`<div className="rvs">
      <div className="rvs-row"><span>${t('Received')}</span><div className="rvs-track"><div className="rvs-fill rvs-in" style=${{ width: w(a) }}></div></div><b>${inr(a)}</b></div>
      <div className="rvs-row"><span>${t('Spent')}</span><div className="rvs-track"><div className="rvs-fill rvs-out" style=${{ width: w(b) }}></div></div><b>${inr(b)}</b></div>
    </div>`;
  }

  /* all-sites figures for the given filters (labour, materials, other costs, profit, still to receive, to collect, wages to pay, owe to shops) */
  function overallFigures(state, calc, f, r, siteSet) {
    const rows = state.sites.filter((s) => !f.siteIds.length || f.siteIds.includes(s.id)).map((s) => siteFigures(state, calc, s, f, r, siteSet));
    const showUn = !f.siteIds.length || f.siteIds.includes('none');
    const byCat = {}; EXP_CATS.forEach((c) => { byCat[c[0]] = 0; });
    let labour = 0, unStaff = 0, unExp = 0;
    rows.forEach((x) => { labour += x.staff; EXP_CATS.forEach((c) => { byCat[c[0]] += num0(x.byCat[c[0]]); }); });
    if (showUn) {
      state.attendance.forEach((rec) => { if (recSite(rec, siteSet) === 'none' && recMatch(rec, f, r, siteSet)) unStaff += calc(rec).total; });
      (state.expenses || []).forEach((e) => {
        if (recSite(e, siteSet) === 'none' && expMatch(e, { ...f, payBy: 'all', supKeys: [] }, r, siteSet)) { const a = num0(e.amount); unExp += a; byCat[e.category] = (byCat[e.category] || 0) + a; }
      });
    }
    labour = r2(labour + unStaff);
    EXP_CATS.forEach((c) => { byCat[c[0]] = r2(byCat[c[0]]); });
    const expTotal = r2(EXP_CATS.reduce((t, c) => t + byCat[c[0]], 0));
    const materials = byCat.material, other = r2(expTotal - materials);
    const received = r2(rows.reduce((t, x) => t + x.received, 0));
    const spent = r2(labour + expTotal);
    const stillRecv = r2(rows.reduce((t, x) => t + (x.site.type === 'contract' && siteStatus(x.site) !== 'cancelled' ? Math.max(0, x.balance || 0) : 0), 0));
    const collect = r2(rows.reduce((t, x) => t + x.pending, 0));
    const empIds = new Set(state.employees.map((e) => e.id));
    const fu = { ...f, status: 'unpaid' };
    /* wages to pay = per employee: matching unpaid days + balance (owed adds, advance reduces), never below 0 */
    const per = {}, bm = balanceMap(state);
    state.attendance.forEach((rec) => { if (empIds.has(rec.employeeId) && recMatch(rec, fu, r, siteSet)) per[rec.employeeId] = (per[rec.employeeId] || 0) + calc(rec).total; });
    if (!f.siteIds.length) Object.keys(bm).forEach((id) => { if (empIds.has(id) && (!f.empIds.length || f.empIds.includes(id))) per[id] = (per[id] || 0) + bm[id]; });
    let wages = 0;
    Object.keys(per).forEach((id) => { wages += Math.max(0, r2(per[id])); });
    const counts = { active: 0, onhold: 0, completed: 0, cancelled: 0 };
    rows.forEach((x) => { counts[siteStatus(x.site)]++; });
    return { rows, showUn, unStaff: r2(unStaff), unExp: r2(unExp), labour, byCat, materials, other, received, spent, profit: r2(received - spent),
      stillRecv, collect, wages: r2(wages), owe: suppliersDue(state).total, counts };
  }
  const statusCountText = (c) => SITE_STATUS.filter(([k]) => c[k] > 0).map(([k, l]) => c[k] + ' ' + l.toLowerCase()).join(', ');

  /* ----- Home summary (first screen of the Attendance tab) ----- */
  function HomeSummary({ goTab }) {
    const { state, calc, getF, setF, goReport } = useCtx();
    const h = getF('home');
    const month = h.range !== 'all';
    const siteSet = useMemo(() => new Set(state.sites.map((s) => s.id)), [state.sites]);
    const d = useMemo(() => {
      const fAll = defaultF('rpt');
      const all = overallFigures(state, calc, fAll, { from: null, to: null }, siteSet);
      const fM = { ...fAll, period: 'month' };
      return { all, cur: month ? overallFigures(state, calc, fM, periodRange(fM), siteSet) : all };
    }, [state, calc, siteSet, month]);
    if (state.sites.length + state.employees.length === 0) return null;
    const { all, cur } = d;
    const nSites = all.rows.length;
    const nProfit = all.rows.filter((x) => x.profit > 0).length, nLoss = all.rows.filter((x) => x.profit < 0).length;
    const losers = all.rows.filter((x) => x.profit < 0).sort((a, b) => a.profit - b.profit);
    const attn = [];
    if (losers.length) attn.push({ k: 'loss', text: losers.length > 1 ? t('{name} is in loss {amt} (+{n} more)', { name: losers[0].site.name, amt: inr(-losers[0].profit), n: losers.length - 1 }) : t('{name} is in loss {amt}', { name: losers[0].site.name, amt: inr(-losers[0].profit) }), go: () => goReport(losers[0].site.id) });
    if (all.wages > 0) attn.push({ k: 'wages', text: t('Wages to pay {amt}', { amt: inr(all.wages) }), go: () => goTab('pay') });
    if (all.owe > 0) attn.push({ k: 'owe', text: t('Owe to shops {amt}', { amt: inr(all.owe) }), go: () => goReport(null, 'suppliers') });
    if (all.collect > 0) attn.push({ k: 'collect', text: t('To collect from client {amt}', { amt: inr(all.collect) }), go: () => goReport(null, 'expenses') });
    const items = attn.slice(0, 3);
    const Row = ({ l, v, c, go }) => html`<button className="home-line" onClick=${go} disabled=${!go}><span>${l}</span><b style=${c ? { color: c } : null}>${v}</b></button>`;
    const plWord = cur.profit >= 0 ? t('Profit') : t('Loss');
    const plCol = cur.profit >= 0 ? 'var(--ok)' : 'var(--danger)';
    return html`<div className="home">
      <div className="home-head">
        <button className="home-toggle" aria-expanded=${!h.collapsed} onClick=${() => setF('home', { collapsed: !h.collapsed })}>
          <span className=${h.collapsed ? 'home-caret' : 'home-caret open'}>▸</span> ${t('Summary')}</button>
        ${h.collapsed ? html`<span className=${'home-mini ' + (cur.profit >= 0 ? 'pos' : 'neg')} style=${{ color: plCol }}>${plWord} ${inr(Math.abs(cur.profit))}</span>`
          : html`<div className="home-range">
            <button className=${month ? 'chip on' : 'chip'} onClick=${() => setF('home', { range: 'month' })}>${t('This month')}</button>
            <button className=${!month ? 'chip on' : 'chip'} onClick=${() => setF('home', { range: 'all' })}>${t('All time')}</button></div>`}
      </div>
      ${!h.collapsed && html`<div className="home-body">
        <div className="home-tiles">
          <div className="home-tile"><span>${t('Money received')}</span><b>${inr(cur.received)}</b></div>
          <div className="home-tile"><span>${t('Money spent')}</span><b>${inr(cur.spent)}</b></div>
          <div className=${'home-tile home-pl ' + (cur.profit >= 0 ? 'pos' : 'neg')}><span>${plWord}</span><b>${inr(Math.abs(cur.profit))}</b></div>
        </div>
        <${RvS} received=${cur.received} spent=${cur.spent} />
        <div className="home-lines">
          <${Row} l=${t('Still to receive')} v=${inr(all.stillRecv)} />
          <${Row} l=${t('To collect from client')} v=${inr(all.collect)} c=${all.collect > 0 ? 'var(--amber)' : null} go=${all.collect > 0 ? () => goReport(null, 'expenses') : null} />
          <${Row} l=${t('Wages to pay')} v=${inr(all.wages)} c=${all.wages > 0 ? 'var(--amber)' : null} go=${all.wages > 0 ? () => goTab('pay') : null} />
          <${Row} l=${t('Owe to shops')} v=${inr(all.owe)} c=${all.owe > 0 ? 'var(--amber)' : null} go=${all.owe > 0 ? () => goReport(null, 'suppliers') : null} />
        </div>
        ${nSites > 0 && html`<div className="home-status">${t(nSites === 1 ? '{n} site: {p} in profit, {l} in loss' : '{n} sites: {p} in profit, {l} in loss', { n: nSites, p: nProfit, l: nLoss })}</div>`}
        ${items.length > 0 && html`<div className="home-attn"><div className="home-attn-h">${t('Needs attention')}</div>
          ${items.map((x) => html`<button key=${x.k} className=${'home-attn-row attn-' + x.k} onClick=${x.go}><span>${x.text}</span><span aria-hidden="true">›</span></button>`)}</div>`}
      </div>`}
    </div>`;
  }

  /* ----- Overview (Home tab): summary, today's attendance, add buttons, charts, insights ----- */
  const dayOfMonth = (s) => parseDate(s).getDate();
  const homeRangeOf = (h) => (h.range === 'all' ? 'all' : 'month');

  /* compact 'Today's attendance' card: tap to open the Attendance tab */
  function TodayCard({ goTab }) {
    const { state, calc, empMap } = useCtx();
    const today = todayStr();
    const d = useMemo(() => {
      const recs = state.attendance.filter((r) => r.date === today);
      let wages = 0, ot = 0;
      recs.forEach((r) => { const a = calc(r); wages += a.total; ot += a.ot; });
      const act = state.employees.filter((e) => e.active);
      const absent = act.filter((e) => !recs.some((r) => r.employeeId === e.id) && hasLeave(state, e.id, today)).length;
      const unmarked = act.filter((e) => !recs.some((r) => r.employeeId === e.id) && !hasLeave(state, e.id, today)).length;
      return { recs, wages: r2(wages), ot: r2(ot), active: act.length, absent, unmarked };
    }, [state.attendance, state.employees, state.leaves, calc, today]);
    const people = d.recs.map((r) => empMap[r.employeeId]).filter(Boolean);
    const shown = people.slice(0, 6);
    const hasStaff = state.employees.length > 0;
    return html`<button className="ov-today" onClick=${() => goTab('attendance')} aria-label=${t('Today’s attendance') + ': ' + d.recs.length + ' / ' + d.active}>
      <div className="ov-today-top">
        <div className="ov-today-title">${t('Today’s attendance')}<span className="muted">${fmtDate(today, { weekday: true })}</span></div>
        <span className="ov-chev" aria-hidden="true">›</span>
      </div>
      ${!hasStaff ? html`<div className="muted ov-today-empty">${t('Add your staff to start marking attendance.')}</div>` : html`<div>
        <div className="ov-today-row">
          <div className="ov-today-big"><b>${d.recs.length}</b><span> / ${d.active} ${t('present')}</span></div>
          <div className="ov-today-fig"><span>${t('Wages so far')}</span><b>${inr(d.wages)}</b></div>
          <div className="ov-today-fig"><span>${t('OT')}</span><b>${inr(d.ot)}</b></div>
        </div>
        ${d.active > 0 && html`<div className="ov-today-cnt"><span className="cnt-p">${t('Present')} <b>${d.recs.length}</b></span><span className="cnt-a">${t('Absent')} <b>${d.absent}</b></span><span className="cnt-u">${t('Not marked')} <b>${d.unmarked}</b></span></div>`}
        ${people.length > 0 ? html`<div className="ov-avs">${shown.map((e) => html`<span key=${e.id} className="ov-av" title=${e.name}>${(e.name || '?').trim().charAt(0).toUpperCase()}</span>`)}
          ${people.length > shown.length && html`<span className="ov-av ov-av-more">+${people.length - shown.length}</span>`}
          <span className="ov-avs-hint muted">${t('Tap to open attendance')}</span></div>`
          : html`<div className="muted ov-today-empty">${t('Nobody marked yet today. Tap to mark attendance.')}</div>`}
      </div>`}
    </button>`;
  }

  /* bars: labour cost per day for the last 7 / 30 days (+ people present under each bar in the 7-day view) */
  function DayBars({ days, n }) {
    const max = days.reduce((m, x) => Math.max(m, x.cost), 0);
    const label = (x, i) => (n <= 7 ? String(dayOfMonth(x.date)) : (i % 5 === 4 || i === n - 1 ? String(dayOfMonth(x.date)) : ''));
    const total = r2(days.reduce((s, x) => s + x.cost, 0));
    return html`<div>
      <div className="ov-bars" data-n=${n} role="img" aria-label=${t('Labour cost per day: {amt} in total', { amt: inr(total) })}>
        ${days.map((x, i) => html`<div key=${x.date} className=${'ov-bcol' + (i === n - 1 ? ' today' : '')}>
          <div className="ov-bval">${n <= 7 && x.cost > 0 ? inr(x.cost).replace('₹', '') : ''}</div>
          <div className="ov-btrack"><div className="ov-bfill" style=${{ height: max > 0 ? Math.max(x.cost > 0 ? 4 : 0, (x.cost / max) * 100) + '%' : 0 }}></div></div>
          <div className="ov-blabel">${label(x, i)}</div>
          ${n <= 7 && html`<div className="ov-bcount">${x.count}</div>`}
        </div>`)}
      </div>
      <div className="muted ov-cap">${n <= 7 ? t('Number under each day = people present.') : t('Day of the month shown under the bars.')}</div>
    </div>`;
  }

  function Home({ goTab }) {
    const { state, calc, getF, goReport, open } = useCtx();
    const wagesDue = useWagesDue();
    const h = getF('home');
    const range = homeRangeOf(h);
    const [span, setSpan] = useState(7);
    const siteSet = useMemo(() => new Set(state.sites.map((s) => s.id)), [state.sites]);
    /* same functions as Reports / HomeSummary: overallFigures with the 'This month' or 'All time' period */
    const cur = useMemo(() => {
      const fAll = defaultF('rpt');
      const fp = range === 'all' ? fAll : { ...fAll, period: 'month' };
      return overallFigures(state, calc, fp, range === 'all' ? { from: null, to: null } : periodRange(fp), siteSet);
    }, [state, calc, siteSet, range]);
    const sup = useMemo(() => suppliersDue(state), [state]);
    const today = todayStr();
    /* labour cost + people present for every one of the last 30 days (the 7-day view uses the last 7) */
    const days30 = useMemo(() => {
      const list = [], idx = Object.create(null);
      for (let i = 29; i >= 0; i--) { const d = addDays(today, -i); idx[d] = list.length; list.push({ date: d, cost: 0, count: 0 }); }
      state.attendance.forEach((r) => { const i = idx[r.date]; if (i != null) { list[i].cost += calc(r).total; list[i].count++; } });
      list.forEach((x) => { x.cost = r2(x.cost); });
      return list;
    }, [state.attendance, calc, today]);
    const days = span === 7 ? days30.slice(23) : days30;
    const paid = useMemo(() => {
      const r = range === 'all' ? { from: null, to: null } : periodRange({ ...defaultF('rpt'), period: 'month' });
      return r2(state.payouts.filter((p) => (!r.from || p.createdAt >= r.from) && (!r.to || p.createdAt <= r.to)).reduce((s, p) => s + num0(p.amount != null ? p.amount : p.total), 0));
    }, [state.payouts, range]);
    const dueIds = Object.keys(wagesDue).filter((id) => wagesDue[id] > 0);
    const dueTotal = r2(dueIds.reduce((s, id) => s + wagesDue[id], 0));
    const slices = useMemo(() => costSlices(cur.labour, cur.byCat), [cur, curLang]);
    const sitesBy = useMemo(() => cur.rows.filter((x) => x.cost > 0).sort((a, b) => b.cost - a.cost).slice(0, 5), [cur]);
    const sitesMax = sitesBy.length ? sitesBy[0].cost : 0;
    const usual = useMemo(() => {
      let sum = 0, nd = 0;
      for (let i = 22; i < 29; i++) { if (days30[i].count > 0) { sum += days30[i].count; nd++; } }
      return nd > 0 ? Math.round(sum / nd) : 0;
    }, [days30]);
    const todayCount = days30[29].count;
    const hasAny = state.sites.length + state.employees.length > 0;
    const hasMoney = cur.spent > 0 || days30.some((x) => x.cost > 0);

    const ins = [];
    if (sitesBy.length) ins.push({ k: 'site', text: t(range === 'all' ? 'Most expensive site so far: {name} ({amt})' : 'Most expensive site this month: {name} ({amt})', { name: sitesBy[0].site.name, amt: inr(sitesBy[0].cost) }), go: () => goReport(sitesBy[0].site.id) });
    if (todayCount > 0 && usual > 0) ins.push({ k: 'today', text: t('{n} present today, usually about {m} a day', { n: todayCount, m: usual }), go: () => goTab('attendance') });
    else if (todayCount === 0 && usual > 0 && state.employees.length) ins.push({ k: 'today', text: t('Nobody marked today yet, usually about {m} a day', { m: usual }), go: () => goTab('attendance') });
    if (dueTotal > 0) ins.push({ k: 'wages', text: t(dueIds.length === 1 ? 'Wages due {amt} to 1 person' : 'Wages due {amt} to {n} people', { amt: inr(dueTotal), n: dueIds.length }), go: () => goTab('pay') });
    if (sup.total > 0 && sup.list.length) ins.push({ k: 'sup', text: t('You owe shops {amt}, most of it to {name}', { amt: inr(sup.total), name: sup.list[0].name }), go: () => goReport(null, 'suppliers') });
    if (cur.spent > 0 && cur.labour > 0) ins.push({ k: 'lab', text: t(range === 'all' ? 'Labour is {p}% of your total spending' : 'Labour is {p}% of your spending this month', { p: pctOf(cur.labour, cur.spent) }) });
    const insights = ins.slice(0, 5);
    const addBtns = html`<div className="row home-add" style=${{ margin: '8px 0' }}>
      <button className="btn btn-primary" style=${{ flex: 1 }} onClick=${() => open((close) => html`<${ReceiptForm} site=${null} pick=${true} close=${close} />`)}>${t('+ Payment received')}</button>
      <button className="btn btn-primary" style=${{ flex: 1 }} onClick=${() => open((close) => html`<${ExpenseForm} site=${null} pick=${true} close=${close} />`)}>${t('+ Expense')}</button>
      <button className="btn btn-ghost" onClick=${() => open((close) => html`<${SupPayForm} close=${close} />`)}>${t('+ Pay supplier')}</button>
      <button className="btn btn-ghost" onClick=${() => open((close) => html`<${PayEmpSheet} close=${close} />`)}>${t('+ Pay employee')}</button>
    </div>`;
    const when = range === 'all' ? t('All time') : t('This month');
    return html`<div className="tab-enter ov">
      <${InstallBanner} />
      <${BackupBanner} />
      <${HomeSummary} goTab=${goTab} />
      <${TodayCard} goTab=${goTab} />
      ${addBtns}
      ${!hasAny ? html`<div className="card ov-empty"><div className="card-title">${t('Your overview will appear here')}</div>
        <div className="muted">${t('Add a site and your staff, then mark attendance. Charts and tips will show up here.')}</div>
        <div className="row" style=${{ marginTop: 10 }}>
          <button className="btn btn-primary" style=${{ flex: 1 }} onClick=${() => goTab('sites')}>${t('Go to Sites')}</button>
          <button className="btn btn-ghost" style=${{ flex: 1 }} onClick=${() => goTab('staff')}>${t('Go to Staff')}</button></div></div>` : html`<${React.Fragment}>
        ${insights.length > 0 && html`<div className="card ov-card"><div className="card-title">${t('Insights')}</div>
          <div className="ov-ins">${insights.map((x) => html`<button key=${x.k} className=${'ov-in ov-in-' + x.k} onClick=${x.go} disabled=${!x.go}><i aria-hidden="true"></i><span>${x.text}</span>${x.go && html`<span className="ov-chev" aria-hidden="true">›</span>`}</button>`)}</div></div>`}
        <div className="card ov-card">
          <div className="ov-card-head"><div className="card-title">${t('Where the money went')}</div><span className="muted">${when}</span></div>
          ${cur.spent > 0 ? html`<${Donut} slices=${slices} total=${cur.spent} size=${132} />` : html`<div className="muted ov-none">${t('No spending yet in this period.')}</div>`}
        </div>
        <div className="card ov-card">
          <div className="ov-card-head"><div className="card-title">${t('Labour cost per day')}</div>
            <div className="home-range"><button className=${span === 7 ? 'chip on' : 'chip'} onClick=${() => setSpan(7)}>${t('7 days')}</button>
              <button className=${span === 30 ? 'chip on' : 'chip'} onClick=${() => setSpan(30)}>${t('30 days')}</button></div></div>
          ${days.some((x) => x.cost > 0) ? html`<${DayBars} key=${span} days=${days} n=${span} />` : html`<div className="muted ov-none">${t('No attendance in these days yet.')}</div>`}
        </div>
        <div className="card ov-card">
          <div className="ov-card-head"><div className="card-title">${t('Sites by spending')}</div><span className="muted">${when}</span></div>
          ${sitesBy.length > 0 ? html`<div className="ov-sites">${sitesBy.map((x) => html`<button key=${x.site.id} className="ov-site" onClick=${() => goReport(x.site.id)}>
            <div className="ov-site-top"><span className="ov-site-name">${x.site.name}</span><${PlPill} v=${x.profit} /></div>
            <div className="ov-site-bar"><div className="rvs-track"><div className="rvs-fill rvs-out" style=${{ width: Math.max(2, (x.cost / sitesMax) * 100) + '%' }}></div></div><b>${inr(x.cost)}</b></div>
          </button>`)}</div>` : html`<div className="muted ov-none">${t('No site spending yet in this period.')}</div>`}
        </div>
        <div className="card ov-card">
          <div className="ov-card-head"><div className="card-title">${t('Wages: paid and to pay')}</div><span className="muted">${t('Paid')}: ${when}</span></div>
          ${paid > 0 || dueTotal > 0 ? html`<div className="ov-pair">
            <div className="ov-pair-row"><span>${t('Wages paid')}</span><div className="rvs-track"><div className="rvs-fill rvs-in" style=${{ width: (Math.max(paid, dueTotal) > 0 ? Math.max(paid > 0 ? 3 : 0, (paid / Math.max(paid, dueTotal)) * 100) : 0) + '%' }}></div></div><b>${inr(paid)}</b></div>
            <div className="ov-pair-row"><span>${t('Wages to pay')}</span><div className="rvs-track"><div className="rvs-fill rvs-out" style=${{ width: (Math.max(paid, dueTotal) > 0 ? Math.max(dueTotal > 0 ? 3 : 0, (dueTotal / Math.max(paid, dueTotal)) * 100) : 0) + '%' }}></div></div><b>${inr(dueTotal)}</b></div>
          </div>` : html`<div className="muted ov-none">${t('No wages paid or due yet.')}</div>`}
        </div>
        ${!hasMoney && html`<div className="muted ov-foot">${t('Charts fill up as you add attendance, expenses and payments.')}</div>`}
      <//>`}
    </div>`;
  }

  /* ----- Sites tab quick insight ----- */
  function SitePl({ site }) {
    const st = useSiteStats(site);
    if (!(st.received > 0 || st.cost > 0 || st.exp > 0)) return null;
    return html`<${PlPill} v=${st.profit} />`;
  }
  function SiteTape({ site }) {
    const st = useSiteStats(site);
    if (site.type !== 'contract' || !(site.contractAmount > 0)) return null;
    const p = pctOf(st.contractRecv, site.contractAmount);
    return html`<div className="site-tape"><div className="muted">${t('{p}% of contract received · {recv} of {total}', { p, recv: inr(st.contractRecv), total: inr(site.contractAmount) })}</div>
      <${TapeBar} value=${st.contractRecv} max=${site.contractAmount} label=${t('{p}% of contract received', { p })} /></div>`;
  }

  /* ----- per-site views: Overall | Labour | Materials | Other costs ----- */
  const SITE_VIEWS = lazyPairs([['overall', 'Overall'], ['labour', 'Labour'], ['material', 'Materials'], ['other', 'Other costs']]);
  function SiteViewChips({ view, setView }) {
    return html`<div className="chips chips-scroll site-views">${SITE_VIEWS.map(([k, l]) => html`<button key=${k} className=${view === k ? 'chip on' : 'chip'} onClick=${() => setView(k)}>${l}</button>`)}</div>`;
  }
  const siteFt = (site, f, state) => {
    const fs = filterSummary({ ...f, siteIds: [] }, state, true);
    return t('Site: {name} · {rest}', { name: site.name, rest: fs === t('All sites · All staff · All time') ? t('All staff · All time') : fs });
  };

  function SiteOverallCharts({ site }) {
    const { state, calc } = useCtx();
    const g = useMemo(() => siteFigures(state, calc, site, defaultF('rpt'), { from: null, to: null }, new Set(state.sites.map((s) => s.id))), [state, calc, site]);
    return html`<div className="card"><div className="card-title">${t('Where the money went')}</div>
      ${g.cost > 0 ? html`<${Donut} slices=${costSlices(g.staff, g.byCat)} total=${g.cost} size=${130} />`
        : html`<div className="muted">${t('No money spent on this site yet.')}</div>`}
      <div className="card-title" style=${{ marginTop: 10 }}>${t('Received vs spent')}</div>
      <${RvS} received=${g.received} spent=${g.cost} />
    </div>`;
  }

  function SiteLabour({ site, f, r, siteSet, onBackSite }) {
    const { state, calc, empMap, lang } = useCtx();
    const d = useMemo(() => {
      const f2 = { ...f, siteIds: [], payBy: 'all', supKeys: [] };
      const m = {}, tt = { days: 0, wages: 0, allow: 0, ot: 0, total: 0, unpaid: 0 };
      state.attendance.forEach((rec) => {
        if (rec.siteId !== site.id || !recMatch(rec, f2, r, siteSet)) return;
        const a = calc(rec), e = empMap[rec.employeeId];
        const x = m[rec.employeeId] || (m[rec.employeeId] = { key: rec.employeeId, label: e ? (e.active ? e.name : t('{name} (Inactive)', { name: e.name })) : t('Unknown'), days: 0, wages: 0, allow: 0, ot: 0, total: 0 });
        [x, tt].forEach((o) => { o.days++; o.wages += a.wage; o.allow += a.allowTotal; o.ot += a.ot; o.total += a.total; });
        if (!rec.payoutId) tt.unpaid += a.total;
      });
      const fin = (o) => ({ ...o, wages: r2(o.wages), allow: r2(o.allow), ot: r2(o.ot), total: r2(o.total) });
      const rows = Object.values(m).map(fin).sort((a, b) => b.total - a.total || a.label.localeCompare(b.label));
      return { rows, tot: { ...fin(tt), unpaid: r2(tt.unpaid) } };
    }, [state.attendance, calc, empMap, site.id, f, r, siteSet, lang]);
    const ft = siteFt(site, f, state);
    const max = Math.max(0, ...d.rows.map((x) => x.total));
    const summary = headLines(t('SitePay – Labour: {name}', { name: site.name }), ft)
      .concat([t('Days worked {days}, Wages {wages}, Allowances {allow}, Overtime {ot}', { days: d.tot.days, wages: inr(d.tot.wages), allow: inr(d.tot.allow), ot: inr(d.tot.ot) }),
        t('Total labour cost {total}, Wages to pay {unpaid}', { total: inr(d.tot.total), unpaid: inr(d.tot.unpaid) }), ''])
      .concat(d.rows.map((x) => t('{label}: {days}, {amt}', { label: x.label, days: dayText(x.days), amt: inr(x.total) }))).join('\n');
    return html`<div>
      <div className="row" style=${{ marginBottom: 8 }}><button className="btn btn-ghost btn-sm" onClick=${onBackSite}>${'‹ ' + t('Back to site')}</button></div>
      ${d.rows.length === 0 ? html`<div className="empty">${t('No work recorded at this site for these filters.')}</div>` : html`<${Rpt} title=${t('Labour – {name}', { name: site.name })} period=${periodLabel(f)} filterText=${ft} fileName=${'labour-' + site.name} summary=${summary}>
        <div className="rpt-stats">
          <${Stat} l=${t('Days worked')} v=${String(d.tot.days)} />
          <${Stat} l=${t('Wages')} v=${inr(d.tot.wages)} />
          <${Stat} l=${t('Allowances')} v=${inr(d.tot.allow)} />
          <${Stat} l=${t('Overtime')} v=${inr(d.tot.ot)} />
          <${Stat} l=${t('Total labour cost')} v=${inr(d.tot.total)} />
          <${Stat} l=${t('Wages to pay')} v=${inr(d.tot.unpaid)} c=${d.tot.unpaid > 0 ? C_AMBER : null} />
        </div>
        <div className="rpt-h">${t('Cost by worker')}</div>
        ${max > 0 ? d.rows.map((x) => html`<${Bar} key=${x.key} label=${x.label} value=${x.total} max=${max} color="#0369a1" text=${inr(x.total)} />`) : html`<div className="rpt-note">${t('Nothing to chart.')}</div>`}
        <div className="table-wrap"><table className="table">
          <thead><tr><th>${t('Worker')}</th><th className="num">${t('Days')}</th><th className="num">${t('Wages')}</th><th className="num">${t('Allow.')}</th><th className="num">${t('OT')}</th><th className="num">${t('Total')}</th></tr></thead>
          <tbody>${d.rows.map((x) => html`<tr key=${x.key}><td>${x.label}</td><td className="num">${x.days}</td><td className="num">${inr(x.wages)}</td><td className="num">${inr(x.allow)}</td><td className="num">${inr(x.ot)}</td><td className="num">${inr(x.total)}</td></tr>`)}
            <tr className="total-row"><td>${t('Total')}</td><td className="num">${d.tot.days}</td><td className="num">${inr(d.tot.wages)}</td><td className="num">${inr(d.tot.allow)}</td><td className="num">${inr(d.tot.ot)}</td><td className="num">${inr(d.tot.total)}</td></tr></tbody></table></div>
      <//>`}
    </div>`;
  }

  /* kind = 'material' (materials only) or 'other' (vehicle, utility, rent, other) */
  function SiteCosts({ site, kind, f, r, siteSet, onBackSite }) {
    const { state, lang } = useCtx();
    const isMat = kind === 'material';
    const d = useMemo(() => {
      const f2 = { ...f, siteIds: [], payBy: 'all', supKeys: [] };
      const list = (state.expenses || []).filter((e) => e.siteId === site.id && (isMat ? e.category === 'material' : e.category !== 'material') && expMatch(e, f2, r, siteSet))
        .slice().sort((a, b) => b.date.localeCompare(a.date));
      const gm = {}; let total = 0, rec = 0;
      const dn = supDisplay(state);
      list.forEach((e) => {
        const a = num0(e.amount); total += a; if (e.billable) rec += a;
        const key = isMat ? supKey(e.supplier) : e.category;
        const label = isMat ? (key ? dn[key] || e.supplier : t('No supplier')) : catLabel(e.category);
        const x = gm[key] || (gm[key] = { key, label, total: 0, n: 0 }); x.total += a; x.n++;
      });
      const groups = Object.values(gm).map((x) => ({ ...x, total: r2(x.total) })).sort((a, b) => b.total - a.total);
      return { list, groups, total: r2(total), rec: r2(rec), our: r2(total - rec) };
    }, [state.expenses, state.supplierPayments, site.id, f, r, siteSet, kind, lang]);
    const ft = siteFt(site, f, state);
    const name = isMat ? t('Materials') : t('Other costs');
    const gmax = Math.max(0, ...d.groups.map((x) => x.total));
    const line = (x) => fmtDate(x.date) + ' ' + catLabel(x.category) + ' ' + inr(x.amount) + (x.supplier ? ' ' + t('from {sup}', { sup: x.supplier }) : '') + (expPay(x) === 'credit' ? ' [' + t('credit') + ']' : '') + (x.billable ? ' [' + t('recover') + ']' : '');
    const summary = headLines(t('SitePay – {name}: {site}', { name, site: site.name }), ft)
      .concat([t('Total {total}, Our cost {our}, To recover from client {rec}', { total: inr(d.total), our: inr(d.our), rec: inr(d.rec) }), ''])
      .concat(d.groups.map((x) => x.label + ': ' + inr(x.total)))
      .concat(d.list.length ? ['', t('Entries:')].concat(d.list.slice(0, 12).map(line)) : []).join('\n');
    return html`<div>
      <div className="row" style=${{ marginBottom: 8 }}><button className="btn btn-ghost btn-sm" onClick=${onBackSite}>${'‹ ' + t('Back to site')}</button></div>
      ${d.list.length === 0 ? html`<div className="empty">${isMat ? t('No materials recorded at this site for these filters.') : t('No other costs recorded at this site for these filters.')}</div>` : html`<${Rpt} title=${t('{name} – {site}', { name, site: site.name })} period=${periodLabel(f)} filterText=${ft} fileName=${(isMat ? 'materials-' : 'other-costs-') + site.name} summary=${summary}>
        <div className="rpt-stats">
          <${Stat} l=${t('Total')} v=${inr(d.total)} />
          <${Stat} l=${t('Our cost')} v=${inr(d.our)} />
          <${Stat} l=${t('To recover from client')} v=${inr(d.rec)} c=${d.rec > 0 ? C_AMBER : null} />
          <${Stat} l=${t('Entries')} v=${String(d.list.length)} />
        </div>
        <div className="rpt-h">${isMat ? t('By shop / supplier') : t('By category')}</div>
        ${gmax > 0 ? d.groups.map((x) => html`<${Bar} key=${x.key} label=${x.label} value=${x.total} max=${gmax} color=${isMat ? '#b45309' : '#0f766e'} text=${inr(x.total)} />`) : html`<div className="rpt-note">${t('Nothing to chart.')}</div>`}
        <table className="table"><thead><tr><th>${t('Date')}</th><th>${t('Details')}</th><th className="num">${t('Amount')}</th><th>${t('Type')}</th></tr></thead>
          <tbody>${d.list.map((x) => html`<tr key=${x.id}><td>${fmtDate(x.date)}</td><td>${(isMat ? '' : catLabel(x.category)) + (x.supplier ? (isMat ? '' : ' · ') + x.supplier : '') + (expPay(x) === 'credit' ? ' (' + t('Credit') + ')' : '') + (x.note ? ' · ' + x.note : '') || '–'}</td><td className="num">${inr(x.amount)}</td><td>${x.billable ? t('Recover') : t('Our cost')}</td></tr>`)}
            <tr className="total-row"><td>${t('Total')}</td><td></td><td className="num">${inr(d.total)}</td><td></td></tr></tbody></table>
      <//>`}
    </div>`;
  }

  const SiteSlice = ({ site, view, f, r, siteSet, onBackSite }) => (view === 'labour'
    ? html`<${SiteLabour} site=${site} f=${f} r=${r} siteSet=${siteSet} onBackSite=${onBackSite} />`
    : html`<${SiteCosts} site=${site} kind=${view} f=${f} r=${r} siteSet=${siteSet} onBackSite=${onBackSite} />`);

  /* used on the Site detail page: own period filter ('sview') */
  function SiteViewBlock({ site, view, onBackSite }) {
    const { state, getF } = useCtx();
    const f = getF('sview');
    const r = useMemo(() => periodRange(f), [f]);
    const siteSet = useMemo(() => new Set(state.sites.map((s) => s.id)), [state.sites]);
    return html`<div>
      <${FilterBar} fkey="sview" show=${['period']} />
      ${!validRange(r) ? html`<${ErrText} msg=${BAD_RANGE()} />` : html`<${SiteSlice} site=${site} view=${view} f=${f} r=${r} siteSet=${siteSet} onBackSite=${onBackSite} />`}
    </div>`;
  }

  /* ----- Reports: Overview (all sites at a glance) ----- */
  function OverviewReport({ f, r, siteSet, onPick }) {
    const { state, calc } = useCtx();
    const [sort, setSort] = useState('worst');
    const fo = useMemo(() => ({ ...f, empIds: [], catIds: [], payBy: 'all', supKeys: [] }), [f]);
    const d = useMemo(() => overallFigures(state, calc, fo, r, siteSet), [state, calc, fo, r, siteSet]);
    const rows = useMemo(() => {
      const a = d.rows.slice();
      if (sort === 'best') a.sort((x, y) => y.profit - x.profit || x.site.name.localeCompare(y.site.name));
      else if (sort === 'name') a.sort((x, y) => x.site.name.localeCompare(y.site.name));
      else a.sort((x, y) => x.profit - y.profit || x.site.name.localeCompare(y.site.name));
      return a;
    }, [d.rows, sort]);
    const ft = filterSummary(fo, state);
    const hasUn = d.showUn && (d.unStaff > 0 || d.unExp > 0);
    const noData = state.sites.length + state.attendance.length + (state.expenses || []).length + state.siteReceipts.length === 0;
    const pl = (x) => (x.profit >= 0 ? t('profit {amt}', { amt: inr(Math.abs(x.profit)) }) : t('loss {amt}', { amt: inr(Math.abs(x.profit)) }));
    const cp = (x) => (x.site.type === 'contract' && x.contract > 0 ? ', ' + t('{p}% of contract received', { p: pctOf(x.allContract, x.contract) }) : '');
    const summary = headLines(t('SitePay – Overview of all sites'), ft)
      .concat([t('Sites: {n}', { n: d.rows.length }) + (d.rows.length ? ' (' + statusCountText(d.counts) + ')' : ''),
        t('Money received {amt}', { amt: inr(d.received) }),
        t('Money spent {amt} (Labour {lab}, Materials {mat}, Other costs {oth})', { amt: inr(d.spent), lab: inr(d.labour), mat: inr(d.materials), oth: inr(d.other) }),
        plText(d.profit), t('Still to receive {amt}', { amt: inr(d.stillRecv) }), t('To collect from client {amt}', { amt: inr(d.collect) }), t('Wages to pay {amt}', { amt: inr(d.wages) }), t('Owe to shops {amt}', { amt: inr(d.owe) }), ''])
      .concat(rows.length ? [t('Each site:')].concat(rows.map((x) => t('{name} ({status}): {pl}, received {recv}, spent {spent}', { name: x.site.name, status: STATUS_LABEL[siteStatus(x.site)], pl: pl(x), recv: inr(x.received), spent: inr(x.cost) }) + cp(x))) : [])
      .concat(hasUn ? [t('Not assigned to a site: spent {amt}', { amt: inr(r2(d.unStaff + d.unExp)) })] : []).join('\n');
    if (noData) return html`<div className="empty">${t('Nothing to show yet. Add a site, mark attendance or add an expense and this page fills up.')}</div>`;
    if (!rows.length && !hasUn && d.received === 0 && d.spent === 0) return html`<${NoMatch} fkey="rpt" />`;
    return html`<div>
      <div className="row" style=${{ marginBottom: 8, alignItems: 'center' }}>
        <span className="muted">${t('Sort sites')}</span>
        <div className="chips">${[['worst', t('Worst first')], ['best', t('Best first')], ['name', t('Name')]].map(([k, l]) => html`<button key=${k} className=${sort === k ? 'chip on' : 'chip'} onClick=${() => setSort(k)}>${l}</button>`)}</div>
      </div>
      <${Rpt} title=${t('Overview – all sites')} period=${periodLabel(f)} filterText=${ft} fileName="overview" summary=${summary}>
        <div className="rpt-stats">
          <${Stat} l=${t('Sites')} v=${d.rows.length ? d.rows.length + ' (' + statusCountText(d.counts) + ')' : '0'} />
          <${Stat} l=${t('Money received')} v=${inr(d.received)} c=${C_GREEN} />
          <${Stat} l=${t('Money spent')} v=${inr(d.spent)} />
          <${Stat} l=${d.profit >= 0 ? t('Profit') : t('Loss')} v=${inr(Math.abs(d.profit))} c=${d.profit >= 0 ? C_GREEN : C_RED} />
          <${Stat} l=${t('Labour')} v=${inr(d.labour)} />
          <${Stat} l=${t('Materials')} v=${inr(d.materials)} />
          <${Stat} l=${t('Other costs')} v=${inr(d.other)} />
          <${Stat} l=${t('Still to receive')} v=${inr(d.stillRecv)} />
          <${Stat} l=${t('To collect from client')} v=${inr(d.collect)} c=${d.collect > 0 ? C_AMBER : null} />
          <${Stat} l=${t('Wages to pay')} v=${inr(d.wages)} c=${d.wages > 0 ? C_AMBER : null} />
          <${Stat} l=${t('Owe to shops')} v=${inr(d.owe)} c=${d.owe > 0 ? C_AMBER : null} />
        </div>
        <div className="rpt-h">${t('Where the money went')}</div>
        ${d.spent > 0 ? html`<${Donut} slices=${costSlices(d.labour, d.byCat)} total=${d.spent} />` : html`<div className="rpt-note">${t('No money spent in this period.')}</div>`}
        <div className="rpt-h">${t('All sites at a glance')}</div>
        ${rows.length === 0 ? html`<div className="rpt-note">${t('No sites match.')}</div>` : rows.map((x) => html`<div className="ov-row" key=${x.site.id} role="button" tabIndex="0" onClick=${() => onPick(x.site.id)}
          onKeyDown=${(e) => { if (e.key === 'Enter') onPick(x.site.id); }}>
          <div className="ov-top"><span className="ov-name">${x.site.name}</span><${StatusPill} site=${x.site} /><span className="spacer"></span><${PlPill} v=${x.profit} /></div>
          <${RvS} received=${x.received} spent=${x.cost} />
          ${x.site.type === 'contract' && x.contract > 0 && html`<div className="ov-tape"><div className="ov-tape-l">${t('{p}% of contract received', { p: pctOf(x.allContract, x.contract) })}</div>
            <${TapeBar} value=${x.allContract} max=${x.contract} label=${t('{p}% of contract received', { p: pctOf(x.allContract, x.contract) })} /></div>`}
        </div>`)}
        ${hasUn && html`<div className="ov-row ov-plain"><div className="ov-top"><span className="ov-name">${t('Not assigned to a site')}</span><span className="spacer"></span><b>${t('{amt} spent', { amt: inr(r2(d.unStaff + d.unExp)) })}</b></div></div>`}
        <div className="rpt-note">${t('Money spent = labour (wages, allowances, overtime) + materials and other costs. Still to receive, To collect and Owe to shops are all-time figures.')}</div>
      <//>
      <div className="muted" style=${{ marginTop: 6 }}>${t('Tap a site to open its Profit / Loss report.')}</div>
    </div>`;
  }

  function AllSitesReport({ f, r, siteSet, onPick }) {
    const { state, calc } = useCtx();
    const d = useMemo(() => {
      const rows = state.sites.filter((s) => !f.siteIds.length || f.siteIds.includes(s.id)).map((s) => siteFigures(state, calc, s, f, r, siteSet));
      const showUn = !f.siteIds.length || f.siteIds.includes('none');
      let un = 0, unExp = 0;
      if (showUn) {
        state.attendance.forEach((rec) => { if (recSite(rec, siteSet) === 'none' && recMatch(rec, f, r, siteSet)) un += calc(rec).total; });
        (state.expenses || []).forEach((e) => { if (recSite(e, siteSet) === 'none' && expMatch(e, { ...f, payBy: 'all', supKeys: [] }, r, siteSet)) unExp += num0(e.amount); });
      }
      un = r2(un); unExp = r2(unExp);
      const received = r2(rows.reduce((s, x) => s + x.received, 0));
      const staff = r2(rows.reduce((s, x) => s + x.staff, 0) + un);
      const exp = r2(rows.reduce((s, x) => s + x.exp, 0) + unExp);
      const recover = r2(rows.reduce((s, x) => s + x.pending, 0));
      const cost = r2(staff + exp);
      return { rows, un, unExp, showUn, received, staff, exp, recover, cost, profit: r2(received - cost) };
    }, [state, calc, f, r, siteSet]);
    const max = Math.max(1, ...d.rows.map((x) => Math.max(x.received, x.cost)));
    const ft = filterSummary(f, state, true);
    const hasUn = d.showUn && (d.un > 0 || d.unExp > 0);
    const summary = headLines(t('SitePay – All sites profit / loss'), ft)
      .concat(d.rows.map((x) => t('{name}: received {recv}, labour {lab}, expenses {exp}', { name: x.site.name, recv: inr(x.received), lab: inr(x.staff), exp: inr(x.exp) })
        + (x.pending > 0 ? ', ' + t('to recover {amt}', { amt: inr(x.pending) }) : '') + ', ' + plText(x.profit)))
      .concat(hasUn ? [t('Not assigned to a site: labour {lab}, expenses {exp}', { lab: inr(d.un), exp: inr(d.unExp) })] : [])
      .concat(['', t('Total received {amt}', { amt: inr(d.received) }), t('Total labour cost {amt}', { amt: inr(d.staff) }), t('Total expenses {amt}', { amt: inr(d.exp) }), t('To recover {amt}', { amt: inr(d.recover) }), plText(d.profit), NOTE()]).join('\n');
    const empty = state.sites.length === 0 && !hasUn;
    return html`<div>
      ${empty ? html`<div className="empty">${t('No sites yet.')}</div>` : d.rows.length === 0 && !hasUn ? html`<${NoMatch} fkey="rpt" />` : html`<${Rpt} title=${t('All sites – Profit / Loss')} period=${periodLabel(f)}
        filterText=${ft} fileName="sites-pl" summary=${summary}>
        <div>
          <div className="table-wrap"><table className="table"><thead><tr><th>${t('Site')}</th><th className="num">${t('Received')}</th><th className="num">${t('Labour')}</th><th className="num">${t('Expenses')}</th><th className="num">${t('To recover')}</th><th className="num">${t('Profit / Loss')}</th></tr></thead>
            <tbody>
              ${d.rows.map((x) => html`<tr key=${x.site.id}><td>${x.site.name}</td><td className="num">${inr(x.received)}</td><td className="num">${inr(x.staff)}</td><td className="num">${inr(x.exp)}</td>
                <td className="num">${x.pending > 0 ? inr(x.pending) : '–'}</td>
                <td className="num" style=${{ color: x.profit >= 0 ? C_GREEN : C_RED, fontWeight: 600 }}>${inr(x.profit)}</td></tr>`)}
              ${hasUn && html`<tr><td>${t('No site')}</td><td className="num">–</td><td className="num">${inr(d.un)}</td><td className="num">${inr(d.unExp)}</td><td className="num">–</td>
                <td className="num" style=${{ color: C_RED, fontWeight: 600 }}>${inr(-(d.un + d.unExp))}</td></tr>`}
              <tr className="total-row"><td>${t('Total')}</td><td className="num">${inr(d.received)}</td><td className="num">${inr(d.staff)}</td><td className="num">${inr(d.exp)}</td><td className="num">${d.recover > 0 ? inr(d.recover) : '–'}</td>
                <td className="num" style=${{ color: d.profit >= 0 ? C_GREEN : C_RED }}>${inr(d.profit)}</td></tr>
            </tbody></table></div>
          ${d.rows.length > 0 && html`<div>
            <div className="rpt-h">${t('Received vs Cost (labour + expenses)')}</div>
            <div className="rpt-legend"><span><i style=${{ background: C_GREEN }}></i>${t('Received')}</span><span><i style=${{ background: C_AMBER }}></i>${t('Cost')}</span></div>
            ${d.rows.map((x) => html`<div className="rpt-group" key=${x.site.id}>
              <div className="rpt-group-name">${x.site.name} · <${PlSpan} v=${x.profit} /></div>
              <${Bar} label=${t('Received')} value=${x.received} max=${max} color=${C_GREEN} text=${inr(x.received)} />
              <${Bar} label=${t('Cost')} value=${x.cost} max=${max} color=${C_AMBER} text=${inr(x.cost)} />
            </div>`)}
          </div>`}
        </div>
        <div className="rpt-note">${NOTE()}</div>
      <//>`}
      ${d.rows.length > 0 && html`<div className="card-title" style=${{ margin: '14px 0 6px' }}>${t('Site reports')}</div>
        <div className="list">${d.rows.map((x) => html`<div className="card" key=${x.site.id} style=${{ cursor: 'pointer' }} onClick=${() => onPick(x.site.id)}>
          <div className="card-row"><span className="card-title">${x.site.name}</span><span className=${x.profit >= 0 ? 'amount amount-pos' : 'amount amount-neg'}>${plText(x.profit)}</span></div>
        </div>`)}</div>`}
    </div>`;
  }

  function SiteReport({ site, f, r, siteSet, onBack, full }) {
    const { state, calc, goSite, empMap } = useCtx();
    const [view, setView] = useState('overall');
    const g = useMemo(() => siteFigures(state, calc, site, f, r, siteSet), [state, calc, site, f, r, siteSet]);
    const receipts = useMemo(() => state.siteReceipts.filter((x) => x.siteId === site.id && (!r.from || x.date >= r.from) && (!r.to || x.date <= r.to))
      .slice().sort((a, b) => b.date.localeCompare(a.date)), [state.siteReceipts, site.id, r]);
    const exps = useMemo(() => (state.expenses || []).filter((e) => e.siteId === site.id && expMatch(e, { ...f, siteIds: [], payBy: 'all', supKeys: [] }, r, siteSet))
      .slice().sort((a, b) => b.date.localeCompare(a.date)), [state.expenses, site.id, f, r, siteSet]);
    /* full (single-site) report extras: labour by worker + purchases by shop */
    const workers = useMemo(() => {
      if (!full) return { rows: [], days: 0, total: 0 };
      const f2 = { ...f, siteIds: [], payBy: 'all', supKeys: [] }, m = {}; let days = 0, total = 0;
      state.attendance.forEach((rec) => {
        if (rec.siteId !== site.id || !recMatch(rec, f2, r, siteSet)) return;
        const a = calc(rec), e = empMap[rec.employeeId];
        const x = m[rec.employeeId] || (m[rec.employeeId] = { key: rec.employeeId, label: e ? e.name : t('Unknown'), days: 0, total: 0 });
        x.days++; x.total += a.total; days++; total += a.total;
      });
      return { rows: Object.values(m).map((x) => ({ ...x, total: r2(x.total) })).sort((a, b) => b.total - a.total || a.label.localeCompare(b.label)), days, total: r2(total) };
    }, [full, state.attendance, calc, empMap, site.id, f, r, siteSet]);
    const shops = useMemo(() => {
      if (!full) return { rows: [], total: 0 };
      const dn = supDisplay(state), m = {};
      exps.forEach((e) => { const k = supKey(e.supplier); if (!k) return; const x = m[k] || (m[k] = { key: k, label: dn[k] || e.supplier, n: 0, total: 0 }); x.n++; x.total += num0(e.amount); });
      const rows = Object.values(m).map((x) => ({ ...x, total: r2(x.total) })).sort((a, b) => b.total - a.total);
      return { rows, total: r2(rows.reduce((sum, x) => sum + x.total, 0)) };
    }, [full, exps, state]);
    const max = Math.max(1, g.received, g.cost, Math.abs(g.profit));
    const pct = (v) => (g.cost > 0 ? Math.round((v / g.cost) * 100) : 0);
    const showExp = g.contract != null && f.period === 'all' && !f.empIds.length && f.status === 'all';
    const ft = filterSummary({ ...f, siteIds: [] }, state, true).replace('All sites · ', '');
    const siteKind = site.type === 'contract' ? t('Contract site') : t('Normal site');
    const summary = headLines(t('SitePay – Site profit / loss: {name}', { name: site.name }), siteKind + ' · ' + ft)
      .concat([t('Received {amt}', { amt: inr(g.received) }), t('Labour cost {amt} (Wages {wages}, Allowances {allow}, OT {ot})', { amt: inr(g.staff), wages: inr(g.wages), allow: inr(g.allow), ot: inr(g.ot) }),
        t('Expenses {amt}', { amt: inr(g.exp) }) + ' (' + EXP_CATS.map((c) => c[1] + ' ' + inr(g.byCat[c[0]])).join(', ') + ')', t('Total cost {amt}', { amt: inr(g.cost) }), plText(g.profit),
        t('Pending to recover {amt}', { amt: inr(g.pending) }) + (g.over > 0 ? ' (' + t('Extra received {amt}', { amt: inr(g.over) }) + ')' : ''), t('Profit if everything is collected {amt}', { amt: inr(showExp ? g.expected : g.collect) })])
      .concat(g.contract != null ? [t('Contract value (all time) {amt}', { amt: inr(g.contract) }), t('Balance to receive on contract (all time) {amt}', { amt: inr(g.balance) })] : [])
      .concat(receipts.length ? ['', t('Payments received:')].concat(receipts.slice(0, 12).map((x) => fmtDate(x.date) + ' ' + inr(x.amount) + (rcKind(x) === 'extra' ? ' [' + t('extra') + ']' : '') + (x.note ? ' (' + x.note + ')' : ''))) : [])
      .concat(exps.length ? ['', t('Expenses:')].concat(exps.slice(0, 12).map((x) => fmtDate(x.date) + ' ' + catLabel(x.category) + ' ' + inr(x.amount) + (x.supplier ? ' ' + t('from {sup}', { sup: x.supplier }) : '') + (expPay(x) === 'credit' ? ' [' + t('credit') + ']' : '') + (x.billable ? ' [' + t('recover') + ']' : '') + (x.note ? ' (' + x.note + ')' : ''))) : [])
      .concat(full && workers.rows.length ? ['', t('Labour:')].concat(workers.rows.map((x) => x.label + ': ' + dayText(x.days) + ', ' + inr(x.total))) : [])
      .concat(full && shops.rows.length ? ['', t('Suppliers:')].concat(shops.rows.map((x) => x.label + ': ' + inr(x.total))) : [])
      .concat(['', NOTE()]).join('\n');
    return html`<div>
      <div className="row" style=${{ marginBottom: 8 }}><button className="btn btn-ghost btn-sm" onClick=${onBack}>${'‹ ' + t('Back')}</button>
        <span className="spacer"></span><button className="btn btn-ghost btn-sm" onClick=${() => goSite(site.id)}>${t('Back to site')}</button></div>
      <${SiteViewChips} view=${view} setView=${setView} />
      ${view !== 'overall' ? html`<${SiteSlice} site=${site} view=${view} f=${f} r=${r} siteSet=${siteSet} onBackSite=${() => goSite(site.id)} />` : html`<${Rpt} title=${t('Site profit / loss – {name}', { name: site.name })} period=${siteKind + ' · ' + periodLabel(f)}
        filterText=${ft} fileName=${'site-' + site.name} summary=${summary}>
        <div className="rpt-stats">
          <${Stat} l=${t('Received')} v=${inr(g.received)} />
          <${Stat} l=${t('Labour cost')} v=${inr(g.staff)} />
          <${Stat} l=${t('Expenses')} v=${inr(g.exp)} />
          <${Stat} l=${t('Total cost')} v=${inr(g.cost)} />
          <${Stat} l=${g.profit >= 0 ? t('Profit') : t('Loss')} v=${inr(Math.abs(g.profit))} c=${g.profit >= 0 ? C_GREEN : C_RED} />
          <${Stat} l=${t('Pending to recover')} v=${inr(g.pending)} c=${g.pending > 0 ? C_AMBER : null} />
          ${g.over > 0 && html`<${Stat} l=${t('Extra received')} v=${inr(g.over)} c=${C_GREEN} />`}
          <${Stat} l=${t('Profit if everything is collected')} v=${inr(showExp ? g.expected : g.collect)} c=${(showExp ? g.expected : g.collect) >= 0 ? C_GREEN : C_RED} />
          ${g.contract != null && html`<${Stat} l=${t('Contract value (all time)')} v=${inr(g.contract)} />`}
          ${g.contract != null && html`<${Stat} l=${t('Balance to receive (all time)')} v=${inr(g.balance)} />`}
        </div>
        <div className="rpt-h">${t('Received vs Cost')}</div>
        <${Bar} label=${t('Received')} value=${g.received} max=${max} color=${C_GREEN} text=${inr(g.received)} />
        <${Bar} label=${t('Cost')} value=${g.cost} max=${max} color=${C_AMBER} text=${inr(g.cost)} />
        <${Bar} label=${g.profit >= 0 ? t('Profit') : t('Loss')} value=${Math.abs(g.profit)} max=${max} color=${g.profit >= 0 ? C_GREEN : C_RED} text=${inr(Math.abs(g.profit))} />
        <div className="rpt-h">${t('Where the money went')}</div>
        ${g.cost > 0 ? html`<${Donut} slices=${costSlices(g.staff, g.byCat)} total=${g.cost} />` : html`<div className="rpt-note">${t('No money spent in this period.')}</div>`}
        <div className="rpt-h">${t('Cost breakdown')}</div>
        <${Bar} label=${t('Wages')} value=${g.wages} max=${g.cost} color=${C_AMBER} text=${pct(g.wages) + '% · ' + inr(g.wages)} />
        <${Bar} label=${t('Allowances')} value=${g.allow} max=${g.cost} color="#0369a1" text=${pct(g.allow) + '% · ' + inr(g.allow)} />
        <${Bar} label=${t('OT')} value=${g.ot} max=${g.cost} color="#7c3aed" text=${pct(g.ot) + '% · ' + inr(g.ot)} />
        ${EXP_CATS.map(([k, l], i) => html`<${Bar} key=${k} label=${l} value=${g.byCat[k]} max=${g.cost} color=${['#be123c', '#0f766e', '#4d7c0f', '#a16207', '#57534e'][i]} text=${pct(g.byCat[k]) + '% · ' + inr(g.byCat[k])} />`)}
        <div className="rpt-h">${t('Payments received')}</div>
        ${receipts.length === 0 ? html`<div className="rpt-note">${t('No payments in this period.')}</div>` : html`<table className="table"><thead><tr><th>${t('Date')}</th><th className="num">${t('Amount')}</th><th>${t('Note')}</th></tr></thead>
          <tbody>${receipts.map((x) => html`<tr key=${x.id}><td>${fmtDate(x.date)}</td><td className="num">${inr(x.amount)}</td><td>${(rcKind(x) === 'extra' ? '[' + t('Extra') + '] ' : '') + (x.note || '')}</td></tr>`)}</tbody></table>`}
        <div className="rpt-h">${t('Expenses')}</div>
        ${exps.length === 0 ? html`<div className="rpt-note">${t('No expenses in this period.')}</div>` : html`<table className="table"><thead><tr><th>${t('Date')}</th><th>${t('Category')}</th><th className="num">${t('Amount')}</th><th>${t('Type')}</th></tr></thead>
          <tbody>${exps.map((x) => html`<tr key=${x.id}><td>${fmtDate(x.date)}</td><td>${catLabel(x.category)}${x.supplier ? ' · ' + x.supplier : ''}${expPay(x) === 'credit' ? ' (' + t('Credit') + ')' : ''}${x.note ? ' · ' + x.note : ''}</td><td className="num">${inr(x.amount)}</td><td>${x.billable ? t('Recover') : t('Our cost')}</td></tr>`)}</tbody></table>`}
        ${full && html`<div className="rpt-h">${t('Labour (attendance)')}</div>
          ${workers.rows.length === 0 ? html`<div className="rpt-note">${t('No attendance in this period.')}</div>` : html`<table className="table"><thead><tr><th>${t('Worker')}</th><th className="num">${t('Days')}</th><th className="num">${t('Total')}</th></tr></thead>
            <tbody>${workers.rows.map((x) => html`<tr key=${x.key}><td>${x.label}</td><td className="num">${x.days}</td><td className="num">${inr(x.total)}</td></tr>`)}
              <tr className="total-row"><td>${t('Total')}</td><td className="num">${workers.days}</td><td className="num">${inr(workers.total)}</td></tr></tbody></table>`}
          <div className="rpt-h">${t('Suppliers')}</div>
          ${shops.rows.length === 0 ? html`<div className="rpt-note">${t('No purchases from shops in this period.')}</div>` : html`<table className="table"><thead><tr><th>${t('Shop / supplier')}</th><th className="num">${t('Bills')}</th><th className="num">${t('Amount')}</th></tr></thead>
            <tbody>${shops.rows.map((x) => html`<tr key=${x.key}><td>${x.label}</td><td className="num">${x.n}</td><td className="num">${inr(x.total)}</td></tr>`)}
              <tr className="total-row"><td>${t('Total')}</td><td></td><td className="num">${inr(shops.total)}</td></tr></tbody></table>`}`}
        <div className="rpt-note">${NOTE()}</div>
      <//>`}
    </div>`;
  }

  /* ---------- Expenses report ---------- */
  const monthLabel = (k) => { const d = parseDate(k + '-01'); return MONTHS[curLang === 'ml' ? 'ml' : 'en'][d.getMonth()] + ' ' + d.getFullYear(); };

  function ExpensesReport({ f, r, siteSet }) {
    const { state, setF, goSite, lang } = useCtx();
    const [group, setGroup] = useState('cat');
    const d = useMemo(() => {
      const siteName = Object.create(null); state.sites.forEach((s) => { siteName[s.id] = s.name; });
      const list = (state.expenses || []).filter((e) => expMatch(e, f, r, siteSet));
      const dn = supDisplay(state);
      const gm = Object.create(null), tt = { count: 0, total: 0, rec: 0, credit: 0 };
      list.forEach((e) => {
        const amt = num0(e.amount), rec = isRecover(e, siteSet) ? amt : 0, cr = expPay(e) === 'credit' ? amt : 0;
        let key, label;
        if (group === 'cat') { key = e.category; label = catLabel(key); }
        else if (group === 'site') { key = recSite(e, siteSet); label = key === 'none' ? t('No site') : siteName[key]; }
        else if (group === 'supplier') { key = supKey(e.supplier); label = key ? dn[key] || e.supplier : t('No supplier'); }
        else { key = e.date.slice(0, 7); label = monthLabel(key); }
        const x = gm[key] || (gm[key] = { key, label, count: 0, total: 0, rec: 0, credit: 0 });
        [x, tt].forEach((o) => { o.count++; o.total += amt; o.rec += rec; o.credit += cr; });
      });
      const fin = (o) => ({ ...o, total: r2(o.total), rec: r2(o.rec), credit: r2(o.credit), our: r2(o.total - o.rec) });
      const rows = Object.values(gm).map(fin);
      if (group === 'month') rows.sort((a, b) => b.key.localeCompare(a.key));
      else if (group === 'site') rows.sort((a, b) => (a.key === 'none') - (b.key === 'none') || a.label.localeCompare(b.label));
      else if (group === 'supplier') rows.sort((a, b) => (a.key === '') - (b.key === '') || b.total - a.total || a.label.localeCompare(b.label));
      else rows.sort((a, b) => b.total - a.total);
      /* outstanding per site (all time, ignores period and category) */
      const bill = {}, extra = {};
      (state.expenses || []).forEach((e) => { if (e.billable && e.siteId) bill[e.siteId] = (bill[e.siteId] || 0) + num0(e.amount); });
      state.siteReceipts.forEach((x) => { if (rcKind(x) === 'extra') extra[x.siteId] = (extra[x.siteId] || 0) + num0(x.amount); });
      const sites = state.sites.filter((s) => !f.siteIds.length || f.siteIds.includes(s.id));
      const out = sites.map((s) => ({ site: s, amt: r2((bill[s.id] || 0) - (extra[s.id] || 0)) })).filter((x) => x.amt > 0).sort((a, b) => b.amt - a.amt);
      const outTotal = r2(out.reduce((s, x) => s + x.amt, 0));
      let recovered = 0;
      state.siteReceipts.forEach((x) => {
        if (rcKind(x) !== 'extra' || !sites.some((s) => s.id === x.siteId)) return;
        if ((r.from && x.date < r.from) || (r.to && x.date > r.to)) return;
        recovered += num0(x.amount);
      });
      return { rows, tot: fin(tt), out, outTotal, recovered: r2(recovered), count: list.length };
    }, [state.expenses, state.sites, state.siteReceipts, state.supplierPayments, f, r, siteSet, group, lang]);
    const ft = filterSummary(f, state, true, true) + ' · ' + t('Grouped by {g}', { g: EXP_GROUPS[group] });
    const tap = (x) => {
      if (group === 'cat') setF('rpt', { catIds: [x.key] });
      else if (group === 'site') setF('rpt', { siteIds: [x.key] });
      else if (group === 'supplier') setF('rpt', { supKeys: [x.key] });
      else setF('rpt', { period: 'custom', from: x.key + '-01', to: dstr(new Date(Number(x.key.slice(0, 4)), Number(x.key.slice(5, 7)), 0)) });
    };
    const summary = headLines(t('SitePay – Expenses'), ft)
      .concat([t('Total expenses {total}, Our cost {our}, Recover {rec}, Bought on credit {cr}', { total: inr(d.tot.total), our: inr(d.tot.our), rec: inr(d.tot.rec), cr: inr(d.tot.credit) }),
        t('To recover (all time) {amt}, Recovered {rcv}', { amt: inr(d.outTotal), rcv: inr(d.recovered) }), ''])
      .concat(d.rows.map((x) => t('{label}: {n} items, total {total}, our cost {our}, recover {rec}, credit {cr}', { label: x.label, n: x.count, total: inr(x.total), our: inr(x.our), rec: inr(x.rec), cr: inr(x.credit) })))
      .concat(d.out.length ? ['', t('To recover by site:')].concat(d.out.map((x) => x.site.name + ': ' + inr(x.amt))) : []).join('\n');
    return html`<div>
      <div className="row" style=${{ marginBottom: 8, alignItems: 'center' }}>
        <span className="muted">${t('Group by')}</span>
        <div className="chips">${['cat', 'site', 'month', 'supplier'].map((k) => html`<button key=${k} className=${group === k ? 'chip on' : 'chip'} onClick=${() => setGroup(k)}>${EXP_GROUPS[k]}</button>`)}</div>
      </div>
      ${(state.expenses || []).length === 0 ? html`<div className="empty">${t('No expenses yet.')}</div>`
        : d.count === 0 ? html`<${NoMatch} fkey="rpt" />` : html`<div>
        <${Rpt} title=${t('Expenses')} period=${periodLabel(f)} filterText=${ft} fileName=${'expenses-by-' + group} summary=${summary}>
          <div className="rpt-stats">
            <${Stat} l=${t('Total expenses')} v=${inr(d.tot.total)} />
            <${Stat} l=${t('Our cost')} v=${inr(d.tot.our)} />
            <${Stat} l=${t('Bought on credit')} v=${inr(d.tot.credit)} />
            <${Stat} l=${t('To recover (all time)')} v=${inr(d.outTotal)} c=${d.outTotal > 0 ? C_AMBER : null} />
            <${Stat} l=${t('Recovered')} v=${inr(d.recovered)} c=${C_GREEN} />
          </div>
          <div className="table-wrap"><table className="table">
            <thead><tr><th>${EXP_GROUPS[group]}</th><th className="num">${t('Count')}</th><th className="num">${t('Total')}</th><th className="num">${t('Our cost')}</th><th className="num">${t('Recover')}</th><th className="num">${t('Credit')}</th></tr></thead>
            <tbody>
              ${d.rows.map((x) => html`<tr key=${x.key} style=${{ cursor: 'pointer' }} onClick=${() => tap(x)}>
                <td>${x.label}</td><td className="num">${x.count}</td><td className="num">${inr(x.total)}</td><td className="num">${inr(x.our)}</td><td className="num">${inr(x.rec)}</td><td className="num">${inr(x.credit)}</td></tr>`)}
              <tr className="total-row"><td>${t('Total')}</td><td className="num">${d.tot.count}</td><td className="num">${inr(d.tot.total)}</td><td className="num">${inr(d.tot.our)}</td><td className="num">${inr(d.tot.rec)}</td><td className="num">${inr(d.tot.credit)}</td></tr>
            </tbody></table></div>
        <//>
        <div className="muted" style=${{ marginTop: 6 }}>${t('Tap a row to filter by it.')}</div>
      </div>`}
      ${d.out.length > 0 && html`<div>
        <div className="card-title" style=${{ margin: '14px 0 6px' }}>${t('To recover')}</div>
        <div className="muted" style=${{ marginBottom: 6 }}>${t('Outstanding per site, all time (period and category are ignored). Tap to open the site.')}</div>
        <div className="list">${d.out.map((x) => html`<div className="card" key=${x.site.id} style=${{ cursor: 'pointer' }} onClick=${() => goSite(x.site.id)}>
          <div className="card-row"><span className="card-title">${x.site.name}</span><span className="amount amount-warn">${inr(x.amt)}</span></div>
        </div>`)}</div>
      </div>`}
    </div>`;
  }

  /* ---------- Suppliers ---------- */
  /* record / edit a payment made to a supplier. supplier = fixed name (pay-now button), pay = payment being edited, neither = pick a name */
  function SupPayForm({ supplier, pay, close }) {
    const { state, update, open } = useCtx();
    const led = supplierLedger(state);
    const [name, setName] = useState(pay ? pay.supplier : supplier || '');
    const cur = led.find((x) => x.key === supKey(name));
    const owed = cur ? r2(cur.credit - cur.paid + (pay ? pay.amount : 0)) : 0; /* owed before this payment */
    const [amt, setAmt] = useState(pay ? String(pay.amount) : cur && cur.still > 0 ? String(cur.still) : '');
    const [date, setDate] = useState(pay ? pay.date : todayStr());
    const [note, setNote] = useState(pay ? pay.note || '' : '');
    const [err, setErr] = useState('');
    const [sel, setSel] = useState(''); /* picker mode: '' none, '__new' typing a new name, else supplier key */
    const fixed = !!(pay || supplier);
    const pickSup = (v) => {
      setSel(v); setErr('');
      if (v === '__new' || !v) { setName(''); setAmt(''); return; }
      const x = led.find((y) => y.key === v);
      if (x) { setName(x.name); setAmt(x.still > 0 ? String(x.still) : ''); }
    };
    const shown = cur ? cur.name : name.trim().slice(0, 60);
    const liveA = parseNum(amt), liveOk = isFinite(liveA) && liveA > 0, liveLeft = liveOk ? r2(owed - liveA) : 0;
    const save = () => {
      if (!shown) return setErr(t('Enter the shop / supplier name.'));
      const a = parseNum(amt);
      if (!(a > 0)) return setErr(t('Enter an amount greater than 0.'));
      if (!date) return setErr(t('Pick a date.'));
      const amount = r2(a), nt = note.trim().slice(0, 300);
      const over = r2(amount - owed);
      const doSave = () => {
        if (pay) update((s) => ({ ...s, supplierPayments: (s.supplierPayments || []).map((x) => (x.id === pay.id ? { ...x, amount, date, note: nt } : x)) }));
        else update((s) => ({ ...s, supplierPayments: [...(s.supplierPayments || []), { id: uid(), supplier: shown, amount, date, note: nt }] }));
        close();
      };
      askConfirm(open, { title: pay ? t('Save changes to this payment?') : t('Record {amt} paid to {name}?', { amt: inr(amount), name: shown }), label: pay ? t('Save changes') : t('Record payment'), danger: false, onYes: doSave,
        body: html`<div>
          <div>${t('{amt} paid to {name} on {date}.', { amt: inr(amount), name: shown, date: fmtDate(date) })}</div>
          ${over > 0 ? html`<div className="muted">${t('This is {over} more than you owe {name}. The extra {over} will show as Advance paid.', { over: inr(over), name: shown })}</div>`
            : html`<div className="muted">${t('Still to pay {name} after this: {amt}.', { name: shown, amt: inr(Math.max(0, r2(owed - amount))) })}</div>`}
          <div className="muted">${t('This only records the payment here; it does not transfer money.')}</div></div>` });
    };
    const del = () => askConfirm(open, { title: t('Delete this payment?'), label: t('Delete payment'), danger: true,
      body: html`<div>${t('{amt} paid to {name} on {date} will be deleted.', { amt: inr(pay.amount), name: pay.supplier, date: fmtDate(pay.date) })}
        <div className="muted">${t('What you still owe {name} goes up by {amt}. This cannot be undone.', { name: pay.supplier, amt: inr(pay.amount) })}</div></div>`,
      onYes: () => { update((s) => ({ ...s, supplierPayments: (s.supplierPayments || []).filter((x) => x.id !== pay.id) })); close(); } });
    return html`<${Modal} sheet=${true} title=${pay ? t('Edit payment to supplier') : t('Pay supplier')} onClose=${close}
      actions=${html`<button className="btn btn-ghost" onClick=${close}>${t('Cancel')}</button>
        ${pay && html`<button className="btn btn-danger" onClick=${del}>${t('Delete')}</button>`}
        <button className="btn btn-primary" onClick=${save}>${t('Save')}</button>`}>
      ${fixed ? html`<div className="card-title" style=${{ marginBottom: 6 }}>${shown}</div>`
        : html`<${Field} label=${t('Shop / supplier')}>
          <select className="select" id="sup-pick" value=${sel} onChange=${(e) => pickSup(e.target.value)}>
            <option value="">${t('Select supplier')}</option>
            ${led.slice().sort((a, b) => a.name.localeCompare(b.name)).map((x) => html`<option key=${x.key} value=${x.key}>${x.name}</option>`)}
            <option value="__new">${t('+ New supplier')}</option>
          </select><//>
          ${sel === '__new' && html`<${Field} label=${t('New supplier name')}><input className="input" id="sup-new" maxLength="60" autoComplete="off" value=${name} onChange=${(e) => setName(e.target.value)} /><//>`}`}
      ${(fixed || sel) && shown && html`<div className="card" style=${{ marginBottom: 8 }}>
        ${owed > 0 ? html`<div className="card-row"><span className="muted">${t('Still to pay')}</span><strong className="amount amount-warn">${inr(owed)}</strong></div>`
          : html`<div className="card-row"><span className="muted">${t('Nothing due to {name}', { name: shown })}</span></div>`}
        ${cur && cur.advance > 0 && !pay && html`<div className="card-row"><span className="muted">${t('Advance already given')}</span><span className="amount">${inr(cur.advance)}</span></div>`}
      </div>`}
      <${Field} label=${t('Amount paid (₹)')}><input className="input" type="text" inputMode="decimal" maxLength="12" value=${amt} onChange=${(e) => setAmt(e.target.value)} /><//>
      <${Field} label=${t('Date')}><input className="input" type="date" value=${date} onChange=${(e) => setDate(e.target.value)} /><//>
      <${Field} label=${t('Note (optional)')}><input className="input" maxLength="300" value=${note} onChange=${(e) => setNote(e.target.value)} /><//>
      ${liveOk && shown && html`<div className=${liveLeft > 0 ? 'amount amount-warn' : 'amount'} id="sup-live" style=${{ marginBottom: 8 }}>${liveLeft > 0 ? t('Still to pay {amt} after this', { amt: inr(liveLeft) })
        : liveLeft < 0 ? t('Extra {amt} will be kept as advance', { amt: inr(-liveLeft) }) : t('Settles the full due')}</div>`}
      <${ErrText} msg=${err} />
    <//>`;
  }

  /* one supplier: figures (all time), purchases + payments (filtered by period/site), statement export */
  function SupplierDetail({ k, f, r, siteSet, close }) {
    const { state, open } = useCtx();
    const sup = supplierLedger(state).find((x) => x.key === k);
    const siteName = Object.create(null); state.sites.forEach((s) => { siteName[s.id] = s.name; });
    const f2 = { ...f, catIds: [], payBy: 'all', supKeys: [] };
    const buys = (state.expenses || []).filter((e) => supKey(e.supplier) === k && expMatch(e, f2, r, siteSet)).slice().sort((a, b) => b.date.localeCompare(a.date));
    const pays = (state.supplierPayments || []).filter((p) => supKey(p.supplier) === k && (!r.from || p.date >= r.from) && (!r.to || p.date <= r.to))
      .slice().sort((a, b) => b.date.localeCompare(a.date));
    if (!sup) return html`<${Modal} sheet=${true} title=${t('Supplier')} onClose=${close} actions=${html`<button className="btn btn-primary" onClick=${close}>${t('Close')}</button>`}>
      <div className="empty">${t('Nothing recorded for this supplier any more.')}</div><//>`;
    const buysTotal = r2(buys.reduce((t, x) => t + num0(x.amount), 0)), paysTotal = r2(pays.reduce((t, x) => t + num0(x.amount), 0));
    const sn = (e) => (recSite(e, siteSet) === 'none' ? t('No site') : siteName[e.siteId]);
    const ft = filterSummary({ ...f, catIds: [], empIds: [], status: 'all' }, state);
    const owe = sup.still > 0 ? t('Still to pay {amt}', { amt: inr(sup.still) }) : sup.advance > 0 ? t('Advance paid {amt}', { amt: inr(sup.advance) }) : t('Nothing to pay');
    const summary = headLines(t('SitePay – Supplier statement: {name}', { name: sup.name }), ft)
      .concat([t('Bought on credit {credit}, Paid so far {paid}, {owe} (all time)', { credit: inr(sup.credit), paid: inr(sup.paid), owe })])
      .concat(buys.length ? ['', t('Purchases:')].concat(buys.slice(0, 15).map((x) => fmtDate(x.date) + ' ' + sn(x) + ' ' + catLabel(x.category) + ' ' + inr(x.amount) + ' ' + (expPay(x) === 'credit' ? t('Credit') : t('Cash')))) : [])
      .concat(pays.length ? ['', t('Payments:')].concat(pays.slice(0, 15).map((x) => fmtDate(x.date) + ' ' + inr(x.amount) + (x.note ? ' (' + x.note + ')' : ''))) : [])
      .concat(['', t('Still to pay is all time.')]).join('\n');
    return html`<${Modal} sheet=${true} title=${sup.name} onClose=${close} actions=${html`<button className="btn btn-primary" onClick=${close}>${t('Done')}</button>`}>
      <button className="btn btn-primary btn-block" style=${{ marginBottom: 8 }} onClick=${() => open((c) => html`<${SupPayForm} supplier=${sup.name} close=${c} />`)}>${t('+ Pay supplier')}</button>
      <${Rpt} title=${t('Supplier statement – {name}', { name: sup.name })} period=${periodLabel(f)} filterText=${ft} fileName=${'supplier-' + sup.name} summary=${summary}>
        <div className="rpt-stats">
          <${Stat} l=${t('Bought on credit')} v=${inr(sup.credit)} />
          <${Stat} l=${t('Paid so far')} v=${inr(sup.paid)} c=${C_GREEN} />
          ${sup.advance > 0 ? html`<${Stat} l=${t('Advance paid')} v=${inr(sup.advance)} />` : html`<${Stat} l=${t('Still to pay')} v=${inr(sup.still)} c=${sup.still > 0 ? C_AMBER : null} />`}
        </div>
        <div className="rpt-note">${t('Credit, paid and still to pay are all time. The lists below follow the period and site filters.')}</div>
        ${sup.credit === 0 && sup.paid > 0 && html`<div className="rpt-note"><b>${t('Advance:')}</b> ${t('payments recorded but no credit purchases yet.')}</div>`}
        <div className="rpt-h">${t('Purchases')}</div>
        ${buys.length === 0 ? html`<div className="rpt-note">${t('No purchases in this period.')}</div>` : html`<table className="table"><thead><tr><th>${t('Date')}</th><th>${t('Site · Category')}</th><th className="num">${t('Amount')}</th><th>${t('Paid by')}</th></tr></thead>
          <tbody>${buys.map((x) => html`<tr key=${x.id}><td>${fmtDate(x.date)}</td><td>${sn(x)} · ${catLabel(x.category)}</td><td className="num">${inr(x.amount)}</td><td>${expPay(x) === 'credit' ? t('Credit') : t('Cash')}</td></tr>`)}
            <tr className="total-row"><td>${t('Total')}</td><td></td><td className="num">${inr(buysTotal)}</td><td></td></tr></tbody></table>`}
        <div className="rpt-h">${t('Payments made')}</div>
        ${pays.length === 0 ? html`<div className="rpt-note">${t('No payments in this period.')}</div>` : html`<table className="table"><thead><tr><th>${t('Date')}</th><th className="num">${t('Amount')}</th><th>${t('Note')}</th></tr></thead>
          <tbody>${pays.map((x) => html`<tr key=${x.id} style=${{ cursor: 'pointer' }} onClick=${() => open((c) => html`<${SupPayForm} pay=${x} close=${c} />`)}><td>${fmtDate(x.date)}</td><td className="num">${inr(x.amount)}</td><td>${x.note || ''}</td></tr>`)}
            <tr className="total-row"><td>${t('Total')}</td><td className="num">${inr(paysTotal)}</td><td></td></tr></tbody></table>`}
      <//>
      ${pays.length > 0 && html`<div className="muted">${t('Tap a payment row to edit or delete it.')}</div>`}
    <//>`;
  }

  function SuppliersReport({ f, r, siteSet }) {
    const { state, open } = useCtx();
    const d = useMemo(() => suppliersDue(state), [state.expenses, state.supplierPayments]);
    const list = d.all;
    const openOne = (k) => open((c) => html`<${SupplierDetail} k=${k} f=${f} r=${r} siteSet=${siteSet} close=${c} />`);
    const status = (x) => (x.still > 0 ? inr(x.still) : x.advance > 0 ? t('Advance {amt}', { amt: inr(x.advance) }) : t('Settled ✓'));
    const sub = (x) => (x.credit > 0 || x.paid > 0 ? t('Paid {paid} of {credit} bought on credit', { paid: inr(x.paid), credit: inr(x.credit) }) : t('Cash purchases only'));
    const summary = headLines(t('SitePay – Suppliers'), t('Balances are all time'))
      .concat([t('Bought on credit {credit}, Paid so far {paid}, Still to pay {still}', { credit: inr(d.totalCredit), paid: inr(d.totalPaid), still: inr(d.total) }) + (d.advance > 0 ? ', ' + t('Advance paid {amt}', { amt: inr(d.advance) }) : ''), ''])
      .concat(list.map((x) => x.name + ': ' + (x.still > 0 ? t('still to pay {amt}', { amt: inr(x.still) }) : x.advance > 0 ? t('advance paid {amt}', { amt: inr(x.advance) }) : t('settled')) + ' (' + t('credit {credit}, paid {paid}', { credit: inr(x.credit), paid: inr(x.paid) }) + ')')).join('\n');
    return html`<div>
      <button className="btn btn-primary btn-block" style=${{ marginBottom: 8 }} onClick=${() => open((c) => html`<${SupPayForm} close=${c} />`)}>${t('+ Pay a supplier')}</button>
      ${list.length === 0 ? html`<div className="empty">${t('No suppliers yet. Add a shop / supplier name when you record an expense, and choose Credit if you will pay later.')}</div>` : html`<div>
        <${Rpt} title=${t('Suppliers')} period=${t('Balances: all time')} filterText=${null} fileName="suppliers" summary=${summary}>
          <div className="rpt-stats">
            <${Stat} l=${t('Bought on credit')} v=${inr(d.totalCredit)} />
            <${Stat} l=${t('Paid so far')} v=${inr(d.totalPaid)} c=${C_GREEN} />
            <${Stat} l=${t('Still to pay')} v=${inr(d.total)} c=${d.total > 0 ? C_AMBER : null} />
            ${d.advance > 0 && html`<${Stat} l=${t('Advance paid')} v=${inr(d.advance)} />`}
          </div>
          <div className="rpt-h">${t('By shop (most owed first)')}</div>
          ${list.map((x) => html`<div className="sup-row" key=${x.key} onClick=${() => openOne(x.key)}>
            <div className="sup-top"><span className="sup-name">${x.name}</span><span className="sup-amt" style=${{ color: x.still > 0 ? '#b45309' : '#44403c' }}>${status(x)}</span></div>
            <div className="sup-track"><div className="sup-fill" style=${{ width: (x.credit > 0 ? Math.min(100, (x.paid / x.credit) * 100) : x.paid > 0 ? 100 : 0) + '%' }}></div></div>
            <div className="sup-sub">${sub(x)}</div>
          </div>`)}
          <div className="rpt-note">${t('Still to pay = bought on credit − paid so far, all time, all sites.')}</div>
        <//>
        <div className="muted">${t('Tap a shop to see its purchases and payments. "Still to pay" is always all time; the period and site filters only change the purchase lists.')}</div>
      </div>`}
    </div>`;
  }

  /* ---------- Wages ---------- */
  function WorkReport({ f, r, siteSet }) {
    const { state, calc, setF, empMap, lang, paidOf } = useCtx();
    const [group, setGroup] = useState('emp');
    const d = useMemo(() => {
      const recs = state.attendance.filter((rec) => recMatch(rec, f, r, siteSet));
      const siteName = Object.create(null); state.sites.forEach((s) => { siteName[s.id] = s.name; });
      const gm = {}, em = {};
      const tt = { days: 0, wages: 0, allow: 0, ot: 0, total: 0, paid: 0 };
      recs.forEach((rec) => {
        const a = calc(rec);
        const paid = paidOf(rec, a);
        let key, label;
        if (group === 'emp') { key = rec.employeeId; const e = empMap[rec.employeeId]; label = e ? (e.active ? e.name : t('{name} (Inactive)', { name: e.name })) : t('Unknown'); }
        else if (group === 'site') { key = recSite(rec, siteSet); label = key === 'none' ? t('No site') : siteName[key]; }
        else { key = rec.date; label = fmtDate(rec.date); }
        const x = gm[key] || (gm[key] = { key, label, days: 0, wages: 0, allow: 0, ot: 0, total: 0, paid: 0 });
        [x, tt].forEach((o) => { o.days++; o.wages += a.wage; o.allow += a.allowTotal; o.ot += a.ot; o.total += a.total; o.paid += paid; });
        const y = em[rec.employeeId] || (em[rec.employeeId] = { total: 0, paid: 0 });
        y.total += a.total; y.paid += paid;
      });
      const fin = (o) => ({ ...o, wages: r2(o.wages), allow: r2(o.allow), ot: r2(o.ot), total: r2(o.total), paid: r2(o.paid), balance: r2(o.total - o.paid) });
      const rows = Object.values(gm).map(fin);
      if (group === 'day') rows.sort((a, b) => b.key.localeCompare(a.key));
      else if (group === 'site') rows.sort((a, b) => (a.key === 'none') - (b.key === 'none') || a.label.localeCompare(b.label));
      else rows.sort((a, b) => a.label.localeCompare(b.label));
      const emps = Object.values(em);
      const nFull = emps.filter((y) => r2(y.total - y.paid) <= 0).length;
      const byTotal = rows.slice().sort((a, b) => b.total - a.total);
      const chart = byTotal.slice(0, 15).map((x) => ({ label: x.label, value: x.total }));
      const rest = byTotal.slice(15).reduce((s, x) => s + x.total, 0);
      if (byTotal.length > 15) chart.push({ label: t('Others'), value: r2(rest) });
      return { rows, tot: fin(tt), nFull, nEmps: emps.length, chart, count: recs.length };
    }, [state.attendance, state.sites, calc, empMap, f, r, siteSet, group, lang, paidOf]);
    const ft = filterSummary(f, state) + ' · ' + t('Grouped by {g}', { g: GROUP_LABELS[group] });
    const tap = (x) => {
      if (group === 'emp') setF('rpt', { empIds: [x.key] });
      else if (group === 'site') setF('rpt', { siteIds: [x.key] });
      else setF('rpt', { period: 'custom', from: x.key, to: x.key });
    };
    const bal = (x) => (x.balance === 0 ? t('Paid ✓') : x.balance < 0 ? t('Extra {amt}', { amt: inr(-x.balance) }) : inr(x.balance));
    const summary = headLines(t('SitePay – Wages'), ft)
      .concat([t('Total {total}, Paid {paid}, Balance {bal}', { total: inr(d.tot.total), paid: inr(d.tot.paid), bal: inr(d.tot.balance) }),
        t('Employees fully paid {n} of {m}', { n: d.nFull, m: d.nEmps }), ''])
      .concat(d.rows.map((x) => t('{label}: {days}, total {total}, paid {paid}', { label: x.label, days: dayText(x.days), total: inr(x.total), paid: inr(x.paid) }) + ', ' + (x.balance === 0 ? t('Paid ✓') : x.balance < 0 ? t('Extra {amt}', { amt: inr(-x.balance) }) : t('balance {amt}', { amt: inr(x.balance) })))).join('\n');
    const cmax = Math.max(0, ...d.chart.map((x) => x.value));
    return html`<div>
      <div className="row" style=${{ marginBottom: 8, alignItems: 'center' }}>
        <span className="muted">${t('Group by')}</span>
        <div className="chips">${['emp', 'site', 'day'].map((k) => html`<button key=${k} className=${group === k ? 'chip on' : 'chip'} onClick=${() => setGroup(k)}>${GROUP_LABELS[k]}</button>`)}</div>
      </div>
      ${d.count === 0 ? html`<${NoMatch} fkey="rpt" />` : html`<div>
        <${Rpt} title=${t('Wages')} period=${periodLabel(f)} filterText=${ft} fileName=${'wages-by-' + group} summary=${summary}>
          <div className="rpt-stats">
            <${Stat} l=${t('Total')} v=${inr(d.tot.total)} />
            <${Stat} l=${t('Paid')} v=${inr(d.tot.paid)} c=${C_GREEN} />
            <${Stat} l=${t('Balance')} v=${bal(d.tot)} c=${d.tot.balance <= 0 ? C_GREEN : C_RED} />
            <${Stat} l=${t('Employees fully paid')} v=${t('{n} of {m}', { n: d.nFull, m: d.nEmps })} />
          </div>
          <div className="table-wrap"><table className="table">
            <thead><tr><th>${GROUP_LABELS[group]}</th><th className="num">${t('Days')}</th><th className="num">${t('Wages')}</th><th className="num">${t('Allow.')}</th><th className="num">${t('OT')}</th>
              <th className="num">${t('Total')}</th><th className="num">${t('Paid')}</th><th className="num">${t('Balance')}</th></tr></thead>
            <tbody>
              ${d.rows.map((x) => html`<tr key=${x.key} style=${{ cursor: 'pointer' }} onClick=${() => tap(x)}>
                <td>${x.label}</td><td className="num">${x.days}</td><td className="num">${inr(x.wages)}</td><td className="num">${inr(x.allow)}</td><td className="num">${inr(x.ot)}</td>
                <td className="num">${inr(x.total)}</td><td className="num">${inr(x.paid)}</td>
                <td className="num" style=${{ color: x.balance <= 0 ? C_GREEN : C_RED, fontWeight: 700 }}>${bal(x)}</td></tr>`)}
              <tr className="total-row"><td>${t('Total')}</td><td className="num">${d.tot.days}</td><td className="num">${inr(d.tot.wages)}</td><td className="num">${inr(d.tot.allow)}</td><td className="num">${inr(d.tot.ot)}</td>
                <td className="num">${inr(d.tot.total)}</td><td className="num">${inr(d.tot.paid)}</td><td className="num">${bal(d.tot)}</td></tr>
            </tbody></table></div>
          ${cmax > 0 && html`<div>
            <div className="rpt-h">${t('Total by {g}', { g: GROUP_LABELS[group].toLowerCase() })}</div>
            ${d.chart.map((x, i) => html`<${Bar} key=${i} label=${x.label} value=${x.value} max=${cmax} color="#0369a1" text=${inr(x.value)} />`)}
          </div>`}
        <//>
        <div className="muted" style=${{ marginTop: 6 }}>${t('Tap a row to filter by it.')}</div>
      </div>`}
    </div>`;
  }

  /* ---------- Weekly ---------- */
  function weekRange(t, back) {
    const dow = (parseDate(t).getDay() + 6) % 7;
    const from = addDays(t, -dow - 7 * back);
    return { from, to: addDays(from, 6) };
  }
  const shortDate = (s) => fmtDate(s).replace(/ \d{4}$/, '');

  function WeeklyReport({ f, siteSet, onPick }) {
    const { state, calc, paidOf } = useCtx();
    const td = todayStr();
    const fw = useMemo(() => ({ ...f, period: 'all', from: '', to: '', status: 'all' }), [f]);
    const weeks = useMemo(() => {
      const out = [];
      for (let i = 0; i < 8; i++) {
        const wr = weekRange(td, i);
        const rr = { from: wr.from, to: wr.to };
        const m = {};
        state.attendance.forEach((rec) => {
          if (!recMatch(rec, fw, rr, siteSet)) return;
          const g = m[rec.employeeId] || (m[rec.employeeId] = { earned: 0, paid: 0 });
          const a = calc(rec); g.earned += a.total; g.paid += paidOf(rec, a);
        });
        const rows = Object.values(m);
        const earned = r2(rows.reduce((s, x) => s + x.earned, 0));
        const paid = r2(rows.reduce((s, x) => s + x.paid, 0));
        out.push({ r: wr, n: rows.length, nPaid: rows.filter((x) => r2(x.earned - x.paid) <= 0).length, earned, paid, balance: r2(earned - paid) });
      }
      return out;
    }, [state.attendance, calc, fw, siteSet, td, paidOf]);
    const s0 = filterSummary(fw, state);
    const ft = s0.indexOf(t('All time')) >= 0 ? s0.replace(t('All time'), t('Last 8 weeks')) : t('Last 8 weeks') + ' · ' + s0;
    const summary = headLines(t('SitePay – Weekly summary'), ft)
      .concat(weeks.map((w) => shortDate(w.r.from) + ' – ' + shortDate(w.r.to) + ': ' + t('paid to {a}/{b}, earned {earned}, paid {paid}', { a: w.nPaid, b: w.n, earned: inr(w.earned), paid: inr(w.paid) }) + ', ' + (w.balance === 0 ? t('Paid ✓') : w.balance < 0 ? t('Extra {amt}', { amt: inr(-w.balance) }) : t('balance {amt}', { amt: inr(w.balance) })))).join('\n');
    return html`<div>
      <${Rpt} title=${t('Weekly summary')} period=${t('Last 8 weeks')} filterText=${ft} fileName="weekly" summary=${summary}>
        <div className="table-wrap"><table className="table">
          <thead><tr><th>${t('Week')}</th><th className="num">${t('Paid to')}</th><th className="num">${t('Earned')}</th><th className="num">${t('Paid')}</th><th className="num">${t('Balance')}</th></tr></thead>
          <tbody>${weeks.map((w) => html`<tr key=${w.r.from} style=${{ cursor: 'pointer' }} onClick=${() => onPick(w.r)}>
            <td style=${{ whiteSpace: 'nowrap' }}>${shortDate(w.r.from)} – ${shortDate(w.r.to)}</td>
            <td className="num">${w.nPaid}/${w.n}</td><td className="num">${inr(w.earned)}</td><td className="num">${inr(w.paid)}</td>
            <td className="num" style=${{ color: w.balance <= 0 ? C_GREEN : C_RED, fontWeight: 700 }}>${w.balance === 0 ? t('Paid ✓') : w.balance < 0 ? t('Extra {amt}', { amt: inr(-w.balance) }) : inr(w.balance)}</td></tr>`)}</tbody></table></div>
      <//>
      <div className="muted" style=${{ marginTop: 6 }}>${t('Tap a week to see its work and wages. Period filter is ignored here.')}</div>
    </div>`;
  }

  function Reports({ seed }) {
    const { state, getF, setF } = useCtx();
    const [section, setSection] = useState('overview');
    const [sel, setSel] = useState(null);
    const n = seed ? seed.n : 0;
    useEffect(() => {
      if (seed && seed.n) {
        setF('rpt', null);
        if (seed.siteId) { setF('rpt', { siteIds: [seed.siteId] }); setSection('sites'); setSel(seed.siteId); }
        else { setSection(seed.section || 'overview'); setSel(null); }
      }
    }, [n]);
    const f = getF('rpt');
    const r = useMemo(() => periodRange(f), [f]);
    const valid = validRange(r);
    const siteSet = useMemo(() => new Set(state.sites.map((s) => s.id)), [state.sites]);
    const site = sel && state.sites.find((s) => s.id === sel);
    useBack(!!site, () => setSel(null), 2);
    const SECTIONS = [['overview', t('Overview')], ['work', t('Labour')], ['expenses', t('Materials & costs')], ['suppliers', t('Suppliers')], ['sites', t('Profit / Loss')], ['weekly', t('Weekly')]];
    const badRange = !valid && section !== 'weekly';
    return html`<div className="tab-enter">
      <${FilterBar} fkey="rpt" show=${section === 'overview' ? ['period', 'site', 'status'] : section === 'suppliers' ? ['period', 'site'] : section === 'expenses' ? ['period', 'site', 'staff', 'cat', 'supplier', 'status'] : ['period', 'site', 'staff', 'cat', 'status']}
        extras=${section === 'expenses' ? [PAYBY_EX] : []} />
      <div className="chips chips-scroll" style=${{ marginBottom: 8 }}>
        ${SECTIONS.map(([k, l]) => html`<button key=${k} className=${section === k ? 'chip on' : 'chip'} onClick=${() => { if (k !== section) setF('rpt', { payBy: 'all', supKeys: [] }); setSection(k); setSel(null); }}>${l}</button>`)}
      </div>
      ${badRange ? html`<${ErrText} msg=${BAD_RANGE()} />`
        : section === 'overview' ? html`<${OverviewReport} f=${f} r=${r} siteSet=${siteSet} onPick=${(id) => { setSection('sites'); setSel(id); }} />`
        : section === 'work' ? html`<${WorkReport} f=${f} r=${r} siteSet=${siteSet} />`
        : section === 'expenses' ? html`<${ExpensesReport} f=${f} r=${r} siteSet=${siteSet} />`
        : section === 'suppliers' ? html`<${SuppliersReport} f=${f} r=${r} siteSet=${siteSet} />`
        : section === 'weekly' ? html`<${WeeklyReport} f=${f} siteSet=${siteSet} onPick=${(w) => { setF('rpt', { period: 'custom', from: w.from, to: w.to }); setSection('work'); }} />`
        : site ? html`<${SiteReport} key=${site.id} site=${site} f=${f} r=${r} siteSet=${siteSet} onBack=${() => setSel(null)} />`
        : html`<${AllSitesReport} f=${f} r=${r} siteSet=${siteSet} onPick=${setSel} />`}
    </div>`;
  }

  /* ---------- App ---------- */
  const svgIcon = (children) => html`<svg viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true" focusable="false">${children}</svg>`;
  const NAV_ICONS = {
    home: svgIcon(html`<path d="M4 11l8-7 8 7"/><path d="M6 9.5V20h12V9.5"/><path d="M10 20v-5h4v5"/>`),
    attendance: svgIcon(html`<rect x="5" y="4" width="14" height="17" rx="2.5"/><path d="M9 4V3h6v1"/><path d="M9 13l2.2 2.2L15.5 11"/>`),
    sites: svgIcon(html`<path d="M4 21V9l8-5 8 5v12"/><path d="M2.5 21h19"/><path d="M9.5 21v-6h5v6"/>`),
    staff: svgIcon(html`<circle cx="9" cy="8" r="3.2"/><path d="M3 20c0-3.3 2.7-5.5 6-5.5s6 2.2 6 5.5"/><path d="M16 5a3 3 0 010 6"/><path d="M18 14.8c1.8.7 3 2.4 3 5.2"/>`),
    pay: svgIcon(html`<path d="M4 7.5A2.5 2.5 0 016.5 5H18v3"/><path d="M4 7.5V17a2 2 0 002 2h13a1 1 0 001-1v-8a1 1 0 00-1-1H6.5A2.5 2.5 0 014 7.5z"/><path d="M16 13.5h2"/>`),
    reports: svgIcon(html`<path d="M4 20h16"/><rect x="5" y="11" width="3.5" height="7" rx="1"/><rect x="10.3" y="5" width="3.5" height="13" rx="1"/><rect x="15.5" y="9" width="3.5" height="9" rx="1"/>`) };
  /* small line icons used by buttons and menus */
  const ic = (children) => html`<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" strokeWidth="1.9" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true" focusable="false">${children}</svg>`;
  const UI = {
    more: html`<svg viewBox="0 0 24 24" width="22" height="22" fill="currentColor" aria-hidden="true" focusable="false"><circle cx="5.5" cy="12" r="1.9"/><circle cx="12" cy="12" r="1.9"/><circle cx="18.5" cy="12" r="1.9"/></svg>`,
    edit: ic(html`<path d="M4 20h4L19 9a2.1 2.1 0 00-3-3L5 17v3z"/><path d="M14 8l3 3"/>`),
    flag: ic(html`<path d="M5 21V4"/><path d="M5 5h12l-2 4 2 4H5"/>`),
    report: ic(html`<path d="M4 20h16"/><rect x="5.5" y="11" width="3" height="6" rx="1"/><rect x="10.5" y="6" width="3" height="11" rx="1"/><rect x="15.5" y="9" width="3" height="8" rx="1"/>`),
    quote: ic(html`<path d="M7 3h7l4 4v14H7z"/><path d="M14 3v4h4"/><path d="M9.5 12h6M9.5 15.5h6"/>`),
    trash: ic(html`<path d="M4 7h16"/><path d="M9 7V4h6v3"/><path d="M6 7l1 13h10l1-13"/><path d="M10 11v6M14 11v6"/>`),
    plus: ic(html`<path d="M12 5v14M5 12h14"/>`),
    doc: ic(html`<rect x="5" y="3" width="14" height="18" rx="2.5"/><path d="M9 8h6M9 12h6M9 16h3"/>`),
    box: ic(html`<path d="M3.5 8L12 4l8.5 4v8L12 20l-8.5-4z"/><path d="M3.5 8L12 12l8.5-4M12 12v8"/>`),
    hammer: ic(html`<path d="M14 5l5 5-3 3-5-5z"/><path d="M12 10L4.5 17.5a1.8 1.8 0 002.5 2.5L14.5 12.5"/>`),
    sum: ic(html`<path d="M17 5H7l6 7-6 7h10"/>`),
    note: ic(html`<path d="M5 4h14v12l-4 4H5z"/><path d="M15 20v-4h4"/><path d="M8.5 9h7M8.5 12.5h4"/>`) };
  const TABS = lazyPairs([['home', 'Home'], ['attendance', 'Attendance'], ['sites', 'Sites'], ['staff', 'Staff'], ['pay', 'Pay'], ['reports', 'Reports']]);

  /* bottom navigation with count badges: Attendance = active staff not marked today (present or absent), Pay = people with wages due + shops with money due */
  function NavBar({ tab, go }) {
    const { state } = useCtx();
    const wagesDue = useWagesDue();
    const [today, setToday] = useState(todayStr);
    useEffect(() => { const id = setInterval(() => setToday((d) => { const n = todayStr(); return n === d ? d : n; }), 60000); return () => clearInterval(id); }, []);
    const unmarked = useMemo(() => {
      const mark = new Set();
      state.attendance.forEach((r) => { if (r.date === today) mark.add(r.employeeId); });
      (state.leaves || []).forEach((l) => { if (l.date === today) mark.add(l.employeeId); });
      return state.employees.reduce((n, e) => (e.active && !mark.has(e.id) ? n + 1 : n), 0);
    }, [state.attendance, state.leaves, state.employees, today]);
    const supN = useMemo(() => suppliersDue(state).list.length, [state.expenses, state.supplierPayments]);
    const payN = useMemo(() => Object.keys(wagesDue).reduce((n, id) => (wagesDue[id] > 0 ? n + 1 : n), 0) + supN, [wagesDue, supN]);
    const badge = { attendance: [unmarked, 'att', t('{n} not marked', { n: unmarked })], pay: [payN, 'pay', t('{n} to pay', { n: payN })] };
    return html`<div className="bottom-nav">
      ${TABS.map(([k, l]) => {
        const b = badge[k]; const lab = k === 'pay' && curLang === 'ml' ? t('Pay (nav)') : l;
        return html`<button key=${k} className=${tab === k ? 'nav-btn active' : 'nav-btn'} aria-current=${tab === k ? 'page' : undefined} aria-label=${b && b[0] > 0 ? lab + ', ' + b[2] : undefined} onClick=${() => go(k)}>
          <span className="nav-ico">${NAV_ICONS[k]}${b && b[0] > 0 && html`<span className=${'nav-badge nav-badge-' + b[1]} aria-hidden="true">${b[0] > 99 ? '99+' : b[0]}</span>`}</span><span>${lab}</span></button>`;
      })}
    </div>`;
  }

  function App() {
    const [state, setState] = useState(load);
    const [lang, setLangState] = useState(curLang);
    curLang = lang; /* keep the module-level language in sync before any child renders */
    const setLang = useCallback((l) => {
      if (l !== 'en' && l !== 'ml') return;
      curLang = l;
      try { localStorage.setItem(LANG_KEY, l); } catch (e) { /* ignore */ }
      try { document.documentElement.lang = l; } catch (e) { /* ignore */ }
      setLangState(l);
    }, []);
    const [theme, setThemeState] = useState(initialTheme);
    const setTheme = useCallback((v) => {
      if (v !== 'system' && v !== 'light' && v !== 'dark') return;
      try { if (v === 'system') localStorage.removeItem(THEME_KEY); else localStorage.setItem(THEME_KEY, v); } catch (e) { /* ignore */ }
      applyTheme(v); setThemeState(v);
    }, []);
    const [tab, setTab] = useState('home');
    const [modals, setModals] = useState([]);
    const [toastMsg, setToastMsg] = useState('');
    const [saveFailed, setSaveFailed] = useState(false);
    const [lastBackup, setLastBackup] = useState(getLastBackup);
    const [setupStep, setSetupStep] = useState(() => (state.sites.length === 0 && state.employees.length === 0 && !setupDone() ? 1 : null));
    const [promptOpen, setPromptOpen] = useState(() => setupStep === null && shouldPrompt(state));
    const [seed, setSeed] = useState(null);
    const [repSeed, setRepSeed] = useState(null);
    const [siteSeed, setSiteSeed] = useState(null);
    const [empSeed, setEmpSeed] = useState(null);
    const [filters, setFilters] = useState({});
    const first = useRef(true);
    const toastTimer = useRef(null);
    const tabHist = useRef([]);
    const prevTab = useRef('home');
    const fromBack = useRef(false);
    useEffect(() => {
      const p = prevTab.current;
      if (p === tab) return;
      if (fromBack.current) fromBack.current = false;
      else if (tab === 'home') tabHist.current = [];
      else { tabHist.current.push(p); if (tabHist.current.length > 20) tabHist.current.shift(); }
      prevTab.current = tab;
    }, [tab]);
    useBack(tab !== 'home', () => {
      const prev = tabHist.current.pop() || 'home';
      fromBack.current = true;
      setRepSeed(null); setSiteSeed(null); setEmpSeed(null);
      setTab(prev);
    }, 1);
    useBack(modals.length > 0, () => setModals((m) => m.slice(0, -1)), 3);
    useBack(!!setupStep, () => setSetupStep((n) => (n && n > 1 ? n - 1 : n)), 4);
    useBack(promptOpen && !setupStep, () => { markPromptSeen(); setPromptOpen(false); }, 4);

    useEffect(() => {
      if (first.current) { first.current = false; return; }
      try { localStorage.setItem(KEY, JSON.stringify(state)); setSaveFailed(false); localStorage.setItem(DIRTY_KEY, String((parseInt(localStorage.getItem(DIRTY_KEY) || '0', 10) || 0) + 1)); window.dispatchEvent(new Event('sitepay-dirty')); }
      catch (e) { setSaveFailed(true); }
    }, [state]);

    const update = useCallback((fn) => setState((s) => fn(s)), []);
    const replaceState = useCallback((o) => setState(o), []);
    const empMap = useMemo(() => { const m = Object.create(null); state.employees.forEach((e) => { m[e.id] = e; }); return m; }, [state.employees]);
    const calc = useCallback((rec) => calcRec(rec, empMap[rec.employeeId]), [empMap]);
    const bals = useMemo(() => balanceMap(state), [state.payouts]);
    const pinfo = useMemo(() => payInfo(state), [state.payouts, state.attendance]);
    /* money actually paid for one record (partial / extra payments spread over the payout's records) */
    const paidOf = useCallback((rec, a) => {
      if (!rec.payoutId) return 0;
      const i = pinfo[rec.payoutId];
      return !i ? a.total : i.ratio != null ? a.total * i.ratio : i.flat;
    }, [pinfo]);
    const getF = useCallback((k) => filters[k] || defaultF(k), [filters]);
    const setF = useCallback((k, patch) => setFilters((p) => ({ ...p, [k]: patch === null ? defaultF(k) : { ...(p[k] || defaultF(k)), ...patch } })), []);
    const toast = useCallback((msg) => {
      setToastMsg(msg);
      clearTimeout(toastTimer.current);
      toastTimer.current = setTimeout(() => setToastMsg(''), 2500);
    }, []);
    useEffect(() => {
      /* Several guard history entries are pushed on a real tap (Chrome skips entries added without a tap). Each Back consumes one. */
      const GUARDS = 6;
      let depth = 0, exitUntil = 0, leaving = false, timer = null;
      try {
        const st0 = history.state;
        if (st0 && typeof st0.sitepay === 'number' && st0.sitepay > 0) depth = st0.sitepay;
        else history.replaceState({ sitepay: 0 }, '', location.href);
      } catch (x) { /* ignore */ }
      const topUp = () => {
        try { while (depth < GUARDS) { depth += 1; history.pushState({ sitepay: depth }, '', location.href); } } catch (x) { /* ignore */ }
      };
      const onDown = () => { if (depth < GUARDS) topUp(); };
      const onPop = (e) => {
        const k = e.state && typeof e.state.sitepay === 'number' ? e.state.sitepay : 0;
        depth = k;
        if (leaving) { try { history.back(); } catch (x) { /* ignore */ } return; }
        if (handleBack()) { exitUntil = 0; return; }
        if (Date.now() < exitUntil) { leaving = true; try { history.back(); } catch (x) { /* ignore */ } return; }
        exitUntil = Date.now() + 2200;
        toast(t('Press back again to exit'));
      };
      window.addEventListener('popstate', onPop);
      /* only these events count as a real tap for the browser (touch pointerdown does not), so guards must be pushed from them */
      const EVS = ['pointerup', 'touchend', 'click', 'keydown'];
      EVS.forEach((n) => document.addEventListener(n, onDown, true));
      return () => { clearTimeout(timer); window.removeEventListener('popstate', onPop); EVS.forEach((n) => document.removeEventListener(n, onDown, true)); };
    }, []);
    const markBackup = useCallback(() => {
      const t = todayStr();
      try { localStorage.setItem(BACKUP_KEY, t); localStorage.setItem(DIRTY_KEY, '0'); } catch (e) { /* ignore */ }
      setLastBackup(t);
    }, []);
    const open = useCallback((render) => {
      const id = uid();
      setModals((m) => [...m, { id, render }]);
    }, []);

    const eraseAll = useCallback(() => {
      try { [KEY, SETUP_KEY, PROMPT_KEY, BACKUP_KEY, EST_PREFS_KEY].forEach((k) => localStorage.removeItem(k)); } catch (e) { /* ignore */ }
      setModals([]); setFilters({}); setSeed(null); setRepSeed(null); setSiteSeed(null); setEmpSeed(null); setLastBackup('');
      setPromptOpen(false); setTab('home'); setState(emptyState()); setSetupStep(1);
    }, []);
    const ctx = { lang, setLang, theme, setTheme, state, update, replaceState, eraseAll, calc, empMap, getF, setF, open, toast, lastBackup, markBackup, startSetup: () => setSetupStep(1),
      bals, paidOf,
      goReport: (siteId, section) => { setRepSeed((p) => ({ n: (p ? p.n : 0) + 1, siteId: siteId || null, section: section || null })); setTab('reports'); },
      goEmp: (empId, tab) => { setEmpSeed((p) => ({ n: (p ? p.n : 0) + 1, empId, tab: tab || null })); setTab('staff'); },
      goSite: (siteId) => { setSiteSeed((p) => ({ n: (p ? p.n : 0) + 1, siteId })); setTab('sites'); } };
    const mkClose = (id) => () => setModals((m) => m.filter((x) => x.id !== id));

    const openMore = () => open((close) => html`<${MoreSheet} close=${close} />`);

    return html`<${Ctx.Provider} value=${ctx}>
      <div className="app">
        <div className="top-sticky">
          <div className="header">
            <div className="header-title">SitePay</div>
            <span className="spacer"></span>
            <${LangSwitch} />
            <button className="icon-btn" aria-label=${t('More')} onClick=${openMore}>⚙</button>
          </div>
          <div className="page-bar"><span className="page-ico" aria-hidden="true">${NAV_ICONS[tab]}</span><h1 className="page-t">${(TABS.find((x) => x[0] === tab) || ['', ''])[1]}</h1></div>
        </div>
        <div className="main">
          ${saveFailed && html`<div className="banner-warn">${t('Data not saved on this device — use Backup')}</div>`}
          ${tab === 'home' && html`<${Home} goTab=${setTab} />`}
          ${tab === 'attendance' && html`<${Attendance} goTab=${setTab} seed=${seed} />`}
          ${tab === 'sites' && html`<${Sites} seed=${siteSeed} />`}
          ${tab === 'staff' && html`<${Staff} seed=${empSeed} />`}
          ${tab === 'pay' && html`<${Pay} />`}
          ${tab === 'reports' && html`<${Reports} seed=${repSeed} />`}
        </div>
        <${NavBar} tab=${tab} go=${(k) => { setRepSeed(null); setSiteSeed(null); setEmpSeed(null); setTab(k); }} />
        ${modals.map((m) => { const close = mkClose(m.id); return html`<${React.Fragment} key=${m.id}>${m.render(close)}<//>`; })}
        ${setupStep && html`<${Setup} step=${setupStep} setStep=${setSetupStep}
          onSkip=${() => { markSetupDone(); setSetupStep(null); }}
          onFinish=${() => { markSetupDone(); setSetupStep(null); setTab('home'); }} />`}
        ${promptOpen && !setupStep && html`<${DailyPrompt}
          onClose=${() => { markPromptSeen(); setPromptOpen(false); }}
          onFull=${(sid) => { markPromptSeen(); setPromptOpen(false); setTab('attendance');
            setSeed((p) => ({ n: (p ? p.n : 0) + 1, siteId: sid, date: todayStr() })); }} />`}
        ${toastMsg && html`<div className=${'toast' + (uxM().bad.indexOf(toastMsg) >= 0 ? ' toast-bad' : '')} role="status">${uxM().bad.indexOf(toastMsg) >= 0 ? bico('alert') : bico('check')}<span>${toastMsg}</span></div>`}
      </div>
    <//>`;
  }

  /* ---------- crash screen: never a white screen; lets the owner save or reset the data ---------- */
  async function downloadText(filename, data) {
    const r = await saveFile(filename, data, 'application/json');
    return r === 'saved' || r === 'shared';
  }
  function readRaw() { try { return localStorage.getItem(KEY) || localStorage.getItem(CORRUPT_KEY) || ''; } catch (e) { return ''; } }
  class ErrorBoundary extends React.Component {
    constructor(props) { super(props); this.state = { err: null, raw: null, confirm: 0, msg: '' }; }
    static getDerivedStateFromError(err) { return { err: err || true }; }
    componentDidCatch() { /* nothing to report: no network */ }
    render() {
      if (!this.state.err) return this.props.children;
      const me = this;
      const raw = this.state.raw != null ? this.state.raw : readRaw();
      const note = (m) => me.setState({ msg: m });
      const reset = () => {
        if (this.state.confirm < 1) return this.setState({ confirm: 1 });
        saveCorrupt(readRaw());
        try { localStorage.removeItem(KEY); } catch (e) { /* ignore */ }
        try { window.location.reload(); } catch (e) { /* ignore */ }
      };
      return html`<div className="app crash-screen" style=${{ padding: 20, maxWidth: 560, margin: '0 auto' }}>
        <div className="card">
          <div className="card-title">${t('Something went wrong')}</div>
          <div className="muted" style=${{ margin: '6px 0 12px' }}>${t('SitePay could not show this screen. Your data is still saved on this device. Save a copy first, then you can reset the app.')}</div>
          <button className="btn btn-primary btn-block" style=${{ margin: '6px 0' }} onClick=${() => me.setState({ raw: readRaw(), showRaw: true })}>${t('Copy my data')}</button>
          ${this.state.showRaw && html`<textarea className="textarea" readOnly=${true} value=${raw} onFocus=${(e) => e.target.select()} style=${{ minHeight: 120 }} />
            <div className="muted">${t('Select all the text above and copy it.')}</div>`}
          <button className="btn btn-ghost btn-block" style=${{ margin: '6px 0' }} onClick=${async () => { const ok = await downloadText('sitepay-backup-' + todayStr() + '.json', raw || '{}'); note(ok ? t('Backup saved') : ''); }}>${t('Download backup')}</button>
          ${this.state.msg && html`<div className="muted">${this.state.msg}</div>`}
          <button className="btn btn-ghost btn-block" style=${{ margin: '6px 0' }} onClick=${() => { try { window.location.reload(); } catch (e) { /* ignore */ } }}>${t('Try again')}</button>
          <button className="btn btn-danger btn-block" style=${{ margin: '6px 0' }} onClick=${reset}>${this.state.confirm ? t('Tap again to erase everything and restart') : t('Reset app')}</button>
          ${this.state.confirm > 0 && html`<div className="muted">${t('This deletes all data in this browser. It cannot be undone.')}</div>`}
        </div>
      </div>`;
    }
  }

  ReactDOM.createRoot(document.getElementById('root')).render(html`<${ErrorBoundary}><${App} /><//>`);
})();
