import UIKit

/// Tema galerisi, beşinci paket: akıllı saat tarzı kadranlar (modüler, aktivite halkaları, karışık rakamlar …). Design: Ali Kıyak
extension Gallery {
    static let extra4: [(String, String, Build)] = [
        ("Modüler", "Apple tarzı", { apModular($0) }),
        ("Aktivite", "Apple tarzı", { apActivity($0) }),
        ("Kaliforniya", "Apple tarzı", { apCalifornia($0) }),
        ("Yardımcı", "Apple tarzı", { apUtility($0) }),
        ("Dev sayılar", "Apple tarzı", { apNumerals($0) }),
        ("Harita", "Canlı hava", { mapFace($0) }),
    ]

    /// Tam tur seviye halkası (11 kademe), saat yönünde tepeden başlar
    static func fullRing(_ size: Int, _ lw: CGFloat, _ color: UIColor, _ track: UIColor) -> [Bitmap] {
        let r = CGFloat(size) / 2 - lw / 2 - 1
        let cen = CGPoint(x: CGFloat(size) / 2, y: CGFloat(size) / 2)
        return (0...10).map { i in
            let b = Bitmap(size, size)
            let c = b.ctx
            c.setLineWidth(lw); c.setLineCap(.round)
            c.setStrokeColor(track.cgColor); c.addEllipse(in: CGRect(x: cen.x - r, y: cen.y - r, width: r * 2, height: r * 2)); c.strokePath()
            if i > 0 {
                c.setStrokeColor(color.cgColor)
                let st = -CGFloat.pi / 2
                c.addArc(center: cen, radius: r, startAngle: st, endAngle: st + CGFloat(i) / 10 * 2 * .pi - (i == 10 ? 0 : 0.001), clockwise: false)
                c.strokePath()
            }
            return b
        }
    }

    static func numberItem(_ L: inout Renderer.Layout, _ size: CGFloat, _ color: UIColor, _ x: Int, _ y: Int, _ type: Int, _ sample: Int, _ align: Int, font: Int = 2) -> Int {
        let nd = Renderer.digitSet(Renderer.font(font, size), color, color)
        L.items.append(Renderer.Item(6, nd.imgs, x, y, type: type, align: align, dw: nd.w, dh: nd.h, sample: sample))
        return nd.h
    }

    // MARK: Modüler

