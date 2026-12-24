import sys,os
from playwright.sync_api import sync_playwright
a,b=int(sys.argv[1]),int(sys.argv[2]); os.makedirs('frames',exist_ok=True)
with sync_playwright() as p:
    br=p.chromium.launch(); pg=br.new_page(viewport={'width':1080,'height':1920})
    pg.goto('file:///home/claude/promo/reel.html'); pg.wait_for_timeout(800)
    for f in range(a,b):
        pg.evaluate(f'setT({f/30})'); pg.screenshot(path=f'frames/f{f:04d}.jpg',type='jpeg',quality=92)
    br.close()
