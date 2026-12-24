import json,sys
from playwright.sync_api import sync_playwright
db=open('demo.json').read()
biz=json.dumps({'name':'Rajan Builders','phone':'98470 00000','address':'Kochi, Kerala','registration':''})
def seed(lang,theme):
    items={'sitepay_v1':db,'sitepay_setup_done':'1','sitepay_lang':lang,'sitepay_installed':'1','sitepay_prompt_date':'2026-12-24','sitepay_business':biz,'sitepay_lastbackup':'2026-12-24T09:00:00.000'}
    if theme=='dark': items['sitepay_theme']='dark'
    return 'Object.entries(%s).forEach(([k,v])=>localStorage.setItem(k,v));'%json.dumps(items)
routes=sys.argv[1].split(',') if len(sys.argv)>1 else ['home:/','att:/attendance','sites:/sites','staff:/staff','pay:/pay','rep:/reports']
combos=[('en','light'),('ml','light'),('en','dark')]
with sync_playwright() as p:
    b=p.chromium.launch(args=["--use-gl=swiftshader","--enable-unsafe-swiftshader"])
    for lang,theme in combos:
        ctx=b.new_context(viewport={'width':390,'height':844},device_scale_factor=3,has_touch=True,is_mobile=True)
        ctx.add_init_script(seed(lang,theme))
        pg=ctx.new_page()
        for r in routes:
            n,path=r.split(':')
            pg.goto('http://localhost:8765/index.html#'+path); pg.wait_for_timeout(5000 if n=='home' else 2500)
            pg.screenshot(path=f'shots/{n}_{lang}_{theme}.png')
        ctx.close()
    b.close()
