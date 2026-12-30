import UIKit
import CoreLocation
import Vision

/// Bulunduğun ilçenin meşhur yeri: Vikipedi'den yakındaki en çok okunan, fotoğraflı yer.
/// İlçe değişince bir kez aranır, fotoğraf telefonda saklanır. Yönetici: Ali Kıyak
enum Landmark {
    static var ud: UserDefaults { .standard }
    static var file: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("meshur-yer.jpg") }
    static var title: String { ud.string(forKey: "lmTitle") ?? "" }
    static var ilce: String { ud.string(forKey: "lmIlce") ?? "" }
    private static var cache: UIImage?
    private static var cacheKey = "-"
    static var image: UIImage? {
        if cacheKey != title { cache = UIImage(contentsOfFile: file.path); cacheKey = title }
        return cache
    }

    /// İlçe değiştiyse yeni meşhur yeri bul. Değiştiyse true.
    /// Beğenilmeyen yerler (ilçe başına): "Başka yer göster" bunları atlar
    static var skipped: [String] { ud.stringArray(forKey: "lmSkip") ?? [] }

    /// Şu anki yeri atla, aynı ilçede sıradakini bul
    static func next() async -> Bool {
        if !title.isEmpty { ud.set(Array((skipped + [title]).suffix(40)), forKey: "lmSkip") }
        ud.set("", forKey: "lmIlce"); ud.removeObject(forKey: "lmTryAt")
        let ok = await refreshIfNeeded()
        if !ok {
            // beğenilmeyen yer kadranda kalmasın: yer bulunana kadar "Meşhur yer aranıyor…" görünür, 10 dakikada bir yeniden aranır
            ud.set("", forKey: "lmTitle"); try? FileManager.default.removeItem(at: file); cacheKey = "-"
        }
        return ok
    }

    /// 0: ilçenin meşhur yeri, 1: semtin (yakınındaki) meşhur yeri
    static var semtMode: Bool { get { ud.integer(forKey: "lmMode") == 1 } set { ud.set(newValue ? 1 : 0, forKey: "lmMode"); ud.set("", forKey: "lmIlce"); ud.removeObject(forKey: "lmTryAt") } }
    static var curIlce: String { ud.string(forKey: "xIlce") ?? "" }
    static var curSemt: String { ud.string(forKey: "xSemt") ?? "" }
    /// Kadranın alt satırı: "MAMAK" ya da "MAMAK · MİSKET"
    static var placeLine: String {
        let l = semtMode && !curSemt.isEmpty && curSemt != curIlce ? "\(curIlce) · \(curSemt)" : curIlce
        return l.uppercased(with: Locale(identifier: "tr_TR"))
    }

    static func refreshIfNeeded() async -> Bool {
        // bir kerelik: daha önce seçilmiş siyah-beyaz (insan/hatıra) fotoğraf varsa onu atla ve yeniden ara
        if !ud.bool(forKey: "lmPeopleFix2") {
            ud.set(true, forKey: "lmPeopleFix2")
            if !title.isEmpty, let img = image, isMostlyGray(img) || hasPeople(img) {
                ud.set(Array((skipped + [title]).suffix(40)), forKey: "lmSkip")
                ud.set("", forKey: "lmIlce"); ud.removeObject(forKey: "lmTryAt")
            }
        }
        let il = curIlce, se = semtMode ? curSemt : ""
        let cur = se.isEmpty ? il : "\(il)|\(se)"
        guard !il.isEmpty, cur != ilce, ud.object(forKey: "lat") != nil else { return false }
        // aynı ilçe için 10 dakikada bir denemeden fazla arama
        if ud.string(forKey: "lmTryIlce") == cur, let t = ud.object(forKey: "lmTryAt") as? Date, Date().timeIntervalSince(t) < 600 { return false }
        ud.set(cur, forKey: "lmTryIlce"); ud.set(Date(), forKey: "lmTryAt")
        let la = ud.double(forKey: "lat"), lo = ud.double(forKey: "lon")
        skipHits = 0; note = ""
        var found = await search(la, lo, il, se)
        // bütün adaylar "Başka yer göster" ile atlanmışsa kadran boş kalmasın: yalnız en son atlanan hariç baştan başla
        if found == nil, skipHits > 0, skipped.count > 1 {
            ud.set(Array(skipped.suffix(1)), forKey: "lmSkip")
            found = await search(la, lo, il, se)
        }
        guard let (name, img) = found,
              let jpg = img.jpegData(compressionQuality: 0.85) else {
            let why = "Meşhur yer bulunamadı (\(cur.replacingOccurrences(of: "|", with: ", "))):\(note) atlanan \(skipHits)"
            await MainActor.run { Model.keepLog(why) }
            return false
        }
        try? jpg.write(to: file)
        ud.set(name, forKey: "lmTitle"); ud.set(cur, forKey: "lmIlce")
        cacheKey = "-"
        // saatteki kadran fotoğrafsız ("aranıyor…") gittiyse yeni fotoğrafla yeniden gitsin
        if ud.string(forKey: "lmOnFace") == "" { ud.set(true, forKey: "facePending") }
        await MainActor.run { Model.keepLog("Meşhur yer: \(name) (\(cur.replacingOccurrences(of: "|", with: ", ")))") }
        return true
    }

    /// Son aramanın özeti: yer bulunamazsa "Son kayıtlar"da görünür
    private static var note = ""
    /// Aramada "atlandı" listesi yüzünden elenen aday sayısı
    private static var skipHits = 0
    /// Fotoğrafında insan çıkan Vikipedi yerleri: bir daha denenmez
    private static var peoplePlaces: [String] { ud.stringArray(forKey: "lmPeople") ?? [] }

    /// Sırayla: semtin yeri, ilçenin yeri, Wikimedia Commons'taki yakın fotoğraflar
    private static func search(_ la: Double, _ lo: Double, _ il: String, _ se: String) async -> (String, UIImage)? {
        if !se.isEmpty, let f = await find(la, lo, il, semt: se) { return f }
        if let f = await find(la, lo, il, semt: nil) { return f }
        return await commons(la, lo, il)
    }

    /// Vikipedi'de ilçede fotoğraflı bilinen yer yoksa: Commons'ta 5 km içinde çekilmiş, adı anlamlı, ilçeye ait bir fotoğraf
    static func commons(_ lat: Double, _ lon: Double, _ ilce: String) async -> (String, UIImage)? {
        var c = URLComponents(string: "https://commons.wikimedia.org/w/api.php")!
        c.queryItems = [
            .init(name: "action", value: "query"), .init(name: "format", value: "json"),
            .init(name: "generator", value: "geosearch"), .init(name: "ggsnamespace", value: "6"),
            .init(name: "ggscoord", value: String(format: "%.5f|%.5f", lat, lon)), .init(name: "ggsradius", value: "5000"), .init(name: "ggslimit", value: "50"),
            .init(name: "prop", value: "imageinfo|coordinates"), .init(name: "colimit", value: "max"), .init(name: "iiprop", value: "url|mime|extmetadata"), .init(name: "iiurlwidth", value: "1000"),
            .init(name: "iiextmetadatafilter", value: "ObjectName|Categories|ImageDescription"), .init(name: "iiextmetadatalanguage", value: "tr"),
        ]
        var req = URLRequest(url: c.url!, timeoutInterval: 20)
        req.setValue("KadranAtolyesi/1.0 (iOS; kisisel kullanim)", forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let pages = (j["query"] as? [String: Any])?["pages"] as? [String: Any] else { note += " Commons yanıtsız,"; return nil }
        let tr = Locale(identifier: "tr_TR")
        let here = CLLocation(latitude: lat, longitude: lon)
        let bad = ["harita", "map", "locator", "flag", "logo", "bayrak", "konum", "plan", "diagram", "mezar", "hastane", "sanayi", "fabrika", "apartman", "otoyol", "kavşak"]
        // insan fotoğrafları: kadranda mekân görünsün
        let people = ["öğrenci", "ogrenci", "okul", "sınıf", "sinif", "ilkokul", "lise", "mezun", "hatıra", "hatira", "toplu", "grup", "aile", "düğün", "dugun",
                   "portre", "portrait", "people", "person", "student", "school", "class", "group", "family", "wedding", "kişi", "insan", "çocuk", "cocuk",
                   "asker", "öğretmen", "ogretmen", "teacher", "selfie", "miting", "protest", "eylem", "kalabalık", "crowd", "meeting", "toplantı"]
        // kelime başına bakılır: "class" ya da "map" başka bir kelimenin ortasında geçince fotoğraf elenmesin
        func has(_ t: String, _ words: [String]) -> Bool {
            t.components(separatedBy: CharacterSet.letters.inverted).contains { w in words.contains { w.hasPrefix($0) } }
        }
        var list: [(name: String, url: String, lat: Double, lon: Double, d: Double)] = []
        for case let p as [String: Any] in pages.values {
            guard let t = p["title"] as? String, let ii = (p["imageinfo"] as? [[String: Any]])?.first,
                  (ii["mime"] as? String) == "image/jpeg", let url = (ii["thumburl"] as? String) ?? (ii["url"] as? String),
                  let co = (p["coordinates"] as? [[String: Any]])?.first, let la = co["lat"] as? Double, let lo = co["lon"] as? Double else { continue }
            let meta = ii["extmetadata"] as? [String: Any]
            func mv(_ k: String) -> String { ((meta?[k] as? [String: Any])?["value"] as? String) ?? "" }
            // kategoriler ya da açıklama insanlardan söz ediyorsa atla
            let about = (mv("Categories") + " " + mv("ImageDescription") + " " + t).lowercased(with: tr)
            // yalnız insan kelimeleri: Commons'ın "Pages with maps" gibi bakım kategorileri fotoğrafları eliyordu
            if has(about, people) { continue }
            var name = mv("ObjectName").isEmpty ? t : mv("ObjectName")
            name = name.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            name = name.replacingOccurrences(of: "File:", with: "").replacingOccurrences(of: "Dosya:", with: "")
            if let dot = name.range(of: ".", options: .backwards), name[dot.upperBound...].count <= 4 { name = String(name[..<dot.lowerBound]) }
            name = name.replacingOccurrences(of: "_", with: " ")
            // Commons açıklamaları satır sonu ve HTML boşluğu içerebilir: tek satıra indir (yoksa kadranda yazı görünmüyordu)
            name = name.replacingOccurrences(of: "&nbsp;", with: " ").replacingOccurrences(of: "&amp;", with: "&")
            name = name.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
            // IMG_1234, DSC0012, 20190512_… gibi anlamsız adlar ve yer olmayan fotoğraflar atlanır
            let letters = name.unicodeScalars.filter { CharacterSet.letters.contains($0) }.count
            let low = name.lowercased(with: tr)
            if letters < 5 || low.hasPrefix("img") || low.hasPrefix("dsc") || has(low, bad + people) { continue }
            if name.count > 40 { name = String(name.prefix(39)) + "…" }
            // kadranda kısaltılmış ad saklanıyor: atlama listesiyle kısaltılmış adı karşılaştır (önceden aynı fotoğraf tekrar geliyordu)
            if skipped.contains(name) { skipHits += 1; continue }
            list.append((name, url, la, lo, here.distance(from: CLLocation(latitude: la, longitude: lo))))
        }
        list.sort { $0.d < $1.d }
        note += " Commons \(pages.count) fotoğraf \(list.count) aday,"
        for cd in list.prefix(10) {
            let p = try? await CLGeocoder().reverseGeocodeLocation(CLLocation(latitude: cd.lat, longitude: cd.lon), preferredLocale: tr).first
            guard let p = p else { try? await Task.sleep(nanoseconds: 1_200_000_000); continue }
            guard (p.subAdministrativeArea ?? p.locality ?? "") == ilce, let u = URL(string: cd.url) else { continue }
            var r2 = URLRequest(url: u, timeoutInterval: 20)
            r2.setValue("KadranAtolyesi/1.0 (iOS; kisisel kullanim)", forHTTPHeaderField: "User-Agent")
            guard let (img, _) = try? await URLSession.shared.data(for: r2), let ui = UIImage(data: img) else { continue }
            if isMostlyGray(ui) || hasPeople(ui) { continue }   // siyah-beyaz/sepya ya da yüz ve insan olan fotoğraflar seçilmez
            return (cd.name, ui.downsized(maxSide: 1000))
        }
        return nil
    }

    /// Fotoğrafta insan var mı? iPhone'un yüz ve insan algılaması (cihazda, internetsiz)
    static func hasPeople(_ ui: UIImage) -> Bool {
        guard let cg = ui.downsized(maxSide: 1000).cgImage else { return false }
        let faces = VNDetectFaceRectanglesRequest()
        let humans = VNDetectHumanRectanglesRequest()
        let h = VNImageRequestHandler(cgImage: cg, options: [:])
        try? h.perform([faces, humans])
        let nf = faces.results?.count ?? 0
        let bigHumans = (humans.results ?? []).filter { $0.boundingBox.width * $0.boundingBox.height > 0.02 }.count
        return nf >= 1 || bigHumans >= 2
    }

    /// Fotoğraf neredeyse renksiz mi (siyah-beyaz, sepya)? 32x32'e küçültüp ortalama doygunluğa bakar.
    static func isMostlyGray(_ ui: UIImage) -> Bool {
        guard let cg = ui.cgImage else { return false }
        let n = 32
        var px = [UInt8](repeating: 0, count: n * n * 4)
        guard let ctx = CGContext(data: &px, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: n, height: n))
        // beyaz kenarlık ve siyah alanlar sayılmaz; sepya (kahverengimsi tek ton) da renksiz sayılır
        var sat = 0.0, cnt = 0.0
        var hues: [Double] = []
        for i in 0..<(n * n) {
            let r = Double(px[i * 4]), g = Double(px[i * 4 + 1]), b = Double(px[i * 4 + 2])
            let mx = max(r, g, b), mn = min(r, g, b)
            if mx > 235 || mx < 25 { continue }
            sat += (mx - mn) / mx; cnt += 1
            if mx - mn > 12 {
                var h = 0.0
                if mx == r { h = (g - b) / (mx - mn) } else if mx == g { h = 2 + (b - r) / (mx - mn) } else { h = 4 + (r - g) / (mx - mn) }
                hues.append((h < 0 ? h + 6 : h) * 60)
            }
        }
        guard cnt > 50 else { return true }
        if sat / cnt < 0.14 { return true }
        // renklerin neredeyse hepsi turuncu-kahve aralığında (15°–50°) ise sepya
        let sepia = hues.filter { $0 >= 15 && $0 <= 50 }.count
        return hues.count > 0 && Double(sepia) / Double(hues.count) > 0.85
    }

    private struct Cand { let title: String; let thumb: String; let lat: Double; let lon: Double; let score: Double; let desc: String }

    /// semt verilirse: 3 km içinde, o semtteki (ya da 1,5 km yakınındaki) yer; yoksa nil
    static func find(_ lat: Double, _ lon: Double, _ ilce: String, semt: String?, tries: Int = 4) async -> (String, UIImage)? {
        func pagesFor(_ gen: [URLQueryItem]) async -> [String: Any] {
            var c = URLComponents(string: "https://tr.wikipedia.org/w/api.php")!
            c.queryItems = [.init(name: "action", value: "query"), .init(name: "format", value: "json")] + gen + [
                // colimit verilmezse yalnız ilk 10 sayfanın koordinatı geliyor, gerisi aday olamıyordu
                .init(name: "prop", value: "pageimages|pageviews|description|coordinates"), .init(name: "colimit", value: "max"), .init(name: "pilimit", value: "max"),
                .init(name: "piprop", value: "thumbnail"), .init(name: "pithumbsize", value: "1000"), .init(name: "pilicense", value: "any"),
                .init(name: "pvipdays", value: "30"),
            ]
            var req = URLRequest(url: c.url!, timeoutInterval: 20)
            req.setValue("KadranAtolyesi/1.0 (iOS; kisisel kullanim)", forHTTPHeaderField: "User-Agent")
            guard let (data, _) = try? await URLSession.shared.data(for: req),
                  let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let pages = (j["query"] as? [String: Any])?["pages"] as? [String: Any] else { return [:] }
            return pages
        }
        var searchHits = Set<String>()
        var pages = await pagesFor([
            .init(name: "generator", value: "geosearch"), .init(name: "ggscoord", value: String(format: "%.5f|%.5f", lat, lon)),
            .init(name: "ggsradius", value: semt == nil ? "10000" : "3000"), .init(name: "ggslimit", value: "50"),
        ])
        // ilçenin adıyla da ara: yakında daha popüler başka ilçe yerleri (Kızılay, Karum) varken ilçenin kendi yerleri de aday olsun
        if semt == nil, !ilce.isEmpty {
            let more = await pagesFor([.init(name: "generator", value: "search"), .init(name: "gsrsearch", value: ilce),
                                       .init(name: "gsrlimit", value: "50"), .init(name: "gsrnamespace", value: "0")])
            for (k, v) in more where pages[k] == nil { pages[k] = v; if let t = (v as? [String: Any])?["title"] as? String { searchHits.insert(t) } }
        }
        guard !pages.isEmpty else { note += " Vikipedi yanıtsız,"; return nil }
        let here = CLLocation(latitude: lat, longitude: lon)
        let skipWords = ["mahalle", "köy", "ilçe", "belediye", "semt", "lisesi", "ilkokul", "ortaokul", "okulu", "seçim bölgesi", "istasyon", "durağı", "cadde", "sokak", "bulvar", "otoyol", "kavşak",
                         "mezar", "şehitli", "hastane", "cezaevi", "karakol", "kışla", "fabrika", "sanayi", "depo", "çöp", "katı atık", "arıtma", "trafo", "santral", "otogar", "terminal", "garaj", "kampüs", "fakülte", "yurdu", "apartman", "sitesi", "konutları", "toki", "tüneli"]
        let skipImg = [".svg", "harita", "map", "locator", "flag", "logo", "bayrak", "konum"]
        var cands: [Cand] = []
        for case let p as [String: Any] in pages.values {
            guard let t = p["title"] as? String, let th = (p["thumbnail"] as? [String: Any])?["source"] as? String,
                  let co = (p["coordinates"] as? [[String: Any]])?.first, let la = co["lat"] as? Double, let lo = co["lon"] as? Double else { continue }
            let desc = ((p["description"] as? String) ?? "").lowercased(with: Locale(identifier: "tr_TR"))
            let low = t.lowercased(with: Locale(identifier: "tr_TR"))
            if skipWords.contains(where: { low.contains($0) || desc.contains($0) }) { continue }
            if skipImg.contains(where: { th.lowercased().contains($0) }) { continue }
            if peoplePlaces.contains(t) { continue }
            if skipped.contains(t) { skipHits += 1; continue }
            let views = ((p["pageviews"] as? [String: Any]) ?? [:]).values.compactMap { $0 as? Int }.reduce(0, +)
            let d = here.distance(from: CLLocation(latitude: la, longitude: lo))
            if d > 20000 { continue }   // ilçe adıyla aramada çıkan uzak yerler
            cands.append(Cand(title: t, thumb: th, lat: la, lon: lo, score: Double(views + 20) / (1 + d / (semt == nil ? 2500 : 700)), desc: desc))
        }
        cands.sort { $0.score > $1.score }
        note += " Vikipedi \(pages.count) sayfa \(cands.count) aday,"
        guard !cands.isEmpty else { return nil }
        // ilçeye (semt seçiliyse semte) ait olanı seç. Başka ilçedeki yer asla seçilmez: önceden adres
        // bulunamayınca en popüler yer (ör. Mamak'tayken Çankaya'daki Karum) seçiliyordu.
        let tr = Locale(identifier: "tr_TR")
        let ilceLow = ilce.lowercased(with: tr)
        var pick: Cand? = nil
        for cd in cands.prefix(12) {
            // Vikipedi açıklaması ilçeyi söylüyorsa ("Mamak, Ankara'da bir park") adres sormaya gerek yok
            if semt == nil, !ilceLow.isEmpty, cd.desc.contains(ilceLow) || cd.title.lowercased(with: tr).contains(ilceLow) { pick = cd; break }
            let p = try? await CLGeocoder().reverseGeocodeLocation(CLLocation(latitude: cd.lat, longitude: cd.lon), preferredLocale: tr).first
            guard let p = p else { try? await Task.sleep(nanoseconds: 1_200_000_000); continue }   // iPhone sık sorguyu kısıyor: biraz bekle
            if let se = semt {
                if WeatherFetcher.semtName(p) == se { pick = cd; break }
            } else if (p.subAdministrativeArea ?? p.locality ?? "") == ilce { pick = cd; break }
        }
        // ilçe adıyla aramada çıkan yerler (metninde ilçe geçiyor): en bilinen 8'inin adresine bak
        if semt == nil, pick == nil {
            for cd in cands.filter({ searchHits.contains($0.title) }).prefix(8) {
                let p = try? await CLGeocoder().reverseGeocodeLocation(CLLocation(latitude: cd.lat, longitude: cd.lon), preferredLocale: tr).first
                guard let p = p else { try? await Task.sleep(nanoseconds: 1_200_000_000); continue }
                if (p.subAdministrativeArea ?? p.locality ?? "") == ilce { pick = cd; break }
            }
        }
        // ilçe kesinleşmediyse yalnızca çok yakındaki (2 km) en bilineni; o da yoksa eski fotoğraf kalır, sonra yeniden denenir
        if semt == nil, pick == nil, !ilceLow.isEmpty {
            // ilk 12'de yoksa: açıklamasında ya da adında ilçe geçen en bilinen yer (15 km içinde)
            pick = cands.first { ($0.desc.contains(ilceLow) || $0.title.lowercased(with: tr).contains(ilceLow)) && here.distance(from: CLLocation(latitude: $0.lat, longitude: $0.lon)) < 15000 }
        }
        if semt == nil, pick == nil {
            pick = cands.first { here.distance(from: CLLocation(latitude: $0.lat, longitude: $0.lon)) < 2000 }
        }
        // semtte bulunamadıysa çok yakındaki (1,5 km) en bilineni
        if semt != nil, pick == nil {
            pick = cands.first { here.distance(from: CLLocation(latitude: $0.lat, longitude: $0.lon)) < 1500 }
        }
        guard let pick = pick else { return nil }
        guard let u = URL(string: pick.thumb) else { return nil }
        var r2 = URLRequest(url: u, timeoutInterval: 20)
        r2.setValue("KadranAtolyesi/1.0 (iOS; kisisel kullanim)", forHTTPHeaderField: "User-Agent")
        guard let (img, _) = try? await URLSession.shared.data(for: r2), let ui = UIImage(data: img) else { return nil }
        if hasPeople(ui) {
            // fotoğrafta insan var: bu yeri işaretle, sıradaki adayı dene (önceden arama burada bitiyordu)
            ud.set(Array((peoplePlaces + [pick.title]).suffix(60)), forKey: "lmPeople")
            return tries > 1 ? await find(lat, lon, ilce, semt: semt, tries: tries - 1) : nil
        }
        var name = pick.title
        if let i = name.firstIndex(of: "(") { name = String(name[..<i]).trimmingCharacters(in: .whitespaces) }
        return (name, ui.downsized(maxSide: 1000))
    }
}

