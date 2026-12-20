import UIKit

/// Tema galerisi, on dördüncü paket: Apple tarzı modüler kadranlar (kendi çizimimiz). Design: Ali Kıyak
extension Gallery {
    static let extra13: [(String, String, Build)] = [
        ("Modüler sade", "Apple tarzı", { modSimple($0) }),
        ("İnfograf modüler", "Apple tarzı", { infoModular($0) }),
        ("Gün batımı modüler", "Apple tarzı", { sunModular($0) }),
    ]

    static let blueSky = col(90, 180, 255), redDay = col(255, 69, 58)

    /// "24° Açık": sıcaklık sağa dayalı (hane değişse de boşluk solda kalır), ardından ° ve canlı durum yazısı
    static func tempAndWords(_ L: inout Renderer.Layout, _ s: Design, x: Int, y: Int, size: CGFloat, color: UIColor = .white) {
        let nd = Renderer.digitSet(Renderer.font(2, size), color, color)
        let right = x + 2 * nd.w
        let n0 = L.items.count
        L.items.append(Renderer.Item(6, nd.imgs, right, y, type: Weather.typeTemp, align: Align.right, dw: nd.w, dh: nd.h, sample: 24))
        let deg = Renderer.textImage(Renderer.font(2, size), "°", color)
        L.items.append(Renderer.Item(4, [deg], right + 1, y))
        let words = Renderer.wordSet(Renderer.font(2, size), Weather.liveNames, color)
        L.items.append(Renderer.Item(5, words.imgs, right + deg.w + 10, y + (nd.h - words.h) / 2, type: Weather.typeIcon, sample: 11))
        for it in L.items[n0...] { it.tag = "sabit_hava" }   // sıcaklık, ° ve yazı tek parça
    }

    // MARK: Modüler sade: gün ve tarih solda, ince büyük saat, konum ve hava, altta üç simge

    static func modSimple(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        // konum satırı
        sym(bg, "location.fill", 26, blueSky, cx: 44, cy: 236)
        // alttaki üç simge
        let by: CGFloat = 420
        // nefes çiçeği
        for k in 0..<6 {
            let a = CGFloat(k) * .pi / 3
            c.setFillColor(col(90, 210, 190, 0.55).cgColor)
            c.fillEllipse(in: CGRect(x: 78 + cos(a) * 16 - 20, y: by + sin(a) * 16 - 20, width: 40, height: 40))
        }
        sym(bg, "book.fill", 46, .white, cx: CGFloat(W) / 2, cy: by)
        sym(bg, "heart", 52, redDay, cx: CGFloat(W) - 78, cy: by)
        var L = Renderer.Layout(bg: bg)
        if !LiveText.addCity(&L, 38, blueSky, x: 63, cy: 236, maxW: W - 63 - 8) { leftText(bg, e.city, 2, 38, blueSky, x: 66, cy: 236) }
        let dw = Renderer.wordSet(Renderer.font(2, 30), Renderer.days, redDay)
        L.items.append(Renderer.Item(5, dw.imgs, 34, 60, type: DataType.weekday, sample: Templates.now().dow))
        _ = numberItem(&L, 50, .white, 34, 96, DataType.day, Templates.now().day, Align.left, font: 2)
        let ck = clk(2, 118, W - 170, .white, .white)
        putClock(&L, ck, 58, x: W - 24 - (4 * ck.dw + ck.cw))
        tempAndWords(&L, s, x: 30, y: 266, size: 38)
        L.batSpot = (right: W / 2 + 30, y: 16)
        return L
    }

    // MARK: İnfograf modüler: dünya, büyük saat, hava satırı, 5 günlük tahmin, altta halkalar, pil ve nem göstergesi

