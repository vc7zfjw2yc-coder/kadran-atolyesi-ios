import json,urllib.request,urllib.parse,os
U='KadranAtolyesi/1.0 (github.com/vc7zfjw2yc-coder/kadran-atolyesi-ios)'
import time
def al(u):
    for k in range(6):
        try:
            time.sleep(1.2); return urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':U}),timeout=60).read()
        except Exception as e:
            if k==5: raise
            time.sleep(8*(k+1))
os.makedirs('aday',exist_ok=True);L=[];n=0;g=set()
for q in ['Cappadocia balloons sunrise', 'Maiden Tower Istanbul sunset', 'Bosphorus bridge night', 'snowy mountain night stars', 'foggy pine forest', 'lavender field sunset', 'autumn forest road', 'starry sky milky way mountain', 'Lake Tuz sunset', 'rain window night', 'snow forest winter blue', 'Nemrut lake Turkey', 'Galata tower sunset', 'calm lake reflection dawn']:
    j=json.loads(al('https://commons.wikimedia.org/w/api.php?'+urllib.parse.urlencode(dict(action='query',format='json',generator='search',gsrsearch=q+' filetype:bitmap',gsrnamespace=6,gsrlimit=7,prop='imageinfo',iiprop='url|size|extmetadata',iiurlwidth=1920))))
    for p in (j.get('query') or {}).get('pages',{}).values():
        i=p['imageinfo'][0]
        if p['title'] in g:continue
        g.add(p['title']);m=i['extmetadata']
        try:
            d=al(i.get('thumburl') or i['url']);f='%03d.jpg'%n;open('aday/'+f,'wb').write(d);L.append([f,p['title'],m.get('Artist',{}).get('value',''),m.get('LicenseShortName',{}).get('value',''),i['width'],i['height']]);n+=1
        except Exception as e: print(p['title'],e)
json.dump(L,open('aday/liste.json','w'),ensure_ascii=False)
