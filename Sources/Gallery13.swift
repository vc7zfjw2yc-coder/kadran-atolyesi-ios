import UIKit

/// Tema galerisi, on üçüncü paket. Design: Ali Kıyak
extension Gallery {
    static let extra12: [(String, String, Build)] = [
        ("Gökkuşağı çentik", "Analog", { rainbowTicks($0) }),
        ("Kontrol paneli", "Dijital", { widgetBoard($0) }),
        ("Akıllı yığın", "Apple tarzı", { smartStack($0) }),
        ("Takvimli yığın", "Apple tarzı", { smartStack($0, calendar: true) }),
        ("Kalp ritmi", "Apple tarzı", { heartFace($0) }),
    ]

    /// Siyah zemin, kenarda gökkuşağı renkli çentikler, üstte küçük sarı dijital saat, sağda sarı tarih kapsülü
    static func rainbowTicks(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let yellow = col(255, 214, 10)
        c.setLineCap(.round)
        for i in 0..<60 {
            let deg = CGFloat(i) * 6
            let major = i % 5 == 0
            let p1 = rectPoint(deg, CGRect(x: 10, y: 10, width: W - 20, height: H - 20))
            let inset: CGFloat = major ? 44 : 26
            let p2 = rectPoint(deg, CGRect(x: inset, y: inset, width: CGFloat(W) - inset * 2, height: CGFloat(H) - inset * 2))
            let hue = deg / 360
            c.setStrokeColor(UIColor(hue: hue, saturation: 0.85, brightness: 1, alpha: major ? 1 : 0.55).cgColor)
            c.setLineWidth(major ? 7 : 3)
            c.move(to: p1); c.addLine(to: p2); c.strokePath()
        }
        // sağda tarih kapsülü
        let cap = CGRect(x: CX + 70, y: CY - 26, width: 104, height: 52)
        c.setFillColor(yellow.cgColor); c.addPath(UIBezierPath(roundedRect: cap, cornerRadius: 26).cgPath); c.fillPath()
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 34, 120, yellow, yellow)
        putClock(&L, ck, 120, x: CX - 100)
        dayDate(&L, Int(cap.minX) + 14, Int(cap.midY) - 13, 24, col(20, 20, 20), col(20, 20, 20))
        hands(&L, hour: baton(14, 104, 16, .white), hourLen: 104, minute: baton(10, 166, 18, .white), minuteLen: 166,
              second: needle(176, 28, col(255, 70, 60), 2.5), secondLen: 176, cap: .white)
        return L
    }

    /// SF Symbols simgesini zemine çiz
    static func sym(_ b: Bitmap, _ name: String, _ size: CGFloat, _ color: UIColor, cx: CGFloat, cy: CGFloat) {
        guard let im = UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: size, weight: .semibold))?
            .withTintColor(color, renderingMode: .alwaysOriginal) else { return }
        b.withUIKit { im.draw(in: CGRect(x: cx - im.size.width / 2, y: cy - im.size.height / 2, width: im.size.width, height: im.size.height)) }
    }

    /// Kare kare bilgi kutuları: büyük saat, tarih, mor gün kapsülü, uyku/adım/kalori/nabız kutuları, alt sırada uygulama simgeleri
    static func widgetBoard(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let tile = col(44, 44, 52), purple = col(98, 90, 240)
        func box(_ r: CGRect, _ fill: UIColor = col(44, 44, 52), _ rad: CGFloat = 22) { card(c, r, fill, rad) }
        // gün kapsülü
        let pill = CGRect(x: 138, y: 178, width: 134, height: 34)
        box(pill, purple, 17)
        // kutular
        let sleep = CGRect(x: 14, y: 226, width: 120, height: 172)
        let steps = CGRect(x: 144, y: 226, width: 132, height: 80), kcal = CGRect(x: 286, y: 226, width: 110, height: 80)
        let heart = CGRect(x: 144, y: 316, width: 132, height: 82), apps = CGRect(x: 286, y: 316, width: 110, height: 82)
        for r in [sleep, steps, kcal, heart, apps] { box(r) }
        _ = tile
        // uyku
        sym(bg, "moon.zzz.fill", 50, col(170, 80, 255), cx: sleep.midX, cy: sleep.midY - 20)
        text(bg, "UYKU", 2, 20, .white, cx: sleep.midX, cy: sleep.maxY - 30)
        // adım
        box(CGRect(x: steps.minX + 10, y: steps.minY + 10, width: 40, height: 40), col(40, 120, 255), 10)
        sym(bg, "figure.walk", 22, .white, cx: steps.minX + 30, cy: steps.minY + 30)
        text(bg, "ADIM", 2, 14, UIColor(white: 1, alpha: 0.7), cx: steps.minX + 30, cy: steps.maxY - 14)
        // kalori
        box(CGRect(x: kcal.minX + 10, y: kcal.minY + 10, width: 40, height: 40), col(255, 150, 30), 10)
        sym(bg, "flame.fill", 22, .white, cx: kcal.minX + 30, cy: kcal.minY + 30)
        text(bg, "KCAL", 2, 14, UIColor(white: 1, alpha: 0.7), cx: kcal.minX + 30, cy: kcal.maxY - 14)
        // nabız: başlık ve EKG çizgisi
        leftText(bg, "NABIZ", 2, 16, .white, x: heart.minX + 12, cy: heart.minY + 20)
        c.setStrokeColor(col(255, 60, 60).cgColor); c.setLineWidth(2.5); c.setLineJoin(.round)
        let y0 = heart.maxY - 22, x0 = heart.minX + 10, w = heart.width - 20
        let pts: [(CGFloat, CGFloat)] = [(0, 0), (0.25, 0), (0.32, -10), (0.38, 12), (0.46, -22), (0.52, 14), (0.58, 0), (0.75, 0), (0.8, -6), (0.85, 0), (1, 0)]
        c.move(to: CGPoint(x: x0, y: y0)); for p in pts { c.addLine(to: CGPoint(x: x0 + w * p.0, y: y0 + p.1)) }; c.strokePath()
        // uygulama ızgarası (süs)
        let ac: [(UIColor, String)] = [(col(255, 160, 30), "alarm.fill"), (col(255, 90, 40), "drop.fill"), (col(60, 200, 90), "phone.fill"), (col(210, 210, 220), "gearshape.fill")]
        for (k, a) in ac.enumerated() {
            let r = CGRect(x: apps.minX + 8 + CGFloat(k % 2) * 50, y: apps.minY + 6 + CGFloat(k / 2) * 38, width: 44, height: 32)
            box(r, a.0, 9)
            sym(bg, a.1, 16, k == 3 ? col(80, 80, 90) : .white, cx: r.midX, cy: r.midY)
        }
        // alt sıra
        let bottom: [(UIColor, String, String)] = [(col(240, 60, 60), "music.note", "MÜZİK"), (col(60, 200, 90), "person.crop.circle.fill", "REHBER"), (col(70, 80, 240), "message.fill", "SMS")]
        for (k, a) in bottom.enumerated() {
            let cx = CGFloat(CX) + CGFloat(k - 1) * 100, cy: CGFloat = 436
            c.setFillColor(a.0.cgColor); c.addPath(UIBezierPath(roundedRect: CGRect(x: cx - 26, y: cy - 26, width: 52, height: 52), cornerRadius: 16).cgPath); c.fillPath()
            sym(bg, a.1, 24, .white, cx: cx, cy: cy)
            text(bg, a.2, 2, 13, .white, cx: cx, cy: cy + 40)
        }
        var L = Renderer.Layout(bg: bg)
        // üst: pil
        L.batSpot = (right: CX + 10, y: 14)
        // saat
        let ck = clk(2, 104, W - 90, .white, .white)
        putClock(&L, ck, 44)
        // sol: gün/ay sayıyla
        let nd = Renderer.digitSet(Renderer.font(2, 26), .white, .white)
        L.items.append(Renderer.Item(6, nd.imgs, 18, 180, type: DataType.day, dw: nd.w, dh: nd.h, sample: Templates.now().day, pad2: true))
        let sl = Renderer.textImage(Renderer.font(2, 26), "/", .white)
        L.items.append(Renderer.Item(4, [sl], 18 + 2 * nd.w + 1, 180))
        let mons = (1...12).map { Renderer.textImage(Renderer.font(2, 26), String(format: "%02d", $0), .white) }
        L.items.append(Renderer.Item(5, mons, 18 + 2 * nd.w + sl.w + 2, 180, type: DataType.month, sample: Templates.now().month))
        // gün kapsülü içinde tam gün adı
        let dayNames = Renderer.wordSet(Renderer.font(2, 20), ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"], .white)
        L.items.append(Renderer.Item(5, dayNames.imgs, Int(pill.midX) - dayNames.w / 2, Int(pill.midY) - dayNames.h / 2, type: DataType.weekday, sample: Templates.now().dow))
        // sağ: ay adı
        let monNames = Renderer.wordSet(Renderer.font(2, 20), ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"], .white)
        L.items.append(Renderer.Item(5, monNames.imgs, W - 18 - monNames.w, 184, type: DataType.month, sample: Templates.now().month))
        // değerler
        _ = numberItem(&L, 28, .white, Int(steps.minX) + 60, Int(steps.minY) + 14, DataType.steps, 6240, Align.left)
        _ = numberItem(&L, 26, .white, Int(kcal.minX) + 58, Int(kcal.minY) + 16, DataType.kcal, 320, Align.left)
        _ = numberItem(&L, 30, .white, Int(heart.maxX) - 14, Int(heart.minY) + 8, DataType.heart, 72, Align.right)
        return L
    }

    /// Yarım daire gösterge (soldan üstten sağa), ucunda nokta: 11 kare
    static func arcFrames(_ w: Int, _ lw: CGFloat, _ color: UIColor, _ track: UIColor) -> [Bitmap] {
        let h = w / 2 + Int(lw) + 4
        let cen = CGPoint(x: CGFloat(w) / 2, y: CGFloat(w) / 2 + 2)
        let r = CGFloat(w) / 2 - lw / 2 - 2
        return (0...10).map { i in
            let b = Bitmap(w, h), c = b.ctx
            c.setLineWidth(lw); c.setLineCap(.round)
            c.setStrokeColor(track.cgColor); c.addArc(center: cen, radius: r, startAngle: .pi, endAngle: 2 * .pi, clockwise: false); c.strokePath()
            let a = CGFloat.pi + CGFloat(i) / 10 * .pi
            if i > 0 { c.setStrokeColor(color.cgColor); c.addArc(center: cen, radius: r, startAngle: .pi, endAngle: a, clockwise: false); c.strokePath() }
            let kp = CGPoint(x: cen.x + cos(a) * r, y: cen.y + sin(a) * r)
            c.setFillColor(color.cgColor); c.fillEllipse(in: CGRect(x: kp.x - lw * 0.75, y: kp.y - lw * 0.75, width: lw * 1.5, height: lw * 1.5))
            return b
        }
    }

    /// Apple tarzı akıllı yığın: solda alt alta gün/ay/gün adı, sağda çentikli daire içinde saat, altta yeşil gösterge kartı
    static func smartStack(_ s: Design, calendar: Bool = false) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let mint = col(80, 230, 200)
        // sağ üst daire: çentikler (takvimli sürümde yerine aylık takvim)
        let dc = CGPoint(x: 290, y: 128), dr: CGFloat = 104
        do {
        c.setFillColor(col(18, 18, 20).cgColor); c.fillEllipse(in: CGRect(x: dc.x - dr, y: dc.y - dr, width: dr * 2, height: dr * 2))
        c.setLineCap(.round)
        for i in 0..<60 {
            let (dx, dy) = ang(CGFloat(i) * 6)
            let major = i % 5 == 0
            c.setStrokeColor(UIColor(white: 1, alpha: major ? 0.9 : 0.45).cgColor); c.setLineWidth(major ? 3 : 1.6)
            c.move(to: CGPoint(x: dc.x + dx * (dr - 6), y: dc.y + dy * (dr - 6))); c.addLine(to: CGPoint(x: dc.x + dx * (dr - (major ? 20 : 14)), y: dc.y + dy * (dr - (major ? 20 : 14)))); c.strokePath()
        }
        }
        // takvimli sürüm: adım kartı yerine aylık takvim kartı
        let calR = CGRect(x: 22, y: 246, width: W - 44, height: 194)
        if calendar { drawMonth(bg, calR, mint, scale: CGFloat(min(max(s.size("takvim"), 0.7), 1.6))) }
        // alt kart yığını
        let cardR = CGRect(x: 22, y: 262, width: W - 44, height: 150)
        if !calendar {
        c.saveGState()
        c.addPath(UIBezierPath(roundedRect: cardR, cornerRadius: 26).cgPath); c.clip()
        let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [col(30, 70, 66).cgColor, col(14, 26, 28).cgColor] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(grad, start: CGPoint(x: 0, y: cardR.minY), end: CGPoint(x: 0, y: cardR.maxY), options: [])
        c.restoreGState()
        c.setStrokeColor(UIColor(white: 1, alpha: 0.15).cgColor); c.setLineWidth(1.5)
        c.addPath(UIBezierPath(roundedRect: cardR, cornerRadius: 26).cgPath); c.strokePath()
        leftText(bg, "Adım", 2, 26, .white, x: 196, cy: cardR.minY + 52)
        leftText(bg, "Hedefe doğru", 2, 22, mint, x: 196, cy: cardR.minY + 90)
        }
        // kartın altındaki simgeler
        var L = Renderer.Layout(bg: bg)
        // sol üst: 1 / NİS / ÇAR alt alta
        _ = numberItem(&L, 44, .white, 28, 46, DataType.day, Templates.now().day, Align.left)
        let mw = Renderer.wordSet(Renderer.font(2, 44), Renderer.months, .white)
        L.items.append(Renderer.Item(5, mw.imgs, 28, 100, type: DataType.month, sample: Templates.now().month))
        let dw = Renderer.wordSet(Renderer.font(2, 44), Renderer.days, .white)
        L.items.append(Renderer.Item(5, dw.imgs, 28, 160, type: DataType.weekday, sample: Templates.now().dow))
        // dairedeki saat
        let ck = clk(2, 52, Int(dr * 1.45), .white, .white)
        putClock(&L, ck, Int(dc.y) - ck.dh / 2, x: Int(dc.x) - (4 * ck.dw + ck.cw) / 2)
        if calendar {
            if s.showWeather { _ = weatherChip(&L, right: W / 2 + 70, y: H - 56, size: 24) }
            L.batSpot = (right: 130, y: H - 56)
            L.wxTimeY = 224
            return L
        }
        // gösterge ve adım
        let arc = arcFrames(130, 16, mint, UIColor(white: 1, alpha: 0.18))
        let n0 = L.items.count
        L.items.append(Renderer.Item(5, arc, 44, Int(cardR.minY) + 34, type: Templates.gaugeSteps, sample: 7))
        _ = numberItem(&L, 24, mint, 109, Int(cardR.minY) + 88, DataType.steps, 6240, Align.center)
        for it in L.items[n0...] { it.tag = "kart" }   // gösterge ve sayı tek parça: kart içinde birlikte kalsın
        // hava: altta ortada, pil solda, bağlantı sağda; "Hava güncellendi" kartın üstünde
        if s.showWeather { _ = weatherChip(&L, right: W / 2 + 76, y: H - 66, size: 26) }
        L.batSpot = (right: 136, y: H - 66)
        L.wxTimeY = 226
        return L
    }

    /// Apple tarzı kalp ritmi: kırmızı ışıltılı zemin, büyük kalp içinde nabız, altta noktalı geçmiş çizgisi
    static func heartFace(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let cx = Double(W) / 2, cy = 230.0
        Themes.paint(bg) { x, y in
            let d = hypot(x - cx, y - cy) / 360
            let k = max(0, 1 - d)
            return [20 + 150 * k * k, 4 + 20 * k * k, 6 + 22 * k * k]
        }
        let c = bg.ctx
        // kalp katmanları (dıştan içe)
        func heart(_ sc: CGFloat, _ color: UIColor) {
            let w = 300 * sc, h = 270 * sc, ox = CGFloat(cx) - w / 2, oy = CGFloat(cy) - h * 0.48
            let p = UIBezierPath()
            p.move(to: CGPoint(x: ox + w / 2, y: oy + h))
            p.addCurve(to: CGPoint(x: ox + w / 2, y: oy + h * 0.22), controlPoint1: CGPoint(x: ox - w * 0.25, y: oy + h * 0.5), controlPoint2: CGPoint(x: ox + w * 0.15, y: oy - h * 0.2))
            p.addCurve(to: CGPoint(x: ox + w / 2, y: oy + h), controlPoint1: CGPoint(x: ox + w * 0.85, y: oy - h * 0.2), controlPoint2: CGPoint(x: ox + w * 1.25, y: oy + h * 0.5))
            c.setFillColor(color.cgColor); c.addPath(p.cgPath); c.fillPath()
        }
        heart(1.25, col(150, 20, 28, 0.35)); heart(1.1, col(185, 28, 36, 0.55)); heart(0.95, col(215, 40, 46)); heart(0.8, col(235, 60, 60))
        text(bg, "v/dk.", 2, 22, .white, cx: CGFloat(cx), cy: CGFloat(cy) + 52)
        // noktalı geçmiş
        let base: CGFloat = 430
        c.setStrokeColor(UIColor(white: 1, alpha: 0.35).cgColor); c.setLineWidth(1); c.setLineDash(phase: 0, lengths: [3, 5])
        for y in [base - 40, base + 10] { c.move(to: CGPoint(x: 20, y: y)); c.addLine(to: CGPoint(x: CGFloat(W - 60), y: y)); c.strokePath() }
        c.setLineDash(phase: 0, lengths: [])
        text(bg, "70", 2, 16, UIColor(white: 1, alpha: 0.7), cx: CGFloat(W) - 36, cy: base - 40)
        text(bg, "60", 2, 16, UIColor(white: 1, alpha: 0.7), cx: CGFloat(W) - 36, cy: base + 10)
        let pts: [CGFloat] = [-30, -22, -12, -4, 2, 6, -2, -10, -6, 4, 12, 8, 2, -6, -12, -8, 0, 6, 10, 4, -4, -10, -14, -8, -2, 4, 8]
        for (i, v) in pts.enumerated() {
            let x = 24 + CGFloat(i) * 12.5
            c.setFillColor(col(255, 80, 70).cgColor); c.fillEllipse(in: CGRect(x: x - 3.5, y: base - 15 + v - 3.5, width: 7, height: 7))
        }
        leftText(bg, "Dakikalık geçmiş", 2, 18, UIColor(white: 1, alpha: 0.8), x: 20, cy: base + 40)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 34, 130, .white, .white)
        putClock(&L, ck, 22, x: W - 26 - (4 * ck.dw + ck.cw))
        _ = numberItem(&L, 84, .white, Int(cx), Int(cy) - 22, DataType.heart, 62, Align.center)
        return L
    }

    /// Aylık takvim: başlıkta saat yeri, gün baş harfleri, bugünün günü renkli dairede. Gün değişince kadran yeniden gönderilir.
    /// scale: kullanıcının seçtiği takvim yazı boyutu (1 = varsayılan, varsayılan da eskisinden %20 büyük)
    static func drawMonth(_ bg: Bitmap, _ r: CGRect, _ acc: UIColor, scale: CGFloat = 1) {
        let k = scale * 1.2
        let c = bg.ctx
        card(c, r, col(18, 18, 22), 24)
        let cal = Calendar(identifier: .gregorian)
        let now = Date()
        let comps = cal.dateComponents([.year, .month], from: now)
        let first = cal.date(from: comps)!
        let days = cal.range(of: .day, in: .month, for: now)!.count
        let today = cal.component(.day, from: now)
        let lead = (cal.component(.weekday, from: first) + 5) % 7   // pazartesi = 0
        let fmt = DateFormatter(); fmt.locale = Locale(identifier: "tr_TR"); fmt.dateFormat = "LLLL yyyy"
        leftText(bg, fmt.string(from: now).capitalized(with: Locale(identifier: "tr_TR")), 2, min(26, 18 * k), acc, x: r.minX + 16, cy: r.minY + 18)
        var used: [Int] = []
        for d in 1...days { if let t = CalMarks.get(cal.date(byAdding: .day, value: d - 1, to: first)!), !used.contains(t) { used.append(t) } }
        var lx = r.maxX - 14
        for t in used.prefix(2).reversed() {
            let nm = CalMarks.types[min(t, CalMarks.types.count - 1)].name
            let im = Renderer.textImage(Renderer.font(2, min(17, 13 * k)), nm, UIColor(white: 1, alpha: 0.85))
            lx -= CGFloat(im.w); bg.draw(im, Int(lx), Int(r.minY + 20) - im.h / 2)
            lx -= 14; c.setFillColor(CalMarks.uiColor(t).cgColor); c.fillEllipse(in: CGRect(x: lx, y: r.minY + 15, width: 10, height: 10))
            lx -= 12
        }
        let fs = 15 * k                       // gün rakamları
        let hs = min(18, 13 * k)              // gün başlıkları (P S Ç…)
        let top = r.minY + 32
        let cw = (r.width - 16) / 7
        let rows = Int(ceil(Double(lead + days) / 7))
        let hh = hs + 6
        let rh = (r.maxY - 6 - (top + hh)) / CGFloat(rows)
        for (i, d) in ["P", "S", "Ç", "P", "C", "C", "P"].enumerated() {
            text(bg, d, 2, hs, i >= 5 ? col(255, 120, 110) : UIColor(white: 1, alpha: 0.55), cx: r.minX + 8 + cw * (CGFloat(i) + 0.5), cy: top + hh / 2)
        }
        for d in 1...days {
            let k = lead + d - 1
            let x = r.minX + 8 + cw * (CGFloat(k % 7) + 0.5), y = top + hh + rh * (CGFloat(k / 7) + 0.5)
            let rr = min(cw / 2, max(rh / 2, fs * 0.72))
            let dd = cal.date(byAdding: .day, value: d - 1, to: first)!
            let mark = CalMarks.get(dd)
            if let mk = mark, d != today {
                c.setFillColor(CalMarks.uiColor(mk).cgColor)
                c.fillEllipse(in: CGRect(x: x - rr, y: y - rr, width: rr * 2, height: rr * 2))
            }
            if d == today {
                c.setFillColor(acc.cgColor)
                c.fillEllipse(in: CGRect(x: x - rr, y: y - rr, width: rr * 2, height: rr * 2))
                if let mk = mark { c.setStrokeColor(CalMarks.uiColor(mk).cgColor); c.setLineWidth(3); c.strokeEllipse(in: CGRect(x: x - rr - 2, y: y - rr - 2, width: rr * 2 + 4, height: rr * 2 + 4)) }
            }
            let wk = k % 7 >= 5
            var tc: UIColor = UIColor.white
            if d == today { tc = col(10, 30, 28) } else if mark == nil && wk { tc = col(255, 140, 130) }
            text(bg, "\(d)", 2, fs, tc, cx: x, cy: y)
        }
    }
}
