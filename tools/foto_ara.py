import json,urllib.request,urllib.parse,os,time
UA={"User-Agent":"KadranAtolyesi/1.0 (github actions; vc7zfjw2yc-coder)"}
get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
api=lambda **k: json.loads(get("https://commons.wikimedia.org/w/api.php?"+urllib.parse.urlencode(dict(format="json",action="query",**k))))
os.makedirs("aday",exist_ok=True); o=[]; seen=set()
Q=["Fiat Fiorino side","Fiat Qubo side","Fiat Qubo","Fiat Fiorino 2008","Fiat Fiorino Combi","Fiat Fiorino Panorama","Citroen Nemo side","Peugeot Bipper Tepee side","Fiat Fiorino white","Fiat Qubo left side"]
for q in Q:
    for off in (0,40):
        try: r=api(generator="search",gsrsearch=q+" filetype:bitmap",gsrnamespace=6,gsrlimit=40,gsroffset=off,prop="imageinfo",iiprop="url|size|extmetadata",iiurlwidth=500)
        except Exception as e: print(q,e); continue
        for p in r.get("query",{}).get("pages",{}).values():
            t=p["title"]
            if t in seen or not any(w in t.lower() for w in("fiorino","qubo","nemo","bipper")): continue
            seen.add(t); i=p["imageinfo"][0]; m=i["extmetadata"]
            if i["width"]<i["height"]: continue
            n=f"{len(o):03d}"
            try: open(f"aday/{n}.jpg","wb").write(get(i["thumburl"]))
            except Exception as e: print(t,e); time.sleep(3); continue
            o.append([n,t,m.get("Artist",{}).get("value","")[:200],m.get("LicenseShortName",{}).get("value"),i["width"],i["height"]]); time.sleep(.3)
json.dump(o,open("aday/liste.json","w"),ensure_ascii=False)
