import json,urllib.request,urllib.parse,os,time
UA={"User-Agent":"KadranAtolyesi/1.0 (github actions; vc7zfjw2yc-coder)"}
get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
api=lambda **k: json.loads(get("https://commons.wikimedia.org/w/api.php?"+urllib.parse.urlencode(dict(format="json",action="query",**k))))
os.makedirs("aday",exist_ok=True); o=[]; seen=set()
for q in ["snowy road winter forest","snow covered road mountains sunny","coastal road sunset sea","empty beach parking sea","autumn forest road leaves","Bosphorus bridge night Istanbul","wet street night rain reflections","car dashboard speedometer night","speedometer tachometer glowing","view through windshield highway","empty parking lot sunset","Cappadocia road","Salt lake Tuz Gölü","sunrise highway straight road","workshop garage car lift interior"]:
    try: r=api(generator="search",gsrsearch=q+" filetype:bitmap",gsrnamespace=6,gsrlimit=25,prop="imageinfo",iiprop="url|extmetadata|size",iiurlwidth=640)
    except Exception as e: print(q,e); continue
    for p in (r.get("query",{}).get("pages",{}) or {}).values():
        t=p["title"]
        if t in seen or (len(o)>=120 or sum(1 for z in o if z[5]==q)>=6): continue
        seen.add(t); i=p["imageinfo"][0]; m=i["extmetadata"]
        try: n=f"{len(o):02d}"; open(f"aday/{n}.jpg","wb").write(get(i["thumburl"])); o.append([n,t,i["width"],m.get("Artist",{}).get("value"),m.get("LicenseShortName",{}).get("value"),q,i["height"]]); time.sleep(1)
        except Exception as e: print(t,e); time.sleep(5)
json.dump(o,open("aday/liste.json","w"),ensure_ascii=False)