    static func globe(_ b: Bitmap, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
        // küre: her piksel için enlem/boylam hesaplanır, kıtalar ve bulutlar gürültüden, ışık sol üstten
        let n = Int(r * 2) + 8
        let gb = Bitmap(n, n)
        let land = Themes.Fbm(34, 5, 71), cloud = Themes.Fbm(16, 4, 72)
        let R = Double(r), c0 = Double(n) / 2
        let L = (x: -0.55, y: -0.45, z: 0.70)
        Themes.paint(gb) { px, py in
            let dx = (px - c0) / R, dy = (py - c0) / R
            let d2 = dx * dx + dy * dy
            if d2 > 1 {
                let glow = max(0, 1 - (sqrt(d2) - 1) * 14)   // atmosfer halkası
                return [20 * glow, 60 * glow, 120 * glow]
            }
            let z = sqrt(1 - d2)
            let lon = atan2(dx, z) + 0.9, lat = asin(dy)
            let u = lon * 40, v = lat * 40
            let h = land.at(u, v)
            let cl = cloud.at(u * 1.7 + 50, v * 2.4)
            let light = max(0.12, dx * L.x + dy * L.y + z * L.z)
            var col: [Double]
            if h > 0.56 {
                let t = min(1, (h - 0.56) * 4)
                col = Themes.lerp([60, 120, 50], [150, 130, 80], t)          // yeşilden kahverengiye
                if abs(lat) > 1.15 { col = [235, 240, 245] }                     // kutuplar
            } else {
                col = Themes.lerp([8, 40, 110], [30, 90, 180], z)               // okyanus
            }
            if cl > 0.6 { col = Themes.lerp(col, [245, 248, 255], min(1, (cl - 0.6) * 3.5)) }
            col = col.map { $0 * light }
            let rim = pow(1 - z, 3) * 0.6                                         // kenarda mavi ışıltı
            return Themes.lerp(col, [90, 160, 255], rim)
        }
        b.draw(gb, Int(cx) - n / 2, Int(cy) - n / 2)
        let c = b.ctx
        c.setFillColor(col(60, 220, 110).cgColor); c.fillEllipse(in: CGRect(x: cx + r * 0.1 - 8, y: cy - 8, width: 16, height: 16))
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(2); c.strokeEllipse(in: CGRect(x: cx + r * 0.1 - 8, y: cy - 8, width: 16, height: 16))
    }

