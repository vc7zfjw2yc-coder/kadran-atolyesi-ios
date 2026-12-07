import UIKit

/// Tema galerisi, yedinci paket: spor/macera tarzı kadranlar (Spor turuncu, Macera, Rota). Design: Ali Kıyak
extension Gallery {
    static let extra6: [(String, String, Build)] = [
        ("Spor turuncu", "Spor", { spOrange($0) }),
        ("Macera", "Spor", { spAdventure($0) }),
        ("Rota", "Spor", { spRoute($0) }),
    ]

    static func card(_ c: CGContext, _ r: CGRect, _ fill: UIColor, _ radius: CGFloat = 16, stroke: UIColor? = nil) {
        c.setFillColor(fill.cgColor); c.addPath(UIBezierPath(roundedRect: r, cornerRadius: radius).cgPath); c.fillPath()
        if let s = stroke { c.setStrokeColor(s.cgColor); c.setLineWidth(2); c.addPath(UIBezierPath(roundedRect: r, cornerRadius: radius).cgPath); c.strokePath() }
    }

    // MARK: Spor turuncu: büyük saat, adım halkası, veri ızgarası

    static func spOrange(_ s: Design) -> Renderer.Layout {
        let bg = rows([26, 26, 28], [12, 12, 14]), c = bg.ctx
        let or = col(255, 120, 20), grey = col(150, 150, 158)
        // ince çapraz doku
        c.setStrokeColor(UIColor(white: 1, alpha: 0.035).cgColor); c.setLineWidth(1)
        for k in stride(from: -H, to: W, by: 14) { c.move(to: CGPoint(x: k, y: 0)); c.addLine(to: CGPoint(x: k + H, y: H)); c.strokePath() }
        // turuncu köşe çizgileri
        c.setStrokeColor(or.cgColor); c.setLineWidth(5); c.setLineCap(.round)
        c.move(to: CGPoint(x: 30, y: 150)); c.addLine(to: CGPoint(x: 30, y: 40)); c.addLine(to: CGPoint(x: 120, y: 40)); c.strokePath()
        c.move(to: CGPoint(x: W - 30, y: H - 150)); c.addLine(to: CGPoint(x: W - 30, y: H - 40)); c.addLine(to: CGPoint(x: W - 120, y: H - 40)); c.strokePath()
        // sağ sütun: üç veri kutusu
        let rows3: [(String, Int)] = [("KCAL", 3), ("NABIZ", 1), ("PİL", 2)]
        for (i, r) in rows3.enumerated() {
            let box = CGRect(x: 236, y: 196 + CGFloat(i) * 78, width: 150, height: 66)
            card(c, box, col(34, 34, 38), 14, stroke: UIColor(white: 1, alpha: 0.08))
            bg.draw(Renderer.icon(r.1, 20, or), Int(box.minX) + 12, Int(box.minY) + 10)
            text(bg, r.0, 2, 12, grey, cx: box.minX + 62, cy: box.minY + 20)
        }
        text(bg, "ADIM", 2, 14, grey, cx: 122, cy: 262)
        var L = Renderer.Layout(bg: bg)
        // saat: saat beyaz, dakika turuncu
        let a = clk(s.font, 120, W - 90, .white, col(220, 220, 226))
        let b = clk(s.font, 120, W - 90, or, col(220, 90, 10))
        let ck = Templates.Clock(hd: a.hd, md: b.md, colon: a.colon, dw: a.dw, dh: a.dh, cw: a.cw)
        putClock(&L, ck, 50)
        // adım halkası
        L.items.append(Renderer.Item(5, Templates.ring(190, or, or.withAlphaComponent(0.18)), 27, 200, type: Templates.gaugeSteps, sample: 7))
        _ = numberItem(&L, 34, .white, 122, 280, DataType.steps, 6240, Align.center)
        let nd = Renderer.digitSet(Renderer.font(2, 28), .white, .white)
        L.items.append(Renderer.Item(6, nd.imgs, 236 + 138, 196 + 30, type: DataType.kcal, align: Align.right, dw: nd.w, dh: nd.h, sample: 245))
        L.items.append(Renderer.Item(6, nd.imgs, 236 + 138, 274 + 30, type: DataType.heart, align: Align.right, dw: nd.w, dh: nd.h, sample: 72))
        Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, 18), "%", .white), 236 + 124, 352 + 30, DataType.battery, 85)
        if s.date { dayDate(&L, 40, H - 70, 26, or) }
        return L
    }

    // MARK: Macera: alacakaranlık dağlar, yeşil saat, alt kartlar

    static func spAdventure(_ s: Design) -> Renderer.Layout {
        let bg = layered([40, 30, 60], [255, 140, 60], skyH: 300, layers: [
            (230, 30, 90, [90, 50, 60], 31), (270, 26, 70, [60, 36, 46], 32), (320, 20, 60, [34, 24, 30], 33), (360, 12, 50, [16, 12, 16], 34)],
            sun: (300, 230, 26, [255, 220, 150]))
        let c = bg.ctx
        let green = col(150, 255, 60)
        // alt kartlar
        let cards: [(CGRect, Int, String)] = [(CGRect(x: 16, y: 392, width: 118, height: 92), 0, "ADIM"), (CGRect(x: 146, y: 392, width: 118, height: 92), 2, "PİL"), (CGRect(x: 276, y: 392, width: 118, height: 92), 1, "NABIZ")]
        for k in cards {
            card(c, k.0, UIColor(white: 0, alpha: 0.55), 16, stroke: green.withAlphaComponent(0.6))
            bg.draw(Renderer.icon(k.1, 18, green), Int(k.0.minX) + 10, Int(k.0.minY) + 10)
            text(bg, k.2, 2, 12, UIColor(white: 1, alpha: 0.75), cx: k.0.maxX - 34, cy: k.0.minY + 19)
        }
        // saat arkası şerit
        c.setFillColor(UIColor(white: 0, alpha: 0.45).cgColor); c.fill(CGRect(x: 0, y: 30, width: W, height: 150))
        c.setFillColor(green.cgColor); c.fill(CGRect(x: 0, y: 30, width: 8, height: 150))
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, 112, W - 150, green, col(90, 200, 40))
        putClock(&L, ck, 50, x: W - 20 - (4 * ck.dw + ck.cw))
        if s.date {
            let t = Templates.now()
            let wd = Renderer.wordSet(Renderer.font(2, 22), Renderer.days, green)
            L.items.append(Renderer.Item(5, wd.imgs, 24, 62, type: DataType.weekday, sample: t.dow))
            _ = numberItem(&L, 30, .white, 24, 96, DataType.day, t.day, Align.left)
        }
        let nd = Renderer.digitSet(Renderer.font(2, 30), .white, .white)
        L.items.append(Renderer.Item(6, nd.imgs, Int(cards[0].0.midX), 432, type: DataType.steps, align: Align.center, dw: nd.w, dh: nd.h, sample: 6240))
        Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, 18), "%", .white), Int(cards[1].0.midX) + nd.w / 2 + 4, 432, DataType.battery, 85)
        L.items.append(Renderer.Item(6, nd.imgs, Int(cards[2].0.midX), 432, type: DataType.heart, align: Align.center, dw: nd.w, dh: nd.h, sample: 72))
        return L
    }

    // MARK: Rota: koyu harita dokusu, mavi rota, büyük saat

    static func spRoute(_ s: Design) -> Renderer.Layout {
        let bg = rows([14, 18, 26], [6, 8, 12]), c = bg.ctx
        let blue = col(60, 150, 255)
        // harita benzeri sokak ağı
        c.setStrokeColor(UIColor(white: 1, alpha: 0.06).cgColor); c.setLineWidth(6)
        for x in stride(from: 20, to: W, by: 70) { c.move(to: CGPoint(x: x, y: 150)); c.addLine(to: CGPoint(x: x + 30, y: 400)); c.strokePath() }
        for y in stride(from: 170, to: 400, by: 60) { c.move(to: CGPoint(x: 0, y: y)); c.addLine(to: CGPoint(x: W, y: y - 20)); c.strokePath() }
        // rota çizgisi
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 60, y: 380))
        p.addCurve(to: CGPoint(x: 200, y: 260), control1: CGPoint(x: 120, y: 360), control2: CGPoint(x: 140, y: 270))
        p.addCurve(to: CGPoint(x: 350, y: 190), control1: CGPoint(x: 260, y: 250), control2: CGPoint(x: 300, y: 230))
        c.addPath(p); c.setStrokeColor(blue.withAlphaComponent(0.35).cgColor); c.setLineWidth(14); c.setLineCap(.round); c.strokePath()
        c.addPath(p); c.setStrokeColor(blue.cgColor); c.setLineWidth(5); c.strokePath()
        c.setFillColor(UIColor.white.cgColor); c.fillEllipse(in: CGRect(x: 52, y: 372, width: 16, height: 16))
        c.setFillColor(blue.cgColor); c.fillEllipse(in: CGRect(x: 340, y: 180, width: 20, height: 20))
        // alt iki daire
        for (x, i) in [(100, 0), (W - 100, 1)] {
            c.setFillColor(col(28, 32, 40).cgColor); c.fillEllipse(in: CGRect(x: x - 48, y: 404, width: 96, height: 96))
            bg.draw(Renderer.icon(i, 20, i == 1 ? col(255, 80, 100) : blue), x - 10, 416)
        }
        var L = Renderer.Layout(bg: bg)
        let acc = Renderer.ui(s)
        if s.date { dayDate(&L, 26, 20, 22, acc) }
        let ck = clk(s.font, 96, W - 60, .white, col(220, 226, 240))
        putClock(&L, ck, 52, x: 24)
        liveIcon(&L, 40, W - 132, 160)
        liveTemp(&L, Renderer.digitSet(Renderer.font(2, 28), .white, .white), right: W - 40, y: 166, unitFont: Renderer.font(2, 14), color: .white, unitDY: 2)
        _ = numberItem(&L, 22, .white, 100, 446, DataType.steps, 6240, Align.center)
        _ = numberItem(&L, 24, .white, W - 100, 446, DataType.heart, 72, Align.center)
        return L
    }
}
