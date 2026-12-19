import UIKit

/// Tema galerisi, yirmi sekizinci paket: "Yeni Apple tarzı 3" bölümü (öneri 229–252). Design: Ali Kıyak
extension Gallery {
    static let catNewApple3 = "Yeni Apple tarzı 3"

    static let extra28: [(String, String, Build)] = [
        ("Kırmızı modüler", catNewApple3, { ncRedModular($0) }),
        ("Siyah altın rakamlı", catNewApple3, { ncBlackGold($0) }),
        ("Pembe modüler", catNewApple3, { ncPinkModular($0) }),
        ("Krem analog", catNewApple3, { ncCreamAnalog($0) }),
        ("Dijital ince mavi", catNewApple3, { ncThinBlue($0) }),
        ("Halkalı modüler", catNewApple3, { ncRingModular($0) }),
        ("Mor gradyan analog", catNewApple3, { ncPurpleAnalog($0) }),
        ("Hava dev simge", catNewApple3, { ncBigWeatherIcon($0) }),
        ("İkili analog dijital", catNewApple3, { ncDualAnalog($0) }),
        ("Yeşil modüler", catNewApple3, { ncGreenModular($0) }),
        ("Okyanus mavisi analog", catNewApple3, { ncOceanBlue($0) }),
        ("Sade beyaz modüler", catNewApple3, { ncWhiteModular($0) }),
        ("Gece modüler", catNewApple3, { ncNightModular($0) }),
        ("Turuncu analog rakam", catNewApple3, { ncOrangeNumerals($0) }),
        ("Mavi halka saat", catNewApple3, { ncBlueRing($0) }),
        ("Sıcak tonlu modüler", catNewApple3, { ncWarmModular($0) }),
        ("Gri analog", catNewApple3, { ncGrayAnalog($0) }),
        ("Büyük saniye halkası", catNewApple3, { ncMinuteRing($0) }),
        ("Pastel mavi modüler", catNewApple3, { ncPastelModular($0) }),
        ("Analog halkalar köşe", catNewApple3, { ncAnalogCorners($0) }),
        ("Kalın dijital", catNewApple3, { ncHeavyDigital($0) }),
        ("Mor modüler", catNewApple3, { ncPurpleModular($0) }),
        ("Yeşil analog rakam", catNewApple3, { ncGreenNumerals($0) }),
        ("Minimal bilgi", catNewApple3, { ncMinimalInfo($0) }),
    ]
    static let extra28Names = extra28.map { $0.0 }

    // MARK: yardımcılar

    /// Üstte gün (sol), büyük saat (sol), altında 2×2 kutu: hava, nabız, adım, pil
    static func modular4(_ bg: Bitmap, _ L: inout Renderer.Layout, tile: UIColor, ink: UIColor, dateColor: UIColor, clockColor: UIColor, labels: [UIColor], top: Int = 241) {
        let c = bg.ctx
        let tw = (W - 52 - 15) / 2, th = 100
        let names = ["HAVA", "NABIZ", "ADIM", "PİL"]
        var rects: [CGRect] = []
        for k in 0..<4 {
            let r = CGRect(x: 26 + (k % 2) * (tw + 15), y: top + (k / 2) * (th + 15), width: tw, height: th)
            rects.append(r)
            card(c, r, tile, 34)
            label(bg, names[k], 17, labels[k], x: r.minX + 22, cy: r.minY + 26)
        }
        dayDate(&L, 38, 30, 22, dateColor, dateColor)
        let ck = clk(2, 96, 330, clockColor, clockColor)
        putClock(&L, ck, 68, x: 28)
        let vy = [Int(rects[0].minY) + 66, Int(rects[2].minY) + 66]
        liveIcon(&L, 34, Int(rects[0].minX) + 20, vy[0] - 17)
        liveTemp(&L, 34, ink, x: Int(rects[0].minX) + 60, y: vy[0], align: Align.left)
        aNum(&L, DataType.heart, size: 36, color: ink, x: Int(rects[1].minX) + 22, cy: vy[0], align: Align.left)
        aNum(&L, DataType.steps, size: 34, color: ink, x: Int(rects[2].minX) + 22, cy: vy[1], align: Align.left, sample: 6248)
        let nd = Renderer.digitSet(Renderer.font(2, 36), ink, ink)
        let pctImg = Renderer.textImage(Renderer.font(2, 23), "%", ink)
        Templates.pctNumber(&L, nd, pctImg, Int(rects[3].minX) + 22 + 3 * nd.w, vy[1] - nd.h / 2, DataType.battery, 85)
    }

