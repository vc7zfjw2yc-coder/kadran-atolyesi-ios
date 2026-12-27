import UIKit

/// Tema galerisi, altıncı paket: akıllı saat tarzı kadranlar (ikinci set). Her biri en fazla ~15 parça. Design: Ali Kıyak
extension Gallery {
    static let extra5: [(String, String, Build)] = [
        ("İnfograf", "Apple tarzı", { apInfograph($0) }),
        ("Modüler ikili", "Apple tarzı", { apModDuo($0) }),
        ("Meridyen", "Apple tarzı", { apMeridian($0) }),
        ("Metropol", "Apple tarzı", { apMetro($0) }),
        ("Tipograf", "Apple tarzı", { apTypo($0) }),
        ("Sayılar tek", "Apple tarzı", { apNumMono($0) }),
        ("Basit", "Apple tarzı", { apSimple($0) }),
        ("Çizgiler", "Apple tarzı", { apStripes($0) }),
        ("Gradyan", "Apple tarzı", { apGradient($0) }),
        ("Palet", "Apple tarzı", { apPalette($0) }),
        ("Ay evresi", "Apple tarzı", { apLunar($0) }),
        ("Güneş grafiği", "Apple tarzı", { apSolar($0) }),
        ("Çok büyük", "Apple tarzı", { apXL($0) }),
        ("Köşeli klasik", "Apple tarzı", { apCorners($0) }),
        ("Modüler Ultra", "Apple tarzı", { apUltra($0) }),
        ("Yol bulucu", "Apple tarzı", { apWayfinder($0) }),
        ("Kaşif", "Apple tarzı", { apExplorer($0) }),
        ("Aktivite dijital", "Apple tarzı", { apActivityDigital($0) }),
        ("Kaleydoskop", "Apple tarzı", { apKaleido($0) }),
        ("Gradyan dijital", "Apple tarzı", { apGradDigital($0) }),
    ]

    static func accRGB(_ s: Design) -> [Double] {
        let c = Renderer.colors[min(s.color, Renderer.colors.count - 1)]
        return [Double(c[0]), Double(c[1]), Double(c[2])]
    }

