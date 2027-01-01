import UIKit

/// Kadranı yüklemeden önce bakar: yeniden çizilse saattekinden farklı olur mu? Aynıysa yüklenmez, "Yükseltiliyor" ekranı çıkmaz.
/// Kadran adına göre liste tutulmaz; her kadran kendi çizimiyle karşılaştırılır. Yönetici: Ali Kıyak
enum FaceSame {
    private static var ud: UserDefaults { .standard }
    private(set) static var checking = false

    // MARK: güneş yolu

    static let sunFaces: Set<String> = ["Güneş yolu", "Liquid Glass güneş yolu", UltraFace.edge]
    private static let sunKey = "kadran.sunMin"
    /// Karşılaştırmada güneş, saatteki kadranın çizildiği dakikaya konur (yalnız o iş parçacığında)
    static var sunMin: Int? {
        get { Thread.current.threadDictionary[sunKey] as? Int }
        set { if let v = newValue { Thread.current.threadDictionary[sunKey] = v } else { Thread.current.threadDictionary.removeObject(forKey: sunKey) } }
    }
    /// Karşılaştırmada güncelleme saatleri ve semt listesi de saatteki kadranınki olur (yalnız o iş parçacığında).
    /// Yoksa yazı genişliği değişip yanındaki ok 1-2 piksel kayıyor, hava değişince kadran boşuna yükleniyordu.
    static var drawnStart: Date? {
        get { Thread.current.threadDictionary["kadran.start"] as? Date }
        set { if let v = newValue { Thread.current.threadDictionary["kadran.start"] = v } else { Thread.current.threadDictionary.removeObject(forKey: "kadran.start") } }
    }
    static var drawnCities: [String]? {
        get { Thread.current.threadDictionary["kadran.cities"] as? [String] }
        set { if let v = newValue { Thread.current.threadDictionary["kadran.cities"] = v } else { Thread.current.threadDictionary.removeObject(forKey: "kadran.cities") } }
    }
    /// Araç bilgisi: yolda km hep değişir. Karşılaştırma saatteki kadranın km'siyle yapılır, yoksa semt ya da hava değişince km yüzünden yüklenirdi
    static var drawnCar: CarSnap? {
        get { Thread.current.threadDictionary["kadran.arac"] as? CarSnap }
        set { if let v = newValue { Thread.current.threadDictionary["kadran.arac"] = v } else { Thread.current.threadDictionary.removeObject(forKey: "kadran.arac") } }
    }
    static var clock: Int { let t = Templates.now(); return t.h * 60 + t.m }
    /// Güneşin çizileceği dakika
    static var sunNow: Int { sunMin ?? clock }

    /// Güneş gündüz 2 saatte bir ilerler; gece yerinde durduğu için batınca bir kez, doğunca bir kez yenilenir
    static func sunTick() {
        let t = Model.shared.d.template
        guard sunFaces.contains(Gallery.name(t) ?? ""), ud.object(forKey: "faceTpl") as? Int == t, !ud.bool(forKey: "facePending"),
              let was = ud.object(forKey: "faceSunDay") as? Bool, let last = ud.object(forKey: "lastFace") as? Date else { return }
        let day = WeatherFetcher.dayNow
        guard was != day || (day && Date().timeIntervalSince(last) >= 2 * 3600) else { return }
        Model.keepLog(was != day ? (day ? "Güneş doğdu: kadran yenilenecek" : "Güneş battı: kadran yenilenecek") : "Güneş ilerledi: kadran yenilenecek")
        ud.set(true, forKey: "facePending")
    }

    // MARK: çizimin özeti

