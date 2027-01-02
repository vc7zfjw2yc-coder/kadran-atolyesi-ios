import json,urllib.request,urllib.parse,os
U='KadranAtolyesi/1.0 (github.com/vc7zfjw2yc-coder/kadran-atolyesi-ios)'
def al(u):
    return urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':U}),timeout=60).read()
os.makedirs('aday',exist_ok=True);L=[];n=0;g=set()
for q in ['incategory:"Silhouettes of palm trees"','palm leaves silhouette','palm frond sky','coconut leaves sky','palm leaf silhouette','incategory:"Palm leaves"','incategory:"Palm fronds"','incategory:"Cocos nucifera (leaves)"']:
    j=json.loads(al('https://commons.wikimedia.org/w/api.php?'+urllib.parse.urlencode(dict(action='query',format='json',generator='search',gsrsearch=q+' filetype:bitmap',gsrnamespace=6,gsrlimit=20,prop='imageinfo',iiprop='url|size|extmetadata',iiurlwidth=1920))))
    for p in (j.get('query') or {}).get('pages',{}).values():
        i=p['imageinfo'][0]
        if p['title'] in g:continue
        g.add(p['title']);m=i['extmetadata']
        try:
            d=al(i.get('thumburl') or i['url']);f='%03d.jpg'%n;open('aday/'+f,'wb').write(d);L.append([f,p['title'],m.get('Artist',{}).get('value',''),m.get('LicenseShortName',{}).get('value',''),i['width'],i['height']]);n+=1
        except Exception as e: print(p['title'],e)
json.dump(L,open('aday/liste.json','w'),ensure_ascii=False)
