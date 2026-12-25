# Kieslect Kr (yuvarlak saat) notları

KS Pro'dan ayrı bir sistemdir (UTE / GloryFit). KS Pro'nun kodu (`Uploader.swift`) bu iş için değiştirilmez.

## Kod
- `Sources/KrDial.swift`: kadran dosyası üretici ve iki kadran (`KrFace`: 1 Turuncu saniye, 2 Hava)
- `Sources/KrLink.swift`: Bluetooth ile gönderme
- `Sources/KrView.swift`: Araçlar › Kr saat sayfası, `FaceCheck.kr` denetimi (`facecheck-out` dalında `zz-kr-N.png` ve `zz-kr-N.bin`)

## Saat
- Bluetooth adı `Kr(ID-xxxx)`, 360×360, en büyük dosya 1 048 576 bayt, uyumluluk 2, dışarıdan tek kadran tutar.
- Servisler: 55FF (33F1 yaz, 33F2 bildirim), 56FF (34F1 yanıtsız yaz, 34F2 bildirim).
- **Hiç yazılmayacak kanallar:** D0FF/FFD1 ve 6287/6387/6487 (yazılım güncelleme, sıfırlama). Komutlardan 33 01, 33 02, 26 06, AD, E8, A8, F2 kullanılmaz.

## Gönderme sırası (GloryFit'in Kr günlüğünden)
1. `A3 yıl(2) ay gün saat dakika saniye` → aynısı döner
2. `26 01` → 20 bayt: 6–7 en, 8–9 boy, 11–14 en büyük dosya, 15 uyumluluk
3. `A2` → pil yüzdesi
4. `26 02` → `26 02`
5. 34F1'e `27 parçaNo(2, büyük uçlu) veri(≤241)`; her 4096 bayt sınırında 33F2'den `26 03 04` beklenir (sondaki yarım parçada beklenmez)
6. 500 ms sonra 33F1'e `26 03 00` → `26 03 00`

## Dosya
- 24 bayt başlık: kimlik, gövde boyu, gövdenin CRC32'si (küçük uçlu u32), en, boy (u16), `00 01 FF 02 07 FF FF FF`
- 24 baytlık kayıtlar (türe göre sıralı): tür, en (u16), başlangıç (u32), boy, x, y, süre (u16), kare sayısı, 7 bayt. İbrede son üç bayt boy, dönme noktası, en; x ve y dönme noktasıdır. Ardından 2 sıfır bayt.
- Resimler RGB565 büyük uçlu, 0x0000 saydam. Tür 1–3 ham, öbürleri satır satır sıkıştırılmış.
- Türler: 1/2/3 ibreler, 4 saat, 5 dakika, 8 pil kademesi (5), 10 önizleme, 12 ay adı (24), 13 gün, 15 hafta günü (14, Pazar'dan), 17 zemin, 19 nabız, 20 hava simgesi (16), 21 derece, 22 derece işareti (2), 25 adım, 33 pil %.
- Rakam sırası: `- . / 0 1 2 3 4 5 6 7 8 9 :`

## Durum
- Saatte henüz denenmedi (25.12.2026).
- Derece ve simge, GloryFit'in saate son gönderdiği havayı gösterir. Uygulamadan Kr'ye hava gönderme yok, sıradaki iş.
- Semt adı ve gökyüzü gönderildiği andaki halidir.
- Kurtarma: saatin hazır kadranına geç, Android telefondaki GloryFit'ten bir kadran yükle.
