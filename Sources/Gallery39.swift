import UIKit

/// Gökyüzü hava 4: gökyüzü, uygulama açılmadan değişir. Bütün gökyüzleri kadranın içinde önceden durur; arka planda giden
/// küçük hava paketindeki tek basamaklı sayı (tür 21, öteki kadranlarda semt adını seçen kanal) hangisinin görüneceğini seçer.
/// Hava yazısı ve simgesi de aynı sayıya bağlıdır. Karşılığında semt adı bu kadranda sabittir. Yönetici: Ali Kıyak
enum LiveSky {
    static let faceName = "Gökyüzü hava 4"
    static let tag = "sabit_gok", overlayTag = "sabit_gokust"

    /// Sayının 10 değeri: hava kodu, gündüz mü, alacakaranlık mı, yazı
    static let states: [Gallery.HwDemo] = [
        .init(code: 0, day: true, twi: false, text: "Güneşli"), .init(code: 2, day: true, twi: false, text: "Parçalı bulutlu"),
        .init(code: 3, day: true, twi: false, text: "Bulutlu"), .init(code: 63, day: true, twi: false, text: "Yağmurlu"),
        .init(code: 0, day: false, twi: true, text: "Açık"), .init(code: 2, day: false, twi: true, text: "Parçalı bulutlu"),
        .init(code: 0, day: false, twi: false, text: "Açık"), .init(code: 2, day: false, twi: false, text: "Parçalı bulutlu"),
        .init(code: 3, day: false, twi: false, text: "Bulutlu"), .init(code: 63, day: false, twi: false, text: "Yağmurlu"),
    ]

    /// Şu an görünmesi gereken gökyüzü (her hava paketinde yeniden hesaplanır)
    static func index(arc: Bool = SunArc.onWatch) -> Int {
        if arc { return SunArc.index() }
        let demo = WxPreview.now
        let code = demo?.code ?? (UserDefaults.standard.object(forKey: "cCode") as? Int ?? 2)
        let day = demo?.day ?? WeatherFetcher.dayNow
        let rain = (51...67).contains(code) || (80...82).contains(code) || code >= 95
        if code <= 2 {
            let p = code == 0 ? 0 : 1
            return ((demo?.twi ?? WeatherFetcher.twilightNow) ? 4 : day ? 0 : 6) + p
        }
        return day ? (rain ? 3 : 2) : (rain ? 9 : 8)
    }

