import UIKit

/// Tema galerisi, on sekizinci paket: kullanıcının gönderdiği üç hava kadranının yerleşimiyle, Türkçe ve °C.
/// Saatlik tahmin, nem, rüzgâr, en yüksek/en düşük kadran gönderilirken çizilir (30 dakikada bir yenilenir). Design: Ali Kıyak
extension Gallery {
    static let extra18: [(String, String, Build)] = [
        ("Analog ve saatlik yağış", "Apple tarzı", { analogHourlyRain($0) }),
        ("Büyük saat ve güneş", "Apple tarzı", { bigTimeSun($0) }),
        ("Hava kartı ve değerler", "Apple tarzı", { weatherCardStats($0) }),
    ]

    /// Önümüzdeki saatler: (saat etiketi, yağış %, simge no). İlk satır "ŞİMDİ".
    static func hourlyRain(_ n: Int) -> [(String, Int, Int)] {
        let d = UserDefaults.standard
        let codes = d.array(forKey: "hCodes") as? [Int] ?? []
        let pops = d.array(forKey: "hPop") as? [Int] ?? []
        let days = d.array(forKey: "hDay") as? [Int] ?? []
        let cal = Calendar.current
        var base = cal.date(bySettingHour: d.integer(forKey: "hStart"), minute: 0, second: 0, of: Date()) ?? Date()
        if base > Date().addingTimeInterval(3600) { base = cal.date(byAdding: .day, value: -1, to: base)! }
        let first = max(0, Int(Date().timeIntervalSince(base) / 3600))
        var out: [(String, Int, Int)] = []
        for k in 0..<n {
            let i = first + k
            let code = i < codes.count ? codes[i] : -1
            let pop = i < pops.count ? pops[i] : 0
            let day = i < days.count ? days[i] == 1 : true
            let h = (cal.component(.hour, from: base) + i) % 24
            out.append((k == 0 ? "ŞİMDİ" : String(format: "%02d:00", h), pop, code < 0 ? 2 : Weather.iconFor(code, day)))
        }
        return out
    }

    /// Şu anki havanın simge numarası ve Türkçe adı
    static func nowWeather() -> (icon: Int, name: String) {
        let e = wxExtra()
        let i = Weather.iconFor(e.code, e.day)
        return (i, Weather.names[min(i, Weather.names.count - 1)])
    }

    // MARK: Analog ve saatlik yağış: sağ üstte analog saat, solda pil ve tarih daireleri,
    // altta "%60 YAĞIŞ İHTİMALİ" ve beş saatlik yağış sütunları

