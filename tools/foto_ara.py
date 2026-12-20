# Wikimedia Commons'ta kamu malı / CC0 hava fotoğrafı adayları arar, küçük hallerini indirir (yalnız seçim için)
import json, urllib.request, urllib.parse, os, sys, time
UA = {"User-Agent": "KadranAtolyesi/1.0 (github actions; vc7zfjw2yc-coder)"}
Q = {
  "acik_gunduz": ["clear blue sky landscape", "blue sky sunny day field"],
  "acik_gece": ["starry night sky", "milky way night sky landscape"],
  "parcali_gunduz": ["cumulus clouds blue sky", "partly cloudy sky"],
  "parcali_gece": ["moon clouds night sky", "night clouds moonlight"],
  "bulutlu": ["overcast sky", "grey clouds overcast"],
  "sisli": ["fog landscape", "foggy forest morning"],
  "yagmurlu": ["rain drops window", "rainy street"],
  "karli": ["snowfall winter", "snow falling trees"],
  "firtina": ["lightning storm", "thunderstorm lightning night"],
}
OK = ("public domain", "cc0", "pd")
def api(p):
    u = "https://commons.wikimedia.org/w/api.php?" + urllib.parse.urlencode(p)
    return json.load(urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=30))
out = {}
os.makedirs("aday", exist_ok=True)
for cat, qs in Q.items():
    got = []
    for q in qs:
        try:
            r = api({"action": "query", "format": "json", "generator": "search", "gsrsearch": q + " filetype:bitmap", "gsrnamespace": 6, "gsrlimit": 40,
                     "prop": "imageinfo", "iiprop": "url|size|extmetadata", "iiurlwidth": 330})
        except Exception as e:
            print("hata", cat, q, e); continue
        pages = sorted(r.get("query", {}).get("pages", {}).values(), key=lambda p: p.get("index", 0))
        for p in pages:
            ii = (p.get("imageinfo") or [{}])[0]
            lic = ii.get("extmetadata", {}).get("LicenseShortName", {}).get("value", "").lower()
            if not any(lic.startswith(o) for o in OK): continue
            if ii.get("width", 0) < 1200 or ii.get("height", 0) < 900: continue
            if any(g["title"] == p["title"] for g in got): continue
            got.append({"title": p["title"], "lic": lic, "url": ii.get("url"), "thumb": ii.get("thumburl"), "w": ii["width"], "h": ii["height"]})
            if len(got) >= 8: break
        if len(got) >= 8: break
    for i, g in enumerate(got):
        try:
            data = urllib.request.urlopen(urllib.request.Request(g["thumb"], headers=UA), timeout=30).read()
            open(f"aday/{cat}_{i}.jpg", "wb").write(data)
        except Exception as e:
            print("indirilemedi", g["title"], e)
        time.sleep(0.3)
    out[cat] = got
    print(cat, len(got))
json.dump(out, open("aday/liste.json", "w"), ensure_ascii=False, indent=1)
