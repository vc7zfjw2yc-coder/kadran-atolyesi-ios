import json,urllib.request,urllib.parse,os,time
UA={"User-Agent":"KadranAtolyesi/1.0 (github actions; vc7zfjw2yc-coder)"}
get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
api=lambda **k: json.loads(get("https://commons.wikimedia.org/w/api.php?"+urllib.parse.urlencode(dict(format="json",action="query",**k))))
os.makedirs("aday",exist_ok=True); o=[]; seen=set()
for q,n0 in (("Category:Nazar (amulet)",25),("Category:Nazars",25),("Category:Nazar boncuğu",25),("Category:Association football balls",25),("Category:Footballs (association football)",25),("Category:Soccer balls",25),("Category:Alloy wheels",25),("Category:Automobile alloy wheels",25),("Category:Turbofan engine fans",25),("Category:Jet engine fans",25),("Category:Turbofan engines",25),("Category:Sunflowers (inflorescences)",25),("Category:Helianthus annuus (inflorescences)",25),("Category:Chelonia mydas",25),("Category:Sea turtles",25),("Category:Ship steering wheels",25),("Category:Roulette wheels",25),("Category:Simit",25),("Category:Compasses",25),("Category:Basketballs (ball)",25),("Category:Basketballs",25),("Category:Whirling dervishes",25),("Category:Dartboards",25)):
    try: r=api(generator="categorymembers",gcmtitle=q,gcmtype="file",gcmlimit=n0,prop="imageinfo",iiprop="url|size|extmetadata",iiurlwidth=900)
    except Exception as e: print(q,e); continue
    for p in r.get("query",{}).get("pages",{}).values():
        t=p["title"]; i=p["imageinfo"][0]; m=i["extmetadata"]
        if t in seen: continue
        seen.add(t); n=f"{len(o):03d}"
        try: open(f"aday/{n}.jpg","wb").write(get(i["thumburl"]))
        except Exception as e: print(t,e); time.sleep(2); continue
        o.append([n,t,m.get("Artist",{}).get("value","")[:200],m.get("LicenseShortName",{}).get("value"),i["width"],i["height"]]); time.sleep(.3)
json.dump(o,open("aday/liste.json","w"),ensure_ascii=False)
