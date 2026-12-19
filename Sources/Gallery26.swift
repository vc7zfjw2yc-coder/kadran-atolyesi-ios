import UIKit

/// Tema galerisi, yirmi altıncı paket: "Yeni Apple tarzı" bölümü (öneri 181–204). Apple Watch kadranlarından esinlenildi,
/// birebir kopya değil. Design: Ali Kıyak
extension Gallery {
    static let catNewApple = "Yeni Apple tarzı"

    static let extra26: [(String, String, Build)] = [
        ("Kompakt modüler", catNewApple, { naCompact($0) }),
        ("İnfograf köşe", catNewApple, { naInfoCorner($0) }),
        ("Kaliforniya krem", catNewApple, { naCalifornia($0) }),
        ("Faydalı", catNewApple, { naUtility($0) }),
        ("Meridyen ak", catNewApple, { naMeridian($0) }),
        ("Yol bulucu turuncu", catNewApple, { naWayfinder($0) }),
        ("Güneş eğrisi", catNewApple, { naSolar($0) }),
        ("Tipografi", catNewApple, { naTypo($0) }),
        ("İkili rakam", catNewApple, { naNumeralsDuo($0) }),
        ("Aktivite dijital yeni", catNewApple, { naActivityDigital($0) }),
        ("Kronograf pro", catNewApple, { naChronoPro($0) }),
        ("Basit siyah", catNewApple, { naSimple($0) }),
        ("Modüler ikili yeni", catNewApple, { naModularDuo($0) }),
        ("Ultra modüler yeni", catNewApple, { naUltra($0) }),
        ("Renk paleti", catNewApple, { naPalette($0) }),
        ("Kontur", catNewApple, { naContour($0) }),
        ("Gradyan mor mavi", catNewApple, { naGradient($0) }),
        ("Metropol krem", catNewApple, { naMetro($0) }),
        ("Aktivite analog yeni", catNewApple, { naActivityAnalog($0) }),
        ("Sayı ölçüsü", catNewApple, { naBigNumeral($0) }),
        ("Kronograf siyah", catNewApple, { naChronoBlack($0) }),
        ("Saydam modüler", catNewApple, { naGlassModular($0) }),
        ("Saat odası", catNewApple, { naRoom($0) }),
        ("Tam ekran saat", catNewApple, { naFullScreen($0) }),
    ]
    static let extra26Names = extra26.map { $0.0 }

    static let aOrange = col(255, 159, 10), aRed = col(255, 55, 95), aGreen = col(48, 209, 88), aBlue = col(10, 132, 255)
    static let aCyan = col(100, 210, 255), aPurple = col(191, 90, 242), aYellow = col(255, 214, 10), aTile = col(28, 28, 30)
    static let aGray = col(142, 142, 147)

    // MARK: yardımcılar

    /// Standart Apple tarzı ibreler: beyaz akrep yelkovan, renkli saniye
    static func aHands(_ L: inout Renderer.Layout, hour: UIColor = .white, minute: UIColor = .white, second: UIColor? = aOrange, cap: UIColor = aOrange, scale: CGFloat = 1) {
        hands(&L, hour: roundBar(13, Int(82 * scale), 16, hour), hourLen: Int(82 * scale), minute: roundBar(9, Int(124 * scale), 16, minute), minuteLen: Int(124 * scale),
              second: second.map { needle(Int(166 * scale), 28, $0, 3) }, secondLen: Int(166 * scale), cap: cap)
    }

    /// Küçük yuvarlak gösterge: koyu daire, canlı halka (gauge) ya da yalnız iz
    static func aComp(_ L: inout Renderer.Layout, _ bg: Bitmap, cx: Int, cy: Int, r: Int, color: UIColor, gauge: Int?, lw: CGFloat = 7) {
        let c = bg.ctx
        c.setFillColor(aTile.cgColor); c.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
        if let g = gauge {
            let d = 2 * r + 2
            let it = Renderer.Item(5, fullRing(d, lw, color, color.withAlphaComponent(0.2)), cx - d / 2, cy - d / 2, type: g, sample: 7)
            it.tag = "halka"
            L.items.append(it)
        } else {
            c.setStrokeColor(color.withAlphaComponent(0.35).cgColor); c.setLineWidth(lw)
            c.strokeEllipse(in: CGRect(x: CGFloat(cx - r) + lw / 2 + 1, y: CGFloat(cy - r) + lw / 2 + 1, width: CGFloat(2 * r) - lw - 2, height: CGFloat(2 * r) - lw - 2))
        }
    }

