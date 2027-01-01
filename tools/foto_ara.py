import json,urllib.request,urllib.parse,os,time
UA={"User-Agent":"KadranAtolyesi/1.0 (github actions; vc7zfjw2yc-coder)"}
get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60).read()
api=lambda **k: json.loads(get("https://commons.wikimedia.org/w/api.php?"+urllib.parse.urlencode(dict(format="json",action="query",**k))))
os.makedirs("aday",exist_ok=True); o=[]; seen=set()
for q,n0 in (("Category:Exterior views of the International Space Station",25),("Category:Watch movements",50),("Category:Gears",40),("Category:Clock gears",40),("Category:Wind turbines against blue sky",40),("Category:Wind turbine rotors",30),("Category:Carassius auratus",50),("Category:Ferris wheels at night",50),("Category:Clownfish",30),("Category:Amphiprion ocellaris",40)):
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
