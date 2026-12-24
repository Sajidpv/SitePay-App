import sys
from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(viewport={'width':1080,'height':1350})
    for i in range(1,7):
        pg.goto(f'file:///home/claude/promo/sl{i}.html'); pg.wait_for_timeout(500); pg.screenshot(path=f'out/carousel_sample_{i}.png')
    b.close()