    static func aPct(_ L: inout Renderer.Layout, size: CGFloat, color: UIColor, cx: Int, cy: Int) {
        let nd = Renderer.digitSet(Renderer.font(2, size), color, color)
        let pctImg = Renderer.textImage(Renderer.font(2, size * 0.62), "%", color)
        Templates.pctNumber(&L, nd, pctImg, cx + (3 * nd.w + pctImg.w) / 2 - pctImg.w, cy - nd.h / 2, DataType.battery, 85)
    }

    static func aNum(_ L: inout Renderer.Layout, _ type: Int, size: CGFloat, color: UIColor, x: Int, cy: Int, align: Int, sample: Int = 72) {
        let nd = Renderer.digitSet(Renderer.font(2, size), color, color)
        L.items.append(Renderer.Item(6, nd.imgs, x, cy - nd.h / 2, type: type, align: align, dw: nd.w, dh: nd.h, sample: sample))
    }

    /// Ortalı "CMT 19"
    static func aDayCentered(_ L: inout Renderer.Layout, size: CGFloat, color: UIColor, cy: Int) {
        dayNumCentered(&L, Renderer.days, size: size, color: color, cy: cy, gap: 8)
    }

    static func aRadialText(_ b: Bitmap, _ items: [(String, Int)], r: CGFloat, font: Int, size: CGFloat, color: (Int) -> UIColor) {
        for (t, i) in items {
            let (dx, dy) = ang(CGFloat(i) * 30)
            text(b, t, font, size, color(i), cx: CGFloat(CX) + dx * r, cy: CGFloat(CY) + dy * r)
        }
    }

    // MARK: 181 · Kompakt modüler

