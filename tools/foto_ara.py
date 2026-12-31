import json,urllib.request,urllib.parse,os,time
UA={"User-Agent":"KadranAtolyesi/1.0 (github actions; vc7zfjw2yc-coder)"}
get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
os.makedirs("aday",exist_ok=True); o=[]
for n,t in [("anit1","File:Ankara banner Anıtkabir at night.jpg"),("anit4","File:Anıtkabir'de Bir Ağustos Akşamı.jpg"),("anit7","File:Anıtkabir'de Çanakkale'nin 100. yılı anması (4).jpg"),("kale","File:Castillo de Ankara, Ankara, Turquía, 2024-10-02, DD 23-25 HDR.jpg")]:
    r=json.loads(get("https://commons.wikimedia.org/w/api.php?"+urllib.parse.urlencode({"action":"query","format":"json","titles":t,"prop":"imageinfo","iiprop":"url|extmetadata","iiurlwidth":1920})))
    i=list(r["query"]["pages"].values())[0]["imageinfo"][0]; m=i["extmetadata"]
    open(f"aday/{n}.jpg","wb").write(get(i["thumburl"])); o.append([n,t,m.get("Artist",{}).get("value"),m.get("LicenseShortName",{}).get("value")]); time.sleep(3)
json.dump(o,open("aday/liste.json","w"),ensure_ascii=False)
