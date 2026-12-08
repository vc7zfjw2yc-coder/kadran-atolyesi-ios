import UIKit

/// Tema galerisi, on birinci paket: Garmin, Amazfit, Xiaomi ve Fitbit tarzı kadranlar.
/// KS Pro'nun dikdörtgen ekranına (410×502) göre çizildi; birebir kopya değil. Design: Ali Kıyak
extension Gallery {
    static let extra10: [(String, String, Build)] = [
        ("Taktik", "Garmin tarzı", { gmTactical($0) }),
        ("Fenix analog", "Garmin tarzı", { gmFenix($0) }),
        ("Veri ekranı", "Garmin tarzı", { gmData($0) }),
        ("GTS dijital", "Amazfit tarzı", { azGTS($0) }),
        ("Neon çizgi", "Amazfit tarzı", { azNeon($0) }),
        ("Altın analog", "Amazfit tarzı", { azGold($0) }),
        ("Mi bant", "Xiaomi tarzı", { xmBand($0) }),
        ("Kartlar", "Xiaomi tarzı", { xmTiles($0) }),
        ("Renk blokları", "Xiaomi tarzı", { xmBlocks($0) }),
        ("Sense", "Fitbit tarzı", { fbSense($0) }),
        ("Pastel", "Fitbit tarzı", { fbPastel($0) }),
    ]

