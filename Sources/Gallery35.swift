import UIKit
import CoreImage

/// "Hava tarzı" sayfası: iPhone Hava uygulamasının ekranı gibi kadran. Gökyüzü havaya göre değişir
/// (gündüz güneşli, gündüz parçalı bulutlu, gece, gece bulutlu, akşam alacakaranlığı); üstte saat, cevapsız arama
/// ve içinde yüzdesi yazan pil; ortada konum, büyük derece, durum, en düşük / en yüksek; altta 6 saatlik ve
/// 3 günlük tahmin kartları. Design: Ali Kıyak
extension Gallery {
    static let catHava = "Hava tarzı"

    /// Tekrarlanabilir "rastgele" sayılar (bulut ve yıldızlar her gönderimde aynı yerde dursun)
    struct HwRand {
        var s: UInt64
        mutating func next() -> CGFloat { s = s &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((s >> 33) % 100000) / 100000 }
        mutating func r(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * next() }
    }

    static func hwSys(_ size: CGFloat, _ w: UIFont.Weight) -> UIFont { UIFont.systemFont(ofSize: size, weight: w) }

    /// Yazıyı yatayda (sol / orta / sağ) ve dikeyde ortalayarak zemine yaz
    static func hwText(_ b: Bitmap, _ t: String, _ f: UIFont, _ x: CGFloat, _ cy: CGFloat, _ c: UIColor, align: Int = Align.center) {
        let w = Renderer.advance(f, t)
        let gb = Renderer.glyphBounds(f, "0")
        let x0 = align == Align.left ? x : (align == Align.right ? x - w : x - w / 2)
        Renderer.drawText(b, t, f, x0, cy + gb.height / 2, c)
    }

