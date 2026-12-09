import UIKit

/// Tema galerisi, on üçüncü paket. Design: Ali Kıyak
extension Gallery {
    static let extra12: [(String, String, Build)] = [
        ("Gökkuşağı çentik", "Analog", { rainbowTicks($0) }),
        ("Kontrol paneli", "Dijital", { widgetBoard($0) }),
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
}