    private static func mix(_ h: inout UInt64, _ v: UInt64) { h = (h ^ v) &* 0x100000001b3 }
    private static func mix(_ h: inout UInt64, _ b: Bitmap) {
        mix(&h, UInt64(b.w)); mix(&h, UInt64(b.h))
        for p in b.pixels() { mix(&h, UInt64(p)) }
    }
    /// look: saatte kendiliğinden değişmeyen her şey (zemin, çizili yazı ve simgeler). geo: canlı derecenin yeri
    static func mark(_ L: Renderer.Layout) -> (look: String, geo: String) {
        var a: UInt64 = 0xcbf29ce484222325, g = a
        mix(&a, L.bg)
        for it in L.items where it.tag != "havakisa" && it.tag != "havasaat" {
            if it.kind == 4 {
                mix(&a, UInt64(bitPattern: Int64(it.x))); mix(&a, UInt64(bitPattern: Int64(it.y)))
                if let b = it.imgs.first { mix(&a, b) }
            } else if it.kind == 6, it.type == Weather.typeTemp || it.type == Weather.typeUnit {
                for v in [it.x, it.y, it.dw, it.dh] { mix(&g, UInt64(bitPattern: Int64(v))) }
            }
        }
        return (String(a, radix: 16), String(g, radix: 16))
    }

    static func saved(_ m: (look: String, geo: String)?, sun: Int) {
        ud.set(m?.look, forKey: "faceLook"); ud.set(m?.geo, forKey: "faceGeo")
        ud.set(sun, forKey: "faceSunMin"); ud.set(WeatherFetcher.dayNow, forKey: "faceSunDay")
    }

    // MARK: karşılaştırma

    /// done(true): çizim değişti, kadran yüklenmeli. geo: derecenin yeri de sayılsın.
    /// place: konum değişti (harita ve meşhur yer kadranlarının resmi yüklerken indirilir, önceden karşılaştırılamaz)
    static func check(geo: Bool = false, place: Bool = false, _ done: @escaping (Bool) -> Void) {
        let m = Model.shared, s = m.d, ph = m.photo, n = Gallery.name(s.template) ?? ""
        guard let look = ud.string(forKey: "faceLook"), ud.object(forKey: "faceTpl") as? Int == s.template,
              !(place && (n.hasPrefix("Harita") || n.hasPrefix("Meşhur yer"))) else { done(true); return }
        let was = ud.string(forKey: "faceGeo"), sun = ud.integer(forKey: "faceSunMin"), at = ud.object(forKey: "lastFace") as? Date
        let start = WxStamp.onFace ? WxStamp.faceStart : nil, towns = LiveText.onFace.cities, car: CarSnap? = CarCost.settled ? nil : CarSnap.onFace
        checking = true
        DispatchQueue.global(qos: .userInitiated).async {
            sunMin = sun; drawnStart = start; drawnCities = towns.isEmpty ? nil : towns; drawnCar = car
            func draw() -> (look: String, geo: String) { autoreleasepool { mark(Renderer.layout(s, photo: ph)) } }
            var now = draw()
            // "değişti" kararı ikinci çizimle doğrulanır: tek seferlik piksel farkı kadranı yükletmesin
            if now.look != look { now = draw() }
            sunMin = nil; drawnStart = nil; drawnCities = nil; drawnCar = nil
            DispatchQueue.main.async {
                checking = false
                // bu sırada kadran zaten gönderildiyse karar eskidi
                guard ud.object(forKey: "lastFace") as? Date == at, !m.busy else { return }
                done(now.look != look || (geo && now.geo != was))
            }
        }
    }

    /// Çizim aynı çıktı: şimdiki hava ve semt saattekiyle eşleşmiş sayılır, aynı değişiklik için yeniden bakılmaz
    static func settle() {
        ud.set(WxStamp.nowSlot, forKey: "faceWxSlot"); ud.set(Model.skyKey(), forKey: "faceSky")
        ud.set(SkyAuto.key(Model.shared.d.template), forKey: "skyAutoFace")
        if LiveText.onFace.cities.isEmpty { ud.set(ud.string(forKey: "xCity") ?? "", forKey: "faceCity") }
        Model.keepLog("Kadranın çizimi aynı, yükleme gerekmedi")
    }

    /// Dakikalık kontroller için: değiştiyse yüklemeyi sıraya koyar
    static func pend(_ why: String, geo: Bool = false, same: (() -> Void)? = nil) {
        guard !checking, !Model.shared.busy else { return }
        check(geo: geo) { changed in
            guard changed else { settle(); same?(); return }
            Model.keepLog(why); ud.set(true, forKey: "facePending")
        }
    }
}