    /// Dikey renk geçişi (birden çok durak)
    static func hwGrad(_ b: Bitmap, _ stops: [(CGFloat, UIColor)]) {
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let g = CGGradient(colorsSpace: cs, colors: stops.map { $0.1.cgColor } as CFArray, locations: stops.map { $0.0 }) else { return }
        b.ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: CGFloat(H)), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }

    /// Yumuşak ışıma (güneş parlaması, ay ışığı)
    static func hwGlow(_ b: Bitmap, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ c: UIColor, _ a: CGFloat) {
        let cs = CGColorSpaceCreateDeviceRGB()
        let cols = [c.withAlphaComponent(a).cgColor, c.withAlphaComponent(a * 0.45).cgColor, c.withAlphaComponent(a * 0.12).cgColor, c.withAlphaComponent(0).cgColor]
        guard let g = CGGradient(colorsSpace: cs, colors: cols as CFArray, locations: [0, 0.22, 0.55, 1]) else { return }
        let layer = Bitmap(W, H)
        layer.ctx.drawRadialGradient(g, startCenter: CGPoint(x: x, y: y), startRadius: 0, endCenter: CGPoint(x: x, y: y), endRadius: r, options: [])
        hwQuant(layer, c, levels: 12)
        b.draw(layer, 0, 0)
    }

    /// Yumuşak kenarlı bulutlar: küçük bir katmana dolu daireler çizilir, büyütülünce kenarlar bulanıklaşır
    static func hwClouds(_ b: Bitmap, _ blobs: [(CGFloat, CGFloat, CGFloat, CGFloat, Int)], _ c: UIColor, _ a: CGFloat, seed: UInt64) {
        let k: CGFloat = 2
        let small = Bitmap(Int(CGFloat(W) / k), Int(CGFloat(H) / k))
        small.ctx.setFillColor(c.cgColor)
        var rnd = HwRand(s: seed)
        for bl in blobs {
            for _ in 0..<bl.4 {
                let x = bl.0 + rnd.r(-bl.2 / 2, bl.2 / 2), y = bl.1 + rnd.r(-bl.3 / 2, bl.3 / 2) * 0.6, r = rnd.r(bl.3 * 0.25, bl.3 * 0.55)
                small.ctx.fillEllipse(in: CGRect(x: (x - r) / k, y: (y - r * 0.8) / k, width: 2 * r / k, height: 1.6 * r / k))
            }
        }
        // gerçek bulanıklaştırma (Gauss): yumuşak kenar, köşeli leke olmasın
        let layer = Bitmap(W, H)
        let ci = CIImage(cgImage: small.cgImage).clampedToExtent().applyingGaussianBlur(sigma: 5)
        let ctx = CIContext(options: [.useSoftwareRenderer: false])
        if let out = ctx.createCGImage(ci, from: CGRect(x: 0, y: 0, width: small.w, height: small.h)) {
            layer.draw(out, CGRect(x: 0, y: 0, width: W, height: H))
        } else {
            layer.draw(small.cgImage, CGRect(x: 0, y: 0, width: W, height: H))
        }
        hwQuant(layer, c, levels: 10)
        b.ctx.saveGState(); b.ctx.setAlpha(a)
        b.draw(layer, 0, 0)
        b.ctx.restoreGState()
    }

    /// Katmanın saydamlığını birkaç kademeye indirir: saatin dosyası küçük kalır (yumuşak geçişler her pikselde
    /// renk değiştirip dosyayı büyütüyor, saat de büyük dosyada renkleri bozuyor). Kademeler gözle seçilmez.
    static func hwQuant(_ b: Bitmap, _ c: UIColor, levels: Int) {
        guard let data = b.ctx.data else { return }
        var r: CGFloat = 1, g: CGFloat = 1, bl: CGFloat = 1, aa: CGFloat = 1
        c.getRed(&r, green: &g, blue: &bl, alpha: &aa)
        let px = data.assumingMemoryBound(to: UInt8.self)
        let n = b.ctx.bytesPerRow * b.h
        let step = 255.0 / Double(levels)
        var i = 0
        while i < n {
            let a0 = Double(px[i + 3])
            let q = a0 < step * 0.5 ? 0 : min(255, (a0 / step).rounded() * step)
            let a = CGFloat(q) / 255
            px[i] = UInt8(bl * a * 255); px[i + 1] = UInt8(g * a * 255); px[i + 2] = UInt8(r * a * 255); px[i + 3] = UInt8(q)
            i += 4
        }
    }

    static func hwStars(_ b: Bitmap, _ n: Int) {
        var rnd = HwRand(s: 3)
        for _ in 0..<n {
            let x = rnd.r(0, CGFloat(W)), y = rnd.r(0, 250), r = rnd.r(0.4, 1.1), a = rnd.r(0.35, 0.86)
            b.ctx.setFillColor(UIColor(white: 1, alpha: a).cgColor)
            b.ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
        }
    }

    /// Hilal (çevresinde ışıma yok: saatte halka halka gölge gibi görünüyordu)
    static func hwMoon(_ b: Bitmap, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        let m = Bitmap(Int(4 * r), Int(4 * r)), c = m.ctx
        let o = 2 * r
        c.setFillColor(UIColor(red: 0.96, green: 0.96, blue: 0.94, alpha: 1).cgColor)
        c.fillEllipse(in: CGRect(x: o - r, y: o - r, width: 2 * r, height: 2 * r))
        c.setBlendMode(.clear)
        c.fillEllipse(in: CGRect(x: o - r * 0.45, y: o - r * 1.05, width: r * 1.9, height: r * 1.9))
        b.draw(m, x - o, y - o)
    }

    /// Sıcaklığa göre çubuk rengi (soğuk mavi → ılık yeşil → sıcak sarı / turuncu)
    static func hwTempColor(_ t: Int) -> UIColor {
        let st: [(CGFloat, [CGFloat])] = [(-5, [90, 160, 255]), (5, [100, 205, 240]), (14, [130, 214, 190]), (21, [240, 212, 90]), (30, [255, 150, 60])]
        let v = CGFloat(t)
        if v <= st[0].0 { return col(Double(st[0].1[0]), Double(st[0].1[1]), Double(st[0].1[2])) }
        for i in 0..<(st.count - 1) where v <= st[i + 1].0 {
            let u = (v - st[i].0) / (st[i + 1].0 - st[i].0)
            let a = st[i].1, b = st[i + 1].1
            return col(Double(a[0] + (b[0] - a[0]) * u), Double(a[1] + (b[1] - a[1]) * u), Double(a[2] + (b[2] - a[2]) * u))
        }
        let l = st[st.count - 1].1
        return col(Double(l[0]), Double(l[1]), Double(l[2]))
    }

    /// Kapalı havada alacakaranlık gökyüzü (hw_gunduz_bulutlu'dan renklendirilmiş hazır resim)
    static func hwOvercastDusk() -> CGImage? {
        guard let u = Bundle.main.url(forResource: "hw_aksam_bulutlu", withExtension: "jpg"), let data = try? Data(contentsOf: u) else { return nil }
        return UIImage(data: data)?.cgImage
    }

    /// Zemin: gönderildiği andaki gökyüzü. Dönüş: kartların saydamlığı ve sönük yazı rengi
    static func hwSky(_ bg: Bitmap, demo: HwDemo? = nil, real: Bool = false, moon: CGPoint = CGPoint(x: 338, y: 134), soft: Bool = false) -> (card: CGFloat, dim: UIColor) {
        let demo = demo ?? WxPreview.now
        let code = demo?.code ?? (UserDefaults.standard.object(forKey: "cCode") as? Int ?? 2)
        let day = demo?.day ?? WeatherFetcher.dayNow, twi = demo?.twi ?? WeatherFetcher.twilightNow
        let clear = code == 0, partly = code == 1 || code == 2
        let rain = (51...67).contains(code) || (80...82).contains(code) || code >= 95
        let dim = col(215, 225, 240)
        // kapalı, yağmurlu, karlı, sisli alacakaranlık: gri mor bulutlar, ufukta turuncu
        if twi && !clear && !partly, let im = hwOvercastDusk() {
            bg.draw(im, CGRect(x: 0, y: 0, width: W, height: H))
            if soft { bg.draw(bg.scaled(W / 2, H / 2).scaled(W, H), 0, 0) }
            return (0.13, dim)
        }
        // Sade gökyüzü: bulutlar gerçek fotoğraftan (kamu malı / CC0), kadranın renklerine uydurulmuş hazır resimler.
        // Açık gece ve açık akşamda bulut yok, onlar aşağıda çizilir.
        if real {
            let evening = (clear || partly) && twi
            let n: String? = evening ? (partly ? "aksam_parcali" : nil)
                : day ? (clear ? "gunduz_gunesli" : partly ? "gunduz_parcali" : rain ? "gunduz_yagmurlu" : "gunduz_bulutlu")
                : (clear ? nil : partly ? "gece_parcali" : "gece_bulutlu")
            if let n = n, let u = Bundle.main.url(forResource: "hw_" + n, withExtension: "jpg"),
               let data = try? Data(contentsOf: u), let im = UIImage(data: data)?.cgImage {
                bg.draw(im, CGRect(x: 0, y: 0, width: W, height: H))
                if soft { bg.draw(bg.scaled(W / 2, H / 2).scaled(W, H), 0, 0) }   // çok gökyüzü tek dosyada: ince ayrıntı biraz yumuşar
                if partly && !day { hwMoon(bg, moon.x, moon.y, evening ? 18 : 24) }
                return (0.12, dim)
            }
        }
        if (clear || partly) && twi {
            // akşam / sabah alacakaranlığı: mor → şeftali
            hwGrad(bg, [(0, col(84, 86, 140)), (0.45, col(150, 120, 150)), (1, col(200, 140, 110))])
            hwMoon(bg, moon.x, moon.y, 18)
            if partly { hwClouds(bg, [(70, 80, 160, 40, 10), (260, 150, 180, 40, 10), (120, 230, 140, 30, 6)], col(230, 170, 150), 0.43, seed: 1) }
            return (0.12, dim)
        }
        if day && clear {
            hwGrad(bg, [(0, col(52, 108, 190)), (1, col(120, 170, 228))])
            hwGlow(bg, 395, 15, 210, UIColor(red: 1, green: 1, blue: 0.96, alpha: 1), 1)
            return (0.13, dim)
        }
        if day && partly {
            hwGrad(bg, [(0, col(62, 124, 204)), (1, col(138, 184, 236))])
            hwGlow(bg, 40, 30, 160, UIColor(red: 1, green: 1, blue: 0.94, alpha: 1), 0.8)
            hwClouds(bg, [(60, 60, 140, 70, 14), (350, 110, 150, 80, 16), (380, 30, 120, 50, 8)], .white, 0.47, seed: 1)
            return (0.13, dim)
        }
        if !day && (clear || partly) {
            hwGrad(bg, [(0, col(16, 24, 52)), (1, col(44, 56, 92))])
            hwStars(bg, 80)
            hwMoon(bg, moon.x, moon.y, 24)
            if partly { hwClouds(bg, [(40, 60, 130, 60, 12), (300, 110, 170, 60, 14), (90, 200, 120, 40, 6)], col(120, 130, 150), 0.35, seed: 1) }
            return (0.10, dim)
        }
        if day {
            // gündüz kapalı, sisli, yağmurlu, karlı: gri mavi gökyüzü
            hwGrad(bg, rain ? [(0, col(74, 86, 104)), (1, col(112, 124, 140))] : [(0, col(96, 112, 134)), (1, col(140, 154, 170))])
            hwClouds(bg, [(80, 40, 260, 90, 30), (320, 140, 280, 100, 30), (150, 240, 300, 90, 24)], col(200, 206, 216), 0.38, seed: 5)
            return (0.13, dim)
        }
        // gece kapalı, sisli, yağmurlu, karlı: koyu bulutlu gökyüzü
        hwGrad(bg, [(0, col(46, 50, 58)), (1, col(26, 28, 34))])
        hwClouds(bg, [(80, 40, 260, 90, 30), (320, 140, 280, 100, 30), (150, 240, 300, 90, 24), (350, 330, 200, 80, 14)], col(70, 74, 84), 0.43, seed: 5)
        return (0.10, dim)
    }

    static func hwCard(_ bg: Bitmap, _ y0: CGFloat, _ y1: CGFloat, _ a: CGFloat) {
        bg.ctx.setFillColor(UIColor(white: 1, alpha: a).cgColor)
        bg.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 14, y: y0, width: CGFloat(W) - 28, height: y1 - y0), cornerRadius: 18).cgPath)
        bg.ctx.fillPath()
    }

    /// Cevapsız arama rozeti: kırmızı daire içinde beyaz telefon ve yanında sayı (1, 2, 3, 4+)
    static func hwMissedBadges() -> (imgs: [Bitmap], w: Int, h: Int) {
        let f = hwSys(22, .semibold)
        let d = 30
        let maxW = d + 6 + Int(Renderer.advance(f, "4+")) + 2
        let imgs = (1...4).map { (n: Int) -> Bitmap in
            let b = Bitmap(maxW, d)
            b.ctx.setFillColor(AppleMissed.red.cgColor)
            b.ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: d, height: d))
            symAny(b, ["phone.fill"], 15, .white, cx: CGFloat(d) / 2, cy: CGFloat(d) / 2)
            hwText(b, n == 4 ? "4+" : "\(n)", f, CGFloat(d + 6), CGFloat(d) / 2, .white, align: Align.left)
            return b
        }
        return (imgs, maxW, d)
    }

    /// Pilin çerçevesi (pil uyarısı resminde de aynı yerde)
    static func hwBatteryFrame(_ c: CGContext) {
        let light = col(225, 230, 240), bx: CGFloat = CGFloat(W) - 104
        c.setStrokeColor(light.cgColor); c.setLineWidth(2)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: bx, y: 19, width: 56, height: 30), cornerRadius: 8).cgPath); c.strokePath()
        c.setFillColor(light.cgColor); c.fill(CGRect(x: bx + 58, y: 29, width: 4, height: 10))
    }

    /// Ortak üst bölüm: pil, cevapsız arama, bağlantı simgesi ve konum
    static func hwTop(_ L: inout Renderer.Layout, _ bg: Bitmap, _ s: Design) {
        let c = bg.ctx, white = UIColor.white
        // pil çerçevesi (dolgu ve yüzde canlı)
        let bx: CGFloat = CGFloat(W) - 104
        hwBatteryFrame(c)

        // pil: dolgu (11 kare) ve ortasında yüzde
        let green = col(76, 205, 96)
        let fills = (0...10).map { (f: Int) -> Bitmap in
            let b = Bitmap(48, 22)
            if f > 0 {
                b.ctx.setFillColor((f <= 2 ? col(255, 69, 58) : green).cgColor)
                b.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: max(6, 48 * CGFloat(f) / 10), height: 22), cornerRadius: 5).cgPath)
                b.ctx.fillPath()
            }
            return b
        }
        L.items.append(Renderer.Item(5, fills, Int(bx) + 4, 23, type: Templates.gaugeBattery, sample: 8))
        let bd = Renderer.digitSet(hwSys(19, .semibold), white, white)
        L.items.append(Renderer.Item(6, bd.imgs, Int(bx) + 28, 34 - bd.h / 2, type: DataType.battery, align: Align.center, dw: bd.w, dh: bd.h, sample: 84))

        // cevapsız arama: pilin solunda kırmızı rozet
        if LiveText.missedOK(s) {
            let mb = hwMissedBadges()
            AppleMissed.place(&L, mb, x: Int(bx) - 79, y: 34 - mb.h / 2)
        }

        // saatle telefonun bağlantı simgesi: cevapsız rozetinin solunda
        if s.showLink {
            let li = Renderer.linkIcons(22)
            L.items.append(Renderer.Item(5, li, Int(bx) - 99 - li[0].w / 2, 34 - li[0].h / 2, type: Renderer.typeLink, sample: 1))
        }

        // konum (canlı)
        let list = LiveText.cities
        var placed = false
        if LiveText.on, !list.isEmpty {
            var fs: CGFloat = 34
            var ws = Renderer.wordSet(hwSys(fs, .regular), list, white)
            while ws.w > 340, fs > 18 { fs -= 1; ws = Renderer.wordSet(hwSys(fs, .regular), list, white) }
            if ws.w <= 340 {
                let it = Renderer.Item(6, (0..<10).map { ws.imgs[$0 < list.count ? $0 : 0] }, CX - ws.w / 2, 74 - ws.h / 2, type: LiveText.typeCity,
                                       align: Align.left, dw: ws.w, dh: ws.h, sample: LiveText.index(list))
                it.tag = "sabit_konum"
                L.items.append(it)
                placed = true
            }
        }
        if !placed { hwText(bg, wxExtra().city, hwSys(34, .regular), CGFloat(CX), 74, white) }
    }

    /// Resimde boyalı ilk ve son sütun
    static func hwInk(_ b: Bitmap) -> (Int, Int) {
        guard let data = b.ctx.data else { return (0, b.w) }
        let px = data.assumingMemoryBound(to: UInt8.self), row = b.ctx.bytesPerRow
        var lo = b.w, hi = 0
        for y in 0..<b.h { for x in 0..<b.w where px[y * row + x * 4 + 3] > 60 { lo = min(lo, x); hi = max(hi, x + 1) } }
        return lo < hi ? (lo, hi) : (0, b.w)
    }

    /// Büyük canlı derece, ortada (eksi işareti ve derece simgesiyle)
    static func hwTemp(_ L: inout Renderer.Layout, size: CGFloat, cy: Int, weight: UIFont.Weight = .thin, centered: Bool = false) {
        let white = UIColor.white
        // büyük derece (ince yazı); derece işareti sayının hemen sağında
        let td = Renderer.digitSet(hwSys(size, weight), white, white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.2, y: CGFloat(td.h) * 0.47, width: CGFloat(td.w) * 0.6, height: max(3, CGFloat(td.h) * 0.05)))
        let degImg = Renderer.textImage(hwSys(size, weight), "°", white)
        var right = CX + Int(CGFloat(td.w) * 0.75) - degImg.w / 2, now = 21
        if centered {
            // gönderildiği andaki rakam ortalanır: ilk ve son basamağın görünen kenarları ölçülür
            let ud = UserDefaults.standard
            now = ud.object(forKey: "cTemp") as? Int ?? (ud.array(forKey: "hTemp") as? [Int])?.first ?? 21
            let ds = String(abs(now)).compactMap { $0.wholeNumberValue }, n = ds.count + (now < 0 ? 1 : 0)
            let l = now < 0 ? hwInk(minus).0 : hwInk(td.imgs[ds.first ?? 0]).0, r = hwInk(td.imgs[ds.last ?? 0]).1
            // derece işareti sağda ağırlık yaptığı için rakam onun payının %60'ı kadar sola alınır (Ali'nin seçtiği 3 numara)
            let over = td.w + 1 + hwInk(degImg).1 - r
            right = CX + ((n + 1) * td.w - l - r) / 2 - Int((Double(over) * 0.3).rounded())
        }
        let t = Renderer.Item(6, td.imgs, right, cy - td.h / 2, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: now)
        t.minus = minus
        t.tag = "sabit_hava"
        L.items.append(t)
        let dg = Renderer.Item(4, [degImg], right + 1, cy - td.h / 2)
        dg.tag = "sabit_hava"
        L.items.append(dg)
    }

    // MARK: Hava ekranı

    static func hwScreen(_ s: Design, demo: HwDemo? = nil) -> Renderer.Layout {
        let bg = Bitmap(W, H), c = bg.ctx
        let d = UserDefaults.standard
        let sky = hwSky(bg, demo: demo)
        let white = UIColor.white, dim = sky.dim
        let day = WeatherFetcher.dayNow

        // kartlar
        hwCard(bg, 240, 362, sky.card)
        hwCard(bg, 369, 494, sky.card)

        // en düşük / en yüksek
        let lo = d.object(forKey: "dLo") != nil ? d.integer(forKey: "dLo") : 0
        let hi = d.object(forKey: "dHi") != nil ? d.integer(forKey: "dHi") : 0
        hwText(bg, "D:\(lo)°  Y:\(hi)°", hwSys(28, .medium), CGFloat(CX), 220, white)

        // saatlik tahmin kartı
        hwText(bg, "Hava Koşulları", hwSys(21, .medium), 32, 258, dim, align: Align.left)
        let codes = d.array(forKey: "hCodes") as? [Int] ?? []
        let hdays = d.array(forKey: "hDay") as? [Int] ?? []
        let temps = d.array(forKey: "hTemp") as? [Int] ?? []
        let start = d.integer(forKey: "hStart")
        let nowH = Calendar.current.component(.hour, from: Date())
        var off = (nowH - start + 24) % 24
        if off > 11 { off = 0 }
        let hf = hwSys(23, .medium), tf = hwSys(24, .medium)
        for k in 0..<6 {
            let i = off + 1 + k
            let x = CGFloat(45 + k * 64)
            hwText(bg, String(format: "%02d", (start + i) % 24), hf, x, 285, white)
            if i < codes.count {
                let ic = Weather.icon(Weather.iconFor(codes[i], i < hdays.count ? hdays[i] == 1 : day), 34)
                bg.draw(ic, x - 17, 296)
            }
            hwText(bg, i < temps.count ? "\(temps[i])°" : "--", tf, x, 344, white)
        }

        // günlük tahmin kartı: bugün ve sonraki iki gün
        var fc = (d.array(forKey: "xFc") as? [[Int]]) ?? []
        var pops = (d.array(forKey: "xFcPop") as? [Int]) ?? []
        let cal = Calendar(identifier: .gregorian)
        let today = (cal.component(.weekday, from: Date()) + 5) % 7
        if let i = fc.firstIndex(where: { $0.count >= 4 && $0[3] == today }), i > 0 {
            fc = Array(fc[i...]); pops = Array(pops.dropFirst(i))
        }
        let names = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]
        let rows = Array(fc.prefix(3))
        if !rows.isEmpty {
            let wlo = fc.map { $0[2] }.min() ?? 0, whi = fc.map { $0[1] }.max() ?? 1
            let nf = hwSys(25, .medium)
            let x0: CGFloat = 220, x1: CGFloat = 314
            func px(_ t: Int) -> CGFloat { x0 + (x1 - x0) * CGFloat(t - wlo) / CGFloat(max(1, whi - wlo)) }
            for (k, r) in rows.enumerated() {
                let y = CGFloat(388 + k * 40)
                hwText(bg, k == 0 ? "Bugün" : names[r[3] % 7], nf, 38, y, white, align: Align.left)
                let pop = k < pops.count ? pops[k] : 0
                let wet = (51...67).contains(r[0]) || (71...86).contains(r[0]) || r[0] >= 95
                let showPop = wet && pop >= 30
                // yağışlı günde simge biraz küçük ve yukarıda: yüzde altındaki satırın bulutuna değmesin
                let ic = showPop ? 26 : 30
                bg.draw(Weather.icon(Weather.iconFor(r[0], true), ic), CGFloat(142 - ic / 2), showPop ? y - 19 : y - 15)
                if showPop { hwText(bg, "%\(pop)", hwSys(16, .semibold), 142, y + 12, col(90, 200, 250)) }
                hwText(bg, "\(r[2])°", nf, 192, y, dim)
                // çubuk: haftanın en soğuğundan en sıcağına, bu günün aralığı renkli
                c.setFillColor(UIColor(white: 0, alpha: 0.22).cgColor)
                c.addPath(UIBezierPath(roundedRect: CGRect(x: x0, y: y - 2.5, width: x1 - x0, height: 5), cornerRadius: 2.5).cgPath); c.fillPath()
                let a = px(r[2]), b = max(px(r[1]), a + 4)
                c.saveGState()
                c.addPath(UIBezierPath(roundedRect: CGRect(x: a, y: y - 2.5, width: b - a, height: 5), cornerRadius: 2.5).cgPath); c.clip()
                if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [hwTempColor(r[2]).cgColor, hwTempColor(r[1]).cgColor] as CFArray, locations: [0, 1]) {
                    c.drawLinearGradient(g, start: CGPoint(x: a, y: y), end: CGPoint(x: b, y: y), options: [])
                }
                c.restoreGState()
                // bugün: şu anki sıcaklığın yeri
                if k == 0, off < temps.count {
                    let nx = min(max(px(temps[off]), a), b)
                    c.setFillColor(UIColor.white.cgColor); c.fillEllipse(in: CGRect(x: nx - 4, y: y - 4, width: 8, height: 8))
                }
                hwText(bg, "\(r[1])°", nf, 374, y, white, align: Align.right)
            }
        }

        var L = Renderer.Layout(bg: bg)

        // saat (sol üst)
        let ck = clk(2, 25, 140, white, white)
        putClock(&L, ck, 34 - ck.dh / 2, x: 40)

        hwTop(&L, bg, s)

        hwTemp(&L, size: 86, cy: 129, centered: true)

        // hava durumu yazısı (canlı)
        if let demo = demo {
            hwText(bg, demo.text, hwSys(33, .semibold), CGFloat(CX), 187, white)   // deneme: yazı gökyüzüyle aynı, sabit
        } else {
            let ww = Renderer.wordSet(hwSys(33, .semibold), Weather.liveNames, white)
            let wi = Renderer.Item(5, ww.imgs, CX - ww.w / 2, 187 - ww.h / 2, type: Weather.typeIcon, sample: 11)
            wi.tag = "sabit_hava"
            L.items.append(wi)
        }

        // güncelleme saati: saatlik kartın sağ üstü
        updStamp(&L, x: W - 32, cy: 258, size: 21, color: dim, align: Align.right)
        return L
    }
}
