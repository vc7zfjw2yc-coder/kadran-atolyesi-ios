import json,urllib.request,urllib.parse,os,time
UA={"User-Agent":"KadranAtolyesi/1.0 (github actions; vc7zfjw2yc-coder)"}
get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
api=lambda **k: json.loads(get("https://commons.wikimedia.org/w/api.php?"+urllib.parse.urlencode(dict(format="json",action="query",**k))))
os.makedirs("aday",exist_ok=True); o=[]
r=api(titles="|".join(["File:Falk Oberdorf Wiehengebirge Winter Heidbrink.JPG", "File:DSC 8428 Sunset stroll along a palm-lined beachfront road with shops and parked scooters casting long evening shadows.jpg", "File:Evening car trip (Unsplash).jpg", "File:Ephemeral souls - Flickr - Robert Couse-Baker.jpg", "File:Sunrise, Canyon Junction, Zion 5-14 (15293147598).jpg"]),prop="imageinfo",iiprop="url|extmetadata|size",iiurlwidth=1920)
for p in r["query"]["pages"].values():
    i=p["imageinfo"][0]; m=i["extmetadata"]; n=f"{len(o):02d}"; open(f"aday/{n}.jpg","wb").write(get(i["thumburl"])); o.append([n,p["title"],m.get("Artist",{}).get("value"),m.get("LicenseShortName",{}).get("value")]); time.sleep(2)
json.dump(o,open("aday/liste.json","w"),ensure_ascii=False)