extension Model {
    /// Çizim değiştiyse kadranı gönderir
    func sendIfChanged(place: Bool = false) {
        guard !busy else { return }
        FaceSame.check(place: place) { changed in if changed { self.send() } else { FaceSame.settle() } }
    }
}

/// Denetim (-yukleme): her kadran, hava / tahmin / semt değişince gerçekten farklı mı çiziliyor
extension FaceCheck {
    static func reloads(_ lines: inout [String], only: Set<String> = []) {
        let ud = UserDefaults.standard
        func base() {
            ud.set(3, forKey: "cCode"); ud.set(11, forKey: "cTemp"); ud.set(5, forKey: "dLo"); ud.set(13, forKey: "dHi"); ud.set(true, forKey: "cDay")
            ud.set([3, 3, 3, 3, 61, 61, 3, 3, 0, 0, 0, 0], forKey: "hCodes"); ud.set([Int](repeating: 1, count: 12), forKey: "hDay")
            ud.set([11, 12, 13, 13, 12, 11, 10, 9, 8, 7, 7, 6], forKey: "hTemp"); ud.set(Calendar.current.component(.hour, from: Date()), forKey: "hStart")
            ud.set(["08:04", "08:04"], forKey: "xRise"); ud.set(["17:26", "17:27"], forKey: "xSet")
            ud.set(64, forKey: "xHum"); ud.set(9, forKey: "xWind"); ud.set("KB", forKey: "xWdir"); ud.set(2, forKey: "xUV"); ud.set(2, forKey: "cUV"); ud.set(30, forKey: "xPop")
            ud.set("Mamak, Misket", forKey: "xCity"); ud.set(Date(), forKey: "xAt")
        }
        LiveText.building = ["Mamak, Misket", "Mamak", "Çankaya, Kızılay", "Çankaya"]
        FaceSame.sunMin = 600
        var n = [0, 0, 0, 0, 0]
        for t in Gallery.all where only.isEmpty || only.contains(t.name) {
            autoreleasepool {
                var d = Design(); d.template = t.template; d.wxShort = true; d.showLoc = true; d.showWxTime = false
                func look() -> String { FaceSame.mark(Renderer.layout(d, photo: nil)).look }
                base(); let a = look(), b = look()
                ud.set(63, forKey: "cCode"); let wx = look()
                ud.set([61, 61, 3, 3, 0, 0, 0, 0, 2, 2, 2, 2], forKey: "hCodes"); ud.set([9, 9, 8, 8, 7, 7, 6, 6, 5, 5, 4, 4], forKey: "hTemp"); ud.set(88, forKey: "xHum"); ud.set(21, forKey: "xWind")
                let full = look()
                base(); ud.set("Çankaya, Kızılay", forKey: "xCity"); let city = look()
                let r = [a == b, wx != a, full != a, city != a, WxStamp.isStamped(Renderer.layout(d, photo: nil))]
                for i in 0..<5 where r[i] { n[i] += 1 }
                lines.append("YUKLEME|\(t.template)|\(t.name)|kararli=\(r[0])|hava=\(r[1])|tahmin=\(r[2])|semt=\(r[3])|damga=\(r[4])")
            }
        }
        FaceSame.sunMin = nil; LiveText.building = nil
        lines.append("YUKLEMETOPLAM|\(Gallery.all.count)|kararli=\(n[0])|hava=\(n[1])|tahmin=\(n[2])|semt=\(n[3])|damga=\(n[4])")
    }

