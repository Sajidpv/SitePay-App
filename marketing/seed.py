import json,random,datetime as dt
random.seed(7)
T=dt.date(2026,12,24)
sites=[
 dict(id='s1',name='Nair Villa, Kakkanad',type='contract',contractAmount=1850000,materialIncluded=True,createdAt='2026-10-02',clientName='Mr Nair',clientPhone='',location='Kakkanad'),
 dict(id='s2',name='City Mart Showroom',type='contract',contractAmount=620000,materialIncluded=False,createdAt='2026-11-05',clientName='City Mart',clientPhone='',location='Thrissur'),
 dict(id='s3',name='Fathima Flat Renovation',type='normal',contractAmount=None,createdAt='2026-11-20',clientName='Mrs Fathima',clientPhone='',location='Aluva'),
]
emps=[('Rajan','Mason',950),('Shibu','Mason',950),('Anil','Carpenter',900),('Saji','Painter',800),('Binu','Helper',650),('Kumar','Helper',650),('Hari','Electrician',1000),('Joseph','Plumber',950)]
employees=[dict(id=f'e{i+1}',name=n,role=r,phone='',dailyWage=w,otRate=round(w/8*1.5),allowances=[],active=True) for i,(n,r,w) in enumerate(emps)]
att=[]
for d in range(26):
    day=T-dt.timedelta(days=d)
    if day.weekday()==6: continue
    for i,e in enumerate(employees):
        if random.random()<.12: continue
        site=sites[(i+(d//5))%3]['id'] if i%3 else sites[0]['id']
        if d==0 and i>=5: continue
        att.append(dict(id=f'{day}_{e["id"]}',date=str(day),employeeId=e['id'],siteId=site,otHours=random.choice([0,0,0,1,2]),otMode='hours',otAmount=0,allowanceIds=[],payoutId=None,wage=None,otRateUsed=None,allowanceAmts={},allowanceAmounts={},extraAllowances=[]))
leaves=[dict(id=f'lv_{T-dt.timedelta(days=2)}_e6',employeeId='e6',date=str(T-dt.timedelta(days=2)),createdAt=str(T-dt.timedelta(days=2)))]
rec=[('r1','s1',500000,'2026-10-05','contract'),('r2','s1',450000,'2026-11-12','contract'),('r3','s1',250000,'2026-12-10','contract'),('r4','s2',200000,'2026-11-10','contract'),('r5','s2',150000,'2026-12-12','contract'),('r6','s3',60000,'2026-12-01','extra')]
receipts=[dict(id=a,siteId=b,amount=c,date=d,note='',kind=k) for a,b,c,d,k in rec]
ex=[('s1','material',185000,'2026-10-20','Steel & cement','Malabar Traders'),('s1','material',96000,'2026-11-18','Tiles','Kerala Tiles'),('s1','material',72000,'2026-12-08','Plumbing & electrical','Sree Hardware'),('s2','material',88000,'2026-11-25','Paint & putty','Asian Paints Dealer'),('s2','material',54000,'2026-12-14','Glass & fittings','Malabar Traders'),('s3','material',43000,'2026-12-05','Cement, sand','Sree Hardware'),('s1','vehicle',9500,'2026-12-15','Lorry hire',''),('s3','utility',3200,'2026-12-12','Water & power','')]
expenses=[dict(id=f'x{i+1}',siteId=a,category=b,amount=c,date=d,note=n,billable=True,supplier=s,payMode='cash') for i,(a,b,c,d,n,s) in enumerate(ex)]
sp=[dict(id='sp1',supplier='Malabar Traders',amount=100000,date='2026-11-30',note='bank'),dict(id='sp2',supplier='Kerala Tiles',amount=40000,date='2026-12-02',note='')]
est=[dict(id='q1',siteId='s3',no='EST-0001',title='Quotation',date='2026-12-18',preparedBy='Rajan Builders',phone='',clientName='Mrs Fathima',clientPhone='',notes='Valid 15 days',materials=[dict(name='Cement',qty=40,unit='bag',rate=420),dict(name='Tiles (box)',qty=36,unit='box',rate=780)],contractItems=[dict(kind='labour',name='Tiling work',qty=420,amount=21000),dict(kind='work',name='Painting',qty=1,amount=38000)],contractLump=None,createdAt='2026-12-18')]
db=dict(version=1,sites=sites,siteReceipts=receipts,employees=employees,attendance=att,leaves=leaves,payouts=[],expenses=expenses,supplierPayments=sp,estimates=est)
json.dump(db,open('demo.json','w'))
print(len(att))
