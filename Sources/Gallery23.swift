import UIKit

/// Tema galerisi, yirmi üçüncü paket: öneri 21, 24, 27, 28, 32, 33, 36, 38. Design: Ali Kıyak
extension Gallery {
    static let extra23: [(String, String, Build)] = [
        ("İnce çizgi", "Dijital", { thinLine($0) }),
        ("Pil halkası", "Dijital", { batteryRingFace($0) }),
        ("Büyük tarih", "Dijital", { bigDate($0) }),
        ("Dört köşe", "Dijital", { fourCorners($0) }),
        ("Dikey bilgiler", "Dijital", { verticalInfo($0) }),
        ("Turuncu analog", "Analog", { orangeAnalog($0) }),
        ("Hava ve 3 halka", "Canlı hava", { weatherRings($0) }),
        ("Güneş saati", "Canlı hava", { sunClock($0) }),
    ]
    static let extra23Names = ["İnce çizgi", "Pil halkası", "Büyük tarih", "Dört köşe", "Dikey bilgiler", "Turuncu analog", "Hava ve 3 halka", "Güneş saati"]

    /// Ortalanmış "GÜN 19" satırı (gün adı + gün sayısı); left: false ise gün adı sağa dayalı
    static func dayNumCentered(_ L: inout Renderer.Layout, _ words: [String], size: CGFloat, color: UIColor, cy: Int, gap: Int = 10) {
        let f = Renderer.font(2, size), t = Templates.now()
        let dw = sideWords(f, words, color, left: false)
        let nd = Renderer.digitSet(f, color, color)
        let total = dw.w + gap + 2 * nd.w
        let x0 = CX - total / 2
        L.items.append(Renderer.Item(5, dw.imgs, x0, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, nd.imgs, x0 + dw.w + gap, cy - nd.h / 2, type: DataType.day, align: Align.left, dw: nd.w, dh: nd.h, sample: t.day))
    }

    // MARK: 21 · İnce çizgi

    static func thinLine(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let teal = col(94, 234, 212)
        let nd = Renderer.digitSet(Renderer.font(2, 21), teal, teal)
        leftText(bg, "adım", 2, 21, teal, x: CGFloat(56 + 5 * nd.w + 6), cy: 404)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(3, 86, 320, .white, .white)
        putClock(&L, ck, 132)
        dayNumCentered(&L, trDaysFull.map { $0.uppercased(with: Locale(identifier: "tr")) }, size: 22, color: hGray, cy: 290)
        let bw = W - 112
        let stepBar = Renderer.Item(5, bar(bw, 11, teal, col(42, 42, 48)), 56, 364, type: Templates.gaugeSteps, sample: 6)
        stepBar.tag = "halka"
        L.items.append(stepBar)
        L.items.append(Renderer.Item(6, nd.imgs, 56 + 5 * nd.w, 404 - nd.h / 2, type: DataType.steps, align: Align.right, dw: nd.w, dh: nd.h, sample: 6248))
        liveTemp(&L, 21, teal, x: W - 56 - 12, y: 404, align: Align.right)
        liveIcon(&L, 30, W - 56 - 12 - 2 * nd.w - 36, 404 - 15)
        return L
    }

    // MARK: 24 · Pil halkası

