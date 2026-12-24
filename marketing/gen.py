# carousels (4 more), posts (10), store assets
def S(bg,tag,ml,en,pts,shot): return dict(bg=bg,tag=tag,ml=ml,en=en,pts=pts,shot=shot)
C={
'carousel2_quotation':[
 S('deep','Quotation','ക്വട്ടേഷൻ ഉണ്ടാക്കാം, 4 ഘട്ടത്തിൽ','Make a quotation in 4 steps',[],'est_ml_light'),
 S('mint','1 · Site','ആദ്യം സൈറ്റ് തിരഞ്ഞെടുക്കൂ','Pick the site first',['Choose an existing site','Or add a new one on the spot'],'newest_ml_light'),
 S('deep','2 · Details','വിവരങ്ങൾ ചേർക്കൂ','Fill in the details',['Title, number and date','Client and your own details','Materials and work items'],'estform_ml_light'),
 S('mint','3 · Review','ആകെ തുക ഒറ്റ നോട്ടത്തിൽ','Grand total at a glance',['Materials total','Contract total','Notes and terms'],'est_ml_light'),
 S('deep','4 · Share','PDF ആയി അയയ്ക്കാം','Send it as a PDF',['PDF and WhatsApp','Copy as text','Print'],'est_en_light'),
 S('mint','Ready','ക്വട്ടേഷൻ ഇനി എളുപ്പം','Quotations, made simple',['Your business name on top','Works in Malayalam and English'],'more_ml_light')],
'carousel3_payday':[
 S('deep','Pay day','ശമ്പള ദിവസം ടെൻഷൻ വേണ്ട','Pay day, without the stress',[],'pay_ml_light'),
 S('mint','1 · Due','ആർക്ക് എത്ര കൊടുക്കണം','Who is owed what',['Wages due per person','Shops and suppliers owed','Advances given'],'pay_en_light'),
 S('deep','2 · Worker','ഓരോ ആളുടെയും കണക്ക്','One worker, full picture',['Days worked and total earned','Daily wage and OT rate','Attendance and payments tabs'],'emp1_ml_light'),
 S('mint','3 · Record','എല്ലാ പേയ്മെന്റും രേഖയിൽ','Every payment on record',['Wages, suppliers, received','Filter by period, site, staff','Report and share'],'hist_ml_light'),
 S('deep','4 · Night mode','രാത്രിയിലും കാണാം','Easy on the eyes at night',['Light and dark themes'],'pay_en_dark'),
 S('mint','Done','കണക്ക് എപ്പോഴും കൃത്യം','Accounts that always add up',['Based on your own attendance'],'home_ml_light')],
'carousel4_reports':[
 S('deep','Reports','കാശ് എവിടെ പോയി?','Where did the money go?',[],'rep_ml_light'),
 S('mint','1 · Overview','ഒരു നോട്ടത്തിൽ ആകെ കണക്ക്','The whole picture',['Money received and spent','Profit and balance','Filter by period and site'],'rep_en_light'),
 S('deep','2 · Labour','കൂലി ഓരോ ആളിനും','Labour, worker by worker',['Group by employee, site or day','Wages, allowances, OT','Paid and balance'],'replab_ml_light'),
 S('mint','3 · Materials','സാമഗ്രികളും ചെലവുകളും','Materials and costs',['Group by category, site, month','Bought on credit','Amount still to recover'],'repmat_ml_light'),
 S('deep','4 · At home','ഹോം സ്ക്രീനിൽ ലാഭം','Profit on the home screen',['This month or all time'],'home_en_light'),
 S('mint','Share','റിപ്പോർട്ട് PDF ആക്കാം','Turn any report into a PDF',['Share and print'],'sites_ml_light')],
'carousel5_why_sitepay':[
 S('deep','Why SitePay','എന്തുകൊണ്ട് SitePay?','Why contractors like it',[],'home_ml_light'),
 S('mint','1 · Language','മലയാളവും ഇംഗ്ലീഷും','Malayalam and English',['Switch in one tap','Every screen translated'],'more_ml_light'),
 S('deep','2 · Calendar','ഹാജർ കലണ്ടറിൽ','Attendance on a calendar',['Day view and month view','Filter by site and staff'],'cal_ml_light'),
 S('mint','3 · Your data','ഡേറ്റ നിങ്ങളുടെ ഫോണിൽ','Your data stays on your phone',['Backup file and copy as text','Restore any time'],'more_en_light'),
 S('deep','4 · Letterhead','നിങ്ങളുടെ പേരിൽ രേഖകൾ','Documents with your name',['Business name on quotations','Receipts and reports'],'est_en_light'),
 S('mint','Look','ലൈറ്റ്, ഡാർക്ക് മോഡ്','Light and dark themes',['Or follow your phone'],'pay_en_dark')],
}
P=[ # posts
 ('att_ml_light','tag','ഹാജർ ഒരു ടാപ്പിൽ','Mark attendance with one tap','Day view, OT, allowances and leave'),
 ('cal_ml_light','tag','ഹാജർ കലണ്ടറിൽ','Every day on a calendar','Filter by site and staff'),
 ('pay_ml_light','tag','ആർക്ക് എത്ര കൊടുക്കണം?','See who to pay, and how much','Wages and supplier dues together'),
 ('emp1_ml_light','tag','ഓരോ തൊഴിലാളിയുടെയും കണക്ക്','Every worker, full record','Days worked, wage, OT rate, payments'),
 ('site1_ml_light','tag','ഓരോ സൈറ്റിന്റെയും ലാഭം','Profit for every site','Received, spent and balance'),
 ('est_ml_light','tag','ക്വട്ടേഷൻ PDF, വാട്സ്ആപ്പിൽ','Quotation PDF, on WhatsApp','Materials, work items, grand total'),
 ('replab_ml_light','tag','കൂലി റിപ്പോർട്ട്','Labour report','Group by employee, site or day'),
 ('home_ml_light','tag','മലയാളത്തിൽ ഉപയോഗിക്കാം','Use it in Malayalam','Switch to English any time'),
 ('pay_en_dark','tag','ഡാർക്ക് മോഡും ഉണ്ട്','Dark mode too','Easy on the eyes at night'),
 ('more_en_light','tag','ബാക്കപ്പ് എടുക്കാം','Back up your data','Backup file or copy as text, restore any time'),
]
import carousel as cm
import os
def write(path,html): open(path,'w').write(html)
jobs=[]
for name,sl in C.items():
    for i,s in enumerate(sl):
        f=f'h_{name}_{i+1}.html'; write(f,cm.html(i,s,len(sl))); jobs.append((f,f'out/{name}_{i+1}.png',1080,1350))
