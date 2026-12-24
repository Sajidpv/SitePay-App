import json,os
from playwright.sync_api import sync_playwright
jobs=json.load(open('jobs.json'))
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(); cur=None
    for f,o,w,h in jobs:
        if (w,h)!=cur: pg.set_viewport_size({'width':w,'height':h}); cur=(w,h)
        os.makedirs(os.path.dirname(o),exist_ok=True)
        pg.goto('file:///home/claude/promo/'+f); pg.wait_for_timeout(250); pg.screenshot(path=o)
    b.close()
