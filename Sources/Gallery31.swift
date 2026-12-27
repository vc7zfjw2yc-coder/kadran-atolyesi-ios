import UIKit

/// Tema galerisi, otuz birinci paket: "Yeni Apple tarzı 6" bölümü. Kullanıcının gönderdiği iki İnfograf Modüler fotoğrafı
/// birebir düzenle (yazı SF). Design: Ali Kıyak
extension Gallery {
    static let catNewApple6 = "Yeni Apple tarzı 6"

    static let extra31: [(String, String, Build)] = [
        ("İnfograf saatlik hava", catNewApple6, { nfHourly($0) }),
        ("İnfograf gün özeti", catNewApple6, { nfDaySummary($0) }),
    ]
    static let extra31Names = extra31.map { $0.0 }

    /// Sol üstteki dünya: gerçek fotoğraf (NASA, Apollo 17 "Mavi Bilye", kamu malı). İnmemişse çizim kullanılır.
    static func earth(_ b: Bitmap, cx: CGFloat, cy: CGFloat, r: CGFloat) {
        if let img = EarthPhoto.cached {
            let c = b.ctx
            c.saveGState()
            c.addEllipse(in: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r)); c.clip()
            let s = r * 2 * 1.06   // fotoğrafın kenarındaki siyah payı kesmek için biraz büyük
            b.draw(img, CGRect(x: cx - s / 2, y: cy - s / 2, width: s, height: s))
            c.restoreGState()
            return
        }
        EarthPhoto.fetch()
        let c = b.ctx
        c.setFillColor(col(76, 160, 70).cgColor)
        c.fillEllipse(in: CGRect(x: cx - r + 2, y: cy - r + 2, width: 2 * r - 4, height: 2 * r - 4))
        symAny(b, ["globe.europe.africa.fill", "globe"], r * 1.62, col(28, 92, 200), cx: cx, cy: cy)
        c.saveGState()
        c.addEllipse(in: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r)); c.clip()
        let cs = CGColorSpaceCreateDeviceRGB()
        if let g = CGGradient(colorsSpace: cs, colors: [UIColor(white: 1, alpha: 0.28).cgColor, UIColor(white: 0, alpha: 0.0).cgColor, UIColor(white: 0, alpha: 0.45).cgColor] as CFArray, locations: [0, 0.5, 1]) {
            c.drawRadialGradient(g, startCenter: CGPoint(x: cx - r * 0.4, y: cy - r * 0.4), startRadius: 0, endCenter: CGPoint(x: cx, y: cy), endRadius: r * 1.05, options: [])
        }
        c.restoreGState()
    }

    /// Dünya fotoğrafı: bir kez internetten indirilir, telefonda saklanır
    enum EarthPhoto {
        static let url = URL(string: "https://upload.wikimedia.org/wikipedia/commons/thumb/9/97/The_Earth_seen_from_Apollo_17.jpg/500px-The_Earth_seen_from_Apollo_17.jpg")!
        static var file: URL { FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("earth.jpg") }
        private static var memo: CGImage?
        private static var busy = false
        /// Fotoğraf bir kez tam açılır: sonradan açılınca ilk çizim birkaç piksel farklı çıkıyor, kadran değişmiş sanılıyordu
        private static func solid(_ im: CGImage) -> CGImage {
            let b = Bitmap(im.width, im.height)
            b.draw(im, CGRect(x: 0, y: 0, width: im.width, height: im.height))
            return b.cgImage
        }
        static var cached: CGImage? {
            if let m = memo { return m }
            // önce uygulamanın içine derlemede konan fotoğraf
            if let p = Bundle.main.url(forResource: "earth", withExtension: "jpg"),
               let d = try? Data(contentsOf: p), let im = UIImage(data: d)?.cgImage { memo = solid(im); return memo }
            guard let d = try? Data(contentsOf: file), let im = UIImage(data: d)?.cgImage else { return nil }
            memo = solid(im)
            return memo
        }
        static func fetch() {
            guard cached == nil, !busy else { return }
            busy = true
            var req = URLRequest(url: url)
            req.setValue("KadranAtolyesi/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
            URLSession.shared.dataTask(with: req) { data, _, _ in
                defer { busy = false }
                guard let data, UIImage(data: data) != nil else { return }
                try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
                try? data.write(to: file)
            }.resume()
        }
    }

    /// Alt yuvarlak gösterge: koyu daire, açık alt kısımlı renk geçişli yay (sabit)
    static func gradientGauge(_ b: Bitmap, cx: CGFloat, cy: CGFloat, r: CGFloat, colors: [UIColor]) {
        let c = b.ctx
        c.setFillColor(aTile.cgColor); c.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
        let a0 = CGFloat.pi * 0.75, sweep = CGFloat.pi * 1.5, n = 48
        c.setLineWidth(6); c.setLineCap(.round)
        for i in 0..<n {
            let t = CGFloat(i) / CGFloat(n - 1)
            let seg = t * CGFloat(colors.count - 1), k = min(Int(seg), colors.count - 2), u = seg - CGFloat(k)
            var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a: CGFloat = 0
            colors[k].getRed(&r1, green: &g1, blue: &b1, alpha: &a); colors[k + 1].getRed(&r2, green: &g2, blue: &b2, alpha: &a)
            c.setStrokeColor(UIColor(red: r1 + (r2 - r1) * u, green: g1 + (g2 - g1) * u, blue: b1 + (b2 - b1) * u, alpha: 1).cgColor)
            c.addArc(center: CGPoint(x: cx, y: cy), radius: r - 8, startAngle: a0 + sweep * CGFloat(i) / CGFloat(n), endAngle: a0 + sweep * CGFloat(i + 1) / CGFloat(n), clockwise: false)
            c.strokePath()
        }
    }

    /// Sağ üst: kırmızı "CMT 20" (sağa dayalı) ve altında büyük saat (sağa dayalı)
    static func infoTopRight(_ L: inout Renderer.Layout, right: Int, dayCy: Int, clockTop: Int, clockH: Int) {
        let f = Renderer.font(2, 26), t = Templates.now()
        let nd = Renderer.digitSet(f, aRed, aRed)
        L.items.append(Renderer.Item(6, nd.imgs, right, dayCy - nd.h / 2, type: DataType.day, align: Align.right, dw: nd.w, dh: nd.h, sample: t.day))
        let dw = sideWords(f, Renderer.days, aRed, left: false)
        L.items.append(Renderer.Item(5, dw.imgs, right - 2 * nd.w - 8 - dw.w, dayCy - dw.h / 2, type: DataType.weekday, sample: t.dow))
        let ck = clk(2, clockH, 212, .white, .white)
        putClock(&L, ck, clockTop, x: right - (4 * ck.dw + ck.cw))
    }

    // MARK: Fotoğraf 1 · İnfograf saatlik hava

    static func nfHourly(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        earth(bg, cx: 62, cy: 122, r: 40)
        c.setFillColor(col(48, 209, 160).cgColor); c.fillEllipse(in: CGRect(x: 104, y: 118, width: 9, height: 9))
        let e = wxExtra()
        if e.hasLoHi { leftText(bg, "Y:\(e.hi)° D:\(e.lo)°", 2, 24, .white, x: 102, cy: 207) }
        // saatlik sütunlar (gönderildiği andaki tahmin)
        let hrs = hourlyRain(5)
        let colW: CGFloat = 62, x0: CGFloat = 40
        for (k, h) in hrs.enumerated() {
            let lx = x0 + colW * CGFloat(k)
            c.setStrokeColor(UIColor(white: 1, alpha: 0.25).cgColor); c.setLineWidth(1.5)
            c.move(to: CGPoint(x: lx + colW, y: 232)); c.addLine(to: CGPoint(x: lx + colW, y: 334)); c.strokePath()
            let cx = lx + colW / 2
            text(bg, "%\(h.1)", 2, 15, aCyan, cx: cx, cy: 242)
            bg.draw(Weather.icon(h.2, 38), Int(cx) - 19, 260)
            text(bg, h.0 == "ŞİMDİ" ? "ŞİMDİ" : String(h.0.prefix(2)), 2, 16, .white, cx: cx, cy: 320)
        }
        // alt orta: nabız kadranı (pusula yerine)
        let mc = CGPoint(x: 216, y: 386), mr: CGFloat = 42
        c.setFillColor(aTile.cgColor); c.fillEllipse(in: CGRect(x: mc.x - mr, y: mc.y - mr, width: 2 * mr, height: 2 * mr))
        c.setStrokeColor(UIColor(white: 1, alpha: 0.5).cgColor); c.setLineWidth(1.5)
        for i in 0..<24 {
            let (dx, dy) = ang(CGFloat(i) * 15)
            let l: CGFloat = i % 6 == 0 ? 7 : 4
            c.move(to: CGPoint(x: mc.x + dx * (mr - 4), y: mc.y + dy * (mr - 4))); c.addLine(to: CGPoint(x: mc.x + dx * (mr - 4 - l), y: mc.y + dy * (mr - 4 - l))); c.strokePath()
        }
        sym(bg, "heart.fill", 13, aRed, cx: mc.x, cy: mc.y + 20)
        // alt sağ: sıcaklık göstergesi
        let rc = CGPoint(x: 326, y: 376)
        gradientGauge(bg, cx: rc.x, cy: rc.y, r: 42, colors: [col(10, 132, 255), col(48, 209, 88), col(255, 214, 10), col(255, 159, 10)])
        if e.hasLoHi {
            text(bg, "\(e.lo)", 2, 16, aGreen, cx: rc.x - 20, cy: rc.y + 32)
            text(bg, "\(e.hi)", 2, 16, aOrange, cx: rc.x + 20, cy: rc.y + 32)
        }
        var L = Renderer.Layout(bg: bg)
        infoTopRight(&L, right: 352, dayCy: 60, clockTop: 88, clockH: 68)
        liveTemp(&L, 24, aCyan, x: 40, y: 207, align: Align.left)
        updStamp(&L, x: 372, cy: 207, size: 18, color: aGray, align: Align.right)
        // aktivite halkaları
        let rings: [(Int, UIColor, Int)] = [(42, col(250, 17, 79), Templates.gaugeSteps), (32, col(166, 255, 0), Templates.gaugeHeart), (22, col(0, 216, 255), Templates.gaugeBattery)]
        for rg in rings {
            let d = 2 * rg.0 + 7 + 2
            let it = Renderer.Item(5, fullRing(d, 7, rg.1, rg.1.withAlphaComponent(0.25)), 105 - d / 2, 388 - d / 2, type: rg.2, sample: 7)
            it.tag = "halka"
            L.items.append(it)
        }
        aNum(&L, DataType.heart, size: 20, color: .white, x: Int(mc.x), cy: Int(mc.y) - 4, align: Align.center)
        liveTemp(&L, 20, .white, x: Int(rc.x), y: Int(rc.y) - 4, align: Align.center)
        return L
    }

    // MARK: Fotoğraf 2 · İnfograf gün özeti

    static func nfDaySummary(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        earth(bg, cx: 84, cy: 137, r: 42)
        // alt sol: nabız (renk geçişli yay)
        gradientGauge(bg, cx: 113, cy: 379, r: 44, colors: [col(48, 209, 88), col(255, 214, 10), col(255, 55, 95), col(191, 90, 242)])
        // alt orta: çentikli kadran (dünya saati yerine adım)
        let mc = CGPoint(x: 229, y: 370), mr: CGFloat = 44
        c.setFillColor(aTile.cgColor); c.fillEllipse(in: CGRect(x: mc.x - mr, y: mc.y - mr, width: 2 * mr, height: 2 * mr))
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(2); c.setLineCap(.round)
        for i in 0..<12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            c.move(to: CGPoint(x: mc.x + dx * (mr - 5), y: mc.y + dy * (mr - 5))); c.addLine(to: CGPoint(x: mc.x + dx * (mr - 11), y: mc.y + dy * (mr - 11))); c.strokePath()
        }
        text(bg, "ADIM", 2, 13, aCyan, cx: mc.x, cy: mc.y + 18)
        // alt sağ: sıcaklık (renk geçişli yay ve güneş)
        let rc = CGPoint(x: 339, y: 375)
        gradientGauge(bg, cx: rc.x, cy: rc.y, r: 44, colors: [col(48, 209, 88), col(255, 214, 10), col(255, 55, 95), col(191, 90, 242)])
        sym(bg, "sun.max.fill", 15, .white, cx: rc.x, cy: rc.y + 24)
        var L = Renderer.Layout(bg: bg)
        infoTopRight(&L, right: 349, dayCy: 61, clockTop: 92, clockH: 66)
        // orta: "PAZ, 20 ARA" / semt / hava durumu
        let f = Renderer.font(2, 27), t = Templates.now()
        let dw = sideWords(f, Renderer.days.map { $0 + "," }, .white, left: true)
        let nd = Renderer.digitSet(f, .white, .white)
        L.items.append(Renderer.Item(5, dw.imgs, 58, 220 - dw.h / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, nd.imgs, 58 + dw.w + 8, 220 - nd.h / 2, type: DataType.day, align: Align.left, dw: nd.w, dh: nd.h, sample: t.day))
        let mw = sideWords(f, ["OCA", "ŞUB", "MAR", "NİS", "MAY", "HAZ", "TEM", "AĞU", "EYL", "EKİ", "KAS", "ARA"], .white, left: true)
        L.items.append(Renderer.Item(5, mw.imgs, 58 + dw.w + 8 + 2 * nd.w + 10, 220 - mw.h / 2, type: DataType.month, sample: t.month))
        // güncelleme saati tarih satırının sağında (semt satırında canlı semt yazısıyla saatte görünmüyordu)
        updStamp(&L, x: 372, cy: 220, size: 18, color: aGray, align: Align.right)
        cityLive(&L, bg, size: 27, color: .white, x: 58, cy: 253, align: Align.left, maxW: 260)
        wxWords(&L, x: 58, cy: 289, size: 27, color: col(100, 170, 255), align: Align.left)
        aNum(&L, DataType.heart, size: 22, color: .white, x: 113, cy: 377, align: Align.center)
        aNum(&L, DataType.steps, size: 17, color: .white, x: Int(mc.x), cy: Int(mc.y) - 6, align: Align.center, sample: 6248)
        let td = Renderer.digitSet(Renderer.font(2, 20), .white, .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.2, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.6, height: max(2, CGFloat(td.h) * 0.09)))
        let tt = Renderer.Item(6, td.imgs, Int(rc.x), Int(rc.y) - 6 - td.h / 2, type: Weather.typeTemp, align: Align.center, dw: td.w, dh: td.h, sample: 4)
        tt.minus = minus; tt.tag = "sabit_hava"
        L.items.append(tt)
        text(bg, "°", 2, 16, .white, cx: rc.x + CGFloat(td.w) + 5, cy: rc.y - 12)
        return L
    }
}