for i,(shot,_,ml,en,line) in enumerate(P):
    s=S('deep' if i%2==0 else 'mint','SitePay',ml,en,[line],shot)
    f=f'h_post{i+1}.html'; write(f,cm.html(0,s,1).replace('<div class=dots><i class=on></i></div>','')); jobs.append((f,f'out/post{i+1:02d}.png',1080,1350))
# store assets
def store(w,h,shot,ml,en,bg='deep'):
    fg='#fff' if bg=='deep' else '#0D1F18'
    return f'''<!doctype html><meta charset=utf-8><link rel=stylesheet href=common.css><style>
body{{width:{w}px;height:{h}px;background:{'var(--deep)' if bg=='deep' else 'var(--mint)'};color:{fg};position:relative;overflow:hidden}}
.ml{{position:absolute;left:{w*.07}px;top:{h*.05}px;width:{w*.86}px;font-size:{w*.075}px}}
.en{{position:absolute;left:{w*.07}px;top:{h*.05+w*.075*2.9}px;width:{w*.86}px;font-size:{w*.04}px;opacity:.8}}
.phone{{left:{w*.14}px;top:{h*.27}px;width:{w*.72}px;height:{(w*.72-2*w*.012)/0.462+2*w*.012}px;border-radius:{w*.065}px;padding:{w*.012}px}}.phone img{{border-radius:{w*.054}px}}
</style><div class=ml>{ml}</div><div class=en>{en}</div><div class=phone><img src=shots/{shot}.png></div>'''
SS=[('att_ml_light','ഹാജർ ഒരു ടാപ്പിൽ','Mark attendance with one tap'),('pay_ml_light','ആർക്ക് എത്ര കൊടുക്കണം?','See who to pay, and how much'),('site1_ml_light','ഓരോ സൈറ്റിന്റെയും ലാഭം','Profit for every site'),('est_ml_light','ക്വട്ടേഷൻ PDF ആയി','Quotation as a PDF'),('rep_ml_light','റിപ്പോർട്ടുകൾ','Clear reports'),('more_ml_light','ബാക്കപ്പ് & ഭാഷ','Backup, language, theme')]
for i,(sh,ml,en) in enumerate(SS):
    for lang in ('ml','en'):
        shot=sh if lang=='ml' else sh.replace('_ml_','_en_')
        title,sub=(ml,en) if lang=='ml' else (en,'')
        for (w,h,dir_) in ((1080,1920,'play_phone'),(1290,2796,'appstore_6.7in')):
            bg='deep' if i%2==0 else 'mint'
            f=f'h_st_{dir_}_{lang}_{i+1}.html'; html=store(w,h,shot,title if lang=='ml' else f'<span class=en style="font-family:M;font-weight:800;position:static;font-size:inherit;opacity:1">{en}</span>',sub,bg).replace("class=ml>","class=ml>" if lang=='ml' else "class=ml style=\"font-family:M;font-weight:800\">")
            write(f,html); jobs.append((f,f'out/store/{dir_}/{lang}_{i+1}.png',w,h))