    /// Ortalı "CMT 19 · 4°" (simgesiz)
    static func dayTempPlain(_ L: inout Renderer.Layout, cy: Int, size: CGFloat, color: UIColor) {
        let f = Renderer.font(2, size), t = Templates.now()
        let dw = sideWords(f, Renderer.days, color, left: false)
        let nd = Renderer.digitSet(f, color, color)
        let total = dw.w + 8 + 2 * nd.w + 18 + 2 * nd.w + 12
        let x0 = CX - total / 2
        L.items.append(Renderer.Item(5, dw.imgs, x0, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, nd.imgs, x0 + dw.w + 8, cy - nd.h / 2, type: DataType.day, align: Align.left, dw: nd.w, dh: nd.h, sample: t.day))
        liveTemp(&L, size, color, x: x0 + dw.w + 8 + 2 * nd.w + 18, y: cy, align: Align.left)
    }

    /// Kenarda 1–12 rakamlı analog (rakam yazı tipi SF)
    static func numeralAnalog(_ bg: Bitmap, ink: UIColor, size: CGFloat, r: CGFloat, font: Int = 2, only: [Int]? = nil) {
        let which = only ?? Array(0..<12)
        aRadialText(bg, which.map { ("\($0 == 0 ? 12 : $0)", $0) }, r: r, font: font, size: size) { _ in ink }
    }

    // MARK: 229 · Kırmızı modüler

