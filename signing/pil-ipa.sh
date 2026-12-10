#!/bin/bash
# Saat pili widget'ı için ikinci IPA: uygulama ve widget ortak klasör (App Group) izniyle
# geçici imzalanır; yükleme programı (Sideloadly/AltStore) bu izni okuyup kendi imzasına taşır.
# Kullanım: signing/pil-ipa.sh <KadranAtolyesi.app> <çıktı.ipa>
set -e
APP="$1"; OUT="$2"
rm -rf PayloadPil && mkdir PayloadPil && cp -R "$APP" PayloadPil/
A="PayloadPil/$(basename "$APP")"
for X in "$A"/PlugIns/*.appex; do codesign -f -s - --entitlements signing/widget.entitlements "$X"; done
codesign -f -s - --entitlements signing/app.entitlements "$A"
codesign -d --entitlements - "$A" || true
(cd PayloadPil && mkdir -p ../pilzip/Payload && cp -R "$(basename "$APP")" ../pilzip/Payload/)
(cd pilzip && zip -qr "$OUT" Payload)
rm -rf PayloadPil pilzip
