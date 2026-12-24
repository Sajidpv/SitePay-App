import sys
slides=[
 dict(bg='deep',tag='For contractors',ml='മാസാവസാന കണക്ക് ഇനി തലവേദനയല്ല',en='Month-end accounts, without the headache',pts=[],shot='home_ml_light'),
 dict(bg='mint',tag='1 · Attendance',ml='ഹാജർ ഒരു ടാപ്പിൽ',en='Mark attendance with one tap',pts=['Day view and calendar','OT hours and allowances','Absent / leave marks'],shot='att_ml_light'),
 dict(bg='deep',tag='2 · Pay',ml='ആർക്ക് എത്ര കൊടുക്കണം?',en='See exactly who to pay, and how much',pts=['Wages due, person by person','Shops and suppliers owed','Full payment history'],shot='pay_ml_light'),
 dict(bg='mint',tag='3 · Sites',ml='ഓരോ സൈറ്റിന്റെയും ലാഭം',en='Profit for every site',pts=['Received, spent and balance','Contract progress bar','Labour and material split'],shot='site1_ml_light'),
 dict(bg='deep',tag='4 · Quotation',ml='ക്വട്ടേഷൻ PDF, വാട്സ്ആപ്പിൽ അയയ്ക്കാം',en='Quotation PDF, shared on WhatsApp',pts=['Materials and work items','Grand total in one place','PDF, WhatsApp, Copy, Print'],shot='est_ml_light'),
 dict(bg='mint',tag='5 · Yours',ml='ഡേറ്റ നിങ്ങളുടെ ഫോണിൽ തന്നെ',en='Your data stays on your phone',pts=['Malayalam and English','Backup and restore any time','No bank login needed'],shot='home_en_light'),
]
def html(i,s,n=6):
    deep=s['bg']=='deep'
    bg='var(--deep)' if deep else 'var(--mint)'; fg='#fff' if deep else 'var(--ink)'; sub='rgba(255,255,255,.78)' if deep else '#3b5247'
    pts=''.join(f'<li>{p}</li>' for p in s['pts'])
    phone_h=1020 if s['pts'] else 1100
    return f'''<!doctype html><meta charset=utf-8><link rel=stylesheet href=common.css><style>
body{{width:1080px;height:1350px;background:{bg};color:{fg};position:relative;overflow:hidden}}
.top{{position:absolute;left:72px;right:72px;top:64px;display:flex;justify-content:space-between;align-items:center}}
.txt{{position:absolute;left:72px;top:190px;width:{'430px' if s['pts'] else '860px'}}}
h1{{font-size:{('40px' if len(s['ml'])>20 else '46px' if len(s['ml'])>14 else '54px') if s['pts'] else '88px'}}}
.en{{font-size:34px;color:{sub};margin-top:22px}}
ul{{list-style:none;margin-top:44px;display:grid;gap:18px}}
li{{font-size:30px;font-weight:600;padding-left:44px;position:relative;color:{fg}}}
li:before{{content:"";position:absolute;left:0;top:8px;width:24px;height:24px;border-radius:50%;background:var(--sun)}}
.phone{{left:{'585px' if s['pts'] else '230px'};top:{'250px' if s['pts'] else '620px'};width:{'430px' if s['pts'] else '620px'};height:{'970px' if s['pts'] else '1340px'}}}
.dots{{position:absolute;left:72px;bottom:56px;display:flex;gap:12px}}.dots i{{width:14px;height:14px;border-radius:50%;background:{fg};opacity:.25}}.dots i.on{{opacity:1;background:var(--sun)}}
.swipe{{position:absolute;right:72px;bottom:46px;font-weight:800;font-size:28px;opacity:.8}}
</style><div class=top><div class=brand><img src=assets/logo.png>SitePay</div><span class=tag>{s['tag']}</span></div>
<div class=txt><h1 class=ml>{s['ml']}</h1><p class=en>{s['en']}</p><ul>{pts}</ul></div>
<div class=phone><img src=shots/{s['shot']}.png></div>
<div class=dots>{''.join('<i class=on></i>' if k==i else '<i></i>' for k in range(n))}</div>{'<div class=swipe>Swipe →</div>' if i<n-1 else ''}'''
for i,s in enumerate(slides):
    open(f'sl{i+1}.html','w').write(html(i,s))