/// Meşhur yer kadranı: arka planda ilçenin meşhur yerinin fotoğrafı; üstte saat ve tarih, altta hava ve yerin adı
extension Gallery {
    static let extra16: [(String, String, Build)] = [
        ("Meşhur yer", "Canlı hava", { landmarkFace($0) }),
        ("Meşhur yer büyük", "Canlı hava", { landmarkFace($0, big: true) }),
    ]

    static func landmarkFace(_ s: Design, big: Bool = false) -> Renderer.Layout {
        // Fotoğraf yalnızca ortadaki kartta; üst ve alt düz siyah. Saat ve yazılar siyahın üstünde durur.
        // Böylece fotoğraf dosyada az yer tutar ve saate yumuşatılmadan, net sığar.
        let b = Bitmap(W, H), c = b.ctx
        c.setFillColor(UIColor.black.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        // büyük: saat biraz küçük, kart daha uzun (172–392); hava ve pil en alt satırda yan yana
        let card = big ? CGRect(x: 4, y: 156, width: CGFloat(W) - 8, height: 250) : CGRect(x: 14, y: 190, width: CGFloat(W) - 28, height: 152)
        c.saveGState()
        c.addPath(UIBezierPath(roundedRect: card, cornerRadius: 22).cgPath); c.clip()
        if let cg = Landmark.image?.cgImage {
            let pw = CGFloat(cg.width), ph = CGFloat(cg.height)
            let sc = max(card.width / pw, card.height / ph)
            b.draw(cg, CGRect(x: card.midX - pw * sc / 2, y: card.midY - ph * sc / 2, width: pw * sc, height: ph * sc))
        } else {
            let g = layered([40, 70, 130], [120, 160, 220], skyH: 280, layers: [
                (290, 14, 70, [50, 60, 90], 41), (340, 12, 55, [35, 42, 66], 42), (390, 10, 45, [22, 26, 42], 43)], sun: (300, 120, 34, [255, 236, 180]))
            b.draw(g, 0, -120)
        }
        c.restoreGState()
        let ilce = UserDefaults.standard.string(forKey: "xIlce") ?? ""
        var name = Landmark.title.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
        if name.isEmpty { name = "Meşhur yer aranıyor…" }
        if name.count > 24 { name = String(name.prefix(23)) + "…" }
        var L = Renderer.Layout(bg: b)
        // yerin adı fotoğrafa değil ayrı öğe olarak: fotoğraf saate sığsın diye yumuşatılsa da yazı keskin kalır
        func line(_ t: String, _ size: CGFloat, _ color: UIColor, _ cy: Int) {
            let img = Renderer.textImage(Renderer.font(2, size), t, color)
            L.items.append(Renderer.Item(4, [img], CX - img.w / 2, cy - img.h / 2))
        }
        // pil en altta (H-34), semt satırı onun üstünde: üst üste binmesinler
        if big {
            line(name, name.count > 16 ? 19 : 22, .white, 424)
            if !ilce.isEmpty { line(Landmark.placeLine, 13, UIColor(white: 1, alpha: 0.75), 445) }
            L.batSpot = (right: W - 60, y: H - 40)
            let ck = clk(s.font, 92, W - 90, .white, col(235, 236, 242))
            putClock(&L, ck, 30)
            if s.date { _ = Templates.date(&L, s, 2, CX, 30 + ck.dh + 4, 20, center: true, dayColor: .white) }
            weatherChip(&L, right: CX - 30, y: H - 42, size: 22)
            return L
        }
        line(name, name.count > 16 ? 22 : 27, .white, H - 86)
        if !ilce.isEmpty { line(Landmark.placeLine, 15, UIColor(white: 1, alpha: 0.75), H - 60) }
        L.batSpot = (right: W / 2 + 40, y: H - 34)
        // gölge yok: rakam gölgesi dosyayı ~100 KB büyütüp kadranı saate sığmaz yapıyordu; üst kısım zaten koyulaştırılmış
        let ck = clk(s.font, 108, W - 70, .white, col(235, 236, 242))
        putClock(&L, ck, 36)
        if s.date { _ = Templates.date(&L, s, 2, CX, 36 + ck.dh + 8, 22, center: true, dayColor: .white) }
        weatherChip(&L, right: CX + 20, y: H - 150, size: 26)
        return L
    }
}
