#!/bin/bash
# Hava fotoğrafları (Wikimedia Commons, kamu malı / CC0): indir, saatin ekranına (410x502) kırp, uygulamaya koy
cd "$(dirname "$0")/.."
fetch_list() {
pre=$1
while IFS='|' read -r cat url; do
  [ -z "$cat" ] && continue
  out="Resources/${pre}_$cat.jpg"
  [ -s "$out" ] && { echo "var: $pre $cat"; continue; }
  ok=0
  for k in 1 2 3 4 5 6; do
    if curl -fsSL -A "KadranAtolyesi/1.0 (build; vc7zfjw2yc-coder)" -o /tmp/wx_src.jpg "$url"; then ok=1; break; fi
    sleep $((k * 8))
  done
  [ $ok = 1 ] || { echo "inmedi: $cat"; continue; }
  w=$(sips -g pixelWidth /tmp/wx_src.jpg | awk '/pixelWidth/{print $2}'); h=$(sips -g pixelHeight /tmp/wx_src.jpg | awk '/pixelHeight/{print $2}')
  # kısa kenar ekranı doldursun, sonra ortadan kırp
  if [ $((w * 502)) -gt $((h * 410)) ]; then sips --resampleHeight 502 /tmp/wx_src.jpg >/dev/null; else sips --resampleWidth 410 /tmp/wx_src.jpg >/dev/null; fi
  sips --cropToHeightWidth 502 410 /tmp/wx_src.jpg >/dev/null
  # ince ayrıntıyı biraz yumuşat (saatte fark edilmez, dosya küçülür; renk azaltma gerekmesin)
  if [ "$pre" = wx2 ]; then sips --resampleWidth 256 /tmp/wx_src.jpg >/dev/null; sips --resampleWidth 410 /tmp/wx_src.jpg >/dev/null; fi
  sips --cropToHeightWidth 502 410 -s format jpeg -s formatOptions 85 /tmp/wx_src.jpg --out "$out" >/dev/null && echo "tamam: $pre $cat $(ls -la $out | awk '{print $5}')"
  sleep 10
done < "$2"
}
fetch_list wx tools/wx_photos.txt
fetch_list wx2 tools/wx_photos2.txt
