import json,urllib.request,urllib.parse,os,time
UA={"User-Agent":"KadranAtolyesi/1.0 (github actions; vc7zfjw2yc-coder)"}
get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
api=lambda **k: json.loads(get("https://commons.wikimedia.org/w/api.php?"+urllib.parse.urlencode(dict(format="json",action="query",**k))))
os.makedirs("aday",exist_ok=True); o=[]; seen=set()
for q in ["Fiat Fiorino 2008","Fiat Fiorino Combi","Fiat Fiorino Panorama","Fiat Qubo","Fiat Fiorino III","Fiat Fiorino 225"]:
    try: r=api(generator="search",gsrsearch=q+" filetype:bitmap",gsrnamespace=6,gsrlimit=25,prop="imageinfo",iiprop="url|extmetadata|size",iiurlwidth=640)
    except Exception as e: print(q,e); continue
    for p in (r.get("query",{}).get("pages",{}) or {}).values():
        t=p["title"]
        if t in seen or len(o)>=60: continue
        seen.add(t); i=p["imageinfo"][0]; m=i["extmetadata"]
        try: n=f"{len(o):02d}"; open(f"aday/{n}.jpg","wb").write(get(i["thumburl"])); o.append([n,t,i["width"],m.get("Artist",{}).get("value"),m.get("LicenseShortName",{}).get("value")]); time.sleep(1.5)
        except Exception as e: print(t,e); time.sleep(5)
json.dump(o,open("aday/liste.json","w"),ensure_ascii=False)
