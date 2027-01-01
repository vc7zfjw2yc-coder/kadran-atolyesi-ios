import json,urllib.request,urllib.parse,os,time
UA={"User-Agent":"KadranAtolyesi/1.0 (github actions; vc7zfjw2yc-coder)"}
get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
api=lambda **k: json.loads(get("https://commons.wikimedia.org/w/api.php?"+urllib.parse.urlencode(dict(format="json",action="query",**k))))
os.makedirs("aday",exist_ok=True); o=[]; seen=set()
for q,n0 in (("Category:Nazar boncuğu",16),("Category:Turbofan engine fans",16),("Category:Helianthus annuus (inflorescences)",16),("Category:Chelonia mydas",16),("Category:Ship steering wheels",16),("Category:Roulette wheels",16),("Category:Simit",16),("Category:Compasses",16),("Category:Basketballs",16),("Category:Dartboards",16),("Category:Turbofan engines",16)):
    try: r=api(generator="categorymembers",gcmtitle=q,gcmtype="file",gcmlimit=n0,prop="imageinfo",iiprop="url|size|extmetadata",iiurlwidth=960)
    except Exception as e: print(q,e); time.sleep(20); continue
    for p in r.get("query",{}).get("pages",{}).values():
        t=p["title"]; i=p["imageinfo"][0]; m=i["extmetadata"]
        if t in seen: continue
        seen.add(t); n=f"{len(o):03d}"
        try: open(f"aday/{n}.jpg","wb").write(get(i["thumburl"]))
        except Exception as e: print(t,e); time.sleep(20); continue
        o.append([n,t,m.get("Artist",{}).get("value","")[:200],m.get("LicenseShortName",{}).get("value"),i["width"],i["height"]]); time.sleep(1.5)
json.dump(o,open("aday/liste.json","w"),ensure_ascii=False)