    static func infoModular(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        globe(bg, 88, 128, 66)
        // hava satırı
        sym(bg, "location.fill", 22, blueSky, cx: 34, cy: 228)
        if e.hasLoHi { leftText(bg, "Y:\(e.hi)° D:\(e.lo)°", 2, 28, .white, x: 140, cy: 228) }
        // 5 sütunlu tahmin
        let top: CGFloat = 252, colW = CGFloat(W - 40) / 5
        c.setStrokeColor(UIColor(white: 1, alpha: 0.35).cgColor); c.setLineWidth(1.5)
        for k in 0...5 { let x = 20 + colW * CGFloat(k); c.move(to: CGPoint(x: x, y: top)); c.addLine(to: CGPoint(x: x, y: top + 110)); c.strokePath() }
        text(bg, "ŞİMDİ", 2, 17, UIColor(white: 1, alpha: 0.85), cx: 20 + colW / 2, cy: top + 96)
        let dn = ["PZT", "SAL", "ÇAR", "PER", "CUM", "CMT", "PAZ"]
        for (k, f) in e.fc.prefix(4).enumerated() where f.count == 4 {
            let cx = 20 + colW * (CGFloat(k + 1) + 0.5)
            text(bg, "\(f[1])°", 2, 20, .white, cx: cx, cy: top + 16)
            let ic = Weather.icon(Weather.iconFor(f[0], true), 38)
            bg.draw(ic, Int(cx) - 19, Int(top) + 34)
            text(bg, dn[f[3] % 7], 2, 17, UIColor(white: 1, alpha: 0.85), cx: cx, cy: top + 96)
        }
        // altta: nem göstergesi (sağ), sabit çizilir
        let gc = CGPoint(x: CGFloat(W) - 74, y: 436), gr: CGFloat = 50
        c.setLineWidth(10); c.setLineCap(.round)
        let colors = [col(80, 220, 120), col(200, 220, 60), col(255, 200, 40), col(255, 150, 40)]
        for k in 0..<4 {
            let a0 = CGFloat.pi * 0.75 + CGFloat(k) * CGFloat.pi * 1.5 / 4, a1 = a0 + CGFloat.pi * 1.5 / 4
            c.setStrokeColor(colors[k].cgColor); c.addArc(center: gc, radius: gr, startAngle: a0, endAngle: a1, clockwise: false); c.strokePath()
        }
        if e.hum >= 0 {
            let a = CGFloat.pi * 0.75 + CGFloat(e.hum) / 100 * CGFloat.pi * 1.5
            c.setFillColor(UIColor.white.cgColor); c.fillEllipse(in: CGRect(x: gc.x + cos(a) * gr - 7, y: gc.y + sin(a) * gr - 7, width: 14, height: 14))
            text(bg, "\(e.hum)", 2, 34, .white, cx: gc.x, cy: gc.y - 4)
        }
        text(bg, "NEM", 2, 14, col(120, 220, 140), cx: gc.x, cy: gc.y + 32)
        // halkaların soluk izleri ayrı sabit resim: halkayla aynı grupta durur (sürükleyince birlikte gider),
        // gönderirken arka plana gömülür (öğe ve resim sayısına eklenmez)
        func track(_ size: Int, _ lw: CGFloat, _ color: UIColor) -> Bitmap {
            let b = Bitmap(size, size), r = CGFloat(size) / 2 - lw / 2 - 1
            b.ctx.setLineWidth(lw); b.ctx.setStrokeColor(color.cgColor)
            b.ctx.strokeEllipse(in: CGRect(x: CGFloat(size) / 2 - r, y: CGFloat(size) / 2 - r, width: r * 2, height: r * 2))
            return b
        }
        // sıcaklığın ° işareti de sabit (sıcaklık sağa yaslı, ° yeri değişmez): bir öğe az, "Hava güncellendi" sığar
        let ndw = Renderer.digitSet(Renderer.font(2, 32), blueSky, blueSky)
        bg.draw(Renderer.textImage(Renderer.font(2, 32), "°", blueSky), 57 + 2 * ndw.w, 228 - ndw.h / 2)
        var L = Renderer.Layout(bg: bg)
        // sağ üst: gün adı kırmızı + gün
        let dw = Renderer.wordSet(Renderer.font(2, 32), Renderer.days, redDay)
        L.items.append(Renderer.Item(5, dw.imgs, W - 120 - dw.w, 22, type: DataType.weekday, sample: Templates.now().dow))
        _ = numberItem(&L, 32, .white, W - 112, 22, DataType.day, Templates.now().day, Align.left)
        let ck = clk(2, 112, W - 190, .white, .white)
        putClock(&L, ck, 68, x: W - 22 - (4 * ck.dw + ck.cw))
        // hava satırı: canlı sıcaklık
        let nd = Renderer.digitSet(Renderer.font(2, 32), blueSky, blueSky)
        let t0 = L.items.count
        L.items.append(Renderer.Item(6, nd.imgs, 56 + 2 * nd.w, 228 - nd.h / 2, type: Weather.typeTemp, align: Align.right, dw: nd.w, dh: nd.h, sample: 24))
        for it in L.items[t0...] { it.tag = "sabit_hava" }
        // tahminin ilk sütunu: şimdi (canlı simge ve sıcaklık)
        let s0 = L.items.count
        liveIcon(&L, 38, 20 + Int(colW / 2) - 19, Int(top) + 34)
        for it in L.items[s0...] { it.tag = "sabit_simdi" }
        // altta: aktivite halkaları (sol), pil halkası (orta)
        let n0 = L.items.count
        for r in [(110, col(255, 40, 90)), (82, col(150, 255, 0)), (54, col(0, 220, 255))] {
            L.items.append(Renderer.Item(4, [track(r.0, 11, r.1.withAlphaComponent(0.32))], 74 - r.0 / 2, 436 - r.0 / 2))
        }
        for r in [(110, Templates.gaugeSteps, col(255, 40, 90), 7), (82, Templates.gaugeBattery, col(150, 255, 0), 8), (54, Templates.gaugeHeart, col(0, 220, 255), 6)] as [(Int, Int, UIColor, Int)] {
            L.items.append(Renderer.Item(5, fullRing(r.0, 11, r.2, .clear), 74 - r.0 / 2, 436 - r.0 / 2, type: r.1, sample: r.3))
        }
        for it in L.items[n0...] { it.tag = "sabit_halka" }
        let n1 = L.items.count
        L.items.append(Renderer.Item(4, [track(104, 8, UIColor(white: 1, alpha: 0.18))], CX - 52, 436 - 52))
        L.items.append(Renderer.Item(5, fullRing(104, 8, col(60, 220, 110), .clear), CX - 52, 436 - 52, type: Templates.gaugeBattery, sample: 8))
        _ = numberItem(&L, 32, .white, CX, 436, DataType.battery, 85, Align.center)   // gün rakamlarıyla aynı resimler
        for it in L.items[n1...] { it.tag = "sabit_pil" }
        L.wxTimeY = 198
        return L
    }

