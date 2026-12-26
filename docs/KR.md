# Kieslect Kr (yuvarlak saat) notları

KS Pro'dan ayrı bir sistemdir (UTE / GloryFit). KS Pro'nun kodu (`Uploader.swift`) bu iş için değiştirilmez.

## Kod
- `Sources/KrDial.swift`: kadran dosyası üretici ve iki kadran (`KrFace`: 1 Turuncu saniye, 2 Hava)
- `Sources/KrLink.swift`: Bluetooth ile gönderme
- `Sources/KrWeather.swift`: hava paketleri ve kendiliğinden gönderme (`wxSaved` bildirimiyle; elle bir kez başarılı olmadan başlamaz)
- `Sources/KrView.swift`: Araçlar › Kr saat sayfası, `FaceCheck.kr` denetimi (`facecheck-out` dalında `zz-kr-N.png` ve `zz-kr-N.bin`)

- `Sources/WatchProbe.swift`: Araçlar › Başka saat tanı (yalnız A1, A2, 26 01 okur)

## QCY Watch GTS (26.12.2026)
- Bluetooth adı `QCY Watch GTS-2B84`, sürüm RH303LDV005262. 55FF, 56FF ve yazılım güncelleme kanalları Kr ile aynı (aynı yasaklar geçerli); fazladan 60FF, 61FF, 02FD var, kullanılmaz.
- `26 01` yanıtı: `2601 FFFFFFFE 00F0 0118 01 00100000 02 01000000` → 240×280, en büyük 1 048 576 bayt, uyumluluk 2 (Kr ile aynı).
- 10. bayt ekran biçimi (RyzeWaveWatch belgesinde "screen type"): QCY'de 01, Kr'de 00. Kadran başlığının 16. baytına aynısı yazılır; QCY saatte yükleme çalıştı (kullanıcı, 26.12.2026).
- iPhone'daki "Başka saat tanı" QCY'de çalıştı. Onaylanan dört kadran eklendi (`KrFace` 11–14: Turuncu saniye, Hava, Dev rakam, Hava ekranı); dördü de iPhone'dan saate sorunsuz yüklendi (kullanıcı, 26.12.2026; canlı alanlar tek tek doğrulanmadı). Kod Kr ile ortak, saat `KrModel` ile ayrılır. Hızlı denetim: facecheck `-yalnizKr`.

## KS Pro'dan uyarlananlar (26.12.2026)
- `Sources/KrMore.swift`: İnfograf modüler, Birlik ışıkları, Çay bardağı, Pamuk hava, Güneş yolu, Canlı kartlar, Krem hava. Kr'de `KrFace` 3–9, QCY'de 15–21. QCY'de Pamuk hava ve Canlı kartlar saatte çalıştı (fotoğraf, 26.12.2026): geniş hava resmi, gece kılığı, derece, tarih, pil, adım doğru. Nabız ölçüm yokken `--` gösterir (rakam takımının `-` resmi); sayı henüz görülmedi. Adım 5 hücrede ortalanır, az adımda yazıyla arası açılır. Öbür kadranlar ve Kr henüz görülmedi.
- Bir tür dosyada bir kez geçer. Hava yazısı ile resmi birlikteyse aynı öğede çizilir (Pamuk, Krem hava).
- Kendiliğinden yenileme: `KrWeather.dialDue`. Kural Android'deki `WxJob` ile aynı: `KrFace.look` değişince ya da yeni semtte 20 dakika durunca, en fazla saatte bir. Bir kez elle gönderilmeden başlamaz.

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

## Hava
- 33F1'e üç paket, her birine saat aynı ilk iki baytla yanıt verir. Düzen, aynı UTE sistemini kullanan başka bir saatin belgelerinden (ro5490/RyzeWaveWatch, yalnız protokol bilgisi alındı); Kr'de henüz denenmedi.
- `CB 01 durum 00 şimdi enYüksek enDüşük PM2.5(2) AQI(2) şehir(8)` = 19 bayt. 21 baytlık türü (nem, UV) işlev bayrağı 6'da 0x800 ister, Kr'de yok (0x442221).
- `CB 02` + 4 gün, `CB 03` + 2 gün; gün: `durum 00 enYüksek enDüşük`. Eksi derece: mutlak değer | 0x80.
- Durum: 1 güneşli, 2 bulutlu, 3 kapalı, 4 sağanak, 5 fırtına, 6 karla karışık, 7 hafif yağmur, 8 kuvvetli yağmur, 9 kar, 10 kum, 11 pus, 12 rüzgâr. Kadrandaki 16 simgenin sırası (0'dan) bu numaranın kendisidir: 3 gönderilince 3. resim çıktı (26.12.2026); öbürleri Android'deki "Hava simgelerini dene" ile sınanacak.
- GloryFit kadran yükleme süresi: 663 KB 49 sn, 147 KB 12 sn.

## Dosya
- 24 bayt başlık: kimlik, gövde boyu, gövdenin CRC32'si (küçük uçlu u32), en, boy (u16), `00 01 FF 02 07 FF FF FF`
- 24 baytlık kayıtlar (türe göre sıralı): tür, en (u16), başlangıç (u32), boy, x, y, süre (u16), kare sayısı, 7 bayt. İbrede son üç bayt boy, dönme noktası, en; x ve y dönme noktasıdır. Ardından 2 sıfır bayt.
- Resimler RGB565 büyük uçlu, 0x0000 saydam. Tür 1–3 ham, öbürleri satır satır sıkıştırılmış.
- Türler: 1/2/3 ibreler, 4 saat, 5 dakika, 8 pil kademesi (5), 10 önizleme, 12 ay adı (24), 13 gün, 15 hafta günü (14, Pazar'dan), 17 zemin, 19 nabız, 20 hava simgesi (16), 21 derece, 22 derece işareti (2), 25 adım, 33 pil %.
- Rakam sırası: `- . / 0 1 2 3 4 5 6 7 8 9 :`

## Durum
- Android sürümü: kadran-atolyesi deposunda `kr` modülü (Kadran Atölyesi 2.0: KS Pro + Kr tek uygulamada, APK `kr-apk` dalında). Orada yer ve gökyüzü değişince kadran kendiliğinden yenilenir (`WxJob.java`, en fazla saatte bir; saatte henüz görülmedi); iPhone'a da eklendi (26.12.2026). İlk saat denemesi oradan yapılacak (26.12.2026); burada bulunan düzeltmeler iki yere de işlenir.
- **Saatte çalıştı (26.12.2026, Android sürümünden, Turuncu saniye):** saat, tarih, ibreler, derece ve yer adı doğru yerde. Hava kadranı da çalıştı (pil, adım, tarih, derece canlı). iPhone'dan gönderme henüz denenmedi.
- Saat dereceyi sağa dayar (tek hanede `9°`, boşluk solda kalır).
- Uygulama havayı kadranla birlikte, ayrı düğmeyle ve kendiliğinden gönderir (saatte henüz denenmedi).
- Semt adı ve gökyüzü gönderildiği andaki halidir. Semt değişince kadranı yeniden göndermek sıradaki iş (önce iPhone'dan yükleme süresi görülecek).
- Kurtarma: saatin hazır kadranına geç, Android telefondaki GloryFit'ten bir kadran yükle.
