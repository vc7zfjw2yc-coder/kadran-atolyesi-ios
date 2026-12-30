import UIKit

/// Tema galerisi, yirmi yedinci paket: "Yeni Apple tarzı 2" bölümü (öneri 205–228). Yönetici: Ali Kıyak
extension Gallery {
    static let catNewApple2 = "Yeni Apple tarzı 2"

    static let extra27: [(String, String, Build)] = [
        ("Ufuk", catNewApple2, { nbHorizon($0) }),
        ("Dört köşe infograf dijital", catNewApple2, { nbCornerDigital($0) }),
        ("Zümrüt", catNewApple2, { nbEmerald($0) }),
        ("Modüler büyük saat", catNewApple2, { nbModularBig($0) }),
        ("Nokta kadran", catNewApple2, { nbDots($0) }),
        ("Su altı", catNewApple2, { nbUnderwater($0) }),
        ("Büyük tarih modüler", catNewApple2, { nbBigDateModular($0) }),
        ("Siyah beyaz", catNewApple2, { nbBlackWhite($0) }),
        ("Hava modüler", catNewApple2, { nbWeatherModular($0) }),
        ("Mavi ve turuncu", catNewApple2, { nbBlueOrange($0) }),
        ("Gece modu analog", catNewApple2, { nbNightMode($0) }),
        ("Dijital ve halkalar", catNewApple2, { nbDigitalRings($0) }),
        ("Gök mavisi analog", catNewApple2, { nbSkyAnalog($0) }),
        ("Sade modüler", catNewApple2, { nbPlainModular($0) }),
        ("Şampanya", catNewApple2, { nbChampagne($0) }),
        ("Nabız modüler", catNewApple2, { nbHeartModular($0) }),
        ("Dikey çizgiler", catNewApple2, { nbSideBars($0) }),
        ("Gül altın", catNewApple2, { nbRoseGold($0) }),
        ("Gece kuşu", catNewApple2, { nbNightOwl($0) }),
        ("İnfograf modüler büyük", catNewApple2, { nbInfoModularBig($0) }),
        ("Beyaz rakamlı siyah", catNewApple2, { nbWhiteNumerals($0) }),
        ("Turkuaz modüler", catNewApple2, { nbTealModular($0) }),
        ("Tam daire halka", catNewApple2, { nbFullRing($0) }),
        ("Sabah kahvesi", catNewApple2, { nbCoffee($0) }),
    ]
    static let extra27Names = extra27.map { $0.0 }

    // MARK: yardımcılar

