import UIKit

/// Tema galerisi, onuncu paket: Huawei tarzı ve Samsung tarzı kadranlar (kendi çizimimiz, birebir kopya değil). Yönetici: Ali Kıyak
extension Gallery {
    static let extra9: [(String, String, Build)] = [
        ("GT klasik", "Huawei tarzı", { hwClassic($0) }),
        ("Renkli saat", "Huawei tarzı", { hwColorDigits($0) }),
        ("Aktif halkalar", "Huawei tarzı", { hwRings($0) }),
        ("Koşu", "Huawei tarzı", { hwRun($0) }),
        ("Bilgi panosu", "Samsung tarzı", { smInfoBoard($0) }),
        ("Galaxy klasik", "Samsung tarzı", { smClassic($0) }),
        ("Büyük rakamlar", "Samsung tarzı", { smBigDigits($0) }),
        ("Basit analog", "Samsung tarzı", { smSimple($0) }),
    ]

    /// Saat ve dakika ayrı renklerde (iki satır ya da yan yana için)
    static func twoTone(_ font: Int, _ h: Int, _ hourTop: UIColor, _ hourBot: UIColor, _ minTop: UIColor, _ minBot: UIColor) -> Templates.Clock {
        let a = clk(font, h, 2000, hourTop, hourBot), b = clk(font, h, 2000, minTop, minBot)
        var c = a; c.md = b.md
        return c
    }

    static func hourMinute(_ L: inout Renderer.Layout, _ c: Templates.Clock, hx: Int, hy: Int, mx: Int, my: Int) {
        let t = Templates.now()
        L.items.append(Renderer.Item(6, c.hd, hx, hy, type: DataType.hour, dw: c.dw, dh: c.dh, sample: t.h, pad2: true))
        L.items.append(Renderer.Item(6, c.md, mx, my, type: DataType.minute, dw: c.dw, dh: c.dh, sample: t.m, pad2: true))
    }

    static func card(_ c: CGContext, _ r: CGRect, _ color: UIColor, _ radius: CGFloat = 18) {
        c.setFillColor(color.cgColor); c.fillPart(UIBezierPath(roundedRect: r, cornerRadius: radius))
    }

    // MARK: Huawei — GT klasik: koyu kadran, kenarda dakika sayıları, dört küçük bilgi