    /// Durumların resimleri: sekiz hazır resim (saatin 16 bit renkleriyle, tools/hw_sekiz.py). Bulutlar yalnız üst yarıda olduğu için
    /// hepsi sığar. Yağmur, bulutlu olanı kullanır (yazısı ve simgesi ayrıdır).
    static let files = ["gunduz_acik", "gunduz_parcali", "gunduz_bulutlu", "gunduz_bulutlu", "aksam_acik", "aksam_parcali",
                        "gece_acik", "gece_parcali", "gece_bulutlu", "gece_bulutlu"]
    static let images: [Bitmap] = {
        var made: [String: Bitmap] = [:]
        return files.enumerated().map { i, n in
            if let b = made[n] { return b }
            var b = Bitmap(Renderer.W, Renderer.H)
            if let u = Bundle.main.url(forResource: "gk_" + n, withExtension: "png"), let im = UIImage(contentsOfFile: u.path)?.cgImage {
                b.ctx.interpolationQuality = .none
                b.draw(im, CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
            } else {
                _ = Gallery.hwSky(b, demo: states[i], real: true, moon: CGPoint(x: 352, y: 236), soft: true)
                b = held(b, 13)
            }
            made[n] = b
            return b
        }
    }()

    /// Yan yana yakın renkleri birleştirir (dosya küçülür). Parçalara bölünmeden önce yapılır ki ortada birleşme çizgisi görünmesin.
    static func held(_ b: Bitmap, _ t: Int) -> Bitmap {
        let f = Renderer.holdRuns(b.faceImage(alpha: false), t)
        let o = Bitmap(b.w, b.h)
        guard let data = o.ctx.data else { return b }
        let p = data.bindMemory(to: UInt32.self, capacity: b.w * b.h)
        for i in 0..<(b.w * b.h) { p[i] = f.argb[i] | 0xFF000000 }
        return o
    }

    /// Dakikalık kontrol: semt adı bu kadranda sabit olduğu için yeni semtte 3 dakika kalınınca kadran bir kez yüklenir.
    /// Yoldan geçerken her semtte yükleme ekranı çıkmasın; sinyal zayıfsa facePending bekler, güçlenince gider.
    static func cityTick() {
        let ud = UserDefaults.standard
        let sky = LiveText.onFace.sky, list = LiveText.onFace.cities
        guard sky || SkyAuto.on, let on = ud.string(forKey: "faceCity"), !on.isEmpty else { return }
        let c = ud.string(forKey: "xCity") ?? ""
        // semti canlı kadranlarda (SkyAuto) adı listede olan semt yükleme istemez
        let known = sky || list.isEmpty ? c == on : list.contains(c)
        guard !c.isEmpty, !known else {
            // eski semte dönüldü: yükleme beklerken vazgeç
            if ud.bool(forKey: "skyCityPend") { ud.set(false, forKey: "skyCityPend"); ud.set(false, forKey: "facePending") }
            ud.removeObject(forKey: "skyCity")
            return
        }
        if ud.string(forKey: "skyCity") != c { ud.set(c, forKey: "skyCity"); ud.set(Date(), forKey: "skyCityAt"); return }
        guard !ud.bool(forKey: "facePending"), let at = ud.object(forKey: "skyCityAt") as? Date, Date().timeIntervalSince(at) >= 170 else { return }
        Model.keepLog("Yeni semt (\(c)): kadran bir kez yenilenecek")
        ud.set(true, forKey: "skyCityPend")
        ud.set(true, forKey: "facePending")
    }

    static func has(_ L: Renderer.Layout) -> Bool { L.items.contains { $0.tag == tag } }
}

extension Gallery {
    static let extra38: [(String, String, Build)] = [
        (LiveSky.faceName, catNewApple7, { ngLiveSky($0) }),
        ("Liquid Glass", catNewApple7, { Glass.layout($0, dark: false) }),
        ("Liquid Glass koyu", catNewApple7, { Glass.layout($0, dark: true) }),
    ] + (Glass.family + Glass.family2).map { (f) -> (String, String, Build) in (f.name, catNewApple7, { (d: Design) in f.make(d, f.dark) }) } + din
    private static let din0: [(String, String, Build)] = [(DinFace.name, catNewApple7, { DinFace.layout($0) }), (CreamFace.name, catNewApple7, { CreamFace.layout($0) }),
        (HomeFace.name, catNewApple7, { HomeFace.layout($0) }), (GrayFace.name, catNewApple7, { GrayFace.layout($0) }),
        (CardFace.daysName, catNewApple7, { CardFace.days($0) }), (CardFace.liveName, catNewApple7, { CardFace.live($0) }),
        (UltraFace.edge, catNewApple7, { UltraFace.edgeFace($0) }), (UltraFace.night, catNewApple7, { UltraFace.nightFace($0) }), (UltraFace.compass, catNewApple7, { UltraFace.compassFace($0) }),
        (NightClock.green, catNewApple7, { NightClock.layout($0, red: false) }), (NightClock.red, catNewApple7, { NightClock.layout($0, red: true) })]
    // parça parça: tek ifade olunca derleyici çözemiyor. Yeni kadran hep sona eklenir, numaralar değişmez
    private static let din: [(String, String, Build)] = {
        var a: [(String, String, Build)] = din0
        for n in PicFace.list {
            let make: Build = { (_: Design) -> Renderer.Layout in PicFace.build(n) }
            a.append((n, catNewApple7, make))
        }
        let sky: Build = { (d: Design) -> Renderer.Layout in DinFace.layout(d, sky: true) }
        a.append((DinFace.sky, catNewApple7, sky))
        let card: Build = { (_: Design) -> Renderer.Layout in PicFace.build(PicFace.card) }
        a.append((PicFace.card, catNewApple7, card))
        for n in TallFace.list {
            let make: Build = { (d: Design) -> Renderer.Layout in TallFace.build(n, d) }
            a.append((n, catNewApple7, make))
        }
        for n in StripeFace.list {
            let make: Build = { (_: Design) -> Renderer.Layout in StripeFace.layout(n) }
            a.append((n, catNewApple7, make))
        }
        let ai: Build = { (d: Design) -> Renderer.Layout in AIFace.layout(d) }
        a.append((AIFace.name, catNewApple7, ai))
        let dual: Build = { (d: Design) -> Renderer.Layout in AIFace.dualLayout(d) }
        a.append((AIFace.dual, catNewApple7, dual))
        let topo: Build = { (d: Design) -> Renderer.Layout in TopoFace.layout(d) }
        a.append((TopoFace.name, catNewApple7, topo))
        let peak: Build = { (d: Design) -> Renderer.Layout in PeakFace.layout(d) }
        a.append((PeakFace.name, catNewApple7, peak))
        let rain: Build = { (d: Design) -> Renderer.Layout in RainModular.layout(d) }
        a.append((RainModular.name, catNewApple7, rain))
        for n in TrioFace.list {
            let make: Build = { (d: Design) -> Renderer.Layout in TrioFace.build(n, d) }
            a.append((n, catNewApple7, make))
        }
        let mark: Build = { (d: Design) -> Renderer.Layout in MarkFace.layout(d) }
        a.append((MarkFace.name, catNewApple7, mark))
        for n in NumFace.list {
            let make: Build = { (d: Design) -> Renderer.Layout in NumFace.build(n, d) }
            a.append((n, catNewApple7, make))
        }
        for n in RingFace.list {
            let make: Build = { (_: Design) -> Renderer.Layout in RingFace.build(n) }
            a.append((n, catNewApple7, make))
        }
        let badge: Build = { (d: Design) -> Renderer.Layout in BadgeFace.badgeLayout(d) }
        a.append((BadgeFace.badge, catNewApple7, badge))
        let pic: Build = { (d: Design) -> Renderer.Layout in BadgeFace.photoLayout(d) }
        a.append((BadgeFace.photo, catNewApple7, pic))
        let dice: Build = { (d: Design) -> Renderer.Layout in DiceFace.layout(d) }
        a.append((DiceFace.name, catNewApple7, dice))
        let draw: Build = { (d: Design) -> Renderer.Layout in DrawFace.layout(d) }
        a.append((DrawFace.name, catNewApple7, draw))
        return a
    }()
    static let extra38Names = extra38.map { $0.0 }