    static func radialBg(_ b: Bitmap, center: CGPoint, radius: CGFloat, inner: UIColor, outer: UIColor) {
        let c = b.ctx
        c.setFillColor(outer.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        let cs = CGColorSpaceCreateDeviceRGB()
        if let g = CGGradient(colorsSpace: cs, colors: [inner.cgColor, outer.cgColor] as CFArray, locations: [0, 1]) {
            c.drawRadialGradient(g, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [.drawsAfterEndLocation])
        }
    }

    static func solid(_ color: UIColor) -> Bitmap {
        let b = Bitmap(W, H); b.ctx.setFillColor(color.cgColor); b.ctx.fillBox(CGRect(x: 0, y: 0, width: W, height: H)); return b
    }

    /// Ortalı "CMT 19  ⛅ 4°"
    static func dayTempLine(_ L: inout Renderer.Layout, cy: Int, size: CGFloat, color: UIColor) {
        let f = Renderer.font(2, size), t = Templates.now()
        let dw = sideWords(f, Renderer.days, color, left: false)
        let nd = Renderer.digitSet(f, color, color)
        let iz = Int(size * 1.35)
        let total = dw.w + 8 + 2 * nd.w + 16 + iz + 4 + 2 * nd.w + 12
        let x0 = CX - total / 2
        L.items.append(Renderer.Item(5, dw.imgs, x0, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, nd.imgs, x0 + dw.w + 8, cy - nd.h / 2, type: DataType.day, align: Align.left, dw: nd.w, dh: nd.h, sample: t.day))
        let ix = x0 + dw.w + 8 + 2 * nd.w + 16
        liveIcon(&L, iz, ix, cy - iz / 2)
        liveTemp(&L, size, color, x: ix + iz + 4, y: cy, align: Align.left)
    }

    /// Sola dayalı "CUMARTESİ 19"
    static func upperDayLeft(_ L: inout Renderer.Layout, x: Int, cy: Int, size: CGFloat, color: UIColor) {
        let f = Renderer.font(2, size), t = Templates.now()
        let dw = sideWords(f, trDaysFull.map { $0.uppercased(with: Locale(identifier: "tr")) }, color, left: true)
        let nd = Renderer.digitSet(f, color, color)
        L.items.append(Renderer.Item(5, dw.imgs, x, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, nd.imgs, x + dw.w + 4, cy - nd.h / 2, type: DataType.day, align: Align.left, dw: nd.w, dh: nd.h, sample: t.day))
    }

    static func iconComp(_ L: inout Renderer.Layout, _ bg: Bitmap, cx: Int, cy: Int, r: Int, color: UIColor, gauge: Int, symbol: String) {
        aComp(&L, bg, cx: cx, cy: cy, r: r, color: color, gauge: gauge)
        sym(bg, symbol, CGFloat(r) * 0.66, color, cx: CGFloat(cx), cy: CGFloat(cy))
    }

    // MARK: 205 · Ufuk

    static func nbHorizon(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let cs = CGColorSpaceCreateDeviceRGB()
        if let g = CGGradient(colorsSpace: cs, colors: [aOrange.cgColor, aRed.withAlphaComponent(0.5).cgColor, UIColor.black.withAlphaComponent(0).cgColor] as CFArray, locations: [0, 0.5, 1]) {
            bg.ctx.drawRadialGradient(g, startCenter: CGPoint(x: CGFloat(CX), y: CGFloat(H)), startRadius: 0, endCenter: CGPoint(x: CGFloat(CX), y: CGFloat(H)), endRadius: 330, options: [])
        }
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 41, 30, 24, aOrange, aOrange)
        let ck = clk(3, 88, 330, .white, .white)
        putClock(&L, ck, 112)
        liveIcon(&L, 30, CX - 112, 436 - 15)
        liveTemp(&L, 22, .white, x: CX - 76, y: 436, align: Align.left)
        cityLive(&L, bg, size: 22, color: .white, x: CX - 20, cy: 436, align: Align.left, maxW: 150)
        return L
    }

    // MARK: 206 · Dört köşe infograf dijital

    static func nbCornerDigital(_ s: Design) -> Renderer.Layout {
        let bg = black()
        var L = Renderer.Layout(bg: bg)
        iconComp(&L, bg, cx: 56, cy: 56, r: 33, color: aGreen, gauge: Templates.gaugeSteps, symbol: "figure.walk")
        aComp(&L, bg, cx: W - 56, cy: 56, r: 33, color: aCyan, gauge: nil)
        liveTemp(&L, 21, .white, x: W - 60, y: 56, align: Align.center)
        aComp(&L, bg, cx: 56, cy: H - 51, r: 33, color: aRed, gauge: Templates.gaugeHeart)
        aNum(&L, DataType.heart, size: 21, color: .white, x: 56, cy: H - 51, align: Align.center)
        aComp(&L, bg, cx: W - 56, cy: H - 51, r: 33, color: aOrange, gauge: Templates.gaugeBattery)
        aPct(&L, size: 18, color: .white, cx: W - 56, cy: H - 51)
        let ck = clk(2, 78, 300, .white, .white)
        putClock(&L, ck, 180)
        dayNumCentered(&L, trDaysFull.map { $0.uppercased(with: Locale(identifier: "tr")) }, size: 20, color: aRed, cy: 302, gap: 8)
        return L
    }

    // MARK: 207 · Zümrüt