    static func analogHourlyRain(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let red = col(255, 69, 58), blue = col(100, 170, 240), disc = col(38, 38, 40)
        let hc = CGPoint(x: 262, y: 158), R: CGFloat = 132
        // kadran zemini ve çentikler
        c.setFillColor(col(28, 28, 30).cgColor)
        c.fillEllipse(in: CGRect(x: hc.x - R, y: hc.y - R, width: 2 * R, height: 2 * R))
        c.setLineCap(.round)
        for i in 0..<60 {
            let (dx, dy) = ang(CGFloat(i) * 6)
            let big = i % 5 == 0
            let r0 = R - (big ? 26 : 12), r1 = R - 6
            c.setStrokeColor((big ? UIColor.white : UIColor(white: 0.5, alpha: 1)).cgColor)
            c.setLineWidth(big ? 5 : 2)
            c.move(to: CGPoint(x: hc.x + dx * r0, y: hc.y + dy * r0)); c.addLine(to: CGPoint(x: hc.x + dx * r1, y: hc.y + dy * r1)); c.strokePath()
        }
        // sol daireler
        let c1 = CGPoint(x: 66, y: 78), c2 = CGPoint(x: 66, y: 204), cr: CGFloat = 52
        for p in [c1, c2] { c.setFillColor(disc.cgColor); c.fillEllipse(in: CGRect(x: p.x - cr, y: p.y - cr, width: 2 * cr, height: 2 * cr)) }
        // yağış başlığı ve saatlik sütunlar
        let hrs = hourlyRain(5)
        let p0 = hrs.first?.1 ?? 0
        let head = "%\(p0)"
        let hf = Renderer.font(2, 27)
        let hw = Renderer.advance(hf, head)
        leftText(bg, head, 2, 27, blue, x: 20, cy: 334)
        leftText(bg, "YAĞIŞ İHTİMALİ", 2, 27, .white, x: 26 + hw, cy: 334)
        let colW = (CGFloat(W) - 30) / 5
        for (k, h) in hrs.enumerated() {
            let x0 = 15 + colW * CGFloat(k)
            c.setStrokeColor(UIColor(white: 1, alpha: 0.22).cgColor); c.setLineWidth(1.5)
            c.move(to: CGPoint(x: x0, y: 362)); c.addLine(to: CGPoint(x: x0, y: 482)); c.strokePath()
            if k == 4 { c.move(to: CGPoint(x: x0 + colW, y: 362)); c.addLine(to: CGPoint(x: x0 + colW, y: 482)); c.strokePath() }
            let cx = x0 + colW / 2
            text(bg, "%\(h.1)", 2, 20, UIColor(white: 1, alpha: 0.85), cx: cx, cy: 380)
            bg.draw(Weather.icon(h.2, 48), cx - 24, 400)
            text(bg, h.0, 2, h.0 == "ŞİMDİ" ? 18 : 19, UIColor(white: 1, alpha: 0.85), cx: cx, cy: 470)
        }

        var L = Renderer.Layout(bg: bg)
        let nd = Renderer.digitSet(Renderer.font(2, 46), .white, .white)
        // üst daire: pil (simge ve yüzde)
        let sd = Renderer.digitSet(Renderer.font(2, 26), .white, .white)
        let k0 = L.items.count
        L.items.append(Renderer.Item(4, [Renderer.icon(2, 28, col(90, 220, 120))], Int(c1.x) - 14, Int(c1.y) - 36))
        let pct = Renderer.textImage(Renderer.font(2, 17), "%", .white)
        let bx = Int(c1.x) - (2 * sd.w + pct.w) / 2
        L.items.append(Renderer.Item(6, sd.imgs, bx + 2 * sd.w, Int(c1.y) + 12 - sd.h / 2, type: DataType.battery, align: Align.right, dw: sd.w, dh: sd.h, sample: 100))
        L.items.append(Renderer.Item(4, [pct], bx + 2 * sd.w + 1, Int(c1.y) + 14 - pct.h / 2))
        for it in L.items[k0...] { it.tag = "sabit_pil" }
        // alt daire: kırmızı gün adı ve büyük gün
        let days = sideWords(Renderer.font(2, 20), ["PZT", "SAL", "ÇAR", "PER", "CUM", "CMT", "PAZ"], red, left: true)
        let t = Templates.now()
        let dWidth = Int(Renderer.advance(Renderer.font(2, 20), ["PZT", "SAL", "ÇAR", "PER", "CUM", "CMT", "PAZ"][t.dow]))
        L.items.append(Renderer.Item(5, days.imgs, Int(c2.x) - dWidth / 2 - 2, Int(c2.y) - 28 - days.h / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, nd.imgs, Int(c2.x), Int(c2.y) + 12 - nd.h / 2, type: DataType.day, align: Align.center, dw: nd.w, dh: nd.h, sample: t.day))
        // ibreler: beyaz akrep ve yelkovan, ince kırmızı saniye
        let cal = Calendar.current, dnow = Date()
        let h = cal.component(.hour, from: dnow) % 12, m = cal.component(.minute, from: dnow), sc = cal.component(.second, from: dnow)
        let hourB = appleHand(76, 11, 16, .white), minB = appleHand(118, 9, 16, .white)
        let secB = needle(124, 22, red, 2)
        for (b, py, ty, a) in [(hourB, 76, DataType.handHour, h * 30 + m / 2), (minB, 118, DataType.handMinute, m * 6), (secB, 124, DataType.handSecond, sc * 6)] {
            Analog.addHand(&L, b, b.w / 2, py, ty, a)
            L.items.last!.x = Int(hc.x); L.items.last!.y = Int(hc.y)
        }
        let capB = Bitmap(12, 12)
        capB.ctx.setFillColor(red.cgColor); capB.ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: 12, height: 12))
        capB.ctx.setFillColor(UIColor.black.cgColor); capB.ctx.fillEllipse(in: CGRect(x: 4, y: 4, width: 4, height: 4))
        L.items.append(Renderer.Item(4, [capB], Int(hc.x) - 6, Int(hc.y) - 6))
        L.wxTimeY = 300
        L.wxTimeSmall = true
        return L
    }

    // MARK: Büyük saat ve güneş: büyük saat, sıcaklık, ortada parlayan hava simgesi, solda nem ve rüzgâr, altta en düşük/en yüksek

    static func bigTimeSun(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra(), now = nowWeather()
        let cen = CGPoint(x: CGFloat(CX) + 10, y: 322)
        if now.icon == 18 || now.icon == 7 {
            // açık gündüz: ışınlı, parlayan güneş
            let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [col(255, 190, 60, 0.55).cgColor, col(255, 140, 20, 0.0).cgColor] as CFArray, locations: [0, 1])!
            c.drawRadialGradient(glow, startCenter: cen, startRadius: 40, endCenter: cen, endRadius: 128, options: [])
            c.setLineCap(.round)
            for i in 0..<48 {
                let a = CGFloat(i) * .pi / 24
                let r0: CGFloat = 66, r1: CGFloat = i % 2 == 0 ? 104 : 88
                c.setStrokeColor(col(255, 200, 80, 0.8).cgColor); c.setLineWidth(i % 2 == 0 ? 2.5 : 1.5)
                c.move(to: CGPoint(x: cen.x + cos(a) * r0, y: cen.y + sin(a) * r0)); c.addLine(to: CGPoint(x: cen.x + cos(a) * r1, y: cen.y + sin(a) * r1)); c.strokePath()
            }
            let core = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [col(255, 235, 150).cgColor, col(255, 180, 50).cgColor, col(230, 120, 20).cgColor] as CFArray, locations: [0, 0.6, 1])!
            c.saveGState()
            c.addEllipse(in: CGRect(x: cen.x - 62, y: cen.y - 62, width: 124, height: 124)); c.clip()
            c.drawRadialGradient(core, startCenter: CGPoint(x: cen.x - 16, y: cen.y - 18), startRadius: 4, endCenter: cen, endRadius: 64, options: [])
            c.restoreGState()
        } else {
            // diğer havalar: büyük hava simgesi ve hafif ışık
            let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [UIColor(white: 1, alpha: 0.12).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray, locations: [0, 1])!
            c.drawRadialGradient(glow, startCenter: cen, startRadius: 30, endCenter: cen, endRadius: 120, options: [])
            bg.draw(Weather.icon(now.icon, 176), cen.x - 88, cen.y - 88)
        }
        // solda nem ve rüzgâr
        if e.hum >= 0 {
            sym(bg, "drop.fill", 16, col(90, 170, 255), cx: 74, cy: 286)
            text(bg, "%\(e.hum)", 2, 18, .white, cx: 74, cy: 308)
        }
        if e.wind >= 0 {
            sym(bg, "wind", 18, .white, cx: 74, cy: 342)
            text(bg, "\(e.wind) km/sa", 2, 17, .white, cx: 74, cy: 364)
        }
        if e.hasLoHi { text(bg, "↓\(e.lo)°  ↑\(e.hi)°", 2, 20, .white, cx: CGFloat(CX), cy: 456) }

        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 118, W - 50, .white, .white)
        putClock(&L, ck, 34)
        // canlı sıcaklık, ortada
        let td = Renderer.digitSet(Renderer.font(2, 40), .white, .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let u = Renderer.textImage(Renderer.font(2, 34), "°C", .white)
        let tr = CX + td.w - u.w / 2 + 4
        let t = Renderer.Item(6, td.imgs, tr, 200 - td.h / 2, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 29)
        t.minus = minus
        L.items.append(t)
        L.items.append(Renderer.Item(4, [u], tr + 2, 200 - td.h / 2 + 2))
        L.wxTimeY = 474
        L.wxTimeSmall = true
        return L
    }

    // MARK: Hava kartı ve değerler: sol üstte pil, sağ üstte büyük saat; yağmurlu dağ manzaralı hava kartı;
    // altta üç sütun: en yüksek, en düşük, nem

    static func weatherCardStats(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra(), now = nowWeather()
        let lav = col(190, 180, 255)
        // hava kartı: gri-mavi gökyüzü, katmanlı dağlar, eğik yağmur çizgileri
        let card = CGRect(x: 14, y: 168, width: CGFloat(W) - 28, height: 150)
        c.saveGState()
        c.addPath(UIBezierPath(roundedRect: card, cornerRadius: 22).cgPath); c.clip()
        let sky = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [col(70, 82, 100).cgColor, col(36, 44, 58).cgColor] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(sky, start: CGPoint(x: 0, y: card.minY), end: CGPoint(x: 0, y: card.maxY), options: [])
        for (k, colr) in [(0, col(52, 62, 78)), (1, col(40, 48, 62)), (2, col(30, 36, 48))].map({ ($0.0, $0.1) }) {
            let base = card.minY + 78 + CGFloat(k) * 22
            c.setFillColor(colr.cgColor)
            c.move(to: CGPoint(x: card.minX, y: card.maxY))
            var x = card.minX
            var r = SeededRandom(seed: UInt64(31 + k))
            while x <= card.maxX + 20 {
                c.addLine(to: CGPoint(x: x, y: base - CGFloat(r.next(22))))
                x += 26
            }
            c.addLine(to: CGPoint(x: card.maxX, y: card.maxY)); c.closePath(); c.fillPath()
        }
        let wet = [3, 9, 13, 14, 16, 17, 19, 6].contains(now.icon)
        if wet {
            var r = SeededRandom(seed: 7)
            c.setStrokeColor(UIColor(white: 1, alpha: 0.22).cgColor); c.setLineWidth(1.2)
            for _ in 0..<60 {
                let x = card.minX + CGFloat(r.next(Int(card.width))), y = card.minY + CGFloat(r.next(Int(card.height)))
                c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x + 6, y: y - 16)); c.strokePath()
            }
        }
        c.restoreGState()
        bg.draw(Weather.icon(now.icon, 96), card.maxX - 120, card.minY + 24)
        leftText(bg, now.name, 2, 20, .white, x: card.minX + 22, cy: card.maxY - 28)
        // alt kart: üç sütun
        let low = CGRect(x: 14, y: 330, width: CGFloat(W) - 28, height: 146)
        c.setFillColor(col(30, 36, 50).cgColor)
        c.addPath(UIBezierPath(roundedRect: low, cornerRadius: 22).cgPath); c.fillPath()
        let cw = low.width / 3
        c.setStrokeColor(UIColor(white: 1, alpha: 0.16).cgColor); c.setLineWidth(1.5)
        for k in 1...2 { let x = low.minX + cw * CGFloat(k); c.move(to: CGPoint(x: x, y: low.minY + 22)); c.addLine(to: CGPoint(x: x, y: low.maxY - 22)); c.strokePath() }
        let vals = [("arrow.up", "Yüksek", e.hasLoHi ? "\(e.hi)°" : "--"), ("arrow.down", "Düşük", e.hasLoHi ? "\(e.lo)°" : "--"), ("drop", "Nem", e.hum >= 0 ? "%\(e.hum)" : "--")]
        for (k, v) in vals.enumerated() {
            let cx = low.minX + cw * (CGFloat(k) + 0.5)
            sym(bg, v.0, 20, lav, cx: cx, cy: low.minY + 32)
            text(bg, v.1, 2, 18, UIColor(white: 1, alpha: 0.8), cx: cx, cy: low.minY + 66)
            text(bg, v.2, 2, 30, .white, cx: cx, cy: low.minY + 108)
        }

        var L = Renderer.Layout(bg: bg)
        // sağ üstte büyük saat
        let ck = clk(2, 92, 250, .white, .white)
        putClock(&L, ck, 40, x: W - 16 - (4 * ck.dw + ck.cw))
        // sol üstte pil
        let sd = Renderer.digitSet(Renderer.font(2, 22), lav, lav)
        let k0 = L.items.count
        L.items.append(Renderer.Item(4, [Renderer.icon(2, 30, lav)], 30, 58))
        let pct = Renderer.textImage(Renderer.font(2, 16), "%", lav)
        L.items.append(Renderer.Item(6, sd.imgs, 24, 104 - sd.h / 2, type: DataType.battery, align: Align.left, dw: sd.w, dh: sd.h, sample: 100))
        L.items.append(Renderer.Item(4, [pct], 24 + 3 * sd.w + 2, 106 - pct.h / 2))
        for it in L.items[k0...] { it.tag = "sabit_pil" }
        // kartta canlı büyük sıcaklık
        liveTempC(&L, font: 2, size: 64, unitSize: 34, color: .white, x: Int(card.minX) + 18, cy: Int(card.minY) + 60)
        L.wxTimeY = 486
        L.wxTimeSmall = true
        return L
    }
}
