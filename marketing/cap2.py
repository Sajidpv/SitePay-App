import json
from playwright.sync_api import sync_playwright
exec(open('cap.py').read().split("routes=")[0].split("from playwright")[0])
db=open('demo.json').read()
biz=json.dumps({'name':'Rajan Builders','phone':'98470 00000','address':'Kochi, Kerala','registration':''})
def seed(lang,theme):
    items={'sitepay_v1':db,'sitepay_setup_done':'1','sitepay_lang':lang,'sitepay_installed':'1','sitepay_prompt_date':'2026-12-24','sitepay_business':biz,'sitepay_lastbackup':'2026-12-24T09:00:00.000'}
    if theme=='dark': items['sitepay_theme']='dark'
    return 'Object.entries(%s).forEach(([k,v])=>localStorage.setItem(k,v));'%json.dumps(items)
steps={ # name: (route, [clicks], wait)
 'cal':('/attendance',[(282,110)]),
 'replab':('/reports',[(165,108)]),
 'repmat':('/reports',[(250,108)]),
 'more':('/more',[]),
 'estform':('/estimates/new',[(200,247)]),
 'sitesall':('/sites',[]),
}
with sync_playwright() as p:
    b=p.chromium.launch(args=["--use-gl=swiftshader","--enable-unsafe-swiftshader"])
    for lang,theme in [('en','light'),('ml','light')]:
        ctx=b.new_context(viewport={'width':390,'height':844},device_scale_factor=3,has_touch=True,is_mobile=True)
        ctx.add_init_script(seed(lang,theme)); pg=ctx.new_page()
        for n,(r,cl) in steps.items():
            pg.goto('http://localhost:8765/index.html#'+r); pg.reload(); pg.wait_for_timeout(4000)
            for x,y in cl: pg.mouse.click(x,y); pg.wait_for_timeout(1500)
            pg.screenshot(path=f'shots/{n}_{lang}_{theme}.png')
        ctx.close()
    b.close()
