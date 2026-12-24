import json,os,sys,subprocess
from playwright.sync_api import sync_playwright
R={
'reel1_attendance_pay_profit':dict(hook=['ശമ്പളക്കണക്ക്','ഇനി നോട്ട്ബുക്കിൽ','വേണ്ട'],hookEn='Attendance, wages and site accounts, in one app.',end='കോൺട്രാക്ടർമാർക്കായി ഒരു ആപ്പ്',endEn='Sites · Staff · Wages · Quotations',scenes=[
 dict(ml='ഹാജർ — ഒരു ടാപ്പ്',en='Attendance in one tap',shot='att_ml_light'),
 dict(ml='ആർക്ക് എത്ര കൊടുക്കണം?',en='See exactly who to pay, and how much',shot='pay_ml_light',chip=['Wages to pay','₹0'],num=136777),
 dict(ml='ഓരോ സൈറ്റിന്റെയും ലാഭം',en='Profit for every site',shot='site1_ml_light')]),
'reel2_quotation':dict(hook=['ക്വട്ടേഷൻ','ഇനി എളുപ്പം'],hookEn='Make a quotation and share it as a PDF.',end='ക്വട്ടേഷൻ തയ്യാർ',endEn='PDF · WhatsApp · Copy · Print',scenes=[
 dict(ml='സൈറ്റ് തിരഞ്ഞെടുക്കൂ',en='Pick the site',shot='newest_ml_light'),
 dict(ml='വിവരങ്ങൾ ചേർക്കൂ',en='Add materials and work items',shot='estform_ml_light'),
 dict(ml='PDF ആയി, വാട്സ്ആപ്പിൽ',en='Share as PDF or on WhatsApp',shot='est_ml_light')]),
'reel3_payday':dict(hook=['ശമ്പള ദിവസം','ടെൻഷൻ വേണ്ട'],hookEn='Every worker, every rupee, on one screen.',end='കണക്ക് എപ്പോഴും കൃത്യം',endEn='Wages · Suppliers · Payment history',scenes=[
 dict(ml='ഓരോ ആളുടെയും കണക്ക്',en="Every worker's record",shot='emp1_ml_light'),
 dict(ml='ആർക്ക് എത്ര കൊടുക്കണം?',en='Wages due, person by person',shot='pay_ml_light',chip=['Wages to pay','₹0'],num=136777),
 dict(ml='എല്ലാ പേയ്മെന്റും രേഖയിൽ',en='Every payment on record',shot='hist_ml_light')]),
'reel4_where_money_went':dict(hook=['കാശ് എവിടെ','പോയി?'],hookEn='Know where the money went.',end='എല്ലാ കണക്കും ഒരിടത്ത്',endEn='Reports for labour, materials and profit',scenes=[
 dict(ml='ഈ മാസത്തെ ലാഭം',en="This month's profit at a glance",shot='home_ml_light'),
 dict(ml='കൂലി — ഓരോ ആളിനും',en='Labour report, worker by worker',shot='replab_ml_light'),
 dict(ml='സാമഗ്രികളും ചെലവുകളും',en='Materials and costs by category',shot='repmat_ml_light')]),
'reel5_language_and_look':dict(hook=['മലയാളത്തിൽ,','ഇംഗ്ലീഷിലും'],hookEn='Switch language in one tap.',end='നിങ്ങളുടെ ഭാഷയിൽ',endEn='Malayalam · English · Light · Dark',scenes=[
 dict(ml='മലയാളത്തിൽ',en='In Malayalam',shot='home_ml_light'),
 dict(ml='ഇംഗ്ലീഷിൽ',en='In English',shot='home_en_light'),
 dict(ml='ഡാർക്ക് മോഡും ഉണ്ട്',en='Dark mode too',shot='pay_en_dark')]),
'reel6_one_phone':dict(hook=['ഒരു ഫോൺ മതി','എല്ലാ കണക്കും'],hookEn='Calendar, sites and backup in one place.',end='ഡേറ്റ നിങ്ങളുടെ ഫോണിൽ',endEn='Backup and restore any time',scenes=[
 dict(ml='ഹാജർ കലണ്ടറിൽ',en='Every day on a calendar',shot='cal_ml_light'),
 dict(ml='എല്ലാ സൈറ്റും ഒരിടത്ത്',en='All your sites in one list',shot='sites_ml_light'),
 dict(ml='ബാക്കപ്പ് എടുക്കാം',en='Download a backup any time',shot='more_ml_light')]),
}
names=sys.argv[1:] or list(R)
with sync_playwright() as p:
    br=p.chromium.launch(); pg=br.new_page(viewport={'width':1080,'height':1920})
    pg.goto('file:///home/claude/promo/reel2.html'); pg.wait_for_timeout(500)
    for name in names:
        spec=R[name]; n=len(spec['scenes']); dur=2.6+n*3.3+2.6; pg.evaluate('s=>init(s)',spec); pg.wait_for_timeout(600)
        os.makedirs('frames',exist_ok=True); [os.remove('frames/'+f) for f in os.listdir('frames')]
        for f in range(int(dur*30)):
            pg.evaluate(f'setT({f/30})'); pg.screenshot(path=f'frames/f{f:04d}.jpg',type='jpeg',quality=90)
        cuts=[2.6+i*3.3 for i in range(n+1)]
        subprocess.run(['python3','music.py',f'frames/a.wav',str(dur)]+[str(c) for c in cuts],check=True)
        subprocess.run(['ffmpeg','-y','-loglevel','error','-framerate','30','-i','frames/f%04d.jpg','-i','frames/a.wav','-c:v','libx264','-preset','veryfast','-crf','19','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-shortest','-movflags','+faststart',f'out/{name}.mp4'],check=True)
        print('done',name,flush=True)
    br.close()