    static func apModular(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let c = bg.ctx
        c.setFillColor(UIColor.black.cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        let acc = Renderer.ui(s)
        let card = CGRect(x: 14, y: 96, width: W - 28, height: 176)
        c.setFillColor(col(30, 30, 33).cgColor); c.addPath(UIBezierPath(roundedRect: card, cornerRadius: 24).cgPath); c.fillPath()
        text(bg, "HAVA DURUMU", 2, 15, acc, cx: card.minX + 72, cy: card.minY + 22)
        var L = Renderer.Layout(bg: bg)
        // sol üst tarih, sağ üst saat
        let wf = Renderer.font(2, 22)
        let dayW = Renderer.wordSet(wf, Renderer.days, acc)
        let t = Templates.now()
        L.items.append(Renderer.Item(5, dayW.imgs, 24, 34, type: DataType.weekday, sample: t.dow))
        _ = numberItem(&L, 24, .white, 24 + dayW.w + 8, 32, DataType.day, t.day, Align.left)
        let ck = clk(s.font, 60, 200, .white, .white)
        putClock(&L, ck, 22, x: W - 26 - (4 * ck.dw + ck.cw))
        // hava kartı
        liveIcon(&L, 84, Int(card.minX) + 22, Int(card.minY) + 46)
        liveTemp(&L, Renderer.digitSet(Renderer.font(2, 64), .white, .white), right: Int(card.minX) + 250, y: Int(card.minY) + 44, unitFont: Renderer.font(2, 28), color: .white, unitDY: 6)
        liveWords(&L, s, 22, cx: Int(card.minX) + 210, y: Int(card.maxY) - 42, col(200, 200, 210))
        // alt üç dairesel gösterge
        let comps: [(Bool, Int, Int, Int, UIColor, Int)] = [
            (s.steps, Templates.gaugeSteps, DataType.steps, 0, col(255, 70, 90), 6240),
            (s.battery, Templates.gaugeBattery, DataType.battery, 2, col(80, 220, 110), 85),
            (s.heart, Templates.gaugeHeart, DataType.heart, 1, col(90, 200, 255), 72)]
        let xs = [78, CX, W - 78]
        for (i, cp) in comps.enumerated() where cp.0 {
            let size = 118, cy = 372
            L.items.append(Renderer.Item(5, Templates.ring(size, cp.4, cp.4.withAlphaComponent(0.2)), xs[i] - size / 2, cy - size / 2, type: cp.1, sample: 7))
            L.items.append(Renderer.Item(4, [Renderer.icon(cp.3, 24, cp.4)], xs[i] - 12, cy - 34))
            _ = numberItem(&L, cp.2 == DataType.steps ? 18 : 22, .white, xs[i], cy - 2, cp.2, cp.5, Align.center)
        }
        return L
    }

    // MARK: Aktivite

    static func apActivity(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        var L = Renderer.Layout(bg: bg)
        let red = col(250, 40, 80), green = col(160, 255, 40), cyan = col(40, 220, 255)
        let cy = 196
        let rings: [(Int, Int, UIColor, Int)] = [(244, Templates.gaugeSteps, red, 7), (184, Templates.gaugeBattery, green, 8), (124, Templates.gaugeHeart, cyan, 6)]
        for r in rings {
            L.items.append(Renderer.Item(5, fullRing(r.0, 26, r.2, r.2.withAlphaComponent(0.22)), CX - r.0 / 2, cy - r.0 / 2, type: r.1, sample: r.3))
        }
        date(&L, s, 336, Renderer.ui(s), size: 22)
        let ck = clk(s.font, 84, W - 60, .white, .white)
        putClock(&L, ck, 366)
        // alt satır: adım, pil, nabız sayıları halka renkleriyle
        let y = H - 40
        L.items.append(Renderer.Item(4, [Renderer.icon(0, 18, red)], 40, y + 2))
        _ = numberItem(&L, 20, red, 62, y, DataType.steps, 6240, Align.left)
        L.items.append(Renderer.Item(4, [Renderer.icon(2, 18, green)], 178, y + 2))
        _ = numberItem(&L, 20, green, 200, y, DataType.battery, 85, Align.left)
        L.items.append(Renderer.Item(4, [Renderer.icon(1, 18, cyan)], 290, y + 2))
        _ = numberItem(&L, 20, cyan, 312, y, DataType.heart, 72, Align.left)
        return L
    }

    // MARK: Kaliforniya

    /// Ekran merkezinden açıyla çıkan ışının içteki dikdörtgene değdiği nokta
    static func rectPoint(_ deg: CGFloat, _ inset: CGRect) -> CGPoint {
        let (dx, dy) = ang(deg)
        let tx = dx == 0 ? CGFloat.greatestFiniteMagnitude : (dx > 0 ? inset.maxX - CGFloat(CX) : inset.minX - CGFloat(CX)) / dx
        let ty = dy == 0 ? CGFloat.greatestFiniteMagnitude : (dy > 0 ? inset.maxY - CGFloat(CY) : inset.minY - CGFloat(CY)) / dy
        let t = min(tx, ty)
        return CGPoint(x: CGFloat(CX) + dx * t, y: CGFloat(CY) + dy * t)
    }

    static func apCalifornia(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let c = bg.ctx
        c.setFillColor(UIColor.black.cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        let cream = col(245, 236, 215), acc = col(255, 150, 40)
        // dakika çizgileri ekran kenarı boyunca
        for i in 0..<60 {
            let deg = CGFloat(i) * 6
            let p1 = rectPoint(deg, CGRect(x: 8, y: 8, width: W - 16, height: H - 16))
            let p2 = rectPoint(deg, CGRect(x: 20, y: 20, width: W - 40, height: H - 40))
            c.setStrokeColor(UIColor(white: 1, alpha: i % 5 == 0 ? 0.8 : 0.35).cgColor); c.setLineWidth(i % 5 == 0 ? 3 : 1.5)
            c.move(to: p1); c.addLine(to: p2); c.strokePath()
        }
        let nums = ["XII", "1", "II", "3", "IIII", "5", "VI", "7", "VIII", "9", "X", "11"]
        for i in 0..<12 {
            let p = rectPoint(CGFloat(i) * 30, CGRect(x: 58, y: 58, width: W - 116, height: H - 116))
            text(bg, nums[i], 5, i % 3 == 0 ? 54 : 44, cream, cx: p.x, cy: p.y)
        }
        var L = Renderer.Layout(bg: bg)
        if s.date { Templates.date(&L, s, 2, CX, CY + 66, 20, center: true, dayColor: acc) }
        hands(&L, hour: sword(18, 110, 18, cream), hourLen: 110, minute: sword(14, 176, 22, cream), minuteLen: 176,
              second: needle(196, 34, acc, 2), secondLen: 196, cap: acc)
        return L
    }

    // MARK: Yardımcı

    static func apUtility(_ s: Design) -> Renderer.Layout {
        // ekranın tamamını kullanır: çizgiler ekran kenarında, rakamlar büyük
        let bg = black(), c = bg.ctx
        let acc = Renderer.ui(s)
        for i in 0..<60 {
            let big = i % 5 == 0
            let p1 = rectPoint(CGFloat(i) * 6, CGRect(x: 8, y: 8, width: W - 16, height: H - 16))
            let inset: CGFloat = big ? 30 : 20
            let p2 = rectPoint(CGFloat(i) * 6, CGRect(x: inset, y: inset, width: CGFloat(W) - inset * 2, height: CGFloat(H) - inset * 2))
            c.setStrokeColor(UIColor(white: 1, alpha: big ? 1 : 0.45).cgColor); c.setLineWidth(big ? 5 : 2); c.setLineCap(.round)
            c.move(to: p1); c.addLine(to: p2); c.strokePath()
        }
        for i in 1...12 {
            let p = rectPoint(CGFloat(i) * 30, CGRect(x: 66, y: 66, width: W - 132, height: H - 132))
            text(bg, "\(i)", 2, i % 3 == 0 ? 52 : 42, .white, cx: p.x, cy: p.y)
        }
        var L = Renderer.Layout(bg: bg)
        if s.date { Templates.date(&L, s, 2, CX, CY - 112, 28, center: true, dayColor: acc) }
        liveIcon(&L, 52, CX - 60, CY + 74)
        liveTemp(&L, Renderer.digitSet(Renderer.font(2, 36), .white, .white), right: CX + 36, y: CY + 82, unitFont: Renderer.font(2, 18), color: .white, unitDY: 3)
        // ibre ucu ekran genişliğini (merkezden 205) aşmasın: aşarsa saat kadranı çizemiyor
        hands(&L, hour: baton(18, 120, 16, .white), hourLen: 120, minute: baton(13, 184, 18, .white), minuteLen: 184,
              second: needle(194, 30, acc, 2.6), secondLen: 194, cap: acc)
        return L
    }

    // MARK: Dev sayılar

    static func apNumerals(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        var L = Renderer.Layout(bg: bg)
        let acc = Renderer.ui(s)
        let hc = clk(s.font, 200, 2000, acc, acc)
        let mc = clk(s.font, 200, 2000, .white, col(210, 210, 220))
        let t = Templates.now()
        let x0 = 26
        L.items.append(Renderer.Item(6, hc.hd, x0, 30, type: DataType.hour, dw: hc.dw, dh: hc.dh, sample: t.h, pad2: true))
        L.items.append(Renderer.Item(6, mc.md, x0, 30 + hc.dh + 8, type: DataType.minute, dw: mc.dw, dh: mc.dh, sample: t.m, pad2: true))
        // sağda tarih ve pil
        let rx = min(W - 70, x0 + 2 * hc.dw + 18)
        let wf = Renderer.font(2, 24)
        if s.date {
            let dayW = Renderer.wordSet(wf, Renderer.days, acc)
            L.items.append(Renderer.Item(5, dayW.imgs, rx, 52, type: DataType.weekday, sample: t.dow))
            _ = numberItem(&L, 34, .white, rx, 84, DataType.day, t.day, Align.left)
        }
        if s.battery {
            L.items.append(Renderer.Item(4, [Renderer.icon(2, 20, acc)], rx, H - 60))
            _ = numberItem(&L, 20, .white, rx + 24, H - 62, DataType.battery, 85, Align.left)
        }
        return L
    }
    // MARK: Harita (son bilinen konumun haritası; kadran her gönderildiğinde yenilenir)

    /// Haritayı (8-14 renge indirip) zemine tam ekran çizer; harita yoksa false
    static func mapInto(_ bg: Bitmap) -> Bool {
        guard let img = MapSnap.image() else { return false }
        let c = bg.ctx
            // yarım çözünürlükte çiz, renkleri azalt, iki kat büyüt: saatin çözebileceği kadar sade kalsın
            let hw = W, hh = H
            let small = Bitmap(hw, hh)
            small.draw(img, CGRect(x: 0, y: 0, width: hw, height: hh))
            var px = [UInt8](repeating: 0, count: hw * hh * 3)
            if let data = small.ctx.data {
                let row = small.ctx.bytesPerRow
                let p = data.bindMemory(to: UInt8.self, capacity: row * hh)
                // en sık görülen 8 rengi bul, her pikseli bunlardan en yakınına çevir (uzun düz alanlar = küçük dosya)
                var hist: [Int: Int] = [:]
                for y in 0..<hh { for x in 0..<hw {
                    let o = y * row + x * 4
                    let key = (Int(p[o]) >> 5) << 6 | (Int(p[o + 1]) >> 5) << 3 | (Int(p[o + 2]) >> 5)
                    hist[key, default: 0] += 1
                } }
                let pal = hist.sorted { $0.value > $1.value }  .prefix(14).map { k -> (Int, Int, Int) in
                    (((k.key >> 6) & 7) * 32 + 16, ((k.key >> 3) & 7) * 32 + 16, (k.key & 7) * 32 + 16)
                }
                for y in 0..<hh { for x in 0..<hw {
                    let o = y * row + x * 4
                    let b0 = Int(p[o]), g0 = Int(p[o + 1]), r0 = Int(p[o + 2])
                    var best = pal[0], bd = Int.max
                    for c in pal {
                        let d = (c.0 - b0) * (c.0 - b0) + (c.1 - g0) * (c.1 - g0) + (c.2 - r0) * (c.2 - r0)
                        if d < bd { bd = d; best = c }
                    }
                    let q = (y * hw + x) * 3
                    px[q] = UInt8(best.0); px[q + 1] = UInt8(best.1); px[q + 2] = UInt8(best.2)
                } }
            }
            if let data = c.data {
                let row = c.bytesPerRow
                let p = data.bindMemory(to: UInt8.self, capacity: row * H)
                for y in 0..<H { for x in 0..<W {
                    let sx = min(hw - 1, x), sy = min(hh - 1, y)
                    let o = y * row + x * 4, q = (sy * hw + sx) * 3
                    p[o] = px[q]; p[o + 1] = px[q + 1]; p[o + 2] = px[q + 2]; p[o + 3] = 255
                } }
            }
        return true
    }

    static func mapFace(_ s: Design, useMap: Bool = true, extras: Bool = true) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let c = bg.ctx
        if useMap, mapInto(bg) {
        } else {
            c.setFillColor(col(30, 34, 40).cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
            c.setStrokeColor(col(60, 66, 76).cgColor); c.setLineWidth(6)
            for k in 0..<6 { c.move(to: CGPoint(x: -40, y: 60 + k * 90)); c.addLine(to: CGPoint(x: W + 40, y: 20 + k * 80)); c.strokePath() }
            text(bg, "Harita için kadranı gönder", 2, 17, .white, cx: CGFloat(CX), cy: CGFloat(CY) + 60)
        }
        // harita yalnız ortadaki kartta: dışı düz siyah (dosya küçük kalsın)
        let card = CGRect(x: 14, y: 132, width: W - 28, height: 260)
        let outer = CGMutablePath()
        outer.addRect(CGRect(x: 0, y: 0, width: W, height: H))
        outer.addPath(UIBezierPath(roundedRect: card, cornerRadius: 30).cgPath)
        c.addPath(outer); c.setFillColor(UIColor.black.cgColor); c.fillPath(using: .evenOdd)
        c.setStrokeColor(UIColor(white: 1, alpha: 0.25).cgColor); c.setLineWidth(2)
        c.addPath(UIBezierPath(roundedRect: card, cornerRadius: 30).cgPath); c.strokePath()
        // konum noktası
        let blue = col(10, 132, 255)
        c.setFillColor(blue.withAlphaComponent(0.22).cgColor); c.fillEllipse(in: CGRect(x: CX - 34, y: CY - 34, width: 68, height: 68))
        c.setFillColor(UIColor.white.cgColor); c.fillEllipse(in: CGRect(x: CX - 13, y: CY - 13, width: 26, height: 26))
        c.setFillColor(blue.cgColor); c.fillEllipse(in: CGRect(x: CX - 9, y: CY - 9, width: 18, height: 18))
        let city = UserDefaults.standard.string(forKey: "xCity") ?? ""
        if !city.isEmpty { text(bg, city, 2, 16, UIColor(white: 1, alpha: 0.9), cx: CGFloat(CX), cy: CGFloat(CY) + 50) }
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, 76, W - 80, .white, col(230, 235, 245))
        putClock(&L, ck, 16)
        date(&L, s, 16 + ck.dh + 4, Renderer.ui(s), size: 22)
        guard extras else { return L }
        liveIcon(&L, 48, 30, 404)
        liveTemp(&L, Renderer.digitSet(Renderer.font(2, 32), .white, .white), right: 124, y: 410, unitFont: Renderer.font(2, 14), color: .white, unitDY: 2)
        // öğe sayısını düşük tut: altta yalnız pil ve bağlantı
        var t = s; t.date = false; t.steps = false; t.heart = false
        battery(&L, t, 250, 416)
        return L
    }
}
