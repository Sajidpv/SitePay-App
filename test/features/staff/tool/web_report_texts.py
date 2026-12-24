#!/usr/bin/env python3
"""Drives the REAL web app (the patched scratch copy of tool/golden, frozen clock
2026-12-20 10:30) to the Report tab of employees and records what it renders:
the WhatsApp text (href of the WhatsApp button = the text Copy puts on the
clipboard) and the report tiles. Output: ../fixtures/web_report_texts.json
usage: web_report_texts.py   (needs /home/claude/tmp_golden/app from tool/golden/patch_web.py)"""
import json, os, subprocess, socket, time, urllib.parse
from playwright.sync_api import sync_playwright

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..', '..'))
INPUTS = os.path.join(ROOT, 'tool', 'golden', 'out', 'inputs')
SCRATCH = '/home/claude/tmp_golden/app'
OUT = os.path.join(HERE, '..', 'fixtures', 'web_report_texts.json')
FREEZE = """
(() => { const R = Date; const fixed = new R(2026, 11, 20, 10, 30, 0).getTime();
  class FD extends R { constructor(...a) { if (a.length === 0) super(fixed); else super(...a); } static now() { return fixed; } }
  window.Date = FD; })();
"""
CASES = [
    ('st', None, ['en', 'ml'], [{}, {'period': 'month'}, {'period': 'lastmonth'}, {'period': 'custom', 'from': '2026-12-15', 'to': '2026-12-31'}]),
    ('s2_mid', 6, ['en'], [{}, {'period': 'month'}]),
    ('s7_mixed', 6, ['en', 'ml'], [{}, {'period': 'lastmonth'}]),
    ('s3_big', 3, ['en'], [{}]),
]

def free_port():
    s = socket.socket(); s.bind(('', 0)); p = s.getsockname()[1]; s.close(); return p

def main():
    port = free_port()
    srv = subprocess.Popen(['python3', '-m', 'http.server', str(port)], cwd=SCRATCH, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1)
    res = []
    try:
        with sync_playwright() as p:
            br = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
            for name, limit, langs, fs in CASES:
                state = json.load(open(os.path.join(INPUTS, name + '.json')))
                for lang in langs:
                    ctx = br.new_context(viewport={'width': 420, 'height': 900}, timezone_id='Asia/Kolkata', locale='en-US')
                    ctx.add_init_script(FREEZE)
                    ctx.add_init_script(f"""localStorage.clear(); localStorage.setItem('sitepay_v1', {json.dumps(json.dumps(state))});
                      localStorage.setItem('sitepay_setup_done','1'); localStorage.setItem('sitepay_prompt_date','2026-12-20'); localStorage.setItem('sitepay_lang','{lang}');""")
                    pg = ctx.new_page()
                    pg.goto(f'http://localhost:{port}/index.html'); pg.wait_for_selector('.bottom-nav', timeout=20000)
                    san = pg.evaluate('window.__ctx.state')
                    for e in san['employees'][:limit]:
                        for f in fs:
                            pg.evaluate('(id) => window.__ctx.goEmp(id)', e['id']); pg.wait_for_timeout(100)
                            pg.evaluate('(f) => { window.__ctx.setF("empd", null); window.__ctx.setF("empd", f); }', f)
                            pg.wait_for_timeout(100)
                            pg.locator('[role=tab]').nth(3).click(); pg.wait_for_timeout(150)
                            href = pg.locator('.rpt-actions a').first.get_attribute('href')
                            text = urllib.parse.unquote(href.split('text=', 1)[1])
                            tiles = pg.evaluate("() => Array.from(document.querySelectorAll('.rpt-stats > div')).map((d) => [d.querySelector('span').textContent, d.querySelector('b').textContent])")
                            res.append({'dataset': name, 'id': e['id'], 'f': f, 'lang': lang, 'text': text, 'tiles': tiles})
                    ctx.close()
            br.close()
    finally:
        srv.terminate()
    json.dump(res, open(OUT, 'w'), ensure_ascii=False, indent=0)
    print(len(res), 'cases ->', OUT)

if __name__ == '__main__':
    main()