    static func hwClassic(_ s: Design) -> Renderer.Layout {
        let bg = fume([44, 48, 58], [6, 6, 8]), c = bg.ctx
        let acc = Renderer.ui(s), orange = col(255, 120, 40)
        ticks(c, 192, 12, 6, .white, UIColor(white: 1, alpha: 0.35), 3, 1.5)
        for i in 1...12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            text(bg, String(format: "%02d", i * 5), 2, 15, UIColor(white: 1, alpha: 0.7), cx: CGFloat(CX) + dx * 166, cy: CGFloat(CY) + dy * 166)
        }
        // alt kadran halkaları
        let spots: [CGPoint] = [CGPoint(x: CX, y: CY - 86), CGPoint(x: CX - 92, y: CY), CGPoint(x: CX + 92, y: CY), CGPoint(x: CX, y: CY + 86)]
        for p in spots {
            c.setStrokeColor(UIColor(white: 1, alpha: 0.18).cgColor); c.setLineWidth(1.5)
            c.addEllipse(in: CGRect(x: p.x - 38, y: p.y - 38, width: 76, height: 76)); c.strokePath()
        }
        bg.draw(Renderer.icon(0, 20, acc), Int(spots[0].x) - 10, Int(spots[0].y) - 30)
        bg.draw(Renderer.icon(2, 20, col(90, 230, 120)), Int(spots[1].x) - 10, Int(spots[1].y) - 30)
        bg.draw(Renderer.icon(1, 20, col(255, 70, 90)), Int(spots[3].x) - 10, Int(spots[3].y) - 30)
        text(bg, "GÜN", 2, 12, UIColor(white: 1, alpha: 0.55), cx: spots[2].x, cy: spots[2].y - 20)
        var L = Renderer.Layout(bg: bg)
        _ = numberItem(&L, 20, .white, Int(spots[0].x), Int(spots[0].y) - 2, DataType.steps, 6240, Align.center)
        let nd = Renderer.digitSet(Renderer.font(2, 20), .white, .white)
        Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, 13), "%", .white), Int(spots[1].x) + nd.w / 2 + 4, Int(spots[1].y) - 2, DataType.battery, 85)
        _ = numberItem(&L, 26, .white, Int(spots[2].x), Int(spots[2].y) - 4, DataType.day, Templates.now().day, Align.center)
        _ = numberItem(&L, 20, .white, Int(spots[3].x), Int(spots[3].y) - 2, DataType.heart, 72, Align.center)
        hands(&L, hour: sword(18, 100, 18, .white, lume: acc), hourLen: 100, minute: sword(14, 158, 20, .white, lume: acc), minuteLen: 158,
              second: needle(176, 30, orange, 2.5), secondLen: 176, cap: orange)
        return L
    }

    // MARK: Huawei — Renkli saat: iki satır, saat ve dakika ayrı renk geçişli

    static func hwColorDigits(_ s: Design) -> Renderer.Layout {
        let bg = rows([14, 16, 40], [40, 10, 46])
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 40, 30, 26, col(255, 170, 60))
        let ck = twoTone(1, 150, col(255, 190, 60), col(255, 60, 120), col(80, 230, 255), col(60, 110, 255))
        let x = CX - ck.dw
        hourMinute(&L, ck, hx: x, hy: 76, mx: x, my: 76 + ck.dh + 8)
        battery(&L, s, CX - 46, H - 64)
        return L
    }

    // MARK: Huawei — Aktif halkalar: üstte saat, altta üç renkli halka

    static func hwRings(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let cols = [col(255, 70, 90), col(255, 190, 40), col(60, 220, 255)]
        let xs = [72, CX, W - 72], ry = 300, rs = 104
        for (k, x) in xs.enumerated() { bg.draw(Renderer.icon([0, 1, 2][k], 30, cols[k]), x - 15, ry - 15) }
        c.setFillColor(UIColor(white: 1, alpha: 0.08).cgColor)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, 110, W - 60, .white, col(200, 200, 210))
        putClock(&L, ck, 50)
        date(&L, s, 60 + ck.dh + 6, Renderer.ui(s))
        let gauges = [Templates.gaugeSteps, Templates.gaugeHeart, Templates.gaugeBattery], samples = [7, 6, 8]
        for (k, x) in xs.enumerated() {
            let it = Renderer.Item(5, fullRing(rs, 12, cols[k], cols[k].withAlphaComponent(0.22)), x - rs / 2, ry - rs / 2, type: gauges[k], sample: samples[k])
            it.tag = "halka"
            L.items.append(it)
        }
        _ = numberItem(&L, 24, .white, xs[0], ry + rs / 2 + 12, DataType.steps, 6240, Align.center)
        _ = numberItem(&L, 24, .white, xs[1], ry + rs / 2 + 12, DataType.heart, 72, Align.center)
        let nd = Renderer.digitSet(Renderer.font(2, 24), .white, .white)
        Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, 15), "%", .white), xs[2] + nd.w / 2 + 6, ry + rs / 2 + 12, DataType.battery, 85)
        return L
    }

    // MARK: Huawei — Koşu: çapraz turuncu şerit, solda büyük saat, sağda veriler

    static func hwRun(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let orange = col(255, 110, 30)
        c.setFillColor(orange.withAlphaComponent(0.9).cgColor)
        c.move(to: CGPoint(x: W - 120, y: 0)); c.addLine(to: CGPoint(x: W, y: 0)); c.addLine(to: CGPoint(x: W, y: 150)); c.closePath(); c.fillPath()
        c.setFillColor(orange.withAlphaComponent(0.35).cgColor)
        c.move(to: CGPoint(x: 0, y: H - 110)); c.addLine(to: CGPoint(x: 0, y: H)); c.addLine(to: CGPoint(x: 150, y: H)); c.closePath(); c.fillPath()
        let rowsY = [150, 236, 322]
        for (k, y) in rowsY.enumerated() {
            card(c, CGRect(x: 250, y: y - 34, width: 140, height: 68), col(28, 28, 30), 16)
            bg.draw(Renderer.icon([0, 1, 2][k], 24, [orange, col(255, 70, 90), col(90, 230, 120)][k]), 262, y - 12)
        }
        var L = Renderer.Layout(bg: bg)
        let ck = twoTone(0, 150, .white, col(220, 220, 225), orange, col(255, 160, 80))
        hourMinute(&L, ck, hx: 28, hy: 80, mx: 28, my: 80 + ck.dh + 8)
        dayDate(&L, 28, 34, 24, orange)
        _ = numberItem(&L, 24, .white, 380, rowsY[0] - 15, DataType.steps, 6240, Align.right)
        _ = numberItem(&L, 24, .white, 380, rowsY[1] - 15, DataType.heart, 72, Align.right)
        let nd = Renderer.digitSet(Renderer.font(2, 24), .white, .white)
        Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, 15), "%", .white), 362, rowsY[2] - 15, DataType.battery, 85)
        return L
    }

    // MARK: Samsung — Bilgi panosu: büyük saat, altta üç bilgi kartı

    static func smInfoBoard(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let acc = Renderer.ui(s)
        let cards = (0..<3).map { k in CGRect(x: 18 + k * 128, y: 340, width: 118, height: 110) }
        let ic = [col(80, 200, 255), col(255, 70, 90), col(90, 230, 120)]
        for (k, r) in cards.enumerated() {
            card(c, r, col(30, 32, 38), 22)
            bg.draw(Renderer.icon([0, 1, 2][k], 28, ic[k]), Int(r.midX) - 14, Int(r.minY) + 14)
        }
        var L = Renderer.Layout(bg: bg)
        date(&L, s, 46, acc)
        let ck = clk(0, 170, W - 40, .white, col(210, 214, 224))
        putClock(&L, ck, 100)
        _ = numberItem(&L, 26, .white, Int(cards[0].midX), Int(cards[0].minY) + 58, DataType.steps, 6240, Align.center)
        _ = numberItem(&L, 26, .white, Int(cards[1].midX), Int(cards[1].minY) + 58, DataType.heart, 72, Align.center)
        let nd = Renderer.digitSet(Renderer.font(2, 26), .white, .white)
        Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, 16), "%", .white), Int(cards[2].midX) + nd.w / 2 + 6, Int(cards[2].minY) + 58, DataType.battery, 85)
        return L
    }

    // MARK: Samsung — Galaxy klasik: büyük rakamlar, dört yuvarlak bilgi

    static func smClassic(_ s: Design) -> Renderer.Layout {
        let bg = fume([36, 38, 44], [10, 10, 12]), c = bg.ctx
        let acc = Renderer.ui(s)
        ticks(c, 192, 10, 5, .white, UIColor(white: 1, alpha: 0.3), 3, 1.2)
        for i in [12, 3, 6, 9] {
            let (dx, dy) = ang(CGFloat(i % 12) * 30)
            text(bg, "\(i)", 0, 46, .white, cx: CGFloat(CX) + dx * 158, cy: CGFloat(CY) + dy * 158)
        }
        let spots: [CGPoint] = [CGPoint(x: CX, y: CY - 82), CGPoint(x: CX - 84, y: CY), CGPoint(x: CX + 84, y: CY), CGPoint(x: CX, y: CY + 82)]
        for p in spots { c.setFillColor(UIColor(white: 1, alpha: 0.08).cgColor); c.fillDot(in: CGRect(x: p.x - 36, y: p.y - 36, width: 72, height: 72)) }
        bg.draw(Renderer.icon(2, 18, col(90, 230, 120)), Int(spots[1].x) - 9, Int(spots[1].y) - 28)
        bg.draw(Renderer.icon(0, 18, acc), Int(spots[2].x) - 9, Int(spots[2].y) - 28)
        var L = Renderer.Layout(bg: bg)
        liveIcon(&L, 30, Int(spots[0].x) - 15, Int(spots[0].y) - 32)
        liveTemp(&L, Renderer.digitSet(Renderer.font(2, 18), .white, .white), right: Int(spots[0].x) + 8, y: Int(spots[0].y) + 2, unitFont: Renderer.font(2, 11), color: .white, unitDY: 1)
        let nd = Renderer.digitSet(Renderer.font(2, 20), .white, .white)
        Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, 13), "%", .white), Int(spots[1].x) + nd.w / 2 + 4, Int(spots[1].y) - 4, DataType.battery, 85)
        _ = numberItem(&L, 16, .white, Int(spots[2].x), Int(spots[2].y) - 2, DataType.steps, 6240, Align.center)
        let dayW = Renderer.wordSet(Renderer.font(2, 15), Renderer.days, acc)
        L.items.append(Renderer.Item(5, dayW.imgs, Int(spots[3].x) - dayW.w / 2, Int(spots[3].y) - 26, type: DataType.weekday, sample: Templates.now().dow))
        _ = numberItem(&L, 24, .white, Int(spots[3].x), Int(spots[3].y) + 4, DataType.day, Templates.now().day, Align.center)
        hands(&L, hour: baton(14, 100, 16, .white), hourLen: 100, minute: baton(10, 160, 18, .white), minuteLen: 160,
              second: needle(176, 28, acc, 2.5), secondLen: 176, cap: acc)
        return L
    }

    // MARK: Samsung — Büyük rakamlar: üstte renkli saat, altta beyaz dakika

    static func smBigDigits(_ s: Design) -> Renderer.Layout {
        let a = accRGB(s)
        let bg = black()
        var L = Renderer.Layout(bg: bg)
        let top = uc([min(255, a[0] + 60), min(255, a[1] + 60), min(255, a[2] + 60)]), bot = uc(a)
        let ck = twoTone(0, s.showMissed ? 188 : 205, top, bot, .white, col(200, 200, 205))
        let x = CX - ck.dw - 30, y0 = s.showMissed ? 18 : 30
        hourMinute(&L, ck, hx: x, hy: y0, mx: x, my: y0 + ck.dh + 12)
        if s.showMissed { L.wxTimeY = min(Renderer.H - 34, y0 + 2 * ck.dh + 18) }
        let dayW = Renderer.wordSet(Renderer.font(2, 24), Renderer.days, uc(a))
        L.items.append(Renderer.Item(5, dayW.imgs, W - 30 - dayW.w, CY - 40, type: DataType.weekday, sample: Templates.now().dow))
        _ = numberItem(&L, 34, .white, W - 30 - dayW.w / 2, CY - 6, DataType.day, Templates.now().day, Align.center)
        return L
    }

    // MARK: Samsung — Basit analog: kenar çizgileri, renkli ibreler, sağda tarih

    static func smSimple(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let acc = Renderer.ui(s)
        edgeTicks(c, .white, UIColor(white: 1, alpha: 0.3))
        card(c, CGRect(x: W - 132, y: CY - 22, width: 92, height: 44), col(28, 28, 32), 12)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, W - 124, CY - 14, 22, acc)
        hands(&L, hour: baton(14, 104, 16, acc), hourLen: 104, minute: baton(10, 166, 18, .white), minuteLen: 166,
              second: needle(178, 28, col(255, 70, 60), 2.5), secondLen: 178, cap: .white)
        return L
    }
}