    // MARK: Gün batımı modüler: dünya ve büyük saat, ortada gün batımına kalan süre ve güneş yayı, altta üç kadranlı gösterge

    static func sunModular(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        globe(bg, 88, 128, 66)
        let gold = col(214, 190, 150), orange = col(255, 160, 60)
        // orta bölüm: sağda koyu mavi ışıltı ve güneş yayı
        let glowC = CGPoint(x: CGFloat(W) - 70, y: 300)
        let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [col(20, 50, 110).cgColor, UIColor.black.cgColor] as CFArray, locations: [0, 1])!
        c.drawRadialGradient(g, startCenter: glowC, startRadius: 0, endCenter: glowC, endRadius: 150, options: [])
        let p0 = CGPoint(x: 236, y: 360), p1 = CGPoint(x: CGFloat(W) - 8, y: 236), cp = CGPoint(x: 280, y: 250)
        func bez(_ t: CGFloat) -> CGPoint {
            let a = (1 - t) * (1 - t), b = 2 * (1 - t) * t, d = t * t
            return CGPoint(x: a * p0.x + b * cp.x + d * p1.x, y: a * p0.y + b * cp.y + d * p1.y)
        }
        c.setLineCap(.round); c.setLineWidth(9)
        let steps = 40
        for i in 0..<steps {
            let t0 = CGFloat(i) / CGFloat(steps), t1 = CGFloat(i + 1) / CGFloat(steps)
            let k = t0
            let colr = UIColor(red: (255 - 155 * k) / 255, green: (150 + 40 * k) / 255, blue: (50 + 200 * k) / 255, alpha: 1 - 0.6 * max(0, k - 0.7) / 0.3)
            c.setStrokeColor(colr.cgColor)
            c.move(to: bez(t0)); c.addLine(to: bez(t1)); c.strokePath()
        }
        // güneş: gün içindeki yerine göre yayın üstünde
        let sp = bez(max(0.04, min(0.96, e.sunFrac)))
        let sun = CGPoint(x: sp.x - 8, y: sp.y - 34)
        c.setFillColor(col(255, 214, 60).cgColor); c.fillEllipse(in: CGRect(x: sun.x - 11, y: sun.y - 11, width: 22, height: 22))
        c.setStrokeColor(col(255, 214, 60).cgColor); c.setLineWidth(2.5)
        for k in 0..<8 {
            let a = CGFloat(k) * .pi / 4
            c.move(to: CGPoint(x: sun.x + cos(a) * 16, y: sun.y + sin(a) * 16)); c.addLine(to: CGPoint(x: sun.x + cos(a) * 21, y: sun.y + sin(a) * 21)); c.strokePath()
        }
        // sol: gün batımı / doğumu ve kalan süre (gönderildiği ana göre; kadran birkaç saatte bir yenilenir)
        leftText(bg, e.nextIsSet ? "Gün batımı" : "Gün doğumu", 2, 32, gold, x: 24, cy: 244)
        var left = ""
        let p = e.nextTime.split(separator: ":")
        if p.count == 2, let h = Int(p[0]), let m = Int(p[1]) {
            let cal = Calendar.current, now = Date()
            var mins = h * 60 + m - (cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now))
            if mins < 0 { mins += 1440 }
            left = mins >= 60 ? "\(mins / 60) sa \(mins % 60) dk sonra" : "\(mins) dk sonra"
        }
        if !left.isEmpty { leftText(bg, left, 2, 23, .white, x: 24, cy: 280) }
        sym(bg, e.nextIsSet ? "sunset.fill" : "sunrise.fill", 22, .white, cx: 38, cy: 314)
        leftText(bg, e.nextTime, 2, 23, .white, x: 58, cy: 314)
        // yağış olasılığı ve nem
        var x: CGFloat = 24
        if e.pop >= 0 {
            sym(bg, "cloud.rain.fill", 20, blueSky, cx: x + 12, cy: 356); leftText(bg, "%\(e.pop)", 2, 22, .white, x: x + 30, cy: 356); x += 100
        }
        if e.hum >= 0 { sym(bg, "humidity.fill", 20, blueSky, cx: x + 12, cy: 356); leftText(bg, "%\(e.hum)", 2, 22, .white, x: x + 30, cy: 356) }
        // alt: üç kadran (çentikli daire)
        let cy: CGFloat = 440, r: CGFloat = 52
        let cxs: [CGFloat] = [76, CGFloat(CX), CGFloat(W) - 76]
        for (i, cx) in cxs.enumerated() {
            if i == 1 {
                c.setFillColor(col(28, 28, 30).cgColor); c.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
            }
            for k in 0..<(i == 1 ? 72 : 24) {
                let n = i == 1 ? 72 : 24
                let a = CGFloat(k) * 2 * .pi / CGFloat(n)
                let major = k % (n / 4) == 0
                let r0 = r - (major ? 12 : 5)
                c.setStrokeColor(UIColor(white: 1, alpha: major ? 0.8 : 0.4).cgColor); c.setLineWidth(major ? 2.5 : 1.4)
                c.move(to: CGPoint(x: cx + cos(a) * r0, y: cy + sin(a) * r0)); c.addLine(to: CGPoint(x: cx + cos(a) * r, y: cy + sin(a) * r)); c.strokePath()
            }
        }
        text(bg, "HAVA", 2, 18, UIColor(white: 1, alpha: 0.75), cx: cxs[0], cy: cy + 22)
        text(bg, "PİL", 2, 18, UIColor(white: 1, alpha: 0.75), cx: cxs[1], cy: cy + 22)
        text(bg, "NABIZ", 2, 18, UIColor(white: 1, alpha: 0.75), cx: cxs[2], cy: cy + 22)
        c.setFillColor(col(255, 69, 58).cgColor)
        c.fillEllipse(in: CGRect(x: cxs[0] - r - 6, y: cy - 6, width: 12, height: 12))
        c.fillEllipse(in: CGRect(x: cxs[2] + r - 6, y: cy - 6, width: 12, height: 12))
        var L = Renderer.Layout(bg: bg)
        // sağ üst: gün adı kırmızı + gün
        let dw = Renderer.wordSet(Renderer.font(2, 32), Renderer.days, redDay)
        L.items.append(Renderer.Item(5, dw.imgs, W - 120 - dw.w, 22, type: DataType.weekday, sample: Templates.now().dow))
        _ = numberItem(&L, 32, .white, W - 112, 22, DataType.day, Templates.now().day, Align.left)
        let ck = clk(2, 112, W - 190, .white, .white)
        putClock(&L, ck, 68, x: W - 22 - (4 * ck.dw + ck.cw))
        // alt göstergelerin sayıları: aynı yazı ve renk, resimler ortak (sıcaklık, pil, nabız)
        let nd = Renderer.digitSet(Renderer.font(2, 30), orange, orange)
        let minus = Bitmap(nd.w, nd.h)
        minus.ctx.setFillColor(orange.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(nd.w) * 0.18, y: CGFloat(nd.h) * 0.46, width: CGFloat(nd.w) * 0.64, height: CGFloat(nd.h) * 0.09))
        let top = Int(cy) - 12 - nd.h / 2
        let n0 = L.items.count
        let t = Renderer.Item(6, nd.imgs, Int(cxs[0]), top, type: Weather.typeTemp, align: Align.center, dw: nd.w, dh: nd.h, sample: 1)
        t.minus = minus
        L.items.append(t)
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        let n1 = L.items.count
        L.items.append(Renderer.Item(6, nd.imgs, Int(cxs[1]), top, type: DataType.battery, align: Align.center, dw: nd.w, dh: nd.h, sample: 85))
        for it in L.items[n1...] { it.tag = "sabit_pil" }
        L.items.append(Renderer.Item(6, nd.imgs, Int(cxs[2]), top, type: DataType.heart, align: Align.center, dw: nd.w, dh: nd.h, sample: 72))
        L.wxTimeY = 196
        L.wxTimeSmall = true
        return L
    }
}
