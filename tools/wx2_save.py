# Gökyüzü hava fotoğraflarını bir kez indirip 410x502 kırpar, Resources/wx2_<ad>.jpg olarak kaydeder (depoya konur)
import io, sys, time, urllib.request
from PIL import Image, ImageFilter
W, H = 410, 502
for line in open("tools/wx_photos2.txt"):
    line = line.strip()
    if not line: continue
    parts = line.split("|"); cat, url = parts[0], parts[1]
    zoom, ay, ax = (float(parts[2]), float(parts[3]), float(parts[4])) if len(parts) >= 5 else (1.0, 0.5, 0.5)
    if len(sys.argv) > 1 and sys.argv[1].strip() and cat not in sys.argv[1].split(","): continue
    data = None
    for k in range(8):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "KadranAtolyesi/1.0 (build; vc7zfjw2yc-coder)"})
            data = urllib.request.urlopen(req, timeout=60).read(); break
        except Exception as e:
            print("tekrar", cat, e); time.sleep(20 * (k + 1))
    if not data: print("inmedi", cat); continue
    im = Image.open(io.BytesIO(data)).convert("RGB")
    s = max(W / im.width, H / im.height) * zoom   # zoom/ay/ax: yer (bina, ağaç) görünmesin diye gökyüzünden kesim
    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    l, t = int((im.width - W) * ax), int((im.height - H) * ay)
    im = im.crop((l, t, l + W, t + H))
    im = im.resize((256, 313), Image.LANCZOS).resize((W, H), Image.LANCZOS)   # ince ayrıntı yumuşasın (saat dosyası sığsın)
    im.save(f"Resources/wx2_{cat}.jpg", quality=88)
    print("tamam", cat); time.sleep(15)