    static func nbEmerald(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        radialBg(bg, center: CGPoint(x: CGFloat(CX), y: 200), radius: 330, inner: col(22, 101, 52), outer: col(5, 46, 22))
        let gold = col(232, 199, 102)
        ticks(bg.ctx, 188, 0, 8, gold, col(20, 83, 45), 0, 2)
        ticks(bg.ctx, 188, 19, 0, gold, .clear, 5, 0)
        aRadialText(bg, [("12", 0), ("3", 3), ("6", 6), ("9", 9)], r: 156, font: 5, size: 42) { _ in gold }
        var L = Renderer.Layout(bg: bg)
        aHands(&L, hour: gold, minute: gold, second: .white, cap: gold)
        return L
    }

    // MARK: 208 · Modüler büyük saat

    static func nbModularBig(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let b1 = CGRect(x: 26, y: 263, width: W - 52, height: 90), b2 = CGRect(x: 26, y: 368, width: W - 52, height: 90)
        card(c, b1, aTile, 30); card(c, b2, aTile, 30)
        sym(bg, "heart.fill", 20, aRed, cx: CGFloat(CX) - 26, cy: b2.midY)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 34, 26, 24, aRed, aRed)
        let ck = clk(2, 106, 340, .white, .white)
        putClock(&L, ck, 70, x: 24)
        liveIcon(&L, 42, Int(b1.minX) + 20, Int(b1.midY) - 21)
        liveTemp(&L, 34, .white, x: Int(b1.minX) + 70, y: Int(b1.midY), align: Align.left)
        let sw = updStamp(&L, x: Int(b1.maxX) - 20, cy: Int(b1.midY), size: 17, color: aGray, align: Align.right)
        cityLive(&L, bg, size: 16, color: aGray, x: Int(b1.minX) + 154, cy: Int(b1.midY), align: Align.left, maxW: Int(b1.width) - 154 - 20 - sw - 12)
        aNum(&L, DataType.steps, size: 26, color: aGreen, x: Int(b2.minX) + 24, cy: Int(b2.midY), align: Align.left, sample: 6248)
        aNum(&L, DataType.heart, size: 26, color: aRed, x: CX - 10, cy: Int(b2.midY), align: Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 26), aYellow, aYellow)
        let pctImg = Renderer.textImage(Renderer.font(2, 17), "%", aYellow)
        Templates.pctNumber(&L, nd, pctImg, Int(b2.maxX) - 24 - pctImg.w, Int(b2.midY) - nd.h / 2, DataType.battery, 85)
        return L
    }

    // MARK: 209 · Nokta kadran

    static func nbDots(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        for i in 0..<12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            let r: CGFloat = i % 3 == 0 ? 13 : 8.5
            c.setFillColor(UIColor(hue: CGFloat(i) / 12, saturation: 0.8, brightness: 1, alpha: 1).cgColor)
            c.fillDot(in: CGRect(x: CGFloat(CX) + dx * 173 - r, y: CGFloat(CY) + dy * 173 - r, width: 2 * r, height: 2 * r))
        }
        var L = Renderer.Layout(bg: bg)
        aHands(&L, second: nil, cap: .white)
        return L
    }

    // MARK: 210 · Su altı

    static func nbUnderwater(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H), c = bg.ctx
        vgrad(bg, CGRect(x: 0, y: 0, width: W, height: H), [7, 89, 133], [8, 47, 73])
        c.setStrokeColor(col(125, 211, 252, 0.6).cgColor); c.setLineWidth(2)
        for b in [(56, 432, 11), (83, 376, 8), (338, 395, 9), (320, 338, 6), (113, 113, 6), (357, 132, 8)] {
            c.strokeEllipse(in: CGRect(x: b.0 - b.2, y: b.1 - b.2, width: 2 * b.2, height: 2 * b.2))
        }
        ticks(c, 177, 19, 0, col(224, 242, 254), .clear, 5, 0)
        var L = Renderer.Layout(bg: bg)
        dayTempLine(&L, cy: 312, size: 19, color: col(125, 211, 252))
        aHands(&L, second: col(34, 211, 238), cap: col(34, 211, 238))
        return L
    }

    // MARK: 211 · Büyük tarih modüler

    static func nbBigDateModular(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let panel = CGRect(x: 0, y: 0, width: 189, height: H)
        c.setFillColor(aTile.cgColor); c.fill(panel)
        sym(bg, "heart.fill", 16, aGray, cx: CGFloat(W - 150), cy: 338)
        var L = Renderer.Layout(bg: bg)
        let t = Templates.now()
        let dw = Renderer.wordSet(Renderer.font(2, 22), Renderer.days, aRed)
        L.items.append(Renderer.Item(5, dw.imgs, 94 - dw.w / 2, 110 - dw.h / 2, type: DataType.weekday, sample: t.dow))
        _ = numberItem(&L, 118, .white, 94, 134, DataType.day, t.day, Align.center)
        let mw = Renderer.wordSet(Renderer.font(2, 20), fullMonthsUpper, aGray)
        L.items.append(Renderer.Item(5, mw.imgs, 94 - mw.w / 2, 296 - mw.h / 2, type: DataType.month, sample: t.month))
        let ck = clk(2, 56, 190, .white, .white)
        putClock(&L, ck, 112, x: W - 28 - (4 * ck.dw + ck.cw))
        liveIcon(&L, 44, W - 28 - 44, 196)
        liveTemp(&L, 34, .white, x: W - 28 - 20, y: 272, align: Align.right)
        aNum(&L, DataType.heart, size: 19, color: aGray, x: W - 136, cy: 338, align: Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 19), aGray, aGray)
        let pctImg = Renderer.textImage(Renderer.font(2, 12), "%", aGray)
        Templates.pctNumber(&L, nd, pctImg, W - 28 - pctImg.w, 338 - nd.h / 2, DataType.battery, 85)
        return L
    }

    // MARK: 212 · Siyah beyaz

    static func nbBlackWhite(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(250, 250, 250))
        ticks(bg.ctx, 188, 38, 11, col(17, 17, 17), col(161, 161, 170), 11, 2)
        // 6 çizgisinin yerinde cevapsız çağrı (AppleMissed.manual)
        bg.ctx.setFillColor(col(250, 250, 250).cgColor)
        bg.ctx.fillBox(CGRect(x: CGFloat(CX) - 9, y: CGFloat(CY) + 141, width: 18, height: 56))
        var L = Renderer.Layout(bg: bg)
        let ink = col(17, 17, 17)
        aHands(&L, hour: ink, minute: ink, second: aRed, cap: aRed)
        return L
    }

    // MARK: 213 · Hava modüler

    static func nbWeatherModular(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let cardR = CGRect(x: 26, y: 109, width: W - 52, height: 207)
        let tmp = Bitmap(Int(cardR.width), Int(cardR.height))
        vgrad(tmp, CGRect(x: 0, y: 0, width: cardR.width, height: cardR.height), [10, 132, 255], [94, 92, 230])
        bg.ctx.saveGState()
        bg.ctx.addPath(UIBezierPath(roundedRect: cardR, cornerRadius: 41).cgPath); bg.ctx.clip()
        bg.draw(tmp, Int(cardR.minX), Int(cardR.minY))
        bg.ctx.restoreGState()
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 38, 30, 22, aRed, aRed)
        let ck = clk(2, 50, 180, .white, .white)
        putClock(&L, ck, 24, x: W - 38 - (4 * ck.dw + ck.cw))
        cityLive(&L, bg, size: 19, color: .white, x: Int(cardR.minX) + 26, cy: Int(cardR.minY) + 28, align: Align.left, maxW: 220)
        liveTemp(&L, 80, .white, x: Int(cardR.minX) + 26, y: Int(cardR.minY) + 104, align: Align.left)
        liveIcon(&L, 76, Int(cardR.maxX) - 26 - 76, Int(cardR.minY) + 64)
        wxWords(&L, x: Int(cardR.minX) + 26, cy: Int(cardR.maxY) - 26, size: 18, color: .white, align: Align.left)
        updStamp(&L, x: Int(cardR.maxX) - 26, cy: Int(cardR.maxY) - 26, size: 17, color: .white, align: Align.right)
        iconComp(&L, bg, cx: 85, cy: 399, r: 34, color: aGreen, gauge: Templates.gaugeSteps, symbol: "figure.walk")
        iconComp(&L, bg, cx: CX, cy: 399, r: 34, color: aRed, gauge: Templates.gaugeHeart, symbol: "heart.fill")
        iconComp(&L, bg, cx: W - 85, cy: 399, r: 34, color: aOrange, gauge: Templates.gaugeBattery, symbol: "bolt.fill")
        return L
    }

    // MARK: 214 · Mavi ve turuncu

    static func nbBlueOrange(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(12, 26, 58)), c = bg.ctx
        c.setStrokeColor(aOrange.cgColor); c.setLineWidth(5)
        c.strokeEllipse(in: CGRect(x: CX - 180, y: CY - 180, width: 360, height: 360))
        aRadialText(bg, (0..<12).map { (String(format: "%02d", $0 * 5), $0) }, r: 150, font: 2, size: 20) { _ in aOrange }
        var L = Renderer.Layout(bg: bg)
        aHands(&L, minute: aOrange)
        return L
    }

    // MARK: 215 · Gece modu analog

    static func nbNightMode(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let dark = col(127, 29, 29), dim = col(153, 27, 27)
        ticks(bg.ctx, 180, 22, 0, dark, .clear, 5, 0)
        var L = Renderer.Layout(bg: bg)
        aDayCentered(&L, size: 19, color: dark, cy: 312)
        aHands(&L, hour: dim, minute: dim, second: nil, cap: dim)
        return L
    }

    // MARK: 216 · Dijital ve halkalar

    static func nbDigitalRings(_ s: Design) -> Renderer.Layout {
        let bg = black()
        var L = Renderer.Layout(bg: bg)
        upperDayLeft(&L, x: 41, cy: 41, size: 21, color: aRed)
        let ck = clk(2, 100, 340, .white, .white)
        putClock(&L, ck, 76, x: 30)
        let rings: [(Int, UIColor, Int)] = [(85, col(250, 17, 79), Templates.gaugeSteps), (CX, col(166, 255, 0), Templates.gaugeHeart), (W - 85, col(0, 216, 255), Templates.gaugeBattery)]
        let d = 2 * 49 + 15 + 2
        for rg in rings {
            let it = Renderer.Item(5, fullRing(d, 15, rg.1, rg.1.withAlphaComponent(0.2)), rg.0 - d / 2, 357 - d / 2, type: rg.2, sample: 7)
            it.tag = "halka"
            L.items.append(it)
        }
        sym(bg, "figure.walk", 26, col(250, 17, 79), cx: 85, cy: 357)
        aNum(&L, DataType.heart, size: 22, color: .white, x: CX, cy: 357, align: Align.center)
        aPct(&L, size: 20, color: .white, cx: W - 85, cy: 357)
        return L
    }

    // MARK: 217 · Gök mavisi analog

    static func nbSkyAnalog(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(56, 189, 248))
        ticks(bg.ctx, 188, 0, 8, .white, col(186, 230, 253), 0, 2)
        aRadialText(bg, (0..<12).map { ("\($0 == 0 ? 12 : $0)", $0) }, r: 154, font: 2, size: 40) { _ in .white }
        let navy = col(12, 74, 110)
        var L = Renderer.Layout(bg: bg)
        aHands(&L, hour: navy, minute: navy, second: .white, cap: navy)
        return L
    }

    // MARK: 218 · Sade modüler

    static func nbPlainModular(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let box = CGRect(x: 26, y: 282, width: W - 52, height: 180)
        card(bg.ctx, box, aTile, 45)
        var L = Renderer.Layout(bg: bg)
        upperDayLeft(&L, x: 41, cy: 62, size: 22, color: aRed)
        let ck = clk(3, 104, 350, .white, .white)
        putClock(&L, ck, 94, x: 30)
        liveIcon(&L, 84, Int(box.minX) + 26, Int(box.midY) - 42)
        liveTemp(&L, 56, .white, x: Int(box.minX) + 130, y: Int(box.minY) + 60, align: Align.left)
        cityLive(&L, bg, size: 18, color: aGray, x: Int(box.minX) + 132, cy: Int(box.minY) + 114, align: Align.left, maxW: Int(box.width) - 150)
        updStamp(&L, x: Int(box.minX) + 132, cy: Int(box.minY) + 144, size: 18, color: aGray, align: Align.left)
        return L
    }

    // MARK: 219 · Şampanya

    static func nbChampagne(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        radialBg(bg, center: CGPoint(x: CGFloat(CX), y: 200), radius: 340, inner: col(243, 227, 179), outer: col(201, 167, 90))
        ticks(bg.ctx, 188, 0, 8, .clear, col(163, 134, 63), 0, 2)
        let ink = col(58, 46, 18)
        aRadialText(bg, (0..<12).map { ("\($0 == 0 ? 12 : $0)", $0) }, r: 158, font: 3, size: 46) { _ in ink }
        let dark = col(28, 25, 23)
        var L = Renderer.Layout(bg: bg)
        aHands(&L, hour: dark, minute: dark, second: col(185, 28, 28), cap: dark)
        return L
    }

    // MARK: 220 · Nabız modüler

    static func nbHeartModular(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let big = CGRect(x: 26, y: 102, width: W - 52, height: 206)
        card(c, big, col(58, 13, 22), 41)
        sym(bg, "heart.fill", 18, aRed, cx: big.minX + 36, cy: big.minY + 30)
        label(bg, "NABIZ", 19, aRed, x: big.minX + 52, cy: big.minY + 30)
        let tw = (W - 52 - 15) / 2
        let s1 = CGRect(x: 26, y: 327, width: tw, height: 100), s2 = CGRect(x: 26 + tw + 15, y: 327, width: tw, height: 100)
        card(c, s1, aTile, 34); card(c, s2, aTile, 34)
        label(bg, "STRES", 17, aYellow, x: s1.minX + 22, cy: s1.minY + 26)
        label(bg, "EN YÜKSEK", 17, aPurple, x: s2.minX + 22, cy: s2.minY + 26)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 38, 26, 22, aRed, aRed)
        let ck = clk(2, 54, 190, .white, .white)
        putClock(&L, ck, 22, x: W - 38 - (4 * ck.dw + ck.cw))
        aNum(&L, DataType.heart, size: 104, color: .white, x: Int(big.minX) + 30, cy: Int(big.minY) + 128, align: Align.left)
        aNum(&L, typeStress, size: 38, color: .white, x: Int(s1.minX) + 22, cy: Int(s1.minY) + 66, align: Align.left, sample: 28)
        aNum(&L, typeHeartMax, size: 38, color: .white, x: Int(s2.minX) + 22, cy: Int(s2.minY) + 66, align: Align.left, sample: 110)
        return L
    }

    // MARK: 221 · Dikey çizgiler (soldaki çizgiler adıma göre dolar)

    static func nbSideBars(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let off = col(58, 58, 60)
        for i in 0..<15 {
            let y = CGFloat(56 + i * 28), len: CGFloat = i % 3 == 0 ? 26 : 15
            c.setStrokeColor(off.cgColor); c.setLineWidth(5); c.setLineCap(.round)
            c.move(to: CGPoint(x: CGFloat(W) - 30, y: y)); c.addLine(to: CGPoint(x: CGFloat(W) - 30 - len, y: y)); c.strokePath()
        }
        let frames: [Bitmap] = (0...10).map { k in
            let b = Bitmap(40, 420), cc = b.ctx
            let lit = Int((Double(k) / 10 * 15).rounded())
            cc.setLineWidth(5); cc.setLineCap(.round)
            for i in 0..<15 {
                let y = CGFloat(6 + i * 28), len: CGFloat = i % 3 == 0 ? 26 : 15
                cc.setStrokeColor(((14 - i) < lit ? aOrange : off).cgColor)
                cc.move(to: CGPoint(x: 4, y: y)); cc.addLine(to: CGPoint(x: 4 + len, y: y)); cc.strokePath()
            }
            return b
        }
        var L = Renderer.Layout(bg: bg)
        let bars = Renderer.Item(5, frames, 26, 50, type: Templates.gaugeSteps, sample: 6)
        bars.tag = "halka"
        L.items.append(bars)
        let ck = clk(2, 78, 280, .white, .white)
        putClock(&L, ck, 178)
        dayTempLine(&L, cy: 306, size: 20, color: aGray)
        return L
    }

    // MARK: 222 · Gül altın

    static func nbRoseGold(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        radialBg(bg, center: CGPoint(x: CGFloat(CX), y: 200), radius: 340, inner: col(249, 197, 201), outer: col(201, 138, 143))
        ticks(bg.ctx, 188, 26, 8, .white, col(251, 207, 232), 5, 2)
        var L = Renderer.Layout(bg: bg)
        aDayCentered(&L, size: 19, color: .white, cy: 312)
        aHands(&L, second: col(159, 18, 57), cap: .white)
        return L
    }

    // MARK: 223 · Gece kuşu

    static func nbNightOwl(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let cs = CGColorSpaceCreateDeviceRGB()
        if let g = CGGradient(colorsSpace: cs, colors: [col(94, 92, 230, 0.8).cgColor, UIColor.black.withAlphaComponent(0).cgColor] as CFArray, locations: [0, 1]) {
            bg.ctx.drawRadialGradient(g, startCenter: CGPoint(x: 120, y: 100), startRadius: 0, endCenter: CGPoint(x: 120, y: 100), endRadius: 400, options: [])
        }
        var L = Renderer.Layout(bg: bg)
        let ck = clk(3, 88, 330, .white, .white)
        putClock(&L, ck, 168)
        dayTempLine(&L, cy: 314, size: 20, color: col(199, 210, 254))
        return L
    }

    // MARK: 224 · İnfograf modüler büyük

    static func nbInfoModularBig(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let box = CGRect(x: 26, y: 331, width: W - 52, height: 113)
        card(bg.ctx, box, aTile, 34)
        sym(bg, "heart.fill", 18, aRed, cx: CGFloat(CX) - 24, cy: box.midY)
        var L = Renderer.Layout(bg: bg)
        iconComp(&L, bg, cx: 75, cy: 75, r: 33, color: aGreen, gauge: Templates.gaugeSteps, symbol: "figure.walk")
        aComp(&L, bg, cx: W - 75, cy: 75, r: 33, color: aOrange, gauge: Templates.gaugeBattery)
        aPct(&L, size: 18, color: .white, cx: W - 75, cy: 75)
        let ck = clk(2, 80, 300, .white, .white)
        putClock(&L, ck, 146)
        dayNumCentered(&L, trDaysFull.map { $0.uppercased(with: Locale(identifier: "tr")) }, size: 20, color: aRed, cy: 280, gap: 8)
        liveIcon(&L, 34, Int(box.minX) + 22, Int(box.midY) - 17)
        liveTemp(&L, 26, .white, x: Int(box.minX) + 62, y: Int(box.midY), align: Align.left)
        aNum(&L, DataType.heart, size: 26, color: aRed, x: CX - 8, cy: Int(box.midY), align: Align.left)
        aNum(&L, typeStress, size: 26, color: aYellow, x: Int(box.maxX) - 30, cy: Int(box.midY), align: Align.right, sample: 28)
        return L
    }

    // MARK: 225 · Beyaz rakamlı siyah

    static func nbWhiteNumerals(_ s: Design) -> Renderer.Layout {
        let bg = black()
        aRadialText(bg, (0..<12).map { ("\($0 == 0 ? 12 : $0)", $0) }, r: 162, font: 1, size: 50) { _ in .white }
        var L = Renderer.Layout(bg: bg)
        aHands(&L, second: aRed, cap: aRed)
        return L
    }

    // MARK: 226 · Turkuaz modüler

    static func nbTealModular(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let teal = col(45, 212, 191), dark = col(4, 47, 46)
        let tw = (W - 52 - 15) / 2, th = 104
        let labels = ["HAVA", "NABIZ", "ADIM", "PİL"]
        var rects: [CGRect] = []
        for k in 0..<4 {
            let r = CGRect(x: 26 + (k % 2) * (tw + 15), y: 241 + (k / 2) * (th + 15), width: tw, height: th)
            rects.append(r)
            card(c, r, dark, 34)
            label(bg, labels[k], 17, teal, x: r.minX + 22, cy: r.minY + 26)
        }
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 38, 28, 22, teal, teal)
        let ck = clk(2, 92, 330, col(204, 251, 241), col(204, 251, 241))
        putClock(&L, ck, 70, x: 28)
        let vy = [Int(rects[0].minY) + 68, Int(rects[2].minY) + 68]
        liveIcon(&L, 34, Int(rects[0].minX) + 20, vy[0] - 17)
        liveTemp(&L, 34, .white, x: Int(rects[0].minX) + 60, y: vy[0], align: Align.left)
        aNum(&L, DataType.heart, size: 38, color: .white, x: Int(rects[1].minX) + 22, cy: vy[0], align: Align.left)
        aNum(&L, DataType.steps, size: 34, color: .white, x: Int(rects[2].minX) + 22, cy: vy[1], align: Align.left, sample: 6248)
        let nd = Renderer.digitSet(Renderer.font(2, 38), .white, .white)
        let pctImg = Renderer.textImage(Renderer.font(2, 24), "%", .white)
        Templates.pctNumber(&L, nd, pctImg, Int(rects[3].minX) + 22 + 3 * nd.w, vy[1] - nd.h / 2, DataType.battery, 85)
        return L
    }

    // MARK: 227 · Tam daire halka

    static func nbFullRing(_ s: Design) -> Renderer.Layout {
        let bg = black()
        ticks(bg.ctx, 154, 14, 0, .white, .clear, 5, 0)
        var L = Renderer.Layout(bg: bg)
        let d = 2 * 184 + 26 + 2
        let ring = Renderer.Item(5, fullRing(d, 26, aRed, col(58, 13, 22)), CX - d / 2, CY - d / 2, type: Templates.gaugeSteps, sample: 6)
        ring.tag = "halka"
        L.items.append(ring)
        aNum(&L, DataType.steps, size: 21, color: aRed, x: CX, cy: 310, align: Align.center, sample: 6248)
        aHands(&L, scale: 0.85)
        return L
    }

    // MARK: 228 · Sabah kahvesi

    static func nbCoffee(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(253, 246, 232))
        let brown = col(69, 26, 3), mid = col(120, 53, 15), light = col(161, 98, 7)
        sym(bg, "heart.fill", 18, light, cx: CGFloat(CX) - 62, cy: 432)
        var L = Renderer.Layout(bg: bg)
        dayNumCentered(&L, trDaysFull.map { $0.uppercased(with: Locale(identifier: "tr")) }, size: 20, color: col(146, 64, 14), cy: 98, gap: 8)
        let ck = clk(2, 98, 330, brown, brown)
        putClock(&L, ck, 132)
        liveIcon(&L, 32, CX - 110, 300 - 16)
        liveTemp(&L, 24, mid, x: CX - 72, y: 300, align: Align.left)
        cityLive(&L, bg, size: 24, color: mid, x: CX - 16, cy: 300, align: Align.left, maxW: 140)
        aNum(&L, DataType.heart, size: 21, color: light, x: CX - 44, cy: 432, align: Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 21), light, light)
        let pctImg = Renderer.textImage(Renderer.font(2, 14), "%", light)
        Templates.pctNumber(&L, nd, pctImg, CX + 22 + 3 * nd.w, 432 - nd.h / 2, DataType.battery, 85)
        return L
    }
}