    /// (-saatsonra): hava aynı, yalnız zaman geçti ve semt listesi değişti. Kadranın çizimi değişmemeli.
    /// eski: düzeltmeden önceki karşılaştırma, yeni: şimdiki. Rakamlar en geniş hâlinde (04:44) başlar.
    static func later(_ lines: inout [String]) {
        let ud = UserDefaults.standard, up = Calendar.current.startOfDay(for: Date()).addingTimeInterval(4 * 3600 + 44 * 60)
        let towns = ["Mamak, Misket", "Mamak", "Çankaya, Kızılay", "Çankaya"], other = ["Mamak, Misket", "Mamak", "Mamak, Şahintepe", "Ulus"]
        ud.set(3, forKey: "cCode"); ud.set(11, forKey: "cTemp"); ud.set(5, forKey: "dLo"); ud.set(13, forKey: "dHi"); ud.set(true, forKey: "cDay")
        ud.set([3, 3, 3, 3, 61, 61, 3, 3, 0, 0, 0, 0], forKey: "hCodes"); ud.set([Int](repeating: 1, count: 12), forKey: "hDay")
        ud.set([11, 12, 13, 13, 12, 11, 10, 9, 8, 7, 7, 6], forKey: "hTemp"); ud.set(Calendar.current.component(.hour, from: Date()), forKey: "hStart")
        ud.set(["08:04", "08:04"], forKey: "xRise"); ud.set(["17:26", "17:27"], forKey: "xSet")
        ud.set(64, forKey: "xHum"); ud.set(9, forKey: "xWind"); ud.set("KB", forKey: "xWdir"); ud.set(2, forKey: "xUV"); ud.set(2, forKey: "cUV"); ud.set(30, forKey: "xPop")
        ud.set("Mamak, Misket", forKey: "xCity")
        // denetim derlemesinde Dünya fotoğrafı yok: önce insin, yoksa ilk çizim farklı çıkar
        if Gallery.EarthPhoto.cached == nil { Gallery.EarthPhoto.fetch(); for _ in 0..<20 where Gallery.EarthPhoto.cached == nil { Thread.sleep(forTimeInterval: 1) } }
        lines.append("DUNYA|\(Gallery.EarthPhoto.cached != nil)")
        FaceSame.sunMin = 600
        var n = [0, 0, 0, 0]
        func why(_ a: Renderer.Layout, _ b: Renderer.Layout) -> String {
            var o: [String] = a.bg.pixels() == b.bg.pixels() ? [] : ["zemin"]
            let p = a.items.filter { $0.kind == 4 }, q = b.items.filter { $0.kind == 4 }
            if p.count != q.count { o.append("sayı") }
            for (x, y) in zip(p, q) where x.x != y.x || x.y != y.y || x.imgs.first?.pixels() != y.imgs.first?.pixels() { o.append(x.tag ?? "etiketsiz") }
            return o.joined(separator: ",")
        }
        let few: Set<String> = ["Turuncu pusula", "İnfograf saatlik hava", "Kronograf", "Rota", "Aktif halkalar", "Sade melez", "Tek kart hava", "Fiorino", "Nabız ve halkalar", "Hava odaklı", "Hava şeritli dijital", "Turuncu saniye", "Pusula halkası", DinFace.sky, PicFace.card, "Spor turuncu"]
        for t in Gallery.all where !CommandLine.arguments.contains("-kisa") || few.contains(t.name) {
            autoreleasepool {
                var d = Design(); d.template = t.template; d.wxShort = true; d.showLoc = true; d.showWxTime = false
                func draw(_ at: Date, _ c: [String], _ kept: Bool) -> Renderer.Layout {
                    ud.set(at, forKey: "xAt"); LiveText.building = c
                    FaceSame.drawnStart = kept ? up : nil; FaceSame.drawnCities = kept ? towns : nil
                    defer { FaceSame.drawnStart = nil; FaceSame.drawnCities = nil }
                    return Renderer.layout(d, photo: nil)
                }
                let sent = draw(up, towns, false), h = FaceSame.mark(sent).look, end = up.addingTimeInterval(11.4 * 3600)
                let again = FaceSame.mark(draw(up, towns, false)).look != h
                let old = FaceSame.mark(draw(end, other, false)).look != h
                let now = draw(end, other, true), new = FaceSame.mark(now).look != h
                n[0] += 1; if again { n[1] += 1 }; if old { n[2] += 1 }; if new { n[3] += 1 }
                if again || old || new { lines.append("SAATSONRA|\(t.template)|\(t.name)|tekrar=\(again)|eski=\(old)|yeni=\(new)|\(new ? why(sent, now) : "")") }
            }
        }
        FaceSame.sunMin = nil; LiveText.building = nil
        lines.append("SAATTOPLAM|\(n[0])|kisa=\(CommandLine.arguments.contains("-kisa"))|tekrar=\(n[1])|eski=\(n[2])|yeni=\(n[3])")
    }
}
