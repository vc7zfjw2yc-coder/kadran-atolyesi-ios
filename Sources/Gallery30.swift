import UIKit

/// Tema galerisi, otuzuncu paket: "Yeni Apple tarzı 5" bölümü (öneri 265–276). Yönetici: Ali Kıyak
extension Gallery {
    static let catNewApple5 = "Yeni Apple tarzı 5"

    static let extra30: [(String, String, Build)] = [
        ("Sakin gece", catNewApple5, { neCalmNight($0) }),
        ("Altın kronograf", catNewApple5, { neGoldChrono($0) }),
        ("Pastel pembe modüler", catNewApple5, { nePinkPastel($0) }),
        ("Kutup mavisi", catNewApple5, { nePolarBlue($0) }),
        ("Hava ve halkalar", catNewApple5, { neWeatherRings($0) }),
        ("Gece sağlık modüler", catNewApple5, { neNightHealth($0) }),
        ("Lavanta analog", catNewApple5, { neLavender($0) }),
        ("Büyük gün ve saat", catNewApple5, { neBigDayClock($0) }),
        ("Kırmızı ultra analog", catNewApple5, { neRedUltra($0) }),
        ("Spor dijital", catNewApple5, { neSportDigital($0) }),
        ("Beyaz zarif analog", catNewApple5, { neElegantWhite($0) }),
        ("Gün batımı modüler yeni", catNewApple5, { neSunsetModular($0) }),
    ]
    static let extra30Names = extra30.map { $0.0 }

    // MARK: 265 · Sakin gece

    static func neCalmNight(_ s: Design) -> Renderer.Layout {
        let bg = black()
        var L = Renderer.Layout(bg: bg)
        dayNumCentered(&L, trDaysFull.map { $0.uppercased(with: Locale(identifier: "tr")) }, size: 21, color: aRed, cy: 74, gap: 8)
        let ck = clk(3, 98, 340, .white, .white)
        putClock(&L, ck, 128)
        liveIcon(&L, 34, CX - 104, 320 - 17)
        liveTemp(&L, 26, .white, x: CX - 64, y: 320, align: Align.left)
        cityLive(&L, bg, size: 26, color: .white, x: CX - 6, cy: 320, align: Align.left, maxW: 160)
        updStamp(&L, x: CX, cy: 358, size: 20, color: aGray, align: Align.center)
        return L
    }

    // MARK: 266 · Altın kronograf

    static func neGoldChrono(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let gold = col(232, 199, 102), dim = col(92, 74, 28)
        ticks(c, 188, 22, 9, gold, dim, 5, 2)
        numeralAnalog(bg, ink: gold, size: 38, r: 135, font: 1, only: [0, 3, 6, 9])
        let subs: [(Int, Int)] = [(CX, CY - 77), (CX - 70, CY + 13), (CX + 70, CY + 13)]
        c.setStrokeColor(dim.cgColor); c.setLineWidth(3)
        for p in subs { c.strokeEllipse(in: CGRect(x: p.0 - 36, y: p.1 - 36, width: 72, height: 72)) }
        var L = Renderer.Layout(bg: bg)
        aNum(&L, DataType.steps, size: 16, color: gold, x: subs[0].0, cy: subs[0].1, align: Align.center, sample: 6248)
        aNum(&L, DataType.heart, size: 19, color: gold, x: subs[1].0, cy: subs[1].1, align: Align.center)
        aPct(&L, size: 17, color: gold, cx: subs[2].0, cy: subs[2].1)
        aHands(&L, hour: gold, minute: gold, second: .white, cap: gold)
        return L
    }

    // MARK: 267 · Pastel pembe modüler

