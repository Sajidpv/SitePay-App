#!/usr/bin/env python3
"""Round trip: web backup -> Dart restore+export -> web restore; compare.
usage: roundtrip.py [dataset ...]   (needs flutter env: . /home/claude/sdk/env.sh)
Checks per dataset: (1) Dart export is byte-identical to the web backup text,
(2) the web app loading the Dart export shows the same Home numbers/nav badges.
"""
import json, os, subprocess, sys, time, socket, glob
from playwright.sync_api import sync_playwright

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
SCRATCH = '/home/claude/tmp_golden/app'
OUT = os.path.join(HERE, 'out', 'roundtrip'); os.makedirs(OUT, exist_ok=True)
FREEZE = open(os.path.join(HERE, 'extract_web.py')).read().split('FREEZE = """')[1].split('"""')[0]

def free_port():
    s = socket.socket(); s.bind(('', 0)); p = s.getsockname()[1]; s.close(); return p

def boot(br, url, text):
    ctx = br.new_context(viewport={'width': 420, 'height': 900}, timezone_id='Asia/Kolkata', locale='en-US')
    ctx.add_init_script(FREEZE)
    ctx.add_init_script(f"localStorage.clear(); localStorage.setItem('sitepay_v1', {json.dumps(text)}); localStorage.setItem('sitepay_setup_done','1'); localStorage.setItem('sitepay_prompt_date','2026-12-20');")
    pg = ctx.new_page(); pg.goto(url); pg.wait_for_selector('.bottom-nav', timeout=20000)
    return ctx, pg

def home(pg):
    pg.evaluate('() => { window.__cap.homeSummary = undefined; window.__cap.nav = undefined; }')
    pg.locator('.bottom-nav .nav-btn').nth(1).click(); pg.wait_for_timeout(100)
    pg.locator('.bottom-nav .nav-btn').nth(0).click(); pg.wait_for_timeout(250)
    return pg.evaluate('() => JSON.parse(JSON.stringify({ s: window.__cap.homeSummary, n: window.__cap.nav, o: window.__sp.overallFigures(window.__ctx.state, window.__ctx.calc, window.__sp.defaultF("rpt"), {from:null,to:null}, new Set(window.__ctx.state.sites.map(x=>x.id))) && 1 }))')

def main():
    names = sys.argv[1:] or ['st', 's2_mid', 's5_dense', 's6_dirty']
    port = free_port()
    srv = subprocess.Popen(['python3', '-m', 'http.server', str(port)], cwd=SCRATCH, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1); url = f'http://localhost:{port}/index.html'
    bad = 0
    try:
        with sync_playwright() as p:
            br = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
            for n in names:
                src = open(os.path.join(HERE, 'out', 'inputs', n + '.json')).read()
                ctx, pg = boot(br, url, src)
                web_backup = pg.evaluate('() => JSON.stringify(window.__ctx.state, null, 2)')
                h1 = home(pg); ctx.close()
                fin = os.path.join(OUT, n + '.web.json'); fout = os.path.join(OUT, n + '.dart.json')
                open(fin, 'w').write(web_backup)
                r = subprocess.run(['dart', 'run', os.path.join(HERE, 'roundtrip.dart'), fin, fout], cwd=ROOT, capture_output=True, text=True)
                if r.returncode: print(n, 'DART FAILED', r.stderr[-400:]); bad += 1; continue
                dart_text = open(fout).read()
                same_bytes = dart_text == web_backup
                ctx, pg = boot(br, url, dart_text)
                web_again = pg.evaluate('() => JSON.stringify(window.__ctx.state, null, 2)')
                h2 = home(pg); ctx.close()
                ok = same_bytes and h1 == h2 and web_again == web_backup
                print(f'{n}: bytes_identical={same_bytes} home_equal={h1 == h2} web_reload_stable={web_again == web_backup} {r.stdout.strip()} -> {"OK" if ok else "FAIL"}', flush=True)
                if not ok:
                    bad += 1
                    if not same_bytes:
                        import difflib
                        d = list(difflib.unified_diff(web_backup.splitlines(), dart_text.splitlines(), lineterm='', n=1))[:30]
                        print('\n'.join(d))
            br.close()
    finally:
        srv.terminate()
    sys.exit(1 if bad else 0)

main()