    static func batteryRingFace(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let green = col(74, 222, 128)
        text(bg, "PİL", 2, 18, col(139, 216, 165), cx: CGFloat(CX), cy: 352)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 54, 220, .white, .white)
        putClock(&L, ck, 40)
        let size = 2 * 120 + 30 + 2
        let ring = Renderer.Item(5, fullRing(size, 30, green, col(31, 58, 36)), CX - size / 2, 301 - size / 2, type: Templates.gaugeBattery, sample: 8)
        ring.tag = "halka"
        L.items.append(ring)
        let nd = Renderer.digitSet(Renderer.font(2, 62), green, green)
        let pctImg = Renderer.textImage(Renderer.font(2, 36), "%", green)
        Templates.pctNumber(&L, nd, pctImg, CX + (3 * nd.w + pctImg.w) / 2 - pctImg.w, 300 - nd.h / 2 - 10, DataType.battery, 85)
        let by = 462
        dayDate(&L, CX - 130, by - 12, 22, hGray, hGray)
        liveIcon(&L, 32, CX + 6, by - 16)
        liveTemp(&L, 22, hGray, x: CX + 44, y: by, align: Align.left)
        return L
    }

    // MARK: 27 · Büyük tarih

    static func bigDate(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let sky = col(125, 211, 252)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 40, 160, .white, .white)
        putClock(&L, ck, 34, x: W - 40 - (4 * ck.dw + ck.cw))
        _ = numberItem(&L, 270, sky, 38, 116, DataType.day, Templates.now().day, Align.left, font: 0)
        let wf = Renderer.font(2, 30)
        let dw = sideWords(wf, trDaysFull, .white, left: true)
        L.items.append(Renderer.Item(5, dw.imgs, 44, 380 - dw.h / 2, type: DataType.weekday, sample: Templates.now().dow))
        let mf = Renderer.font(2, 24)
        let months = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
        let mw = sideWords(mf, months, hGray, left: true)
        L.items.append(Renderer.Item(5, mw.imgs, 44, 422 - mw.h / 2, type: DataType.month, sample: Templates.now().month))
        let ix = 44 + mw.w + 8
        liveIcon(&L, 32, ix, 422 - 16)
        liveTemp(&L, 24, hGray, x: ix + 38, y: 422, align: Align.left)
        return L
    }

    // MARK: 28 · Dört köşe

    static func fourCorners(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let green = col(126, 224, 138), red = col(255, 92, 122), yellow = col(255, 211, 77), blue = col(143, 211, 255)
        label(bg, "ADIM", 18, green, x: 49, cy: 60)
        rightLabel(bg, "NABIZ", 18, red, right: CGFloat(W - 49), cy: 60)
        label(bg, "PİL", 18, yellow, x: 49, cy: CGFloat(H - 102))
        rightLabel(bg, "HAVA", 18, blue, right: CGFloat(W - 49), cy: CGFloat(H - 102))
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 76, 300, .white, .white)
        putClock(&L, ck, 196)
        dateLine(&L, days: Renderer.days, months: fullMonthsUpper, font: 2, size: 20, color: hGray, cy: 300)
        _ = numberItem(&L, 30, .white, 49, 74, DataType.steps, 6248, Align.left)
        _ = numberItem(&L, 30, .white, W - 49, 74, DataType.heart, 72, Align.right)
        let nd = Renderer.digitSet(Renderer.font(2, 30), .white, .white)
        let pctImg = Renderer.textImage(Renderer.font(2, 19), "%", .white)
        Templates.pctNumber(&L, nd, pctImg, 49 + 3 * nd.w, H - 88, DataType.battery, 85)
        liveTemp(&L, 30, .white, x: W - 49 - 16, y: H - 88 + nd.h / 2, align: Align.right)
        liveIcon(&L, 34, W - 49 - 16 - 2 * nd.w - 40, H - 88 + nd.h / 2 - 17)
        return L
    }

    // MARK: 32 · Dikey bilgiler

    static func verticalInfo(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let amber = col(245, 158, 11)
        let right = CGFloat(W - 40)
        let rows: [(String, CGFloat)] = [("GÜN", 84), ("HAVA", 168), ("ADIM", 252), ("PİL", 336)]
        for r in rows { rightLabel(bg, r.0, 18, hGray, right: right, cy: r.1) }
        var L = Renderer.Layout(bg: bg)
        let ck = twoTone(0, 140, .white, .white, amber, amber)
        hourMinute(&L, ck, hx: 40, hy: 66, mx: 40, my: 66 + ck.dh + 8)
        let f = Renderer.font(2, 30), t = Templates.now()
        let nd = Renderer.digitSet(f, .white, .white)
        let dw = sideWords(f, Renderer.days, .white, left: false)
        let vy = 98
        L.items.append(Renderer.Item(6, nd.imgs, W - 40, vy, type: DataType.day, align: Align.right, dw: nd.w, dh: nd.h, sample: t.day))
        L.items.append(Renderer.Item(5, dw.imgs, W - 40 - 2 * nd.w - 8 - dw.w, vy + (nd.h - dw.h) / 2, type: DataType.weekday, sample: t.dow))
        liveTemp(&L, 30, .white, x: W - 40 - 18, y: 182 + nd.h / 2, align: Align.right)
        _ = numberItem(&L, 30, .white, W - 40, 266, DataType.steps, 6248, Align.right)
        let pctImg = Renderer.textImage(Renderer.font(2, 19), "%", .white)
        Templates.pctNumber(&L, nd, pctImg, W - 40 - pctImg.w, 350, DataType.battery, 85)
        return L
    }

    // MARK: 33 · Turuncu analog

    static func orangeAnalog(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let orange = col(255, 106, 0)
        ticks(bg.ctx, 180, 22, 11, .white, col(85, 85, 92), 5, 2)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, CX - 52, CY + 66, 22, orange, orange)
        hands(&L, hour: roundBar(13, 82, 16, .white), hourLen: 82, minute: roundBar(9, 134, 16, orange), minuteLen: 134,
              second: nil, secondLen: 0, cap: orange)
        return L
    }

    // MARK: 36 · Hava ve 3 halka

    static func weatherRings(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let blue = col(143, 211, 255)
        let cardR = CGRect(x: 30, y: 41, width: W - 60, height: 104)
        card(bg.ctx, cardR, col(19, 35, 61), 34)
        let e = wxExtra()
        var L = Renderer.Layout(bg: bg)
        if !LiveText.addCity(&L, 20, blue, x: Int(cardR.minX) + 26, cy: Int(cardR.minY) + 28, maxW: 220) {
            leftText(bg, e.city.uppercased(with: Locale(identifier: "tr")), 2, 18, blue, x: cardR.minX + 28, cy: cardR.minY + 28)
        }
        liveTemp(&L, 50, .white, x: Int(cardR.minX) + 28, y: Int(cardR.minY) + 72, align: Align.left)
        liveIcon(&L, 64, Int(cardR.maxX) - 90, Int(cardR.midY) - 32)
        let ck = clk(2, 70, 260, .white, .white)
        putClock(&L, ck, 200)
        let rings: [(Int, UIColor, UIColor, Int)] = [(103, col(250, 17, 79), col(58, 13, 22), Templates.gaugeSteps),
                                                    (205, col(166, 255, 0), col(29, 58, 10), Templates.gaugeHeart),
                                                    (306, col(0, 216, 255), col(10, 42, 51), Templates.gaugeBattery)]
        let size = 2 * 38 + 11 + 2
        for rg in rings {
            let it = Renderer.Item(5, fullRing(size, 11, rg.1, rg.2), rg.0 - size / 2, 410 - size / 2, type: rg.3, sample: 6)
            it.tag = "halka"
            L.items.append(it)
        }
        return L
    }

    // MARK: 38 · Güneş saati

    static func sunClock(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let cen = CGPoint(x: CGFloat(CX), y: 173), rr: CGFloat = 148
        c.setStrokeColor(col(58, 58, 68).cgColor); c.setLineWidth(3); c.setLineDash(phase: 0, lengths: [8, 9])
        c.addArc(center: cen, radius: rr, startAngle: .pi, endAngle: 2 * .pi, clockwise: false); c.strokePath()
        c.setLineDash(phase: 0, lengths: [])
        // güneş: gönderildiği andaki yerinde (gün doğumu ile batımı arası)
        func mins(_ t: String) -> Int? { let p = t.split(separator: ":"); return p.count == 2 ? (Int(p[0]) ?? 0) * 60 + (Int(p[1]) ?? 0) : nil }
        let cal = Calendar.current, now = cal.component(.hour, from: Date()) * 60 + cal.component(.minute, from: Date())
        var f: CGFloat = 0.5
        if let a = mins(e.rise), let b = mins(e.set), b > a { f = min(1, max(0, CGFloat(now - a) / CGFloat(b - a))) }
        let ang = CGFloat.pi + f * .pi
        c.setFillColor(col(251, 191, 36).cgColor)
        c.fillEllipse(in: CGRect(x: cen.x + cos(ang) * rr - 17, y: cen.y + sin(ang) * rr - 17, width: 34, height: 34))
        let yellow = col(251, 191, 36), orange = col(251, 146, 60)
        sym(bg, "arrow.up", 16, yellow, cx: 50, cy: 186)
        leftText(bg, e.rise, 2, 19, yellow, x: 62, cy: 186)
        let sf = Renderer.font(2, 19)
        leftText(bg, e.set, 2, 19, orange, x: CGFloat(W - 41) - Renderer.advance(sf, e.set), cy: 186)
        sym(bg, "arrow.down", 16, orange, cx: CGFloat(W - 41) - Renderer.advance(sf, e.set) - 12, cy: 186)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 74, 280, .white, .white)
        putClock(&L, ck, 232)
        // "Cumartesi 19 · ⛅ 4°" ortalı
        let df = Renderer.font(2, 22)
        let dw = sideWords(df, trDaysFull, hGray, left: false)
        let nd = Renderer.digitSet(df, hGray, hGray)
        let total = dw.w + 8 + 2 * nd.w + 14 + 30 + 4 + 2 * nd.w + 12
        let x0 = CX - total / 2, cy = 362
        L.items.append(Renderer.Item(5, dw.imgs, x0, cy - dw.h / 2, type: DataType.weekday, sample: Templates.now().dow))
        L.items.append(Renderer.Item(6, nd.imgs, x0 + dw.w + 8, cy - nd.h / 2, type: DataType.day, align: Align.left, dw: nd.w, dh: nd.h, sample: Templates.now().day))
        let ix = x0 + dw.w + 8 + 2 * nd.w + 14
        liveIcon(&L, 30, ix, cy - 15)
        liveTemp(&L, 22, hGray, x: ix + 34, y: cy, align: Align.left)
        return L
    }
}