    /// Bir resmin bir bölgesi
    static func crop(_ b: Bitmap, _ r: CGRect) -> Bitmap {
        let o = Bitmap(Int(r.width), Int(r.height))
        o.ctx.interpolationQuality = .none   // renkler birebir kalsın
        o.draw(b, -r.minX, -r.minY)
        return o
    }

    static func ngLiveSky(_ s: Design) -> Renderer.Layout {
        // düzen Gökyüzü hava 3 ile aynı; zemini saydam çizilir
        let src = ngCloudy(s, sky: true, sky3: true, live: true)
        let n = LiveSky.index(arc: false)
        var L = Renderer.Layout(bg: black())
        // Saat tam ekran canlı resimleri açamadı (kendi kadranına döndü): gökyüzü dört parça. Aynı sayıya bağlı oldukları için
        // simge ve ° da parçaların içinde (ayrı öğe olsalar 15 öğe sınırı aşılırdı). Hava yazısı D/Y satırıyla birlikte ayrı öğedir.
        let isDeg: (Renderer.Item) -> Bool = { $0.kind == 4 && $0.tag == "sabit_hava" }
        let degs = src.items.filter(isDeg)
        let wf = Renderer.font(2, 24)
        let full: [Bitmap] = LiveSky.states.enumerated().map { i, st in
            let b = LiveSky.images[i].copy()
            b.ctx.setFillColor(UIColor(white: 1, alpha: 0.18).cgColor)
            b.ctx.fillDot(in: CGRect(x: CGFloat(W) - 102, y: 20, width: 76, height: 76))
            b.draw(Weather.icon(Weather.iconFor(st.code, st.day), 48), CGFloat(W - 64 - 24), CGFloat(58 - 24))
            for d in degs { b.draw(d.imgs[0], CGFloat(d.x), CGFloat(d.y)) }
            return b
        }
        let tw = W / 2, th = H / 2
        for (x, y) in [(0, 0), (tw, 0), (0, th), (tw, th)] {
            let r = CGRect(x: x, y: y, width: tw, height: th)
            let it = Renderer.Item(6, full.map { crop($0, r) }, x, y, type: LiveText.typeCity, align: Align.left, dw: tw, dh: th, sample: n)
            it.tag = LiveSky.tag
            L.items.append(it)
        }
        // değişmeyen parçalar gökyüzünün üstünde küçük saydam resim: üst satır
        let over = src.bg
        for it in src.items where it.kind == 4 && !isDeg(it) { over.draw(it.imgs[0], CGFloat(it.x), CGFloat(it.y)) }
        over.ctx.setStrokeColor(UIColor(white: 1, alpha: 0.25).cgColor); over.ctx.setLineWidth(5)
        over.ctx.strokeEllipse(in: CGRect(x: 29.5, y: 23.5, width: 69, height: 69))
        let tr = CGRect(x: 24, y: 16, width: W - 48, height: 114)
        let ov = Renderer.Item(4, [crop(over, tr)], Int(tr.minX), Int(tr.minY))
        ov.tag = LiveSky.overlayTag
        L.items.append(ov)
        // alttaki üç daire (UV, bağlantı, nem) tek canlı öğe: bağlantı simgesinin iki resminde sıra da var. Böylece bir öğe
        // boşalır ve cevapsız arama sığar.
        let br = CGRect(x: 40, y: 386, width: W - 80, height: 88)
        let links = src.items.filter { $0.kind == 5 && $0.type == Renderer.typeLink }
        if let li = links.first {
            let row = Renderer.Item(5, li.imgs.map { (im: Bitmap) -> Bitmap in
                let b = crop(over, br)
                b.draw(im, CGFloat(li.x) - br.minX, CGFloat(li.y) - br.minY)
                return b
            }, Int(br.minX), Int(br.minY), type: Renderer.typeLink, sample: li.sample)
            row.tag = "sabit_gokalt"
            L.items.append(row)
        }
        // hava yazısı (5 farklı söz) ve altındaki sabit D/Y satırı: aynı sayıya bağlı tek öğe
        let wr = CGRect(x: 110, y: 246, width: 190, height: 94)
        var words: [String: Bitmap] = [:]
        let wi = Renderer.Item(6, LiveSky.states.map { (st: HwDemo) -> Bitmap in
            if let b = words[st.text] { return b }
            let b = Bitmap(W, H)
            b.draw(crop(over, CGRect(x: 110, y: 284, width: 190, height: 56)), 110, 284)
            hwText(b, st.text, wf, CGFloat(CX), 266, .white)
            let c = crop(b, wr)
            words[st.text] = c
            return c
        }, Int(wr.minX), Int(wr.minY), type: LiveText.typeCity, align: Align.left, dw: Int(wr.width), dh: Int(wr.height), sample: n)
        wi.tag = "sabit_gokyazi"
        L.items.append(wi)
        // pil halkası: soluk iz üst satırın içinde, canlı olan yalnız yeşil yay ve 8 farklı kare (dosya küçük kalsın; ilk üçü BatteryRed ile kırmızı).
        let fr = fullRing(76, 5, aGreen, UIColor(white: 1, alpha: 0))
        let ring = Renderer.Item(5, [0, 1, 2, 3, 4, 4, 6, 6, 8, 8, 10].map { fr[$0] }, 26, 20, type: Templates.gaugeBattery, sample: 8)
        ring.tag = "halka"
        L.items.append(ring)
        L.items += src.items.filter { $0.kind != 4 && $0.tag != "halka" && !($0.kind == 5 && $0.type == Renderer.typeLink) }
        // cevapsız arama: güncelleme saatinin altında, yokken boş. Soldaki boş basamak da ekranda kalmalı: yazı ekranın üçte birini geçmez
        if LiveText.missedOK(s) {
            let t = (1...4).map { "\u{260E}\u{FE0E} \($0)" + ($0 == 4 ? "+" : "") + " cevapsız" }
            var fs: CGFloat = 20
            var ms = Renderer.wordSet(Renderer.font(2, fs), t, .white)
            while CX - ms.w / 2 - ms.w < 0, fs > 12 { fs -= 0.5; ms = Renderer.wordSet(Renderer.font(2, fs), t, .white) }
            AppleMissed.place(&L, ms, x: CX - ms.w / 2, y: 362 - ms.h / 2)
        }
        return L
    }
}
