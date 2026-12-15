import UIKit

/// Tema galerisi, on yedinci paket: kullanıcının gönderdiği iki örnekten fikir alınmış özgün kadranlar
/// (birebir kopya değil: kendi renkleri, yerleşimi ve ayrıntıları). Design: Ali Kıyak
extension Gallery {
    static let extra17: [(String, String, Build)] = [
        ("Hava kartı ve halkalar", "Huawei tarzı", { weatherCardRings($0) }),
        ("Rakamlı melez", "Huawei tarzı", { numeralHybrid($0) }),
    ]

    static let shortDays = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]
    static let shortMonths = ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]

    /// Halka/yay kareleri 11 yerine 6 farklı resim (aradakiler tekrar, tekrarlar dosyaya bir kez yazılır):
    /// saat en fazla ~110 resim kaldırıyor, böylece bağlantı simgesi, gün adı ve "Hava güncellendi" çıkarılmıyor
    static func sixFrames(_ f: [Bitmap]) -> [Bitmap] { (0...10).map { f[min(10, ($0 + 1) / 2 * 2)] } }

    /// "Gün 15 Ay" satırı, verilen rakam setiyle (rakamlar başka sayılarla paylaşılsın: resim sayısı düşük kalsın)
    static func dateRow(_ L: inout Renderer.Layout, nd: (imgs: [Bitmap], w: Int, h: Int), font: UIFont, days: [String], months: [String], color: UIColor, cy: Int) {
        let t = Templates.now()
        let dw = sideWords(font, days, color, left: false)
        let mw = sideWords(font, months, color, left: true)
        let gap = Int(Renderer.advance(font, " "))
        let dayW = Int(Renderer.advance(font, days[t.dow])), monW = Int(Renderer.advance(font, months[t.month]))
        let numW = t.day < 10 ? nd.w : 2 * nd.w
        let total = dayW + gap + numW + gap + monW
        let numCx = CX - total / 2 + dayW + gap + numW / 2
        L.items.append(Renderer.Item(5, dw.imgs, numCx - nd.w - gap - dw.w + 2, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, nd.imgs, numCx, cy - nd.h / 2, type: DataType.day, align: Align.center, dw: nd.w, dh: nd.h, sample: t.day))
        L.items.append(Renderer.Item(5, mw.imgs, numCx + nd.w + gap - 2, cy - mw.h / 2, type: DataType.month, sample: t.month))
    }

    // MARK: Hava kartı ve halkalar: üstte turkuaz tarih, büyük saat; solda çerçeveli hava kartı (semt, canlı simge ve sıcaklık,
    // nem, en yüksek/düşük), sağda kehribar pil halkası ve turkuaz adım halkası; yanlarda ince cetvel çizgileri

    static func weatherCardRings(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let teal = col(60, 205, 215), amber = col(255, 176, 50), soft = UIColor(white: 1, alpha: 0.6)
        // yanlarda cetvel çizgileri: her 12 pikselde kısa, her 60'ta uzun turkuaz
        c.setLineCap(.round)
        var y: CGFloat = 196
        var k = 0
        while y <= 446 {
            let big = k % 5 == 0
            c.setStrokeColor((big ? teal : UIColor(white: 1, alpha: 0.28)).cgColor); c.setLineWidth(big ? 3 : 2)
            let len: CGFloat = big ? 9 : 5
            c.move(to: CGPoint(x: 4, y: y)); c.addLine(to: CGPoint(x: 4 + len, y: y)); c.strokePath()
            c.move(to: CGPoint(x: CGFloat(W) - 4, y: y)); c.addLine(to: CGPoint(x: CGFloat(W) - 4 - len, y: y)); c.strokePath()
            y += 12; k += 1
        }
        // hava kartı çerçevesi
        let card = CGRect(x: 20, y: 194, width: 236, height: 212)
        c.setStrokeColor(UIColor(white: 1, alpha: 0.32).cgColor); c.setLineWidth(2)
        c.addPath(UIBezierPath(roundedRect: card, cornerRadius: 26).cgPath); c.strokePath()
        sym(bg, "location.fill", 17, teal, cx: 40, cy: 224)
        var city = e.city
        if city.count > 12 { city = String(city.prefix(11)) + "…" }
        leftText(bg, city, 2, 19, .white, x: 54, cy: 224)
        if e.hum >= 0 { leftText(bg, "Nem %\(e.hum)", 2, 19, soft, x: 36, cy: 340) }
        if e.hasLoHi {
            leftText(bg, "↑\(e.hi)°", 2, 22, amber, x: 36, cy: 376)
            leftText(bg, "↓\(e.lo)°", 2, 22, teal, x: 112, cy: 376)
        }
        // halkaların içindeki adım simgesi
        let rd = 112, rx = 333
        let r1 = 254, r2 = 386
        symAny(bg, ["shoeprints.fill", "figure.walk"], 20, teal, cx: CGFloat(rx), cy: CGFloat(r2 - 18))

        var L = Renderer.Layout(bg: bg)
        let nd = Renderer.digitSet(Renderer.font(2, 26), .white, .white)
        // tarih ve büyük saat
        dateRow(&L, nd: nd, font: Renderer.font(2, 26), days: shortDays, months: shortMonths, color: teal, cy: 42)
        let ck = clk(2, 104, W - 44, .white, .white)
        putClock(&L, ck, 66)
        // hava: canlı simge ve büyük sıcaklık
        let n0 = L.items.count
        liveIcon(&L, 48, Int(card.maxX) - 64, Int(card.minY) + 12)
        liveTempC(&L, font: 2, size: 66, unitSize: 30, color: .white, x: 30, cy: 286)
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        // pil halkası: simge ve yüzde
        let k0 = L.items.count
        L.items.append(Renderer.Item(5, sixFrames(fullRingFrames(rd, 12, amber, amber.withAlphaComponent(0.2))), rx - rd / 2, r1 - rd / 2, type: Templates.gaugeBattery, sample: 8))
        L.items.append(Renderer.Item(4, [Renderer.icon(2, 26, amber)], rx - 13, r1 - 32))
        let pct = Renderer.textImage(Renderer.font(2, 18), "%", .white)
        let bx = rx - (2 * nd.w + pct.w) / 2
        L.items.append(Renderer.Item(6, nd.imgs, bx + 2 * nd.w, r1 + 12 - nd.h / 2, type: DataType.battery, align: Align.right, dw: nd.w, dh: nd.h, sample: 80))
        L.items.append(Renderer.Item(4, [pct], bx + 2 * nd.w + 1, r1 + 14 - pct.h / 2))
        for it in L.items[k0...] { it.tag = "sabit_pil" }
        // adım halkası ve sayısı
        L.items.append(Renderer.Item(5, sixFrames(fullRingFrames(rd, 12, teal, teal.withAlphaComponent(0.2))), rx - rd / 2, r2 - rd / 2, type: Templates.gaugeSteps, sample: 6))
        L.items.append(Renderer.Item(6, nd.imgs, rx, r2 + 12 - nd.h / 2, type: DataType.steps, align: Align.center, dw: nd.w, dh: nd.h, sample: 6240))
        L.wxTimeY = 440
        L.wxTimeSmall = true
        return L
    }

    // MARK: Rakamlı melez: kenarda büyük rakamlar ve nokta çentikler, üstte dijital saat kutusu, solda nabız yayı,
    // sağda adım yayı, ortada pil, altta tarih kutusu; beyaz ibreler, kehribar saniye

    static func numeralHybrid(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let amber = col(255, 176, 50), mint = col(90, 225, 170), rose = col(255, 95, 110)
        let ivory = col(236, 230, 214), box = col(28, 30, 34)
        let cen = CGPoint(x: CGFloat(CX), y: CGFloat(CY))
        let rx: CGFloat = 172, ry: CGFloat = 214
        // nokta çentikler (dakikalar) ve rakamlar, ekranın dikdörtgen biçimine uyan elips üzerinde
        for i in 0..<60 where i % 5 != 0 {
            let (dx, dy) = ang(CGFloat(i) * 6)
            c.setFillColor(UIColor(white: 1, alpha: 0.3).cgColor)
            c.fillEllipse(in: CGRect(x: cen.x + dx * (rx + 14) - 2, y: cen.y + dy * (ry + 12) - 2, width: 4, height: 4))
        }
        for h in 1...12 {
            let (dx, dy) = ang(CGFloat(h) * 30)
            text(bg, "\(h)", 2, h == 12 ? 44 : 38, h == 12 ? amber : ivory, cx: cen.x + dx * rx, cy: cen.y + dy * ry)
        }
        // dijital saat ve tarih kutuları
        let top = CGRect(x: CGFloat(CX) - 74, y: 92, width: 148, height: 56)
        let bot = CGRect(x: CGFloat(CX) - 80, y: 352, width: 160, height: 46)
        c.setFillColor(box.cgColor)
        c.addPath(UIBezierPath(roundedRect: top, cornerRadius: 14).cgPath); c.fillPath()
        c.addPath(UIBezierPath(roundedRect: bot, cornerRadius: 14).cgPath); c.fillPath()
        // küçük kadranlar: çerçeve ve simgeler
        let left = CGPoint(x: cen.x - 84, y: cen.y), right = CGPoint(x: cen.x + 84, y: cen.y)
        for p in [left, right] {
            c.setStrokeColor(UIColor(white: 1, alpha: 0.22).cgColor); c.setLineWidth(1.5)
            c.strokeEllipse(in: CGRect(x: p.x - 46, y: p.y - 46, width: 92, height: 92))
        }
        sym(bg, "heart.fill", 16, rose, cx: left.x, cy: left.y - 18)
        symAny(bg, ["shoeprints.fill", "figure.walk"], 16, mint, cx: right.x, cy: right.y - 18)
        sym(bg, "bolt.fill", 15, amber, cx: cen.x, cy: cen.y + 58)

        var L = Renderer.Layout(bg: bg)
        let nd = Renderer.digitSet(Renderer.font(2, 24), .white, .white)
        // üstte dijital saat
        let ck = clk(2, 38, Int(top.width) - 20, .white, .white)
        putClock(&L, ck, Int(top.midY) - ck.dh / 2)
        // nabız ve adım yayları
        func arc(_ colr: UIColor) -> [Bitmap] {
            (0...10).map { i -> Bitmap in
                let b = Bitmap(84, 84), bc = b.ctx
                bc.setLineCap(.round); bc.setLineWidth(6)
                bc.setStrokeColor(colr.withAlphaComponent(0.18).cgColor)
                bc.addArc(center: CGPoint(x: 42, y: 42), radius: 37, startAngle: .pi * 0.75, endAngle: .pi * 2.25, clockwise: false); bc.strokePath()
                if i > 0 {
                    bc.setStrokeColor(colr.cgColor)
                    bc.addArc(center: CGPoint(x: 42, y: 42), radius: 37, startAngle: .pi * 0.75, endAngle: .pi * 0.75 + .pi * 1.5 * CGFloat(i) / 10, clockwise: false); bc.strokePath()
                }
                return b
            }
        }
        L.items.append(Renderer.Item(5, sixFrames(arc(rose)), Int(left.x) - 42, Int(left.y) - 42, type: Templates.gaugeHeart, sample: 6))
        L.items.append(Renderer.Item(5, sixFrames(arc(mint)), Int(right.x) - 42, Int(right.y) - 42, type: Templates.gaugeSteps, sample: 7))
        L.items.append(Renderer.Item(6, nd.imgs, Int(left.x), Int(left.y) + 8 - nd.h / 2, type: DataType.heart, align: Align.center, dw: nd.w, dh: nd.h, sample: 65))
        L.items.append(Renderer.Item(6, nd.imgs, Int(right.x), Int(right.y) + 8 - nd.h / 2, type: DataType.steps, align: Align.center, dw: nd.w, dh: nd.h, sample: 2397))
        // pil yüzdesi
        let pct = Renderer.textImage(Renderer.font(2, 18), "%", .white)
        let bx = CX - (2 * nd.w + pct.w) / 2
        L.items.append(Renderer.Item(6, nd.imgs, bx + 2 * nd.w, CY + 82 - nd.h / 2, type: DataType.battery, align: Align.right, dw: nd.w, dh: nd.h, sample: 63))
        L.items.append(Renderer.Item(4, [pct], bx + 2 * nd.w + 1, CY + 84 - pct.h / 2))
        // altta tarih
        dateRow(&L, nd: nd, font: Renderer.font(2, 24), days: shortDays, months: shortMonths, color: ivory, cy: Int(bot.midY))
        // ibreler: beyaz akrep ve yelkovan, kehribar saniye
        hands(&L, hour: baton(11, 96, 14, .white), hourLen: 96, minute: baton(8, 150, 16, .white), minuteLen: 150,
              second: needle(160, 28, amber, 3), secondLen: 160, cap: amber)
        L.wxTimeY = 412
        L.wxTimeSmall = true
        return L
    }
}