    static func nePinkPastel(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(251, 213, 220))
        var L = Renderer.Layout(bg: bg)
        let wine = col(63, 13, 26)
        modular4(bg, &L, tile: .white, ink: wine, dateColor: col(190, 18, 60), clockColor: wine, labels: [aBlue, col(190, 18, 60), col(21, 128, 61), col(194, 65, 12)])
        return L
    }

    // MARK: 268 · Kutup mavisi

    static func nePolarBlue(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        radialBg(bg, center: CGPoint(x: CGFloat(CX), y: 200), radius: 340, inner: col(37, 99, 235), outer: col(11, 21, 52))
        ticks(bg.ctx, 188, 19, 9, .white, col(147, 197, 253), 5, 2)
        let light = col(191, 219, 254)
        aRadialText(bg, (0..<12).map { (String(format: "%02d", $0 * 5), $0) }, r: 147, font: 2, size: 22) { _ in light }
        var L = Renderer.Layout(bg: bg)
        aDayCentered(&L, size: 19, color: light, cy: 316)
        aHands(&L)
        return L
    }

    // MARK: 269 · Hava ve halkalar

    static func neWeatherRings(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let box = CGRect(x: 26, y: 34, width: W - 52, height: 120)
        card(bg.ctx, box, aTile, 38)
        var L = Renderer.Layout(bg: bg)
        liveIcon(&L, 50, Int(box.minX) + 22, Int(box.midY) - 25)
        liveTemp(&L, 40, .white, x: Int(box.minX) + 80, y: Int(box.midY), align: Align.left)
        cityLive(&L, bg, size: 18, color: aGray, x: Int(box.minX) + 170, cy: Int(box.minY) + 44, align: Align.left, maxW: Int(box.width) - 190)
        updStamp(&L, x: Int(box.minX) + 170, cy: Int(box.minY) + 78, size: 17, color: aGray, align: Align.left)
        let ck = clk(2, 82, 300, .white, .white)
        putClock(&L, ck, 178)
        aDayCentered(&L, size: 20, color: aRed, cy: 298)
        let rings: [(Int, UIColor, Int, String)] = [(85, col(250, 17, 79), Templates.gaugeSteps, "figure.walk"), (CX, col(166, 255, 0), Templates.gaugeHeart, "heart.fill"), (W - 85, col(0, 216, 255), Templates.gaugeBattery, "bolt.fill")]
        let d = 2 * 49 + 15 + 2
        for rg in rings {
            let it = Renderer.Item(5, fullRing(d, 15, rg.1, rg.1.withAlphaComponent(0.2)), rg.0 - d / 2, 398 - d / 2, type: rg.2, sample: 7)
            it.tag = "halka"
            L.items.append(it)
            sym(bg, rg.3, 26, rg.1, cx: CGFloat(rg.0), cy: 398)
        }
        return L
    }

    // MARK: 270 · Gece sağlık modüler

    static func neNightHealth(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let tw = (W - 52 - 15) / 2, th = 100
        let names: [(String, UIColor)] = [("HAVA", aCyan), ("NABIZ", aRed), ("STRES", aYellow), ("ADIM", aGreen)]
        var rects: [CGRect] = []
        for k in 0..<4 {
            let r = CGRect(x: 26 + (k % 2) * (tw + 15), y: 241 + (k / 2) * (th + 15), width: tw, height: th)
            rects.append(r)
            card(c, r, aTile, 34)
            label(bg, names[k].0, 17, names[k].1, x: r.minX + 22, cy: r.minY + 26)
        }
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 38, 30, 22, aRed, aRed)
        let ck = clk(2, 96, 330, .white, .white)
        putClock(&L, ck, 68, x: 28)
        let vy = [Int(rects[0].minY) + 66, Int(rects[2].minY) + 66]
        liveIcon(&L, 34, Int(rects[0].minX) + 20, vy[0] - 17)
        liveTemp(&L, 34, .white, x: Int(rects[0].minX) + 60, y: vy[0], align: Align.left)
        aNum(&L, DataType.heart, size: 36, color: .white, x: Int(rects[1].minX) + 22, cy: vy[0], align: Align.left)
        aNum(&L, typeStress, size: 36, color: .white, x: Int(rects[2].minX) + 22, cy: vy[1], align: Align.left, sample: 28)
        aNum(&L, DataType.steps, size: 34, color: .white, x: Int(rects[3].minX) + 22, cy: vy[1], align: Align.left, sample: 6248)
        return L
    }

    // MARK: 271 · Lavanta analog

    static func neLavender(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(228, 220, 255))
        ticks(bg.ctx, 188, 0, 8, .clear, col(167, 139, 250), 0, 2)
        numeralAnalog(bg, ink: col(109, 40, 217), size: 40, r: 158)
        let deep = col(46, 16, 101)
        var L = Renderer.Layout(bg: bg)
        aHands(&L, hour: deep, minute: deep, second: col(124, 58, 237), cap: deep)
        return L
    }

    // MARK: 272 · Büyük gün ve saat

    static func neBigDayClock(_ s: Design) -> Renderer.Layout {
        let bg = black()
        sym(bg, "heart.fill", 18, aGray, cx: CGFloat(CX) + 12, cy: 418)
        var L = Renderer.Layout(bg: bg)
        let t = Templates.now()
        _ = numberItem(&L, 146, aRed, 26, 52, DataType.day, t.day, Align.left)
        let wf = Renderer.font(2, 23)
        let dw = sideWords(wf, trDaysFull.map { $0.uppercased(with: Locale(identifier: "tr")) }, .white, left: true)
        L.items.append(Renderer.Item(5, dw.imgs, 252, 84 - dw.h / 2, type: DataType.weekday, sample: t.dow))
        let mw = sideWords(wf, fullMonthsUpper, aGray, left: true)
        L.items.append(Renderer.Item(5, mw.imgs, 252, 122 - mw.h / 2, type: DataType.month, sample: t.month))
        let ck = clk(3, 104, 340, .white, .white)
        putClock(&L, ck, 252)
        liveIcon(&L, 28, CX - 120, 418 - 14)
        liveTemp(&L, 20, aGray, x: CX - 88, y: 418, align: Align.left)
        aNum(&L, DataType.heart, size: 20, color: aGray, x: CX + 26, cy: 418, align: Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 20), aGray, aGray)
        let pctImg = Renderer.textImage(Renderer.font(2, 13), "%", aGray)
        Templates.pctNumber(&L, nd, pctImg, CX + 90 + 3 * nd.w, 418 - nd.h / 2, DataType.battery, 85)
        return L
    }

    // MARK: 273 · Kırmızı ultra analog

    static func neRedUltra(_ s: Design) -> Renderer.Layout {
        let bg = black()
        ticks(bg.ctx, 188, 19, 9, .white, col(58, 58, 60), 5, 2)
        numeralAnalog(bg, ink: aRed, size: 70, r: 143, font: 1, only: [0, 3, 6, 9])
        var L = Renderer.Layout(bg: bg)
        aHands(&L, second: aRed, cap: aRed)
        return L
    }

    // MARK: 274 · Spor dijital

    static func neSportDigital(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        label(bg, "ADIM", 19, aGreen, x: 34, cy: 248)
        let tw = (W - 52 - 15) / 2
        let s1 = CGRect(x: 26, y: 331, width: tw, height: 100), s2 = CGRect(x: 26 + tw + 15, y: 331, width: tw, height: 100)
        card(c, s1, aTile, 34); card(c, s2, aTile, 34)
        label(bg, "KALORİ", 17, aOrange, x: s1.minX + 22, cy: s1.minY + 26)
        label(bg, "NABIZ", 17, aRed, x: s2.minX + 22, cy: s2.minY + 26)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 38, 30, 22, aGreen, aGreen)
        let ck = clk(1, 106, 340, .white, .white)
        putClock(&L, ck, 66, x: 28)
        aNum(&L, DataType.steps, size: 21, color: .white, x: W - 34, cy: 248, align: Align.right, sample: 6248)
        let stepBar = Renderer.Item(5, Gallery.bar(W - 68, 19, aGreen, aGreen.withAlphaComponent(0.2)), 34, 268, type: Templates.gaugeSteps, sample: 6)
        stepBar.tag = "halka"
        L.items.append(stepBar)
        aNum(&L, DataType.kcal, size: 38, color: .white, x: Int(s1.minX) + 22, cy: Int(s1.minY) + 66, align: Align.left, sample: 320)
        aNum(&L, DataType.heart, size: 38, color: .white, x: Int(s2.minX) + 22, cy: Int(s2.minY) + 66, align: Align.left)
        return L
    }

    // MARK: 275 · Beyaz zarif analog

    static func neElegantWhite(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(245, 242, 236))
        ticks(bg.ctx, 188, 0, 8, .clear, col(168, 162, 158), 0, 2)
        let ink = col(28, 25, 23)
        numeralAnalog(bg, ink: ink, size: 46, r: 162, font: 3)
        var L = Renderer.Layout(bg: bg)
        aHands(&L, hour: ink, minute: ink, second: col(184, 147, 47), cap: ink)
        return L
    }

    // MARK: 276 · Gün batımı modüler yeni

    static func neSunsetModular(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        vgrad(bg, CGRect(x: 0, y: 0, width: W, height: 276), [251, 146, 60], [219, 39, 119])
        vgrad(bg, CGRect(x: 0, y: 276, width: W, height: H - 276), [219, 39, 119], [109, 40, 217])
        var L = Renderer.Layout(bg: bg)
        let cream = col(255, 237, 213)
        modular4(bg, &L, tile: UIColor(white: 1, alpha: 0.2), ink: .white, dateColor: col(255, 247, 237), clockColor: .white, labels: [cream, cream, cream, cream])
        return L
    }
}
