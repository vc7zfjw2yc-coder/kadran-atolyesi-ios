# Wikimedia Commons'ta kamu malı / CC0 hava fotoğrafı adayları arar, küçük hallerini indirir (yalnız seçim için)
import json, urllib.request, urllib.error, urllib.parse, os, sys, time
UA = {"User-Agent": "KadranAtolyesi/1.0 (github actions; vc7zfjw2yc-coder)"}
Q = {
  "acik_gunduz": ["sun blue sky", "sun in the sky", "sunshine blue sky", "sun flare sky", "midday sun sky", "sun with clouds blue sky", "sunny sky", "sun glare"],
  "acik_gece": ["starry sky", "night sky stars", "full moon night sky"],
  "parcali_gunduz": ["cumulus clouds blue sky", "clouds blue sky", "sun behind cumulus", "fair weather cumulus"],
  "parcali_gece": ["moon behind clouds", "moon clouds night", "moonlit clouds"],
  "bulutlu": ["overcast sky clouds", "grey cloudy sky", "stratocumulus"],
  "sisli": ["fog", "Nebel", "brouillard", "niebla", "haze", "mist over", "foggy morning", "fog bank", "white fog", "Nebel Sonne"],
  "yagmurlu": ["rain clouds", "nimbostratus", "dark rain clouds sky", "rain shaft clouds", "rainy sky"],
  "karli": ["snow clouds sky", "grey winter sky", "snowstorm sky", "snow falling sky", "nimbostratus winter"],
  "firtina": ["cloud to cloud lightning", "lightning in clouds", "anvil crawler lightning", "lightning cumulonimbus", "intracloud lightning"],
}
OK = ("public domain", "cc0", "pd")
def get(u):
    for k in range(6):
        try:
            return urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=30).read()
        except urllib.error.HTTPError as e:
            if e.code != 429: raise
            time.sleep(10 * (k + 1))
    raise Exception("429")
def api(p):
    time.sleep(2)
    return json.loads(get("https://commons.wikimedia.org/w/api.php?" + urllib.parse.urlencode(p)))
CATS = [c for c in os.environ.get("CATS", "").split(",") if c]
if CATS: Q = {k: v for k, v in Q.items() if k in CATS}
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
            if len(got) >= 12: break
        if len(got) >= 12: break
    for i, g in enumerate(got):
        try:
            data = get(g["thumb"])
            open(f"aday/{cat}_{i}.jpg", "wb").write(data)
        except Exception as e:
            print("indirilemedi", g["title"], e)
        time.sleep(1.5)
    out[cat] = got
    print(cat, len(got))
json.dump(out, open("aday/liste.json", "w"), ensure_ascii=False, indent=1)