    /// İlerleme çubuğu: 11 kare (0, %10 … %100). vertical: aşağıdan yukarı dolar
    static func bar(_ w: Int, _ h: Int, _ color: UIColor, _ track: UIColor, vertical: Bool = false) -> [Bitmap] {
        (0...10).map { i in
            let b = Bitmap(w, h), c = b.ctx
            let r = CGFloat(min(w, h)) / 2
            c.setFillColor(track.cgColor); c.addPath(UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: w, height: h), cornerRadius: r).cgPath); c.fillPath()
            if i > 0 {
                let k = CGFloat(i) / 10
                let f = vertical ? CGRect(x: 0, y: CGFloat(h) * (1 - k), width: CGFloat(w), height: CGFloat(h) * k)
                                 : CGRect(x: 0, y: 0, width: CGFloat(w) * k, height: CGFloat(h))
                c.setFillColor(color.cgColor); c.addPath(UIBezierPath(roundedRect: f, cornerRadius: min(r, min(f.width, f.height) / 2)).cgPath); c.fillPath()
            }
            return b
        }
    }

    static func pct(_ L: inout Renderer.Layout, _ size: CGFloat, _ color: UIColor, right: Int, y: Int) {
        let nd = Renderer.digitSet(Renderer.font(2, size), color, color)
        Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, size * 0.62), "%", color), right, y, DataType.battery, 85)
    }

    // MARK: Garmin — Taktik: sağ üstte yuvarlak pencere, dijital saat, alt veri şeridi

    static func gmTactical(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let acc = Renderer.ui(s), gray = UIColor(white: 1, alpha: 0.25)
        let eye = CGRect(x: W - 162, y: 18, width: 144, height: 144)
        c.setStrokeColor(UIColor(white: 1, alpha: 0.9).cgColor); c.setLineWidth(3); c.strokeEllipse(in: eye)
        c.setStrokeColor(gray.cgColor); c.setLineWidth(1.5)
        c.move(to: CGPoint(x: 18, y: 186)); c.addLine(to: CGPoint(x: W - 18, y: 186)); c.strokePath()
        c.move(to: CGPoint(x: 18, y: 380)); c.addLine(to: CGPoint(x: W - 18, y: 380)); c.strokePath()
        c.move(to: CGPoint(x: CX, y: 392)); c.addLine(to: CGPoint(x: CX, y: 484)); c.strokePath()
        bg.draw(Renderer.icon(1, 26, col(255, 70, 90)), Int(eye.midX) - 13, Int(eye.minY) + 26)
        bg.draw(Renderer.icon(0, 26, acc), 34, 410)
        bg.draw(Renderer.icon(2, 26, col(90, 230, 120)), CX + 24, 410)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 26, 40, 30, acc)
        _ = numberItem(&L, 34, .white, Int(eye.midX), Int(eye.midY) + 2, DataType.heart, 72, Align.center)
        let ck = clk(4, 136, W - 40, .white, .white)
        putClock(&L, ck, 206)
        _ = numberItem(&L, 26, .white, 34, 446, DataType.steps, 6240, Align.left)
        pct(&L, 26, .white, right: W - 60, y: 446)
        return L
    }

    // MARK: Garmin — Fenix analog: dikdörtgen kenarda dakika sayıları, üstte ve altta veri

    static func gmFenix(_ s: Design) -> Renderer.Layout {
        let bg = rows([34, 36, 40], [14, 14, 16]), c = bg.ctx
        let acc = Renderer.ui(s), red = col(230, 50, 40)
        edgeTicks(c, .white, UIColor(white: 1, alpha: 0.3))
        for i in 1...12 where i != 3 {
            let p = rectPoint(CGFloat(i) * 30, CGRect(x: 52, y: 52, width: W - 104, height: H - 104))
            text(bg, "\(i * 5)", 2, 20, UIColor(white: 1, alpha: 0.8), cx: p.x, cy: p.y)
        }
        card(c, CGRect(x: W - 104, y: CY - 20, width: 60, height: 40), col(10, 10, 12), 8)
        c.setStrokeColor(acc.cgColor); c.setLineWidth(2)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: W - 104, y: CY - 20, width: 60, height: 40), cornerRadius: 8).cgPath); c.strokePath()
        bg.draw(Renderer.icon(0, 20, acc), CX - 10, CY - 112)
        bg.draw(Renderer.icon(2, 20, col(90, 230, 120)), CX - 10, CY + 72)
        var L = Renderer.Layout(bg: bg)
        _ = numberItem(&L, 22, .white, CX, CY - 86, DataType.steps, 6240, Align.center)
        pct(&L, 22, .white, right: CX + 12, y: CY + 98)
        _ = numberItem(&L, 26, .white, W - 74, CY - 1, DataType.day, Templates.now().day, Align.center)
        hands(&L, hour: sword(18, 102, 18, .white, lume: col(170, 230, 190)), hourLen: 102, minute: sword(14, 164, 20, .white, lume: col(170, 230, 190)), minuteLen: 164,
              second: needle(178, 30, red, 2.5), secondLen: 178, cap: red)
        return L
    }

    // MARK: Garmin — Veri ekranı: çizgilerle bölünmüş satırlar

    static func gmData(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let acc = Renderer.ui(s)
        c.setStrokeColor(UIColor(white: 1, alpha: 0.3).cgColor); c.setLineWidth(1.5)
        for y in [214, 310, 406] { c.move(to: CGPoint(x: 14, y: y)); c.addLine(to: CGPoint(x: W - 14, y: y)); c.strokePath() }
        let labels = ["ADIM", "NABIZ", "PİL"], ys = [262, 358, 454]
        let icCol = [acc, col(255, 70, 90), col(90, 230, 120)]
        for k in 0..<3 {
            bg.draw(Renderer.icon(k == 0 ? 0 : (k == 1 ? 1 : 2), 30, icCol[k]), 30, ys[k] - 15)
            leftText(bg, labels[k], 2, 22, UIColor(white: 1, alpha: 0.6), x: 74, cy: CGFloat(ys[k]))
        }
        var L = Renderer.Layout(bg: bg)
        date(&L, s, 26, acc)
        let ck = clk(s.font, 120, W - 60, .white, .white)
        putClock(&L, ck, 70)
        _ = numberItem(&L, 40, .white, W - 30, ys[0] - 24, DataType.steps, 6240, Align.right)
        _ = numberItem(&L, 40, .white, W - 30, ys[1] - 24, DataType.heart, 72, Align.right)
        pct(&L, 40, .white, right: W - 56, y: ys[2] - 24)
        return L
    }

    // MARK: Amazfit — GTS dijital: renk geçişli zemin, iri yuvarlak saat

    static func azGTS(_ s: Design) -> Renderer.Layout {
        let a = accRGB(s)
        let bg = rows([a[0] * 0.45, a[1] * 0.45, a[2] * 0.45], [6, 8, 12]), c = bg.ctx
        let tiles = (0..<3).map { k in CGRect(x: 22 + k * 126, y: 392, width: 114, height: 86) }
        for (k, r) in tiles.enumerated() {
            card(c, r, UIColor(white: 1, alpha: 0.1), 24)
            bg.draw(Renderer.icon(k, 24, .white), Int(r.midX) - 12, Int(r.minY) + 10)
        }
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 28, 30, 26, .white)
        weatherChip(&L, right: W - 56, y: 30, size: 26)
        let ck = twoTone(2, 170, .white, uc([min(255, a[0] + 120), min(255, a[1] + 120), min(255, a[2] + 120)]), .white, uc([min(255, a[0] + 120), min(255, a[1] + 120), min(255, a[2] + 120)]))
        let x = CX - ck.dw
        hourMinute(&L, ck, hx: x, hy: 72, mx: x, my: 72 + ck.dh - 6)
        _ = numberItem(&L, 24, .white, Int(tiles[0].midX), Int(tiles[0].minY) + 46, DataType.steps, 6240, Align.center)
        _ = numberItem(&L, 24, .white, Int(tiles[1].midX), Int(tiles[1].minY) + 46, DataType.heart, 72, Align.center)
        let nd = Renderer.digitSet(Renderer.font(2, 24), .white, .white)
        Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, 15), "%", .white), Int(tiles[2].midX) + nd.w / 2 + 6, Int(tiles[2].minY) + 46, DataType.battery, 85)
        return L
    }

    // MARK: Amazfit — Neon çizgi: kenarda parlayan çerçeve, ilerleme çubukları

    static func azNeon(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let acc = Renderer.ui(s), pink = col(255, 60, 170)
        for (w, al) in [(14.0, 0.12), (8.0, 0.25), (3.0, 1.0)] {
            c.setStrokeColor(acc.withAlphaComponent(al).cgColor); c.setLineWidth(w)
            c.addPath(UIBezierPath(roundedRect: CGRect(x: 14, y: 14, width: W - 28, height: H - 28), cornerRadius: 64).cgPath); c.strokePath()
        }
        bg.draw(Renderer.icon(0, 26, acc), 44, 352)
        bg.draw(Renderer.icon(2, 26, pink), 44, 416)
        var L = Renderer.Layout(bg: bg)
        date(&L, s, 60, acc)
        let ck = clk(s.font, 150, W - 80, .white, acc, glow: acc)
        putClock(&L, ck, 110)
        L.items.append(Renderer.Item(5, bar(200, 14, acc, UIColor(white: 1, alpha: 0.15)), 86, 358, type: Templates.gaugeSteps, sample: 7))
        L.items.append(Renderer.Item(5, bar(200, 14, pink, UIColor(white: 1, alpha: 0.15)), 86, 422, type: Templates.gaugeBattery, sample: 8))
        _ = numberItem(&L, 22, .white, W - 44, 350, DataType.steps, 6240, Align.right)
        pct(&L, 22, .white, right: W - 64, y: 414)
        return L
    }

    // MARK: Amazfit — Altın analog: lacivert zemin, altın rakamlar

    static func azGold(_ s: Design) -> Renderer.Layout {
        let bg = fume([24, 34, 64], [4, 6, 14]), c = bg.ctx
        let gold = col(226, 186, 110), goldD = col(160, 120, 60)
        edgeTicks(c, gold, gold.withAlphaComponent(0.35))
        for i in 1...12 {
            let p = rectPoint(CGFloat(i) * 30, CGRect(x: 60, y: 60, width: W - 120, height: H - 120))
            text(bg, "\(i)", 5, i % 3 == 0 ? 44 : 30, gold, cx: p.x, cy: p.y)
        }
        c.setStrokeColor(gold.withAlphaComponent(0.4).cgColor); c.setLineWidth(1.5)
        c.addEllipse(in: CGRect(x: CX - 40, y: CY + 60, width: 80, height: 80)); c.strokePath()
        var L = Renderer.Layout(bg: bg)
        let dayW = Renderer.wordSet(Renderer.font(2, 15), Renderer.days, gold)
        L.items.append(Renderer.Item(5, dayW.imgs, CX - dayW.w / 2, CY + 74, type: DataType.weekday, sample: Templates.now().dow))
        _ = numberItem(&L, 26, .white, CX, CY + 96, DataType.day, Templates.now().day, Align.center)
        hands(&L, hour: sword(18, 104, 18, gold, lume: goldD), hourLen: 104, minute: sword(14, 166, 20, gold, lume: goldD), minuteLen: 166,
              second: needle(178, 30, .white, 2), secondLen: 178, cap: gold)
        return L
    }

    // MARK: Xiaomi — Mi bant: solda alt alta saat, sağda üç dikey çubuk

    static func xmBand(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let cols = [col(255, 140, 40), col(255, 70, 90), col(90, 230, 120)]
        let xs = [262, 312, 362]
        for (k, x) in xs.enumerated() { bg.draw(Renderer.icon(k, 26, cols[k]), x - 13, 410) }
        var L = Renderer.Layout(bg: bg)
        let acc = Renderer.ui(s)
        let ck = twoTone(0, 170, .white, .white, acc, acc)
        hourMinute(&L, ck, hx: 26, hy: 70, mx: 26, my: 70 + ck.dh + 10)
        dayDate(&L, 26, 26, 26, acc)
        let gs = [Templates.gaugeSteps, Templates.gaugeHeart, Templates.gaugeBattery], sm = [7, 6, 8]
        for (k, x) in xs.enumerated() {
            L.items.append(Renderer.Item(5, bar(30, 300, cols[k], cols[k].withAlphaComponent(0.2), vertical: true), x - 15, 90, type: gs[k], sample: sm[k]))
        }
        _ = numberItem(&L, 22, .white, 312, 450, DataType.steps, 6240, Align.center)
        return L
    }

    // MARK: Xiaomi — Kartlar: üstte saat, altta 2×2 kart

    static func xmTiles(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let acc = Renderer.ui(s)
        let r = [CGRect(x: 16, y: 210, width: 183, height: 130), CGRect(x: 211, y: 210, width: 183, height: 130),
                 CGRect(x: 16, y: 352, width: 183, height: 130), CGRect(x: 211, y: 352, width: 183, height: 130)]
        let bgCols = [col(255, 140, 40), col(255, 70, 90), col(70, 170, 255), col(80, 200, 120)]
        for k in 0..<4 { card(c, r[k], bgCols[k].withAlphaComponent(0.22), 26) }
        bg.draw(Renderer.icon(0, 28, bgCols[0]), Int(r[0].minX) + 18, Int(r[0].minY) + 16)
        bg.draw(Renderer.icon(1, 28, bgCols[1]), Int(r[1].minX) + 18, Int(r[1].minY) + 16)
        bg.draw(Renderer.icon(2, 28, bgCols[3]), Int(r[3].minX) + 18, Int(r[3].minY) + 16)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, 120, W - 60, .white, .white)
        putClock(&L, ck, 34)
        date(&L, s, 44 + ck.dh + 6, acc)
        _ = numberItem(&L, 36, .white, Int(r[0].minX) + 18, Int(r[0].maxY) - 56, DataType.steps, 6240, Align.left)
        _ = numberItem(&L, 36, .white, Int(r[1].minX) + 18, Int(r[1].maxY) - 56, DataType.heart, 72, Align.left)
        liveIcon(&L, 44, Int(r[2].minX) + 16, Int(r[2].minY) + 12)
        liveTemp(&L, Renderer.digitSet(Renderer.font(2, 36), .white, .white), right: Int(r[2].minX) + 18 + 2 * Renderer.digitSet(Renderer.font(2, 36), .white, .white).w, y: Int(r[2].maxY) - 56, unitFont: Renderer.font(2, 18), color: .white, unitDY: 2)
        pct(&L, 36, .white, right: Int(r[3].minX) + 18 + 3 * Renderer.digitSet(Renderer.font(2, 36), .white, .white).w, y: Int(r[3].maxY) - 56)
        return L
    }

    // MARK: Xiaomi — Renk blokları: büyük renkli saat bloğu, altta iki blok

    static func xmBlocks(_ s: Design) -> Renderer.Layout {
        let a = accRGB(s)
        let bg = black(), c = bg.ctx
        let main = CGRect(x: 16, y: 16, width: W - 32, height: 300)
        card(c, main, uc(a), 40)
        let b1 = CGRect(x: 16, y: 328, width: 190, height: 158), b2 = CGRect(x: 218, y: 328, width: 176, height: 158)
        card(c, b1, col(245, 245, 240), 36)
        card(c, b2, col(40, 40, 46), 36)
        bg.draw(Renderer.icon(2, 30, col(90, 230, 120)), Int(b2.minX) + 20, Int(b2.minY) + 20)
        var L = Renderer.Layout(bg: bg)
        let dark = col(20, 20, 24)
        let ck = clk(1, 150, Int(main.width) - 40, dark, dark)
        putClock(&L, ck, Int(main.midY) - ck.dh / 2)
        let dayW = Renderer.wordSet(Renderer.font(2, 30), Renderer.days, uc(a))
        L.items.append(Renderer.Item(5, dayW.imgs, Int(b1.minX) + 22, Int(b1.minY) + 24, type: DataType.weekday, sample: Templates.now().dow))
        _ = numberItem(&L, 64, dark, Int(b1.minX) + 22, Int(b1.minY) + 70, DataType.day, Templates.now().day, Align.left)
        pct(&L, 44, .white, right: Int(b2.maxX) - 46, y: Int(b2.maxY) - 70)
        return L
    }

    // MARK: Fitbit — Sense: ince saat, solda renk noktalı veriler

    static func fbSense(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let cols = [col(80, 200, 255), col(255, 90, 110), col(120, 230, 140)]
        let ys = [326, 382, 438]
        for (k, y) in ys.enumerated() { c.setFillColor(cols[k].cgColor); c.fillEllipse(in: CGRect(x: 34, y: y - 7, width: 14, height: 14)) }
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 34, 60, 26, UIColor(white: 1, alpha: 0.7))
        let ck = clk(3, 150, W - 60, .white, .white)
        putClock(&L, ck, 110, x: 26)
        _ = numberItem(&L, 34, .white, 62, ys[0] - 20, DataType.steps, 6240, Align.left)
        _ = numberItem(&L, 34, .white, 62, ys[1] - 20, DataType.heart, 72, Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 34), .white, .white)
        Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, 21), "%", .white), 62 + 3 * nd.w, ys[2] - 20, DataType.battery, 85)
        return L
    }

    // MARK: Fitbit — Pastel: yumuşak renk geçişi, ortada saat, altta adım çubuğu

    static func fbPastel(_ s: Design) -> Renderer.Layout {
        let bg = rows([250, 214, 200], [196, 210, 250]), c = bg.ctx
        let dark = col(40, 40, 60)
        bg.draw(Renderer.icon(0, 26, dark), 40, 402)
        _ = c
        var L = Renderer.Layout(bg: bg)
        date(&L, s, 70, dark)
        let ck = clk(s.font, 150, W - 60, dark, dark)
        putClock(&L, ck, 140)
        L.items.append(Renderer.Item(5, bar(W - 80, 16, dark, UIColor(white: 1, alpha: 0.5)), 40, 440, type: Templates.gaugeSteps, sample: 7))
        _ = numberItem(&L, 26, dark, 80, 400, DataType.steps, 6240, Align.left)
        pct(&L, 26, dark, right: W - 66, y: 400)
        return L
    }
}