    static func ncRedModular(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let tw = (W - 52 - 15) / 2
        let b1 = CGRect(x: 26, y: 248, width: tw, height: 139), b2 = CGRect(x: 26 + tw + 15, y: 248, width: tw, height: 139)
        card(c, b1, col(58, 13, 22), 38); card(c, b2, col(58, 13, 22), 38)
        label(bg, "NABIZ", 17, aRed, x: b1.minX + 22, cy: b1.minY + 28)
        label(bg, "STRES", 17, aRed, x: b2.minX + 22, cy: b2.minY + 28)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 38, 30, 22, aRed, aRed)
        let ck = clk(2, 100, 340, .white, .white)
        putClock(&L, ck, 66, x: 28)
        aNum(&L, DataType.heart, size: 50, color: .white, x: Int(b1.minX) + 22, cy: Int(b1.minY) + 88, align: Align.left)
        aNum(&L, typeStress, size: 50, color: .white, x: Int(b2.minX) + 22, cy: Int(b2.minY) + 88, align: Align.left, sample: 28)
        liveIcon(&L, 28, CX - 84, 440 - 14)
        liveTemp(&L, 20, aGray, x: CX - 52, y: 440, align: Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 20), aGray, aGray)
        let pctImg = Renderer.textImage(Renderer.font(2, 13), "%", aGray)
        Templates.pctNumber(&L, nd, pctImg, CX + 20 + 3 * nd.w, 440 - nd.h / 2, DataType.battery, 85)
        return L
    }

    // MARK: 230 · Siyah altın rakamlı

    static func ncBlackGold(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let gold = col(232, 199, 102)
        numeralAnalog(bg, ink: gold, size: 56, r: 162)
        var L = Renderer.Layout(bg: bg)
        aHands(&L, hour: gold, minute: gold, second: .white, cap: gold)
        return L
    }

    // MARK: 231 · Pembe modüler

    static func ncPinkModular(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let pink = col(255, 100, 130)
        let rows: [String] = ["HAVA", "NABIZ", "ADIM", "PİL"]
        var rects: [CGRect] = []
        for (k, n) in rows.enumerated() {
            let r = CGRect(x: 26, y: 196 + k * 69, width: W - 52, height: 58)
            rects.append(r)
            card(c, r, pink.withAlphaComponent(0.15), 29)
            label(bg, n, 18, pink, x: r.minX + 26, cy: r.midY)
        }
        var L = Renderer.Layout(bg: bg)
        let t = Templates.now()
        let dw = sideWords(Renderer.font(2, 22), trDaysFull.map { $0.uppercased(with: Locale(identifier: "tr")) }, pink, left: true)
        L.items.append(Renderer.Item(5, dw.imgs, 32, 40 - dw.h / 2, type: DataType.weekday, sample: t.dow))
        _ = numberItem(&L, 76, .white, 34, 56, DataType.day, t.day, Align.left)
        let ck = clk(2, 54, 190, .white, .white)
        putClock(&L, ck, 40, x: W - 34 - (4 * ck.dw + ck.cw))
        let rx = Int(rects[0].maxX) - 26
        liveTemp(&L, 32, .white, x: rx - 20, y: Int(rects[0].midY), align: Align.right)
        let tdw = Renderer.digitSet(Renderer.font(2, 32), .white, .white).w
        liveIcon(&L, 32, rx - 20 - 2 * tdw - 40, Int(rects[0].midY) - 16)
        aNum(&L, DataType.heart, size: 32, color: .white, x: rx, cy: Int(rects[1].midY), align: Align.right)
        aNum(&L, DataType.steps, size: 32, color: .white, x: rx, cy: Int(rects[2].midY), align: Align.right, sample: 6248)
        let nd = Renderer.digitSet(Renderer.font(2, 32), .white, .white)
        let pctImg = Renderer.textImage(Renderer.font(2, 20), "%", .white)
        Templates.pctNumber(&L, nd, pctImg, rx - pctImg.w, Int(rects[3].midY) - nd.h / 2, DataType.battery, 85)
        return L
    }

    // MARK: 232 · Krem analog

    static func ncCreamAnalog(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(241, 236, 225))
        let ink = col(28, 28, 30)
        ticks(bg.ctx, 188, 30, 9, ink, col(183, 173, 153), 7, 2)
        var L = Renderer.Layout(bg: bg)
        aDayCentered(&L, size: 19, color: col(87, 83, 78), cy: 320)
        aHands(&L, hour: ink, minute: ink)
        return L
    }

    // MARK: 233 · Dijital ince mavi

    static func ncThinBlue(_ s: Design) -> Renderer.Layout {
        let bg = black()
        sym(bg, "heart.fill", 18, aGray, cx: CGFloat(CX) + 24, cy: 452)
        var L = Renderer.Layout(bg: bg)
        dayNumCentered(&L, trDaysFull.map { $0.uppercased(with: Locale(identifier: "tr")) }, size: 20, color: aBlue, cy: 66, gap: 8)
        let ck = twoTone(3, 150, aCyan, aCyan, .white, .white)
        hourMinute(&L, ck, hx: CX - ck.dw, hy: 100, mx: CX - ck.dw, my: 100 + ck.dh + 10)
        liveIcon(&L, 28, CX - 96, 452 - 14)
        liveTemp(&L, 20, aGray, x: CX - 64, y: 452, align: Align.left)
        aNum(&L, DataType.heart, size: 20, color: aGray, x: CX + 38, cy: 452, align: Align.left)
        return L
    }

    // MARK: 234 · Halkalı modüler

    static func ncRingModular(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let rings: [(Int, UIColor, Int, String)] = [(85, col(250, 17, 79), Templates.gaugeSteps, "ADIM"), (CX, col(166, 255, 0), Templates.gaugeHeart, "NABIZ"), (W - 85, col(0, 216, 255), Templates.gaugeBattery, "PİL")]
        for rg in rings { text(bg, rg.3, 2, 16, rg.1, cx: CGFloat(rg.0), cy: 340) }
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 38, 30, 22, aRed, aRed)
        let ck = clk(2, 54, 190, .white, .white)
        putClock(&L, ck, 22, x: W - 38 - (4 * ck.dw + ck.cw))
        let d = 2 * 53 + 17 + 2
        for rg in rings {
            let it = Renderer.Item(5, fullRing(d, 17, rg.1, rg.1.withAlphaComponent(0.2)), rg.0 - d / 2, 244 - d / 2, type: rg.2, sample: 7)
            it.tag = "halka"
            L.items.append(it)
        }
        aNum(&L, DataType.steps, size: 30, color: .white, x: rings[0].0, cy: 374, align: Align.center, sample: 6248)
        aNum(&L, DataType.heart, size: 32, color: .white, x: rings[1].0, cy: 374, align: Align.center)
        aPct(&L, size: 32, color: .white, cx: rings[2].0, cy: 374)
        return L
    }

    // MARK: 235 · Mor gradyan analog

    static func ncPurpleAnalog(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        vgrad(bg, CGRect(x: 0, y: 0, width: W, height: H), [191, 90, 242], [255, 55, 95])
        ticks(bg.ctx, 180, 22, 0, .white, .clear, 5, 0)
        var L = Renderer.Layout(bg: bg)
        dayTempPlain(&L, cy: 316, size: 19, color: col(253, 244, 255))
        aHands(&L, second: nil, cap: .white)
        return L
    }

    // MARK: 236 · Hava dev simge

    static func ncBigWeatherIcon(_ s: Design) -> Renderer.Layout {
        let bg = black()
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 56, 210, .white, .white)
        putClock(&L, ck, 34)
        liveIcon(&L, 180, CX - 90, 140)
        liveTemp(&L, 74, .white, x: CX, y: 352, align: Align.center)
        cityLive(&L, bg, size: 20, color: aGray, x: CX - 8, cy: 440, align: Align.right, maxW: 160)
        updStamp(&L, x: CX + 8, cy: 440, size: 20, color: aGray, align: Align.left)
        return L
    }

    // MARK: 237 · İkili analog dijital (ibreler ekranın ortasında döner: dijital saat üstte, tarih altta)

    static func ncDualAnalog(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let r: CGFloat = 118
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(5); c.setLineCap(.round)
        for i in 0..<12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            c.move(to: CGPoint(x: CGFloat(CX) + dx * r, y: CGFloat(CY) + dy * r))
            c.addLine(to: CGPoint(x: CGFloat(CX) + dx * (r - 15), y: CGFloat(CY) + dy * (r - 15)))
            c.strokePath()
        }
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 54, 200, .white, .white)
        putClock(&L, ck, 30)
        dayTempLine(&L, cy: 454, size: 20, color: aGray)
        hands(&L, hour: roundBar(10, 58, 12, .white), hourLen: 58, minute: roundBar(7, 90, 12, .white), minuteLen: 90, second: nil, secondLen: 0, cap: aOrange)
        return L
    }

    // MARK: 238 · Yeşil modüler

    static func ncGreenModular(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let big = CGRect(x: 26, y: 105, width: W - 52, height: 218)
        card(c, big, col(13, 46, 23), 41)
        label(bg, "ADIM", 19, aGreen, x: big.minX + 30, cy: big.minY + 30)
        let tw = (W - 52 - 15) / 2
        let s1 = CGRect(x: 26, y: 342, width: tw, height: 100), s2 = CGRect(x: 26 + tw + 15, y: 342, width: tw, height: 100)
        card(c, s1, aTile, 34); card(c, s2, aTile, 34)
        label(bg, "NABIZ", 17, aRed, x: s1.minX + 22, cy: s1.minY + 26)
        label(bg, "PİL", 17, aYellow, x: s2.minX + 22, cy: s2.minY + 26)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 38, 30, 22, aGreen, aGreen)
        let ck = clk(2, 52, 190, .white, .white)
        putClock(&L, ck, 24, x: W - 38 - (4 * ck.dw + ck.cw))
        aNum(&L, DataType.steps, size: 90, color: .white, x: Int(big.minX) + 28, cy: Int(big.minY) + 112, align: Align.left, sample: 6248)
        let stepBar = Renderer.Item(5, Gallery.bar(Int(big.width) - 60, 15, aGreen, aGreen.withAlphaComponent(0.2)), Int(big.minX) + 30, Int(big.maxY) - 40, type: Templates.gaugeSteps, sample: 6)
        stepBar.tag = "halka"
        L.items.append(stepBar)
        aNum(&L, DataType.heart, size: 38, color: .white, x: Int(s1.minX) + 22, cy: Int(s1.minY) + 66, align: Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 38), .white, .white)
        let pctImg = Renderer.textImage(Renderer.font(2, 24), "%", .white)
        Templates.pctNumber(&L, nd, pctImg, Int(s2.minX) + 22 + 3 * nd.w, Int(s2.minY) + 66 - nd.h / 2, DataType.battery, 85)
        return L
    }

    // MARK: 239 · Okyanus mavisi

    static func ncOceanBlue(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        radialBg(bg, center: CGPoint(x: CGFloat(CX), y: 200), radius: 340, inner: col(29, 78, 216), outer: col(11, 21, 52))
        ticks(bg.ctx, 188, 0, 8, .clear, col(30, 58, 138), 0, 2)
        numeralAnalog(bg, ink: col(224, 242, 254), size: 44, r: 158)
        var L = Renderer.Layout(bg: bg)
        aHands(&L, second: aCyan, cap: aCyan)
        return L
    }

    // MARK: 240 · Sade beyaz modüler

    static func ncWhiteModular(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(250, 250, 250))
        var L = Renderer.Layout(bg: bg)
        modular4(bg, &L, tile: col(229, 229, 234), ink: col(17, 17, 17), dateColor: aRed, clockColor: col(17, 17, 17), labels: [aBlue, aRed, aGreen, aOrange], top: 248)
        return L
    }

    // MARK: 241 · Gece modüler

    static func ncNightModular(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(10, 15, 36))
        var L = Renderer.Layout(bg: bg)
        modular4(bg, &L, tile: col(22, 33, 62), ink: .white, dateColor: aCyan, clockColor: col(224, 231, 255), labels: [aCyan, aRed, aGreen, aYellow])
        return L
    }

    // MARK: 242 · Turuncu analog rakam

    static func ncOrangeNumerals(_ s: Design) -> Renderer.Layout {
        let bg = black()
        ticks(bg.ctx, 188, 0, 9, .clear, col(58, 58, 60), 0, 2)
        numeralAnalog(bg, ink: aOrange, size: 64, r: 154, font: 1, only: [0, 3, 6, 9])
        var L = Renderer.Layout(bg: bg)
        aHands(&L)
        return L
    }

    // MARK: 243 · Mavi halka saat

    static func ncBlueRing(_ s: Design) -> Renderer.Layout {
        let bg = black()
        var L = Renderer.Layout(bg: bg)
        let d = 2 * 165 + 22 + 2
        let ring = Renderer.Item(5, fullRing(d, 22, aBlue, aBlue.withAlphaComponent(0.2)), CX - d / 2, 241 - d / 2, type: Templates.gaugeSteps, sample: 6)
        ring.tag = "halka"
        L.items.append(ring)
        let ck = clk(2, 64, 230, .white, .white)
        putClock(&L, ck, 196)
        let nd = Renderer.digitSet(Renderer.font(2, 20), aCyan, aCyan)
        L.items.append(Renderer.Item(6, nd.imgs, CX + 4, 290 - nd.h / 2, type: DataType.steps, align: Align.right, dw: nd.w, dh: nd.h, sample: 6248))
        leftText(bg, "adım", 2, 20, aCyan, x: CGFloat(CX + 10), cy: 290)
        dayTempLine(&L, cy: 450, size: 20, color: aGray)
        return L
    }

    // MARK: 244 · Sıcak tonlu modüler

    static func ncWarmModular(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let cardR = CGRect(x: 26, y: 105, width: W - 52, height: 203)
        let tmp = Bitmap(Int(cardR.width), Int(cardR.height))
        vgrad(tmp, CGRect(x: 0, y: 0, width: cardR.width, height: cardR.height), [255, 159, 10], [194, 65, 12])
        c.saveGState(); c.addPath(UIBezierPath(roundedRect: cardR, cornerRadius: 41).cgPath); c.clip()
        bg.draw(tmp, Int(cardR.minX), Int(cardR.minY))
        c.restoreGState()
        let tw = (W - 52 - 15) / 2
        let s1 = CGRect(x: 26, y: 327, width: tw, height: 100), s2 = CGRect(x: 26 + tw + 15, y: 327, width: tw, height: 100)
        card(c, s1, col(42, 23, 8), 34); card(c, s2, col(42, 23, 8), 34)
        label(bg, "NABIZ", 17, aOrange, x: s1.minX + 22, cy: s1.minY + 26)
        label(bg, "ADIM", 17, aOrange, x: s2.minX + 22, cy: s2.minY + 26)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 38, 30, 22, aOrange, aOrange)
        let ck = clk(2, 54, 190, .white, .white)
        putClock(&L, ck, 22, x: W - 38 - (4 * ck.dw + ck.cw))
        cityLive(&L, bg, size: 19, color: .white, x: Int(cardR.minX) + 30, cy: Int(cardR.minY) + 28, align: Align.left, maxW: 220)
        liveTemp(&L, 78, .white, x: Int(cardR.minX) + 30, y: Int(cardR.minY) + 104, align: Align.left)
        liveIcon(&L, 70, Int(cardR.maxX) - 30 - 70, Int(cardR.minY) + 64)
        updStamp(&L, x: Int(cardR.minX) + 30, cy: Int(cardR.maxY) - 26, size: 18, color: .white, align: Align.left)
        aNum(&L, DataType.heart, size: 38, color: .white, x: Int(s1.minX) + 22, cy: Int(s1.minY) + 66, align: Align.left)
        aNum(&L, DataType.steps, size: 34, color: .white, x: Int(s2.minX) + 22, cy: Int(s2.minY) + 66, align: Align.left, sample: 6248)
        return L
    }

    // MARK: 245 · Gri analog

    static func ncGrayAnalog(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(44, 44, 46))
        ticks(bg.ctx, 188, 0, 8, .clear, col(72, 72, 74), 0, 2)
        numeralAnalog(bg, ink: col(229, 229, 234), size: 40, r: 158)
        var L = Renderer.Layout(bg: bg)
        aHands(&L, second: aYellow, cap: aYellow)
        return L
    }

    // MARK: 246 · Büyük saniye halkası

    static func ncMinuteRing(_ s: Design) -> Renderer.Layout {
        let bg = black()
        ticks(bg.ctx, 192, 26, 15, .white, col(58, 58, 60), 5, 4)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 64, 230, .white, .white)
        putClock(&L, ck, 188)
        dayNumCentered(&L, trDaysFull.map { $0.uppercased(with: Locale(identifier: "tr")) }, size: 19, color: aRed, cy: 296, gap: 8)
        return L
    }

    // MARK: 247 · Pastel mavi modüler

    static func ncPastelModular(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(207, 227, 255))
        var L = Renderer.Layout(bg: bg)
        let navy = col(12, 26, 58)
        modular4(bg, &L, tile: .white, ink: navy, dateColor: col(29, 78, 216), clockColor: navy, labels: [aBlue, aRed, aGreen, aOrange])
        return L
    }

    // MARK: 248 · Analog halkalar köşe

    static func ncAnalogCorners(_ s: Design) -> Renderer.Layout {
        let bg = black()
        ticks(bg.ctx, 169, 19, 0, .white, .clear, 5, 0)
        sym(bg, "heart.fill", 18, aGray, cx: CGFloat(CX) + 30, cy: 452)
        var L = Renderer.Layout(bg: bg)
        iconComp(&L, bg, cx: 56, cy: 56, r: 33, color: col(250, 17, 79), gauge: Templates.gaugeSteps, symbol: "figure.walk")
        aComp(&L, bg, cx: W - 56, cy: 56, r: 33, color: col(0, 216, 255), gauge: Templates.gaugeBattery)
        aPct(&L, size: 18, color: .white, cx: W - 56, cy: 56)
        aDayCentered(&L, size: 19, color: aRed, cy: 312)
        liveIcon(&L, 28, CX - 92, 452 - 14)
        liveTemp(&L, 20, aGray, x: CX - 60, y: 452, align: Align.left)
        aNum(&L, DataType.heart, size: 20, color: aGray, x: CX + 44, cy: 452, align: Align.left)
        aHands(&L)
        return L
    }

    // MARK: 249 · Kalın dijital

    static func ncHeavyDigital(_ s: Design) -> Renderer.Layout {
        var L = Renderer.Layout(bg: black())
        let ck = twoTone(1, 170, .white, .white, aOrange, aOrange)
        hourMinute(&L, ck, hx: CX - ck.dw, hy: 36, mx: CX - ck.dw, my: 36 + ck.dh + 14)
        aDayCentered(&L, size: 20, color: aGray, cy: 462)
        return L
    }

    // MARK: 250 · Mor modüler

    static func ncPurpleModular(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let tw = (W - 52 - 24) / 3
        let tiles: [(String, Int, Int)] = [("NABIZ", DataType.heart, 72), ("↑ NABIZ", typeHeartMax, 110), ("STRES", typeStress, 28)]
        var rects: [CGRect] = []
        for k in 0..<3 {
            let r = CGRect(x: 26 + k * (tw + 12), y: 241, width: tw, height: 100)
            rects.append(r)
            card(c, r, col(42, 22, 64), 30)
            text(bg, tiles[k].0, 2, 16, aPurple, cx: r.midX, cy: r.minY + 24)
        }
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 38, 30, 22, aPurple, aPurple)
        let ck = clk(2, 96, 330, .white, .white)
        putClock(&L, ck, 68, x: 28)
        for (k, r) in rects.enumerated() { aNum(&L, tiles[k].1, size: 34, color: .white, x: Int(r.midX), cy: Int(r.minY) + 64, align: Align.center, sample: tiles[k].2) }
        liveIcon(&L, 28, CX - 84, 425 - 14)
        liveTemp(&L, 20, aGray, x: CX - 52, y: 425, align: Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 20), aGray, aGray)
        let pctImg = Renderer.textImage(Renderer.font(2, 13), "%", aGray)
        Templates.pctNumber(&L, nd, pctImg, CX + 20 + 3 * nd.w, 425 - nd.h / 2, DataType.battery, 85)
        return L
    }

    // MARK: 251 · Yeşil analog rakam

    static func ncGreenNumerals(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(5, 46, 22))
        ticks(bg.ctx, 188, 0, 8, .clear, col(22, 101, 52), 0, 2)
        numeralAnalog(bg, ink: col(236, 253, 245), size: 40, r: 158)
        var L = Renderer.Layout(bg: bg)
        aHands(&L, second: aYellow, cap: aYellow)
        return L
    }

    // MARK: 252 · Minimal bilgi

    static func ncMinimalInfo(_ s: Design) -> Renderer.Layout {
        let bg = black()
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 100, 340, .white, .white)
        putClock(&L, ck, 150)
        // "CMT 19 · ⛅ 4° · ♥ 72 · %86" tek satır
        let f = Renderer.font(2, 19), t = Templates.now()
        let dw = sideWords(f, Renderer.days, aRed, left: false)
        let rd = Renderer.digitSet(f, aRed, aRed), gd = Renderer.digitSet(f, aGray, aGray)
        let pctImg = Renderer.textImage(Renderer.font(2, 12), "%", aGray)
        let total = dw.w + 6 + 2 * rd.w + 14 + 26 + 2 + 2 * gd.w + 10 + 14 + 18 + 3 * gd.w + 14 + 3 * gd.w + pctImg.w
        var x = CX - total / 2
        let cy = 316
        L.items.append(Renderer.Item(5, dw.imgs, x, cy - dw.h / 2, type: DataType.weekday, sample: t.dow)); x += dw.w + 6
        L.items.append(Renderer.Item(6, rd.imgs, x, cy - rd.h / 2, type: DataType.day, align: Align.left, dw: rd.w, dh: rd.h, sample: t.day)); x += 2 * rd.w + 14
        liveIcon(&L, 26, x, cy - 13); x += 28
        liveTemp(&L, 19, aGray, x: x, y: cy, align: Align.left); x += 2 * gd.w + 24
        sym(bg, "heart.fill", 15, aGray, cx: CGFloat(x + 7), cy: CGFloat(cy)); x += 18
        aNum(&L, DataType.heart, size: 19, color: aGray, x: x, cy: cy, align: Align.left); x += 3 * gd.w + 14
        Templates.pctNumber(&L, gd, pctImg, x + 3 * gd.w, cy - gd.h / 2, DataType.battery, 85)
        return L
    }
}
