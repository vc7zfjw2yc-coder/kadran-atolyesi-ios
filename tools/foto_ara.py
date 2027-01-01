import json,urllib.request,urllib.parse,os,time
UA={"User-Agent":"KadranAtolyesi/1.0 (github actions; vc7zfjw2yc-coder)"}
get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
api=lambda **k: json.loads(get("https://commons.wikimedia.org/w/api.php?"+urllib.parse.urlencode(dict(format="json",action="query",**k))))
os.makedirs("aday",exist_ok=True); o=[]
r=api(titles="|".join(["File:DSCF1047 Empty highway at night with streaking taillights and illuminated roadside signs stretching into the distance.jpg", "File:DSC 6602 Empty coastal road at night lined with palm trees and lit by street lamps.jpg", "File:DZ6 1685 Quiet city street at night lined with glowing streetlights and empty lanes stretching toward distant buildings.jpg", "File:Empty parking garage (42791016642).jpg", "File:Car Fuel Gauge - Full Gas Tank (52958977635).jpg", "File:McKeown Dunedin Orari St petrol station, 26 Jun 2026.jpg"]),prop="imageinfo",iiprop="url|extmetadata|size",iiurlwidth=1920)
for p in r["query"]["pages"].values():
    i=p["imageinfo"][0]; m=i["extmetadata"]; n=f"{len(o):02d}"; open(f"aday/{n}.jpg","wb").write(get(i["thumburl"])); o.append([n,p["title"],m.get("Artist",{}).get("value"),m.get("LicenseShortName",{}).get("value")]); time.sleep(2)
json.dump(o,open("aday/liste.json","w"),ensure_ascii=False)