# feature graphic + icon + banner
fg=lambda ml,en,lang:f'''<!doctype html><meta charset=utf-8><link rel=stylesheet href=common.css><style>
body{{width:1024px;height:500px;background:var(--deep);color:#fff;position:relative;overflow:hidden}}
.glow{{position:absolute;right:-200px;top:-100px;width:800px;height:800px;border-radius:50%;background:radial-gradient(circle,rgba(20,104,75,.9),rgba(10,59,44,0) 65%)}}
.brand{{position:absolute;left:56px;top:48px;font-size:30px}}.brand img{{width:48px;height:48px}}
h1{{position:absolute;left:56px;top:150px;width:520px;font-size:{'46px' if lang=='ml' else '52px'};{'' if lang=='ml' else 'font-family:M;font-weight:800;line-height:1.15'}}}
.en{{position:absolute;left:56px;top:{'370px' if lang=='ml' else '360px'};font-size:26px;color:rgba(255,255,255,.8);width:520px}}
.phone{{left:600px;top:60px;width:210px;height:480px;border-radius:34px;padding:8px}}.phone img{{border-radius:29px}}
.p2{{left:820px;top:130px;width:200px;height:460px;border-radius:32px;padding:7px}}.p2 img{{border-radius:26px}}
</style><div class=glow></div><div class=brand><img src=assets/logo.png>SitePay</div><h1 class="{'ml' if lang=='ml' else ''}">{ml}</h1><p class=en>{en}</p><div class="phone"><img src=shots/att_{lang}_light.png></div><div class="phone p2"><img src=shots/pay_{lang}_light.png></div>'''
write('h_fg_ml.html',fg('ശമ്പളവും സൈറ്റ് കണക്കും ഒരു ആപ്പിൽ','Wages, attendance and site accounts','ml')); jobs.append(('h_fg_ml.html','out/store/feature_graphic_1024x500_ml.png',1024,500))
write('h_fg_en.html',fg('Wages, attendance and site accounts in one app','Made for building contractors','en')); jobs.append(('h_fg_en.html','out/store/feature_graphic_1024x500_en.png',1024,500))
write('h_icon.html','<!doctype html><meta charset=utf-8><style>body{margin:0;width:1024px;height:1024px;background:#0f5c3f}img{width:1024px;height:1024px;display:block}</style><img src=assets/logo.png>'); jobs.append(('h_icon.html','out/store/app_icon_1024.png',1024,1024))
import json; json.dump(jobs,open('jobs.json','w'))
print(len(jobs))