    static func black() -> Bitmap {
        let b = Bitmap(W, H); b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H)); return b
    }

    /// Haftanın günü (kelime) + gün (sayı), sola dayalı
    static func dayDate(_ L: inout Renderer.Layout, _ x: Int, _ y: Int, _ size: CGFloat, _ wordColor: UIColor, _ numColor: UIColor = .white) {
        let t = Templates.now()
        let dayW = Renderer.wordSet(Renderer.font(2, size), Renderer.days, wordColor)
        L.items.append(Renderer.Item(5, dayW.imgs, x, y, type: DataType.weekday, sample: t.dow))
        // sayının yazı çizgisi gün adınınkiyle aynı olsun (İ ve Ğ payı yüzünden sayı yukarıda kalıyordu)
        let f = Renderer.font(2, size), zh = Renderer.glyphHeight(f, "0")
        let top: CGFloat = 4 + Renderer.glyphBounds(f, "ÇĞİŞÜAĞ").maxY
        let half: CGFloat = (ceil(zh) + 8 + zh) / 2
        let dy = Int((top - half).rounded())
        _ = numberItem(&L, size, numColor, x + dayW.w + 6, y + dy, DataType.day, t.day, Align.left)
    }

    // MARK: İnfograf: ibreli kadran + dört köşede bilgi

    static func apInfograph(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let acc = Renderer.ui(s)
        c.setStrokeColor(acc.withAlphaComponent(0.5).cgColor); c.setLineWidth(3)
        c.addEllipse(in: CGRect(x: CX - 176, y: CY - 176, width: 352, height: 352)); c.strokePath()
        ticks(c, 170, 14, 7, .white, UIColor(white: 1, alpha: 0.4), 4, 1.5)
        for i in [12, 3, 6, 9] {
            let (dx, dy) = ang(CGFloat(i % 12) * 30)
            text(bg, "\(i)", 2, 30, .white, cx: CGFloat(CX) + dx * 130, cy: CGFloat(CY) + dy * 130)
        }
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 22, 16, 22, acc)
        liveIcon(&L, 38, W - 110, 10)
        liveTemp(&L, Renderer.digitSet(Renderer.font(2, 24), .white, .white), right: W - 34, y: 16, unitFont: Renderer.font(2, 13), color: .white, unitDY: 2)
        if s.battery {
            L.items.append(Renderer.Item(5, Templates.ring(64, col(80, 220, 110), col(80, 220, 110).withAlphaComponent(0.2)), 12, H - 76, type: Templates.gaugeBattery, sample: 8))
            _ = numberItem(&L, 18, .white, 44, H - 54, DataType.battery, 85, Align.center)
        }
        if s.steps {
            L.items.append(Renderer.Item(4, [Renderer.icon(0, 20, acc)], W - 52, H - 82))
            _ = numberItem(&L, 20, .white, W - 22, H - 52, DataType.steps, 6240, Align.right)
        }
        hands(&L, hour: sword(16, 104, 16, .white), hourLen: 104, minute: sword(12, 156, 20, .white), minuteLen: 156,
              second: needle(168, 30, acc, 2), secondLen: 168, cap: acc)
        return L
    }

    // MARK: Modüler ikili: dijital saat + iki büyük kart

    static func apModDuo(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let acc = Renderer.ui(s)
        let k1 = CGRect(x: 14, y: 100, width: W - 28, height: 180), k2 = CGRect(x: 14, y: 292, width: W - 28, height: 190)
        for k in [k1, k2] { c.setFillColor(col(30, 30, 33).cgColor); c.addPath(UIBezierPath(roundedRect: k, cornerRadius: 24).cgPath); c.fillPath() }
        text(bg, "HAVA", 2, 15, acc, cx: k1.minX + 40, cy: k1.minY + 22)
        text(bg, "ETKİNLİK", 2, 15, col(255, 70, 90), cx: k2.minX + 56, cy: k2.minY + 22)
        text(bg, "adım", 2, 16, UIColor(white: 1, alpha: 0.6), cx: k2.maxX - 50, cy: k2.minY + 92)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 22, 34, 22, acc)
        let ck = clk(s.font, 60, 200, .white, .white)
        putClock(&L, ck, 22, x: W - 26 - (4 * ck.dw + ck.cw))
        liveIcon(&L, 80, Int(k1.minX) + 20, Int(k1.minY) + 52)
        liveTemp(&L, Renderer.digitSet(Renderer.font(2, 62), .white, .white), right: Int(k1.minX) + 250, y: Int(k1.minY) + 50, unitFont: Renderer.font(2, 26), color: .white, unitDY: 6)
        liveWords(&L, s, 20, cx: Int(k1.minX) + 210, y: Int(k1.maxY) - 40, col(200, 200, 210))
        _ = numberItem(&L, 64, col(255, 70, 90), Int(k2.minX) + 24, Int(k2.minY) + 52, DataType.steps, 6240, Align.left)
        if s.battery {
            L.items.append(Renderer.Item(4, [Renderer.icon(2, 24, col(80, 220, 110))], Int(k2.minX) + 24, Int(k2.maxY) - 50))
            let nd = Renderer.digitSet(Renderer.font(2, 24), .white, .white)
            Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, 18), "%", .white), Int(k2.minX) + 56 + 3 * nd.w, Int(k2.maxY) - 52, DataType.battery, 85)
        }
        return L
    }

    // MARK: Meridyen: beyaz kadran, siyah rakamlar

    static func apMeridian(_ s: Design) -> Renderer.Layout {
        let bg = rows([246, 246, 244], [232, 232, 228]), c = bg.ctx
        let dark = col(20, 20, 22), red = col(230, 40, 40)
        ticks(c, 190, 10, 5, dark, UIColor(white: 0, alpha: 0.4), 3, 1.5)
        for i in 1...12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            text(bg, "\(i)", 2, 24, dark, cx: CGFloat(CX) + dx * 160, cy: CGFloat(CY) + dy * 160)
        }
        let spots: [(CGFloat, CGFloat)] = [(CGFloat(CX), CGFloat(CY) - 80), (CGFloat(CX) - 80, CGFloat(CY)), (CGFloat(CX) + 80, CGFloat(CY)), (CGFloat(CX), CGFloat(CY) + 80)]
        for p in spots {
            c.setStrokeColor(UIColor(white: 0, alpha: 0.25).cgColor); c.setLineWidth(1.5)
            c.addEllipse(in: CGRect(x: p.0 - 36, y: p.1 - 36, width: 72, height: 72)); c.strokePath()
        }
        text(bg, "%", 2, 13, UIColor(white: 0, alpha: 0.5), cx: spots[1].0, cy: spots[1].1 + 20)
        text(bg, "adım", 2, 12, UIColor(white: 0, alpha: 0.5), cx: spots[2].0, cy: spots[2].1 + 20)
        var L = Renderer.Layout(bg: bg)
        _ = numberItem(&L, 26, dark, Int(spots[0].0), Int(spots[0].1) - 16, DataType.day, Templates.now().day, Align.center)
        _ = numberItem(&L, 24, dark, Int(spots[1].0), Int(spots[1].1) - 18, DataType.battery, 85, Align.center)
        _ = numberItem(&L, 17, dark, Int(spots[2].0), Int(spots[2].1) - 14, DataType.steps, 6240, Align.center)
        liveIcon(&L, 34, Int(spots[3].0) - 17, Int(spots[3].1) - 30)
        liveTemp(&L, Renderer.digitSet(Renderer.font(2, 18), dark, dark), right: Int(spots[3].0) + 8, y: Int(spots[3].1) + 6, unitFont: Renderer.font(2, 11), color: dark, unitDY: 1)
        hands(&L, hour: baton(12, 104, 16, dark), hourLen: 104, minute: baton(8, 166, 20, dark), minuteLen: 166,
              second: needle(180, 30, red, 2), secondLen: 180, cap: red)
        return L
    }

    // MARK: Metropol: uzun ince rakamlar

    static func apMetro(_ s: Design) -> Renderer.Layout {
        let acc = accRGB(s)
        let bg = fume([acc[0] * 0.3, acc[1] * 0.3, acc[2] * 0.3], [8, 8, 10])
        for i in 1...12 {
            let p = rectPoint(CGFloat(i) * 30, CGRect(x: 52, y: 52, width: W - 104, height: H - 104))
            text(bg, "\(i)", 4, 58, UIColor(white: 1, alpha: 0.92), cx: p.x, cy: p.y)
        }
        var L = Renderer.Layout(bg: bg)
        if s.date { Templates.date(&L, s, 2, CX, CY + 60, 18, center: true, dayColor: Renderer.ui(s)) }
        hands(&L, hour: baton(10, 110, 14, .white), hourLen: 110, minute: baton(6, 180, 18, .white), minuteLen: 180,
              second: needle(196, 30, Renderer.ui(s), 2), secondLen: 196, cap: .white)
        return L
    }

    // MARK: Tipograf: büyük Roma rakamları

    static func apTypo(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let cream = col(242, 234, 216)
        let nums = ["XII", "III", "VI", "IX"]
        for (k, n) in nums.enumerated() {
            let p = rectPoint(CGFloat(k) * 90, CGRect(x: 66, y: 60, width: W - 132, height: H - 120))
            text(bg, n, 5, 74, cream, cx: p.x, cy: p.y)
        }
        for i in 0..<60 where i % 15 != 0 {
            let p1 = rectPoint(CGFloat(i) * 6, CGRect(x: 10, y: 10, width: W - 20, height: H - 20))
            let p2 = rectPoint(CGFloat(i) * 6, CGRect(x: 22, y: 22, width: W - 44, height: H - 44))
            c.setStrokeColor(UIColor(white: 1, alpha: i % 5 == 0 ? 0.7 : 0.25).cgColor); c.setLineWidth(i % 5 == 0 ? 2.5 : 1.2)
            c.move(to: p1); c.addLine(to: p2); c.strokePath()
        }
        var L = Renderer.Layout(bg: bg)
        if s.date { Templates.date(&L, s, 5, CX, CY + 64, 22, center: true, dayColor: Renderer.ui(s)) }
        hands(&L, hour: dauphine(20, 108, 14, cream, col(170, 160, 140)), hourLen: 108, minute: dauphine(16, 170, 18, cream, col(170, 160, 140)), minuteLen: 170,
              second: needle(186, 30, Renderer.ui(s), 2), secondLen: 186, cap: cream)
        return L
    }

    // MARK: Sayılar tek: dev saat rakamı + ibreler

    static func apNumMono(_ s: Design) -> Renderer.Layout {
        let bg = black()
        var L = Renderer.Layout(bg: bg)
        let acc = Renderer.ui(s)
        // sınır dört rakam içindir; burada iki rakam var: iki katı verilince iki hane ekrana sığar
        let hc = clk(s.font, 300, 2 * (W - 16), acc.withAlphaComponent(0.85), acc.withAlphaComponent(0.55))
        let t = Templates.now()
        L.items.append(Renderer.Item(6, hc.hd, CX - hc.dw, CY - hc.dh / 2, type: DataType.hour, dw: hc.dw, dh: hc.dh, sample: t.h, pad2: true))
        hands(&L, hour: baton(10, 100, 12, .white), hourLen: 100, minute: baton(6, 170, 16, .white), minuteLen: 170,
              second: needle(184, 26, col(255, 160, 40), 2), secondLen: 184, cap: .white)
        return L
    }

    // MARK: Basit: ince çizgiler, dakika sayıları

    static func apSimple(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        for i in 0..<240 {
            let (dx, dy) = ang(CGFloat(i) * 1.5)
            let big = i % 20 == 0, mid = i % 4 == 0
            let r1: CGFloat = 196, r2: CGFloat = big ? 176 : (mid ? 186 : 191)
            c.setStrokeColor(UIColor(white: 1, alpha: big ? 1 : (mid ? 0.7 : 0.3)).cgColor); c.setLineWidth(big ? 3 : 1)
            c.move(to: CGPoint(x: CGFloat(CX) + dx * r1, y: CGFloat(CY) + dy * r1)); c.addLine(to: CGPoint(x: CGFloat(CX) + dx * r2, y: CGFloat(CY) + dy * r2)); c.strokePath()
        }
        for i in 0..<12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            text(bg, i == 0 ? "60" : String(format: "%02d", i * 5), 2, 15, UIColor(white: 1, alpha: 0.8), cx: CGFloat(CX) + dx * 160, cy: CGFloat(CY) + dy * 160)
        }
        var L = Renderer.Layout(bg: bg)
        if s.date { Templates.date(&L, s, 2, CX, CY + 70, 18, center: true, dayColor: Renderer.ui(s)) }
        hands(&L, hour: baton(10, 100, 14, .white), hourLen: 100, minute: baton(7, 168, 18, .white), minuteLen: 168,
              second: needle(184, 30, col(255, 150, 30), 2), secondLen: 184, cap: col(255, 150, 30))
        return L
    }

    // MARK: Çizgiler

    static func apStripes(_ s: Design) -> Renderer.Layout {
        let a = accRGB(s)
        let cols: [[Double]] = [a, [245, 245, 245], [a[0] * 0.55, a[1] * 0.55, a[2] * 0.55], [30, 30, 34]]
        let bg = Bitmap(W, H), c = bg.ctx
        c.saveGState(); c.translateBy(x: CGFloat(CX), y: CGFloat(CY)); c.rotate(by: -.pi / 5)
        let sw: CGFloat = 120
        for k in -4...4 {
            c.setFillColor(uc(cols[(k + 8) % cols.count]).cgColor)
            c.fill(CGRect(x: CGFloat(k) * sw - sw / 2, y: -500, width: sw, height: 1000))
        }
        c.restoreGState()
        var L = Renderer.Layout(bg: bg)
        let dark = col(20, 20, 22)
        hands(&L, hour: baton(16, 104, 14, .white), hourLen: 104, minute: baton(12, 170, 18, .white), minuteLen: 170, second: needle(184, 26, dark, 2.5), secondLen: 184, cap: dark)
        return L
    }

    // MARK: Gradyan

    static func apGradient(_ s: Design) -> Renderer.Layout {
        let a = accRGB(s)
        let bg = Bitmap(W, H)
        Themes.paint(bg) { x, y in
            let dx = x - Double(CX), dy = y - Double(CY)
            let ang = atan2(dx, -dy) / (2 * .pi)
            let k = ang < 0 ? ang + 1 : ang
            let d = min(1, sqrt(dx * dx + dy * dy) / 320)
            let lo = [a[0] * 0.15, a[1] * 0.15, a[2] * 0.2], hi = [min(255, a[0] * 1.1 + 30), min(255, a[1] * 1.1 + 30), min(255, a[2] * 1.1 + 30)]
            return Themes.lerp(Themes.lerp(lo, hi, k), [0, 0, 0], d * 0.5)
        }
        var L = Renderer.Layout(bg: bg)
        if s.date { Templates.date(&L, s, 2, CX, CY + 70, 20, center: true, dayColor: .white) }
        hands(&L, hour: baton(12, 104, 14, .white), hourLen: 104, minute: baton(8, 170, 18, .white), minuteLen: 170, second: needle(184, 26, .white, 2), secondLen: 184, cap: .white)
        return L
    }

    // MARK: Palet: iç içe renk katmanları, dijital saat

    static func apPalette(_ s: Design) -> Renderer.Layout {
        let a = accRGB(s)
        let bg = black(), c = bg.ctx
        let steps = 6
        for i in 0..<steps {
            let k = Double(i) / Double(steps - 1)
            let r = CGFloat(330 - i * 48)
            let colr = Themes.lerp([a[0] * 0.25, a[1] * 0.25, a[2] * 0.3], [min(255, a[0] + 70), min(255, a[1] + 70), min(255, a[2] + 70)], k)
            c.setFillColor(uc(colr).cgColor)
            c.addPath(UIBezierPath(roundedRect: CGRect(x: CGFloat(CX) - r * 0.82, y: CGFloat(CY) - r, width: r * 1.64, height: r * 2), cornerRadius: r * 0.5).cgPath); c.fillPath()
        }
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, 92, W - 70, .white, .white, glow: UIColor(white: 0, alpha: 0.35))
        putClock(&L, ck, CY - ck.dh / 2)
        date(&L, s, CY + ck.dh / 2 + 14, .white, size: 20)
        return L
    }

    // MARK: Ay evresi

    static func apLunar(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        var seed: UInt64 = 11
        func r() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((seed >> 33) % 10000) / 10000 }
        for _ in 0..<60 {
            let x = r() * CGFloat(W), y = r() * CGFloat(H), z = 0.8 + r() * 1.4
            c.setFillColor(UIColor(white: 1, alpha: 0.3 + r() * 0.6).cgColor); c.fillEllipse(in: CGRect(x: x, y: y, width: z, height: z))
        }
        let mp = moonPhase()
        let md = moonDisk(250, mp)
        bg.draw(md, CX - 125, 150)
        text(bg, moonName(mp), 2, 20, UIColor(white: 1, alpha: 0.85), cx: CGFloat(CX), cy: 430)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, 80, W - 80, .white, .white)
        putClock(&L, ck, 26)
        date(&L, s, 26 + ck.dh + 6, col(200, 200, 210), size: 20)
        return L
    }

    // MARK: Güneş grafiği

    static func apSolar(_ s: Design) -> Renderer.Layout {
        let e = wxExtra()
        let bg = rows([8, 16, 40], [0, 0, 0]), c = bg.ctx
        let base: CGFloat = 330, amp: CGFloat = 120
        c.setStrokeColor(UIColor(white: 1, alpha: 0.25).cgColor); c.setLineWidth(1.5)
        c.move(to: CGPoint(x: 0, y: base)); c.addLine(to: CGPoint(x: CGFloat(W), y: base)); c.strokePath()
        // gün ekseni: ekranın genişliği bir gün; doğumdan batışa yükselen eğri
        let p = CGMutablePath()
        for x in stride(from: 0, through: W, by: 4) {
            let k = CGFloat(x) / CGFloat(W)
            let y = base - amp * sin((k - 0.25) * 2 * .pi)
            if x == 0 { p.move(to: CGPoint(x: CGFloat(x), y: y)) } else { p.addLine(to: CGPoint(x: CGFloat(x), y: y)) }
        }
        c.addPath(p); c.setStrokeColor(UIColor(white: 1, alpha: 0.7).cgColor); c.setLineWidth(2.5); c.strokePath()
        let cal = Calendar(identifier: .gregorian), now = Date()
        let k = CGFloat(cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)) / 1440
        let sx = k * CGFloat(W), sy = base - amp * sin((k - 0.25) * 2 * .pi)
        let up = sy < base
        c.setFillColor(UIColor(red: 1, green: 0.8, blue: 0.3, alpha: up ? 0.3 : 0.15).cgColor); c.fillEllipse(in: CGRect(x: sx - 22, y: sy - 22, width: 44, height: 44))
        c.setFillColor((up ? UIColor(red: 1, green: 0.85, blue: 0.35, alpha: 1) : UIColor(white: 0.6, alpha: 1)).cgColor)
        c.fillEllipse(in: CGRect(x: sx - 12, y: sy - 12, width: 24, height: 24))
        sunHalf(c, 70, 410, 10, rising: true); text(bg, e.rise, 2, 20, .white, cx: 70, cy: 446)
        sunHalf(c, CGFloat(W) - 70, 410, 10, rising: false); text(bg, e.set, 2, 20, .white, cx: CGFloat(W) - 70, cy: 446)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, 80, W - 80, .white, .white)
        putClock(&L, ck, 30)
        date(&L, s, 30 + ck.dh + 6, Renderer.ui(s), size: 20)
        return L
    }

    // MARK: Çok büyük

    static func apXL(_ s: Design) -> Renderer.Layout {
        let bg = black()
        var L = Renderer.Layout(bg: bg)
        let acc = Renderer.ui(s)
        let hc = clk(s.font, 220, W - 40, acc, acc.withAlphaComponent(0.8))
        let t = Templates.now()
        let x0 = CX - hc.dw
        L.items.append(Renderer.Item(6, hc.hd, x0, 20, type: DataType.hour, dw: hc.dw, dh: hc.dh, sample: t.h, pad2: true))
        L.items.append(Renderer.Item(6, hc.md, x0, H - 20 - hc.dh, type: DataType.minute, dw: hc.dw, dh: hc.dh, sample: t.m, pad2: true))
        return L
    }
    // MARK: Köşeli klasik: ince dakika halkası, köşelerde sıcaklık, ay, aktivite halkaları ve dijital saat

    static func apCorners(_ s: Design) -> Renderer.Layout {
        // AMOLED: saf siyah zemin, canlı renkler, parlayan rakamlar
        let bg = black(), c = bg.ctx
        let cen = CGPoint(x: CGFloat(CX), y: CGFloat(CY))
        let acc = Renderer.ui(s)
        // ince saniye halkası: vurgu renginde, her 5 dakikada parlak çizgi
        for i in 0..<240 {
            let (dx, dy) = ang(CGFloat(i) * 1.5)
            let big = i % 20 == 0, mid = i % 4 == 0
            let r1: CGFloat = 170, r2: CGFloat = big ? 154 : (mid ? 160 : 165)
            c.setStrokeColor((big ? acc : (mid ? acc.withAlphaComponent(0.7) : UIColor(white: 1, alpha: 0.22))).cgColor)
            c.setLineWidth(big ? 3 : 1)
            c.move(to: CGPoint(x: cen.x + dx * r1, y: cen.y + dy * r1)); c.addLine(to: CGPoint(x: cen.x + dx * r2, y: cen.y + dy * r2)); c.strokePath()
        }
        // dakika sayıları
        for i in 0..<12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            text(bg, i == 0 ? "60" : String(format: "%02d", i * 5), 2, 13, acc.withAlphaComponent(0.85), cx: cen.x + dx * 186, cy: cen.y + dy * 186)
        }
        // saat rakamları (1–12), hafif parlamayla
        for i in 1...12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            let p = CGPoint(x: cen.x + dx * 126, y: cen.y + dy * 126)
            let big = i % 3 == 0
            c.saveGState(); c.setShadow(offset: .zero, blur: 10, color: acc.withAlphaComponent(0.8).cgColor)
            text(bg, "\(i)", 2, big ? 44 : 32, .white, cx: p.x, cy: p.y)
            c.restoreGState()
        }
        var L = Renderer.Layout(bg: bg)
        // sağ üst: bağlantı simgesi
        if s.showLink { let ic = Renderer.linkIcons(18); L.items.append(Renderer.Item(5, ic, W - 30 - ic[0].w, 30, type: Renderer.typeLink, sample: 1)) }
        // sol üst: canlı sıcaklık
        let nd = Renderer.digitSet(Renderer.font(2, 30), UIColor(white: 1, alpha: 0.9), UIColor(white: 1, alpha: 0.9))
        let minus = Bitmap(nd.w, nd.h)
        minus.ctx.setFillColor(UIColor.white.cgColor); minus.ctx.fill(CGRect(x: CGFloat(nd.w) * 0.15, y: CGFloat(nd.h) * 0.46, width: CGFloat(nd.w) * 0.7, height: CGFloat(nd.h) * 0.1))
        let wi = 48
        // önce simge, sonra sola dayalı sayı: "☁ 0", "☁ -4" — tek hanede de arada boşluk kalmaz
        let t = Renderer.Item(6, nd.imgs, 24 + wi + 8, 24, type: Weather.typeTemp, align: Align.left, dw: nd.w, dh: nd.h, sample: 22)
        t.minus = minus
        L.items.append(t)
        // canlı hava simgesi (derece işareti yok: zemine çizilince sürüklemede geride kalıyordu)
        // büyük simge: rakamların ortasına hizalı, ay ve güneş net seçilsin
        liveIcon(&L, wi, 24, 24 + nd.h / 2 - wi / 2)
        // sol alt: aktivite halkaları (adım, pil, nabız)
        let rc: [(Int, Int, UIColor, Int)] = [(76, Templates.gaugeSteps, col(255, 30, 90), 7), (56, Templates.gaugeBattery, col(150, 255, 0), 8), (36, Templates.gaugeHeart, col(0, 235, 255), 6)]
        for r in rc {
            L.items.append(Renderer.Item(5, fullRing(r.0, 8, r.2, r.2.withAlphaComponent(0.25)), 62 - r.0 / 2, H - 62 - r.0 / 2, type: r.1, sample: r.3))
        }
        L.batSpot = (right: W - 96, y: 28)
        // sağ alt: dijital saat
        let ck = clk(s.font, 40, 140, UIColor(white: 1, alpha: 0.9), UIColor(white: 1, alpha: 0.9))
        putClock(&L, ck, H - 30 - ck.dh, x: W - 24 - (4 * ck.dw + ck.cw))
        // ibreler: beyaz, ince turuncu saniye
        hands(&L, hour: baton(12, 90, 16, .white), hourLen: 90, minute: baton(9, 148, 20, .white), minuteLen: 148,
              second: needle(166, 34, Renderer.ui(s), 2), secondLen: 166, cap: Renderer.ui(s))
        // "Hava güncellendi": ibrelerin altında kalmasın, en altta küçük bir satır
        L.wxTimeY = H - 25
        L.wxTimeSmall = true
        return L
    }
    // MARK: Modüler Ultra: kenarda saniye çizgileri, büyük saat, bilgiler

    static func edgeTicks(_ c: CGContext, _ col: UIColor, _ dim: UIColor) {
        for i in 0..<60 {
            let p1 = rectPoint(CGFloat(i) * 6, CGRect(x: 6, y: 6, width: W - 12, height: H - 12))
            let p2 = rectPoint(CGFloat(i) * 6, CGRect(x: i % 5 == 0 ? 24 : 16, y: i % 5 == 0 ? 24 : 16, width: W - (i % 5 == 0 ? 48 : 32), height: H - (i % 5 == 0 ? 48 : 32)))
            c.setStrokeColor((i % 5 == 0 ? col : dim).cgColor); c.setLineWidth(i % 5 == 0 ? 3 : 1.5)
            c.move(to: p1); c.addLine(to: p2); c.strokePath()
        }
    }

    static func apUltra(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let acc = Renderer.ui(s)
        edgeTicks(c, acc, UIColor(white: 1, alpha: 0.3))
        let cards: [CGRect] = [CGRect(x: 40, y: 300, width: 160, height: 70), CGRect(x: 210, y: 300, width: 160, height: 70)]
        for k in cards { c.setFillColor(col(24, 24, 28).cgColor); c.addPath(UIBezierPath(roundedRect: k, cornerRadius: 16).cgPath); c.fillPath() }
        bg.draw(Renderer.icon(0, 22, acc), Int(cards[0].minX) + 12, Int(cards[0].midY) - 11)
        bg.draw(Renderer.icon(2, 22, col(80, 230, 110)), Int(cards[1].minX) + 12, Int(cards[1].midY) - 11)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 46, 52, 22, acc)
        liveIcon(&L, 40, W - 136, 44)
        liveTemp(&L, Renderer.digitSet(Renderer.font(2, 28), .white, .white), right: W - 62, y: 50, unitFont: Renderer.font(2, 14), color: .white, unitDY: 2)
        let ck = clk(s.font, 150, W - 80, .white, col(230, 232, 240))
        putClock(&L, ck, 104)
        _ = numberItem(&L, 30, .white, Int(cards[0].minX) + 44, Int(cards[0].midY) - 17, DataType.steps, 6240, Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 30), .white, .white)
        Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, 20), "%", .white), Int(cards[1].minX) + 44 + 3 * nd.w, Int(cards[1].midY) - nd.h / 2, DataType.battery, 85)
        if s.showLink { let ic = Renderer.linkIcons(16); L.items.append(Renderer.Item(5, ic, CX - ic[0].w / 2, H - 80, type: Renderer.typeLink, sample: 1)) }
        return L
    }

    // MARK: Yol bulucu: pusula çerçevesi, köşelerde bilgi

    static func apWayfinder(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let acc = Renderer.ui(s), cen = CGPoint(x: CGFloat(CX), y: CGFloat(CY))
        c.setStrokeColor(UIColor(white: 1, alpha: 0.12).cgColor); c.setLineWidth(34)
        c.addEllipse(in: CGRect(x: cen.x - 178, y: cen.y - 178, width: 356, height: 356)); c.strokePath()
        for i in 0..<72 {
            let (dx, dy) = ang(CGFloat(i) * 5)
            let big = i % 6 == 0
            c.setStrokeColor(UIColor(white: 1, alpha: big ? 0.9 : 0.4).cgColor); c.setLineWidth(big ? 2.5 : 1)
            c.move(to: CGPoint(x: cen.x + dx * 194, y: cen.y + dy * 194)); c.addLine(to: CGPoint(x: cen.x + dx * (big ? 182 : 188), y: cen.y + dy * (big ? 182 : 188))); c.strokePath()
        }
        for (i, t) in ["K", "D", "G", "B"].enumerated() {
            let (dx, dy) = ang(CGFloat(i) * 90)
            text(bg, t, 2, 22, i == 0 ? acc : .white, cx: cen.x + dx * 172, cy: cen.y + dy * 172)
        }
        for i in [30, 60, 120, 150, 210, 240, 300, 330] {
            let (dx, dy) = ang(CGFloat(i))
            text(bg, "\(i)", 2, 13, UIColor(white: 1, alpha: 0.7), cx: cen.x + dx * 172, cy: cen.y + dy * 172)
        }
        for i in 1...12 where i % 3 != 0 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            c.setFillColor(UIColor.white.cgColor); c.fillEllipse(in: CGRect(x: cen.x + dx * 130 - 5, y: cen.y + dy * 130 - 5, width: 10, height: 10))
        }
        for i in [12, 3, 6, 9] {
            let (dx, dy) = ang(CGFloat(i % 12) * 30)
            text(bg, "\(i)", 2, 34, .white, cx: cen.x + dx * 128, cy: cen.y + dy * 128)
        }
        bg.draw(Renderer.icon(0, 20, acc), 20, H - 70)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 20, 16, 20, acc)
        let nd = Renderer.digitSet(Renderer.font(2, 22), .white, .white)
        Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, 15), "%", .white), W - 40, 16, DataType.battery, 85)
        _ = numberItem(&L, 22, .white, 20, H - 44, DataType.steps, 6240, Align.left)
        liveIcon(&L, 34, W - 112, H - 74)
        liveTemp(&L, nd, right: W - 40, y: H - 46, unitFont: Renderer.font(2, 12), color: .white, unitDY: 1)
        if s.showLink { let ic = Renderer.linkIcons(14); L.items.append(Renderer.Item(5, ic, CX - ic[0].w / 2, CY + 52, type: Renderer.typeLink, sample: 1)) }
        hands(&L, hour: baton(12, 92, 16, .white), hourLen: 92, minute: baton(9, 150, 20, .white), minuteLen: 150,
              second: needle(160, 30, acc, 2), secondLen: 160, cap: acc)
        return L
    }

    // MARK: Kaşif: büyük 12-3-6-9, yeşil sinyal noktaları

    static func apExplorer(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let green = col(60, 230, 90), cen = CGPoint(x: CGFloat(CX), y: CGFloat(CY))
        ticks(c, 192, 14, 6, .white, UIColor(white: 1, alpha: 0.35), 4, 1.5)
        for i in [12, 3, 6, 9] {
            let (dx, dy) = ang(CGFloat(i % 12) * 30)
            text(bg, "\(i)", 2, 64, .white, cx: cen.x + dx * 140, cy: cen.y + dy * 140)
        }
        // sinyal noktaları (süs)
        for k in 0..<4 {
            c.setFillColor(green.withAlphaComponent(k < 3 ? 1 : 0.3).cgColor)
            c.fillEllipse(in: CGRect(x: cen.x - 36 + CGFloat(k) * 20, y: cen.y - 92, width: 12, height: 12))
        }
        var L = Renderer.Layout(bg: bg)
        if s.date { Templates.date(&L, s, 2, CX, CY + 62, 20, center: true, dayColor: green) }
        hands(&L, hour: baton(14, 100, 16, .white), hourLen: 100, minute: baton(10, 162, 20, .white), minuteLen: 162,
              second: needle(180, 30, green, 2.4), secondLen: 180, cap: green)
        return L
    }

    // MARK: Aktivite dijital: büyük halkalar, sağda değerler

    static func apActivityDigital(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let red = col(255, 30, 90), green = col(150, 255, 0), cyan = col(0, 235, 255)
        text(bg, "ADIM", 2, 14, red, cx: 330, cy: 250)
        text(bg, "PİL", 2, 14, green, cx: 330, cy: 330)
        text(bg, "NABIZ", 2, 14, cyan, cx: 330, cy: 410)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 26, 34, 22, Renderer.ui(s))
        let ck = clk(s.font, 70, 220, .white, .white)
        putClock(&L, ck, 24, x: W - 24 - (4 * ck.dw + ck.cw))
        let cy = 330
        for r in [(220, Templates.gaugeSteps, red, 7), (164, Templates.gaugeBattery, green, 8), (108, Templates.gaugeHeart, cyan, 6)] as [(Int, Int, UIColor, Int)] {
            L.items.append(Renderer.Item(5, fullRing(r.0, 24, r.2, r.2.withAlphaComponent(0.22)), 130 - r.0 / 2, cy - r.0 / 2, type: r.1, sample: r.3))
        }
        // değerler aynı renk ve boyutta: rakam resimleri bir kez yazılır (saatin resim sınırı için)
        _ = numberItem(&L, 30, .white, 330, 262, DataType.steps, 6240, Align.center)
        _ = numberItem(&L, 30, .white, 330, 342, DataType.battery, 85, Align.center)
        _ = numberItem(&L, 30, .white, 330, 422, DataType.heart, 72, Align.center)
        return L
    }

    // MARK: Kaleydoskop: simetrik renk deseni, ortada saat

    static func apKaleido(_ s: Design) -> Renderer.Layout {
        let a = accRGB(s)
        let bg = black(), c = bg.ctx
        let cen = CGPoint(x: CGFloat(CX), y: CGFloat(CY))
        let pal: [[Double]] = [a, [255 - a[0] * 0.5, a[1] * 0.6, 255 - a[2] * 0.3], [a[2], a[0], a[1]], [255, 210, 80], [40, 220, 200]]
        var seed: UInt64 = 21
        func r() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((seed >> 33) % 10000) / 10000 }
        let n = 12
        for layer in 0..<6 {
            let rad = 300 - CGFloat(layer) * 44
            let col0 = uc(pal[layer % pal.count])
            let tw = 0.2 + r() * 0.5, sp = r() * 0.6
            for k in 0..<n {
                let a0 = CGFloat(k) / CGFloat(n) * 2 * .pi + (layer % 2 == 0 ? 0 : .pi / CGFloat(n))
                let p = CGMutablePath()
                p.move(to: cen)
                p.addLine(to: CGPoint(x: cen.x + cos(a0 - tw * 0.26) * rad, y: cen.y + sin(a0 - tw * 0.26) * rad))
                p.addLine(to: CGPoint(x: cen.x + cos(a0 + sp * 0.1) * rad * 0.8, y: cen.y + sin(a0 + sp * 0.1) * rad * 0.8))
                p.addLine(to: CGPoint(x: cen.x + cos(a0 + tw * 0.26) * rad, y: cen.y + sin(a0 + tw * 0.26) * rad))
                p.closeSubpath()
                c.addPath(p); c.setFillColor(col0.withAlphaComponent(0.85).cgColor); c.fillPath()
            }
        }
        c.setFillColor(UIColor(white: 0, alpha: 0.82).cgColor); c.fillEllipse(in: CGRect(x: cen.x - 140, y: cen.y - 80, width: 280, height: 160))
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, 84, 240, .white, .white)
        putClock(&L, ck, CY - ck.dh / 2 - 8)
        date(&L, s, CY + ck.dh / 2 - 4, .white, size: 18)
        return L
    }

    // MARK: Gradyan dijital: renk geçişli dev saat

    static func apGradDigital(_ s: Design) -> Renderer.Layout {
        let a = accRGB(s)
        let bg = Bitmap(W, H)
        Themes.paint(bg) { x, y in
            let d = sqrt(pow(x - Double(CX), 2) + pow(y - Double(H) * 1.1, 2)) / 600
            return Themes.lerp([min(255, a[0] + 40), min(255, a[1] + 40), min(255, a[2] + 40)], [0, 0, 0], min(1, d))
        }
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 30, 40, 24, .white)
        let top = col(255, 255, 255), bot = uc([a[0] * 0.5 + 127, a[1] * 0.5 + 127, a[2] * 0.5 + 127])
        let hc = clk(s.font, 190, 2000, top, bot)
        let t = Templates.now()
        L.items.append(Renderer.Item(6, hc.hd, 30, 90, type: DataType.hour, dw: hc.dw, dh: hc.dh, sample: t.h, pad2: true))
        L.items.append(Renderer.Item(6, hc.md, 30, 90 + hc.dh + 4, type: DataType.minute, dw: hc.dw, dh: hc.dh, sample: t.m, pad2: true))
        return L
    }
}