    static func naCompact(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let box = CGRect(x: 26, y: 105, width: W - 52, height: 226)
        card(c, box, aTile, 41)
        label(bg, "HAVA ·", 20, aCyan, x: box.minX + 26, cy: box.minY + 34)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 38, 28, 24, aRed, aRed)
        let ck = clk(2, 46, 180, .white, .white)
        putClock(&L, ck, 26, x: W - 38 - (4 * ck.dw + ck.cw))
        cityLive(&L, bg, size: 20, color: aCyan, x: Int(box.minX) + 96, cy: Int(box.minY) + 34, align: Align.left, maxW: 230)
        liveTemp(&L, 76, .white, x: Int(box.minX) + 26, y: Int(box.minY) + 108, align: Align.left)
        wxWords(&L, x: Int(box.minX) + 26, cy: Int(box.maxY) - 40, size: 21, color: aGray, align: Align.left)
        updStamp(&L, x: Int(box.maxX) - 26, cy: Int(box.maxY) - 40, size: 19, color: aGray, align: Align.right)
        let comps: [(Int, UIColor, Int, String)] = [(85, aGreen, Templates.gaugeSteps, "figure.walk"), (CX, aRed, Templates.gaugeHeart, "heart.fill"), (W - 85, aOrange, Templates.gaugeBattery, "bolt.fill")]
        for cp in comps {
            aComp(&L, bg, cx: cp.0, cy: 399, r: 34, color: cp.1, gauge: cp.2)
            sym(bg, cp.3, 22, cp.1, cx: CGFloat(cp.0), cy: 399)
        }
        return L
    }

    // MARK: 182 · İnfograf köşe

    static func naInfoCorner(_ s: Design) -> Renderer.Layout {
        let bg = black()
        ticks(bg.ctx, 173, 19, 8, .white, col(58, 58, 60), 5, 2)
        var L = Renderer.Layout(bg: bg)
        aComp(&L, bg, cx: 49, cy: 53, r: 33, color: aGreen, gauge: Templates.gaugeSteps)
        sym(bg, "figure.walk", 22, aGreen, cx: 49, cy: 53)
        aComp(&L, bg, cx: W - 49, cy: 53, r: 33, color: aCyan, gauge: nil)
        liveTemp(&L, 22, .white, x: W - 49 - 4, y: 53, align: Align.center)
        aComp(&L, bg, cx: 49, cy: H - 47, r: 33, color: aRed, gauge: Templates.gaugeHeart)
        aNum(&L, DataType.heart, size: 21, color: .white, x: 49, cy: H - 47, align: Align.center)
        aComp(&L, bg, cx: W - 49, cy: H - 47, r: 33, color: aOrange, gauge: Templates.gaugeBattery)
        aPct(&L, size: 19, color: .white, cx: W - 49, cy: H - 47)
        aDayCentered(&L, size: 19, color: aRed, cy: 300)
        aHands(&L)
        return L
    }

    // MARK: 183 · Kaliforniya

    static func naCalifornia(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(col(242, 234, 216).cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        let ink = col(28, 28, 30)
        aRadialText(bg, [("XII", 0), ("III", 3), ("VI", 6), ("IX", 9)], r: 150, font: 5, size: 42) { _ in ink }
        aRadialText(bg, [1, 2, 4, 5, 7, 8, 10, 11].map { ("\($0)", $0) }, r: 156, font: 2, size: 32) { _ in ink }
        var L = Renderer.Layout(bg: bg)
        aHands(&L, hour: ink, minute: ink)
        return L
    }

    // MARK: 184 · Faydalı

    static func naUtility(_ s: Design) -> Renderer.Layout {
        let bg = black()
        ticks(bg.ctx, 180, 22, 8, .white, col(72, 72, 74), 5, 2)
        aRadialText(bg, (1...11).filter { ![3, 6, 9].contains($0) }.map { (String(format: "%02d", $0 * 5), $0) }, r: 132, font: 2, size: 22) { _ in aGray }
        var L = Renderer.Layout(bg: bg)
        aDayCentered(&L, size: 21, color: aOrange, cy: 190)
        liveIcon(&L, 28, CX - 96, 316 - 14)
        liveTemp(&L, 21, aGray, x: CX - 64, y: 316, align: Align.left)
        aNum(&L, DataType.steps, size: 21, color: aGray, x: CX + 8, cy: 316, align: Align.left, sample: 6248)
        aHands(&L)
        return L
    }

    // MARK: 185 · Meridyen ak

    static func naMeridian(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let r: CGFloat = 186
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(34)
        c.strokeEllipse(in: CGRect(x: CGFloat(CX) - r, y: CGFloat(CY) - r, width: 2 * r, height: 2 * r))
        aRadialText(bg, (0..<12).map { ("\($0 == 0 ? 60 : $0 * 5)", $0) }, r: r, font: 2, size: 19) { _ in .black }
        var L = Renderer.Layout(bg: bg)
        aComp(&L, bg, cx: CX, cy: CY - 84, r: 33, color: aBlue, gauge: nil)
        liveTemp(&L, 21, .white, x: CX - 4, y: CY - 84, align: Align.center)
        aComp(&L, bg, cx: CX - 74, cy: CY, r: 33, color: aGreen, gauge: Templates.gaugeSteps)
        sym(bg, "figure.walk", 20, aGreen, cx: CGFloat(CX - 74), cy: CGFloat(CY))
        aComp(&L, bg, cx: CX + 74, cy: CY, r: 33, color: aOrange, gauge: Templates.gaugeBattery)
        aPct(&L, size: 18, color: .white, cx: CX + 74, cy: CY)
        aComp(&L, bg, cx: CX, cy: CY + 84, r: 33, color: aRed, gauge: Templates.gaugeHeart)
        aNum(&L, DataType.heart, size: 21, color: .white, x: CX, cy: CY + 84, align: Align.center)
        aHands(&L, cap: .white)
        return L
    }

    // MARK: 186 · Yol bulucu turuncu

    static func naWayfinder(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let r: CGFloat = 186, orange = col(255, 106, 0)
        c.setStrokeColor(aTile.cgColor); c.setLineWidth(38)
        c.strokeEllipse(in: CGRect(x: CGFloat(CX) - r, y: CGFloat(CY) - r, width: 2 * r, height: 2 * r))
        c.setStrokeColor(orange.cgColor); c.setLineWidth(2); c.setLineCap(.round)
        for i in 0..<72 where i % 18 != 0 {
            let (dx, dy) = ang(CGFloat(i) * 5)
            c.move(to: CGPoint(x: CGFloat(CX) + dx * (r + 12), y: CGFloat(CY) + dy * (r + 12)))
            c.addLine(to: CGPoint(x: CGFloat(CX) + dx * (r + 2), y: CGFloat(CY) + dy * (r + 2)))
            c.strokePath()
        }
        aRadialText(bg, [("K", 0), ("D", 3), ("G", 6), ("B", 9)], r: r, font: 2, size: 24) { _ in orange }
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 64, 230, .white, .white)
        putClock(&L, ck, 186)
        let f = Renderer.font(2, 21), t = Templates.now()
        let dw = sideWords(f, Renderer.days, orange, left: false)
        let nd = Renderer.digitSet(f, orange, orange)
        let total = dw.w + 8 + 2 * nd.w + 14 + 28 + 4 + 2 * nd.w + 10
        let x0 = CX - total / 2, cy = 296
        L.items.append(Renderer.Item(5, dw.imgs, x0, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, nd.imgs, x0 + dw.w + 8, cy - nd.h / 2, type: DataType.day, align: Align.left, dw: nd.w, dh: nd.h, sample: t.day))
        let ix = x0 + dw.w + 8 + 2 * nd.w + 14
        liveIcon(&L, 28, ix, cy - 14)
        liveTemp(&L, 21, orange, x: ix + 32, y: cy, align: Align.left)
        return L
    }

    // MARK: 187 · Güneş grafiği

    static func naSolar(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        c.setFillColor(col(58, 58, 60).cgColor); c.fill(CGRect(x: 26, y: 281, width: W - 52, height: 2))
        let k: CGFloat = 1.88
        let p0 = CGPoint(x: 14 * k, y: 210 * k), p3 = CGPoint(x: 204 * k, y: 210 * k), top = CGPoint(x: 109 * k, y: 90 * k)
        c.setStrokeColor(col(99, 99, 102).cgColor); c.setLineWidth(4)
        c.move(to: p0)
        c.addCurve(to: top, control1: CGPoint(x: 60 * k, y: 210 * k), control2: CGPoint(x: 70 * k, y: 90 * k))
        c.addCurve(to: p3, control1: CGPoint(x: 148 * k, y: 90 * k), control2: CGPoint(x: 158 * k, y: 210 * k))
        c.strokePath()
        // güneş: gönderildiği andaki yerinde
        func bez(_ a: CGPoint, _ b: CGPoint, _ cc: CGPoint, _ d: CGPoint, _ t: CGFloat) -> CGPoint {
            let u = 1 - t
            return CGPoint(x: u * u * u * a.x + 3 * u * u * t * b.x + 3 * u * t * t * cc.x + t * t * t * d.x,
                           y: u * u * u * a.y + 3 * u * u * t * b.y + 3 * u * t * t * cc.y + t * t * t * d.y)
        }
        let cal = Calendar.current
        let f = CGFloat(cal.component(.hour, from: Date()) * 60 + cal.component(.minute, from: Date())) / 1440
        let sp = f < 0.5 ? bez(p0, CGPoint(x: 60 * k, y: 210 * k), CGPoint(x: 70 * k, y: 90 * k), top, f * 2)
                         : bez(top, CGPoint(x: 148 * k, y: 90 * k), CGPoint(x: 158 * k, y: 210 * k), p3, (f - 0.5) * 2)
        c.setFillColor(aYellow.cgColor); c.fillEllipse(in: CGRect(x: sp.x - 19, y: sp.y - 19, width: 38, height: 38))
        sym(bg, "arrow.up", 16, aYellow, cx: 50, cy: 440)
        leftText(bg, e.rise, 2, 21, aYellow, x: 62, cy: 440)
        let sf = Renderer.font(2, 21)
        leftText(bg, e.set, 2, 21, aOrange, x: CGFloat(W - 41) - Renderer.advance(sf, e.set), cy: 440)
        sym(bg, "arrow.down", 16, aOrange, cx: CGFloat(W - 41) - Renderer.advance(sf, e.set) - 12, cy: 440)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 62, 230, .white, .white)
        putClock(&L, ck, 44)
        return L
    }

    // MARK: 188 · Tipografi

    static func naTypo(_ s: Design) -> Renderer.Layout {
        let bg = black()
        aRadialText(bg, [("12", 0), ("3", 3), ("6", 6), ("9", 9)], r: 150, font: 5, size: 78) { _ in .white }
        var L = Renderer.Layout(bg: bg)
        aHands(&L, second: aRed, cap: aRed)
        return L
    }

    // MARK: 189 · İkili rakam

    static func naNumeralsDuo(_ s: Design) -> Renderer.Layout {
        var L = Renderer.Layout(bg: black())
        let ck = twoTone(1, 156, col(94, 92, 230), col(94, 92, 230), aPurple, aPurple)
        hourMinute(&L, ck, hx: 30, hy: 46, mx: W - 30 - 2 * ck.dw, my: 250)
        return L
    }

    // MARK: 190 · Aktivite dijital yeni

    static func naActivityDigital(_ s: Design) -> Renderer.Layout {
        let bg = black()
        var L = Renderer.Layout(bg: bg)
        let rings: [(Int, UIColor, Int)] = [(64, col(250, 17, 79), Templates.gaugeSteps), (47, col(166, 255, 0), Templates.gaugeHeart), (30, col(0, 216, 255), Templates.gaugeBattery)]
        for rg in rings {
            let d = 2 * rg.0 + 13 + 2
            let it = Renderer.Item(5, fullRing(d, 13, rg.1, rg.1.withAlphaComponent(0.2)), 101 - d / 2, 109 - d / 2, type: rg.2, sample: 7)
            it.tag = "halka"
            L.items.append(it)
        }
        let f = Renderer.font(2, 22), t = Templates.now()
        let nd = Renderer.digitSet(f, aRed, aRed)
        L.items.append(Renderer.Item(6, nd.imgs, W - 41, 75 - nd.h / 2, type: DataType.day, align: Align.right, dw: nd.w, dh: nd.h, sample: t.day))
        let dw = sideWords(f, Renderer.days, aRed, left: false)
        L.items.append(Renderer.Item(5, dw.imgs, W - 41 - 2 * nd.w - 8 - dw.w, 75 - dw.h / 2, type: DataType.weekday, sample: t.dow))
        liveTemp(&L, 40, .white, x: W - 41 - 24, y: 120, align: Align.right)
        let ck = clk(2, 92, 330, .white, .white)
        putClock(&L, ck, 228)
        let gnd = Renderer.digitSet(Renderer.font(2, 22), aGray, aGray)
        L.items.append(Renderer.Item(6, gnd.imgs, 64 + 5 * gnd.w, 400 - gnd.h / 2, type: DataType.steps, align: Align.right, dw: gnd.w, dh: gnd.h, sample: 6248))
        leftText(bg, "adım", 2, 22, aGray, x: CGFloat(64 + 5 * gnd.w + 8), cy: 400)
        sym(bg, "heart.fill", 20, aRed, cx: CGFloat(W - 132), cy: 400)
        aNum(&L, DataType.heart, size: 22, color: aGray, x: W - 116, cy: 400, align: Align.left)
        return L
    }

    // MARK: 191 · Kronograf pro

    static func naChronoPro(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let r: CGFloat = 184
        c.setStrokeColor(col(44, 44, 46).cgColor); c.setLineWidth(26)
        c.strokeEllipse(in: CGRect(x: CGFloat(CX) - r, y: CGFloat(CY) - r, width: 2 * r, height: 2 * r))
        ticks(c, 196, 0, 9, .white, aGray, 0, 2)
        ticks(c, 172, 18, 0, .white, .clear, 5, 0)
        c.setStrokeColor(col(58, 58, 60).cgColor); c.setLineWidth(3)
        let subs: [(Int, Int)] = [(CX, CY - 81), (CX - 73, CY + 9), (CX + 73, CY + 9)]
        for p in subs { c.strokeEllipse(in: CGRect(x: p.0 - 38, y: p.1 - 38, width: 76, height: 76)) }
        var L = Renderer.Layout(bg: bg)
        aNum(&L, DataType.steps, size: 18, color: aGreen, x: subs[0].0, cy: subs[0].1, align: Align.center, sample: 6248)
        aNum(&L, DataType.heart, size: 19, color: aRed, x: subs[1].0, cy: subs[1].1, align: Align.center)
        aPct(&L, size: 18, color: aOrange, cx: subs[2].0, cy: subs[2].1)
        aHands(&L)
        return L
    }

    // MARK: 192 · Basit siyah

    static func naSimple(_ s: Design) -> Renderer.Layout {
        let bg = black()
        ticks(bg.ctx, 188, 22, 11, .white, col(99, 99, 102), 5, 2)
        var L = Renderer.Layout(bg: bg)
        aDayCentered(&L, size: 19, color: aGray, cy: 324)
        aHands(&L)
        return L
    }

    // MARK: 193 · Modüler ikili yeni

    static func naModularDuo(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let b1 = CGRect(x: 26, y: 105, width: W - 52, height: 173), b2 = CGRect(x: 26, y: 293, width: W - 52, height: 173)
        card(c, b1, aTile, 41); card(c, b2, aTile, 41)
        label(bg, "ADIM", 19, aGreen, x: b2.minX + 26, cy: b2.minY + 26)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 38, 26, 24, aRed, aRed)
        let ck = clk(2, 50, 190, .white, .white)
        putClock(&L, ck, 22, x: W - 38 - (4 * ck.dw + ck.cw))
        cityLive(&L, bg, size: 19, color: aCyan, x: Int(b1.minX) + 26, cy: Int(b1.minY) + 26, align: Align.left, maxW: 200)
        liveTemp(&L, 70, .white, x: Int(b1.minX) + 26, y: Int(b1.minY) + 88, align: Align.left)
        liveIcon(&L, 66, Int(b1.maxX) - 26 - 66, Int(b1.midY) - 33)
        updStamp(&L, x: Int(b1.minX) + 26, cy: Int(b1.maxY) - 24, size: 18, color: aGray, align: Align.left)
        aNum(&L, DataType.steps, size: 62, color: .white, x: Int(b2.minX) + 26, cy: Int(b2.minY) + 86, align: Align.left, sample: 6248)
        let stepBar = Renderer.Item(5, Gallery.bar(Int(b2.width) - 52, 11, aGreen, aGreen.withAlphaComponent(0.2)), Int(b2.minX) + 26, Int(b2.maxY) - 32, type: Templates.gaugeSteps, sample: 6)
        stepBar.tag = "halka"
        L.items.append(stepBar)
        return L
    }

    // MARK: 194 · Ultra modüler yeni

    static func naUltra(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let tw = (W - 52 - 24) / 3, th = 92
        let tiles: [(String, UIColor, Int)] = [("HAVA", aCyan, Weather.typeTemp), ("NABIZ", aRed, DataType.heart), ("PİL", aGreen, DataType.battery),
                                               ("ADIM", aOrange, DataType.steps), ("↑NABIZ", aPurple, typeHeartMax), ("STRES", aYellow, typeStress)]
        var rects: [CGRect] = []
        for k in 0..<6 {
            let r = CGRect(x: 26 + (k % 3) * (tw + 12), y: 207 + (k / 3) * (th + 12), width: tw, height: th)
            rects.append(r)
            card(c, r, aTile, 30)
            label(bg, tiles[k].0, 16, tiles[k].1, x: r.minX + 16, cy: r.minY + 22)
        }
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 100, 270, .white, .white)
        putClock(&L, ck, 30, x: 32)
        let f = Renderer.font(2, 21), t = Templates.now()
        let dw = sideWords(f, trDaysFull.map { $0.uppercased(with: Locale(identifier: "tr")) }, aOrange, left: true)
        let nd = Renderer.digitSet(f, aOrange, aOrange)
        L.items.append(Renderer.Item(5, dw.imgs, 36, 166 - dw.h / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, nd.imgs, 36 + dw.w + 4, 166 - nd.h / 2, type: DataType.day, align: Align.left, dw: nd.w, dh: nd.h, sample: t.day))
        for (k, r) in rects.enumerated() {
            let y = Int(r.minY) + 60
            switch tiles[k].2 {
            case Weather.typeTemp: liveTemp(&L, 32, .white, x: Int(r.minX) + 16, y: y, align: Align.left)
            case DataType.steps: aNum(&L, DataType.steps, size: 24, color: .white, x: Int(r.minX) + 14, cy: y, align: Align.left, sample: 6248)
            default: aNum(&L, tiles[k].2, size: 32, color: .white, x: Int(r.minX) + 16, cy: y, align: Align.left, sample: tiles[k].2 == DataType.battery ? 85 : 72)
            }
        }
        return L
    }

    // MARK: 195 · Renk paleti

    static func naPalette(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H), c = bg.ctx
        let cen = CGPoint(x: CGFloat(CX), y: CGFloat(CY)), R: CGFloat = 600
        let parts: [(CGFloat, CGFloat, UIColor)] = [(-90, 30, aRed), (30, 150, aPurple), (150, 270, aBlue)]
        for p in parts {
            c.setFillColor(p.2.cgColor)
            c.move(to: cen)
            c.addArc(center: cen, radius: R, startAngle: p.0 * .pi / 180, endAngle: p.1 * .pi / 180, clockwise: false)
            c.closePath(); c.fillPath()
        }
        var L = Renderer.Layout(bg: bg)
        aHands(&L, second: nil, cap: .white)
        return L
    }

    // MARK: 196 · Kontur

    static func naContour(_ s: Design) -> Renderer.Layout {
        let bg = black()
        aRadialText(bg, (0..<12).map { ("\($0 == 0 ? 12 : $0)", $0) }, r: 172, font: 2, size: 48) { i in [0, 3, 6, 9].contains(i) ? .white : col(72, 72, 74) }
        var L = Renderer.Layout(bg: bg)
        aHands(&L)
        return L
    }

    // MARK: 197 · Gradyan

    static func naGradient(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        vgrad(bg, CGRect(x: 0, y: 0, width: W, height: H), [94, 92, 230], [100, 210, 255])
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 41, 34, 24, .white, .white)
        let ck = clk(3, 92, 300, .white, .white)
        putClock(&L, ck, 222, x: 36)
        let soft = col(224, 231, 255)
        liveIcon(&L, 30, 41, 395 - 15)
        liveTemp(&L, 22, soft, x: 76, y: 395, align: Align.left)
        sym(bg, "heart.fill", 20, soft, cx: 150, cy: 395)
        aNum(&L, DataType.heart, size: 22, color: soft, x: 166, cy: 395, align: Align.left)
        return L
    }

    // MARK: 198 · Metropol

    static func naMetro(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(col(236, 230, 218).cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        let ink = col(28, 28, 30)
        aRadialText(bg, (0..<12).map { ("\($0 == 0 ? 12 : $0)", $0) }, r: 165, font: 3, size: 56) { _ in ink }
        var L = Renderer.Layout(bg: bg)
        aHands(&L, hour: ink, minute: ink, second: aRed, cap: aRed)
        return L
    }

    // MARK: 199 · Aktivite analog yeni

    static func naActivityAnalog(_ s: Design) -> Renderer.Layout {
        let bg = black()
        ticks(bg.ctx, 117, 11, 0, .white, .clear, 4, 0)
        var L = Renderer.Layout(bg: bg)
        let rings: [(Int, UIColor, Int)] = [(180, col(250, 17, 79), Templates.gaugeSteps), (158, col(166, 255, 0), Templates.gaugeHeart), (136, col(0, 216, 255), Templates.gaugeBattery)]
        for rg in rings {
            let d = 2 * rg.0 + 17 + 2
            let it = Renderer.Item(5, fullRing(d, 17, rg.1, rg.1.withAlphaComponent(0.2)), CX - d / 2, CY - d / 2, type: rg.2, sample: 7)
            it.tag = "halka"
            L.items.append(it)
        }
        aHands(&L, scale: 0.8)
        return L
    }

    // MARK: 200 · Sayı ölçüsü (saat dev turuncu, dakika yanında beyaz)

    static func naBigNumeral(_ s: Design) -> Renderer.Layout {
        let bg = black()
        var L = Renderer.Layout(bg: bg)
        let t = Templates.now()
        let hc = clk(1, 230, 260, aOrange, aOrange)
        L.items.append(Renderer.Item(6, hc.hd, 24, 50, type: DataType.hour, dw: hc.dw, dh: hc.dh, sample: t.h, pad2: true))
        let mc = clk(1, 70, 200, .white, .white)
        let mx = W - 30 - 2 * mc.dw
        L.items.append(Renderer.Item(4, [mc.colon!], mx - mc.cw, 316))
        L.items.append(Renderer.Item(6, mc.md, mx, 316, type: DataType.minute, dw: mc.dw, dh: mc.dh, sample: t.m, pad2: true))
        let f = Renderer.font(2, 22)
        let nd = Renderer.digitSet(f, aGray, aGray)
        L.items.append(Renderer.Item(6, nd.imgs, W - 41, 452 - nd.h / 2, type: DataType.day, align: Align.right, dw: nd.w, dh: nd.h, sample: t.day))
        let dw = sideWords(f, Renderer.days, aGray, left: false)
        L.items.append(Renderer.Item(5, dw.imgs, W - 41 - 2 * nd.w - 8 - dw.w, 452 - dw.h / 2, type: DataType.weekday, sample: t.dow))
        return L
    }

    // MARK: 201 · Kronograf siyah

    static func naChronoBlack(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        ticks(c, 188, 22, 9, .white, aGray, 5, 2)
        aRadialText(bg, (0..<12).map { ("\($0 == 0 ? 12 : $0)", $0) }, r: 143, font: 2, size: 24) { _ in .white }
        c.setStrokeColor(col(72, 72, 74).cgColor); c.setLineWidth(2)
        c.strokeEllipse(in: CGRect(x: CX - 30, y: CY + 84 - 30, width: 60, height: 60))
        var L = Renderer.Layout(bg: bg)
        aNum(&L, DataType.heart, size: 19, color: aRed, x: CX, cy: CY + 84, align: Align.center)
        aHands(&L, second: aRed, cap: aRed)
        return L
    }

    // MARK: 202 · Saydam modüler

    static func naGlassModular(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let tw = (W - 52 - 15) / 2, th = 104
        let tiles: [(String, UIColor)] = [("HAVA", aCyan), ("NABIZ", aRed), ("ADIM", aGreen), ("PİL", aYellow)]
        var rects: [CGRect] = []
        for k in 0..<4 {
            let r = CGRect(x: 26 + (k % 2) * (tw + 15), y: 207 + (k / 2) * (th + 15), width: tw, height: th)
            rects.append(r)
            card(c, r, tiles[k].1.withAlphaComponent(0.16), 34)
            label(bg, tiles[k].0, 17, tiles[k].1, x: r.minX + 22, cy: r.minY + 26)
        }
        var L = Renderer.Layout(bg: bg)
        let t = Templates.now()
        let dw = sideWords(Renderer.font(2, 22), trDaysFull.map { $0.uppercased(with: Locale(identifier: "tr")) }, aRed, left: true)
        L.items.append(Renderer.Item(5, dw.imgs, 32, 40 - dw.h / 2, type: DataType.weekday, sample: t.dow))
        _ = numberItem(&L, 80, .white, 34, 58, DataType.day, t.day, Align.left)
        let ck = clk(2, 54, 190, .white, .white)
        putClock(&L, ck, 40, x: W - 38 - (4 * ck.dw + ck.cw))
        let vy = [Int(rects[0].minY) + 68, Int(rects[2].minY) + 68]
        liveTemp(&L, 40, .white, x: Int(rects[0].minX) + 22, y: vy[0], align: Align.left)
        aNum(&L, DataType.heart, size: 40, color: .white, x: Int(rects[1].minX) + 22, cy: vy[0], align: Align.left)
        aNum(&L, DataType.steps, size: 36, color: .white, x: Int(rects[2].minX) + 22, cy: vy[1], align: Align.left, sample: 6248)
        let nd = Renderer.digitSet(Renderer.font(2, 40), .white, .white)
        let pctImg = Renderer.textImage(Renderer.font(2, 25), "%", .white)
        Templates.pctNumber(&L, nd, pctImg, Int(rects[3].minX) + 22 + 3 * nd.w, vy[1] - nd.h / 2, DataType.battery, 85)
        return L
    }

    // MARK: 203 · Saat odası

    static func naRoom(_ s: Design) -> Renderer.Layout {
        let bg = black()
        ticks(bg.ctx, 180, 22, 8, col(229, 229, 234), col(58, 58, 60), 5, 2)
        var L = Renderer.Layout(bg: bg)
        cityLive(&L, bg, size: 19, color: aCyan, x: CX, cy: 150, align: Align.center, maxW: 220)
        liveIcon(&L, 30, CX - 44, 180 - 15)
        liveTemp(&L, 24, .white, x: CX - 8, y: 180, align: Align.left)
        aDayCentered(&L, size: 19, color: aRed, cy: 306)
        updStamp(&L, x: CX, cy: 334, size: 17, color: aGray, align: Align.center)
        aHands(&L)
        return L
    }

    // MARK: 204 · Tam ekran saat

    static func naFullScreen(_ s: Design) -> Renderer.Layout {
        let bg = black()
        var L = Renderer.Layout(bg: bg)
        let ck = twoTone(3, 186, .white, .white, .white, .white)
        hourMinute(&L, ck, hx: CX - ck.dw, hy: 26, mx: CX - ck.dw, my: 26 + ck.dh + 4)
        let f = Renderer.font(2, 21), t = Templates.now()
        let dw = sideWords(f, Renderer.days, aGray, left: false)
        let nd = Renderer.digitSet(f, aGray, aGray)
        let total = dw.w + 8 + 2 * nd.w + 14 + 28 + 4 + 2 * nd.w + 10
        let x0 = CX - total / 2, cy = 466
        L.items.append(Renderer.Item(5, dw.imgs, x0, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, nd.imgs, x0 + dw.w + 8, cy - nd.h / 2, type: DataType.day, align: Align.left, dw: nd.w, dh: nd.h, sample: t.day))
        let ix = x0 + dw.w + 8 + 2 * nd.w + 14
        liveIcon(&L, 28, ix, cy - 14)
        liveTemp(&L, 21, aGray, x: ix + 32, y: cy, align: Align.left)
        return L
    }
}
