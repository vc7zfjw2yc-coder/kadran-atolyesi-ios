import UIKit

/// Tema galerisi, on ikinci paket: markalara zengin, renkli kadranlar (KS Pro dikdörtgen ekranı). Design: Ali Kıyak
extension Gallery {
    static let extra11: [(String, String, Build)] = [
        ("Yıldızlı gece", "Huawei tarzı", { hwNight($0) }),
        ("Gün batımı", "Huawei tarzı", { hwSunset($0) }),
        ("Kristal", "Huawei tarzı", { hwCrystal($0) }),
        ("Nebula", "Samsung tarzı", { smNebula($0) }),
        ("Pro kronograf", "Samsung tarzı", { smChrono($0) }),
        ("Okyanus", "Samsung tarzı", { smOcean($0) }),
        ("Dağ zirvesi", "Garmin tarzı", { gmPeak($0) }),
        ("Kamuflaj", "Garmin tarzı", { gmCamo($0) }),
        ("Pusula Pro", "Garmin tarzı", { gmCompass($0) }),
        ("Aurora", "Amazfit tarzı", { azAurora($0) }),
        ("Karbon", "Amazfit tarzı", { azCarbon($0) }),
        ("Holografik", "Amazfit tarzı", { azHolo($0) }),
        ("Gezegen", "Xiaomi tarzı", { xmPlanet($0) }),
        ("Bahar", "Xiaomi tarzı", { xmSpring($0) }),
        ("Piksel", "Xiaomi tarzı", { xmPixel($0) }),
        ("Orman", "Fitbit tarzı", { fbForest($0) }),
        ("Baloncuk", "Fitbit tarzı", { fbBokeh($0) }),
        ("Zen", "Fitbit tarzı", { fbZen($0) }),
    ]

    /// Ayarlarda açık olan adım, nabız, pil satırı (ekranın ortasına göre)
    static func info(_ L: inout Renderer.Layout, _ s: Design, _ y: Int, _ color: UIColor = .white) { battery(&L, s, CX - 46, y, color) }

    static func rng(_ seed: UInt64) -> () -> Double {
        var s = seed
        return { s = s &* 6364136223846793005 &+ 1442695040888963407; return Double((s >> 11) & 0xFFFFFFFF) / 4294967296.0 }
    }

    // MARK: Huawei

    static func hwNight(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        Themes.paint(bg) { x, y in Themes.lerp([10, 14, 48], [2, 2, 10], min(1, y / Double(H))) }
        Themes.stars(bg, 160, 41)
        let c = bg.ctx, r = rng(5)
        // takımyıldız çizgileri
        var pts: [CGPoint] = []
        for _ in 0..<7 { pts.append(CGPoint(x: 40 + r() * 330, y: 300 + r() * 120)) }
        c.setStrokeColor(UIColor(white: 1, alpha: 0.35).cgColor); c.setLineWidth(1)
        for i in 1..<pts.count { c.move(to: pts[i - 1]); c.addLine(to: pts[i]); c.strokePath() }
        for p in pts { Renderer.blob(c, p.x, p.y, 8, UIColor(white: 1, alpha: 0.7)); c.setFillColor(UIColor.white.cgColor); c.fillEllipse(in: CGRect(x: p.x - 2, y: p.y - 2, width: 4, height: 4)) }
        // hilal
        Renderer.blob(c, 330, 90, 70, col(255, 230, 160, 0.25))
        c.setFillColor(col(255, 236, 190).cgColor); c.fillEllipse(in: CGRect(x: 296, y: 56, width: 68, height: 68))
        c.setFillColor(col(12, 16, 52).cgColor); c.fillEllipse(in: CGRect(x: 312, y: 46, width: 64, height: 64))
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 30, 44, 26, col(255, 220, 150))
        let ck = clk(s.font, 140, W - 60, .white, col(190, 200, 255), glow: col(120, 140, 255))
        putClock(&L, ck, 130)
        info(&L, s, H - 70)
        return L
    }

    static func hwSunset(_ s: Design) -> Renderer.Layout {
        let bg = Themes.sunset()
        var L = Renderer.Layout(bg: bg)
        date(&L, s, 34, col(255, 230, 200))
        let ck = clk(s.font, 130, W - 60, .white, col(255, 210, 170))
        putClock(&L, ck, 80)
        weatherChip(&L, right: CX + 40, y: 90 + ck.dh, size: 28)
        info(&L, s, H - 60)
        return L
    }

    static func hwCrystal(_ s: Design) -> Renderer.Layout {
        let a = accRGB(s)
        let bg = Bitmap(W, H), c = bg.ctx, r = rng(77)
        // düşük poligon: ızgara noktaları hafifçe oynatılır, her üçgen kendi tonunda
        let nx = 6, ny = 7
        var g: [[CGPoint]] = []
        for j in 0...ny { var row: [CGPoint] = []; for i in 0...nx {
            let jx = (i == 0 || i == nx) ? 0 : (r() - 0.5) * 40, jy = (j == 0 || j == ny) ? 0 : (r() - 0.5) * 40
            row.append(CGPoint(x: Double(W) * Double(i) / Double(nx) + jx, y: Double(H) * Double(j) / Double(ny) + jy)) }; g.append(row) }
        for j in 0..<ny { for i in 0..<nx {
            for tri in [[g[j][i], g[j][i + 1], g[j + 1][i]], [g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]]] {
                let cy = (tri[0].y + tri[1].y + tri[2].y) / 3, cx = (tri[0].x + tri[1].x + tri[2].x) / 3
                let k = 0.15 + 0.55 * (1 - Double(cy) / Double(H)) + (r() - 0.5) * 0.18 + 0.1 * Double(cx) / Double(W)
                c.setFillColor(uc([a[0] * k, a[1] * k, a[2] * k]).cgColor)
                c.move(to: tri[0]); c.addLine(to: tri[1]); c.addLine(to: tri[2]); c.closePath(); c.fillPath()
            } } }
        edgeTicks(c, .white, UIColor(white: 1, alpha: 0.35))
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, CX - 50, CY + 70, 24, .white)
        hands(&L, hour: sword(18, 104, 18, .white), hourLen: 104, minute: sword(14, 166, 20, .white), minuteLen: 166,
              second: needle(178, 30, col(255, 230, 120), 2.5), secondLen: 178, cap: .white)
        return L
    }

    // MARK: Samsung

    static func smNebula(_ s: Design) -> Renderer.Layout {
        let bg = Themes.cosmos(), c = bg.ctx
        Renderer.blob(c, 120, 150, 200, col(170, 60, 255, 0.35))
        Renderer.blob(c, 320, 360, 220, col(40, 160, 255, 0.3))
        Renderer.blob(c, 260, 120, 120, col(255, 80, 160, 0.25))
        Themes.stars(bg, 80, 9)
        var L = Renderer.Layout(bg: bg)
        date(&L, s, 46, col(220, 200, 255))
        let ck = clk(0, 190, W - 50, .white, col(200, 180, 255), glow: col(170, 90, 255))
        putClock(&L, ck, 110)
        info(&L, s, H - 70)
        return L
    }

    static func smChrono(_ s: Design) -> Renderer.Layout {
        let bg = fume([46, 48, 54], [8, 8, 10]), c = bg.ctx
        let red = col(235, 50, 40), acc = Renderer.ui(s)
        edgeTicks(c, .white, UIColor(white: 1, alpha: 0.3))
        for i in [12, 3, 6, 9] {
            let p = rectPoint(CGFloat(i % 12) * 30, CGRect(x: 56, y: 56, width: W - 112, height: H - 112))
            text(bg, "\(i)", 0, 44, .white, cx: p.x, cy: p.y)
        }
        // üç alt kadran
        let subs = [CGPoint(x: CX - 86, y: CY), CGPoint(x: CX + 86, y: CY), CGPoint(x: CX, y: CY + 100)]
        for p in subs {
            c.setFillColor(UIColor(white: 0, alpha: 0.5).cgColor); c.fillEllipse(in: CGRect(x: p.x - 46, y: p.y - 46, width: 92, height: 92))
            c.setStrokeColor(UIColor(white: 1, alpha: 0.5).cgColor); c.setLineWidth(1.5); c.strokeEllipse(in: CGRect(x: p.x - 46, y: p.y - 46, width: 92, height: 92))
            for k in 0..<12 {
                let (dx, dy) = ang(CGFloat(k) * 30)
                c.move(to: CGPoint(x: p.x + dx * 44, y: p.y + dy * 44)); c.addLine(to: CGPoint(x: p.x + dx * 38, y: p.y + dy * 38)); c.strokePath()
            }
        }
        bg.draw(Renderer.icon(0, 18, acc), Int(subs[0].x) - 9, Int(subs[0].y) - 30)
        bg.draw(Renderer.icon(2, 18, col(90, 230, 120)), Int(subs[1].x) - 9, Int(subs[1].y) - 30)
        text(bg, "KRONOGRAF", 2, 13, red, cx: CGFloat(CX), cy: CGFloat(CY) - 70)
        var L = Renderer.Layout(bg: bg)
        _ = numberItem(&L, 18, .white, Int(subs[0].x), Int(subs[0].y) - 4, DataType.steps, 6240, Align.center)
        pct(&L, 20, .white, right: Int(subs[1].x) + 8, y: Int(subs[1].y) - 6)
        _ = numberItem(&L, 26, .white, Int(subs[2].x), Int(subs[2].y) - 14, DataType.day, Templates.now().day, Align.center)
        hands(&L, hour: baton(14, 100, 16, .white), hourLen: 100, minute: baton(10, 162, 18, .white), minuteLen: 162,
              second: needle(178, 34, red, 2.5), secondLen: 178, cap: red)
        return L
    }

    static func smOcean(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        Themes.paint(bg) { x, y in
            var c = Themes.lerp([20, 120, 200], [4, 30, 70], y / Double(H))
            for k in 0..<4 {
                let base = 250 + Double(k) * 60, wy = base + 18 * sin(x / 46 + Double(k) * 1.7)
                if y > wy { c = Themes.lerp(c, [6, 40 + Double(k) * 6, 90 - Double(k) * 10], 0.45) }
                if abs(y - wy) < 2 { c = Themes.lerp(c, [220, 245, 255], 0.5) }
            }
            return c
        }
        var L = Renderer.Layout(bg: bg)
        date(&L, s, 40, .white)
        let ck = clk(s.font, 140, W - 60, .white, col(200, 235, 255))
        putClock(&L, ck, 86)
        weatherChip(&L, right: CX + 40, y: 100 + ck.dh, size: 26)
        info(&L, s, H - 60)
        return L
    }

    // MARK: Garmin

    static func gmPeak(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let f = Themes.Fbm(140, 4, 55)
        let ridge = Themes.ridge(Themes.Fbm(110, 4, 56), 330, 70)
        Themes.paint(bg) { x, y in
            if y > ridge[Int(x)] { return Themes.lerp([40, 46, 40], [10, 12, 10], (y - 300) / 200) }
            let v = f.at(x, y) * 12
            let line = abs(v - v.rounded()) < 0.05
            let base = Themes.lerp([24, 36, 30], [8, 12, 10], y / Double(H))
            return line ? Themes.lerp(base, [120, 200, 150], 0.5) : base
        }
        let c = bg.ctx
        c.setStrokeColor(col(255, 140, 40).cgColor); c.setLineWidth(2)
        c.move(to: CGPoint(x: 40, y: ridge[40])); for x in stride(from: 40, to: W - 40, by: 6) { c.addLine(to: CGPoint(x: Double(x), y: ridge[x] - 1)) }; c.strokePath()
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 28, 30, 26, col(255, 160, 60))
        let ck = clk(0, 150, W - 60, .white, col(220, 230, 220))
        putClock(&L, ck, 80)
        L.items.append(Renderer.Item(5, bar(W - 100, 12, col(255, 140, 40), UIColor(white: 1, alpha: 0.2)), 50, H - 110, type: Templates.gaugeSteps, sample: 7))
        info(&L, s, H - 70)
        return L
    }

    static func gmCamo(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let f1 = Themes.Fbm(70, 3, 61), f2 = Themes.Fbm(50, 3, 62)
        Themes.paint(bg) { x, y in
            let a = f1.at(x, y), b = f2.at(x, y)
            if a > 0.6 { return [30, 36, 22] }
            if b > 0.58 { return [70, 74, 46] }
            if a < 0.38 { return [50, 58, 36] }
            return [92, 96, 64]
        }
        let c = bg.ctx
        card(c, CGRect(x: 20, y: 120, width: W - 40, height: 200), UIColor(white: 0, alpha: 0.6), 28)
        card(c, CGRect(x: 20, y: 340, width: W - 40, height: 130), UIColor(white: 0, alpha: 0.6), 28)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 34, 50, 28, col(220, 230, 160))
        let ck = clk(0, 160, W - 80, col(230, 240, 190), col(180, 200, 120))
        putClock(&L, ck, 220 - ck.dh / 2)
        info(&L, s, 394, col(230, 240, 190))
        return L
    }

    static func gmCompass(_ s: Design) -> Renderer.Layout {
        let bg = fume([30, 34, 38], [6, 6, 8]), c = bg.ctx
        let red = col(235, 60, 40), acc = Renderer.ui(s)
        edgeTicks(c, .white, UIColor(white: 1, alpha: 0.3))
        let dirs = ["K", "KD", "D", "GD", "G", "GB", "B", "KB"]
        for (i, d) in dirs.enumerated() {
            let p = rectPoint(CGFloat(i) * 45, CGRect(x: 56, y: 56, width: W - 112, height: H - 112))
            text(bg, d, 1, i % 2 == 0 ? 30 : 18, i == 0 ? red : .white, cx: p.x, cy: p.y)
        }
        // pusula gülü
        let cen = CGPoint(x: CX, y: CY)
        for k in 0..<8 {
            let (dx, dy) = ang(CGFloat(k) * 45), (px, py) = ang(CGFloat(k) * 45 + 90)
            let len: CGFloat = k % 2 == 0 ? 120 : 70
            c.setFillColor((k == 0 ? red : UIColor(white: 1, alpha: k % 2 == 0 ? 0.25 : 0.15)).cgColor)
            c.move(to: CGPoint(x: cen.x + dx * len, y: cen.y + dy * len)); c.addLine(to: CGPoint(x: cen.x + px * 14, y: cen.y + py * 14))
            c.addLine(to: CGPoint(x: cen.x - px * 14, y: cen.y - py * 14)); c.closePath(); c.fillPath()
        }
        var L = Renderer.Layout(bg: bg)
        _ = numberItem(&L, 22, .white, CX, CY + 130, DataType.steps, 6240, Align.center)
        bg.draw(Renderer.icon(0, 18, acc), CX - 9, CY + 102)
        hands(&L, hour: sword(18, 100, 18, .white, lume: col(170, 240, 200)), hourLen: 100, minute: sword(14, 160, 20, .white, lume: col(170, 240, 200)), minuteLen: 160,
              second: needle(176, 30, red, 2.5), secondLen: 176, cap: red)
        return L
    }

    // MARK: Amazfit

    static func azAurora(_ s: Design) -> Renderer.Layout {
        let bg = Themes.aurora()
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 30, 300, 26, col(120, 255, 190))
        let ck = clk(s.font, 150, W - 60, .white, col(160, 255, 210), glow: col(60, 255, 170))
        putClock(&L, ck, 330 - ck.dh - 50)
        info(&L, s, H - 70)
        return L
    }

    static func azCarbon(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        Themes.paint(bg) { x, y in
            let cx = Int(x) / 6, cy = Int(y) / 6
            let up = (cx + cy) % 2 == 0
            let t = up ? (x.truncatingRemainder(dividingBy: 6)) / 6 : (y.truncatingRemainder(dividingBy: 6)) / 6
            let v = 22 + 18 * sin(t * .pi)
            return [v, v, v + 2]
        }
        let c = bg.ctx, red = col(255, 40, 40)
        c.setFillColor(red.cgColor)
        c.move(to: CGPoint(x: 0, y: 300)); c.addLine(to: CGPoint(x: W, y: 240)); c.addLine(to: CGPoint(x: W, y: 252)); c.addLine(to: CGPoint(x: 0, y: 312)); c.closePath(); c.fillPath()
        card(c, CGRect(x: 20, y: 330, width: W - 40, height: 150), UIColor(white: 0, alpha: 0.65), 26)
        bg.draw(Renderer.icon(0, 24, red), 40, 356)
        bg.draw(Renderer.icon(1, 24, red), 40, 410)
        var L = Renderer.Layout(bg: bg)
        date(&L, s, 34, red)
        let ck = clk(1, 140, W - 60, .white, col(200, 200, 205))
        putClock(&L, ck, 80)
        L.items.append(Renderer.Item(5, bar(220, 12, red, UIColor(white: 1, alpha: 0.18)), 80, 362, type: Templates.gaugeSteps, sample: 7))
        _ = numberItem(&L, 24, .white, W - 40, 352, DataType.steps, 6240, Align.right)
        _ = numberItem(&L, 30, .white, 80, 406, DataType.heart, 72, Align.left)
        pct(&L, 30, .white, right: W - 64, y: 406)
        return L
    }

    static func azHolo(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        Themes.paint(bg) { x, y in
            let t = (x + y) / 340
            return [150 + 90 * sin(t * 2.2), 150 + 90 * sin(t * 2.2 + 2.1), 170 + 80 * sin(t * 2.2 + 4.2)]
        }
        let c = bg.ctx
        card(c, CGRect(x: 24, y: 70, width: W - 48, height: 260), UIColor(white: 1, alpha: 0.22), 40)
        c.setStrokeColor(UIColor(white: 1, alpha: 0.7).cgColor); c.setLineWidth(2)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: 24, y: 70, width: W - 48, height: 260), cornerRadius: 40).cgPath); c.strokePath()
        var L = Renderer.Layout(bg: bg)
        let dark = col(30, 30, 50)
        date(&L, s, 100, dark)
        let ck = clk(s.font, 140, W - 100, .white, col(240, 240, 255))
        putClock(&L, ck, 150)
        info(&L, s, H - 80, dark)
        return L
    }

    // MARK: Xiaomi

    static func xmPlanet(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        Themes.paint(bg) { _, y in Themes.lerp([6, 6, 20], [14, 8, 30], y / Double(H)) }
        Themes.stars(bg, 120, 21)
        let c = bg.ctx, p = CGPoint(x: 290, y: 360)
        Renderer.blob(c, p.x, p.y, 170, col(255, 120, 60, 0.25))
        let planet = Bitmap(W, H), qx = Double(p.x), qy = Double(p.y)
        Themes.paint(planet) { x, y in
            let d = hypot(x - qx, y - qy) / 110
            if d > 1 { return [0, 0, 0] }
            let band = sin((y - qy) / 9) * 0.5 + 0.5
            let shade = 1 - d * 0.7 - (x - qx) / 300
            return Themes.lerp([200, 90, 40], [255, 190, 120], band).map { $0 * max(0.15, shade) }
        }
        // halka: arka yarısı, gezegen, ön yarısı
        c.saveGState(); c.addEllipse(in: CGRect(x: p.x - 110, y: p.y - 110, width: 220, height: 220)); c.clip()
        c.draw(planet.cgImage, in: CGRect(x: 0, y: 0, width: W, height: H)); c.restoreGState()
        c.saveGState(); c.translateBy(x: p.x, y: p.y); c.rotate(by: -0.35); c.scaleBy(x: 1, y: 0.28)
        c.setStrokeColor(col(255, 220, 170, 0.75).cgColor); c.setLineWidth(18)
        c.addArc(center: .zero, radius: 170, startAngle: 0, endAngle: .pi, clockwise: false); c.strokePath()
        c.restoreGState()
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 30, 36, 26, col(255, 180, 120))
        let ck = clk(s.font, 130, W - 60, .white, col(255, 220, 190))
        putClock(&L, ck, 76, x: 28)
        info(&L, s, 76 + ck.dh + 24)
        return L
    }

    static func xmSpring(_ s: Design) -> Renderer.Layout {
        let bg = rows([255, 240, 244], [250, 220, 230]), c = bg.ctx, r = rng(31)
        let petals = [col(255, 140, 170), col(255, 180, 200), col(250, 120, 150), col(255, 200, 120)]
        for _ in 0..<14 {
            let x = r() * Double(W), y = 260 + r() * 260, sz = 26 + r() * 30
            let pc = petals[Int(r() * 4) % 4]
            for k in 0..<5 {
                c.saveGState(); c.translateBy(x: x, y: y); c.rotate(by: CGFloat(k) * 2 * .pi / 5 + CGFloat(r()))
                c.setFillColor(pc.withAlphaComponent(0.85).cgColor); c.fillEllipse(in: CGRect(x: -sz * 0.22, y: -sz, width: sz * 0.44, height: sz)); c.restoreGState()
            }
            c.setFillColor(col(255, 220, 90).cgColor); c.fillEllipse(in: CGRect(x: x - 6, y: y - 6, width: 12, height: 12))
        }
        var L = Renderer.Layout(bg: bg)
        let dark = col(120, 40, 70)
        date(&L, s, 40, dark)
        let ck = clk(s.font, 140, W - 60, dark, col(200, 70, 110))
        putClock(&L, ck, 84)
        info(&L, s, 84 + ck.dh + 20, dark)
        return L
    }

    static func xmPixel(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H), c = bg.ctx, r = rng(12)
        Themes.paint(bg) { _, y in y < 380 ? Themes.lerp([90, 170, 255], [150, 210, 255], y / 380) : [96, 190, 80] }
        let px: CGFloat = 10
        // piksel bulutlar
        for (cx, cy) in [(60.0, 70.0), (260.0, 40.0), (180.0, 300.0)] {
            c.setFillColor(UIColor.white.cgColor)
            for k in 0..<6 { c.fill(CGRect(x: cx + Double(k) * Double(px), y: cy, width: Double(px), height: Double(px))) }
            for k in 1..<5 { c.fill(CGRect(x: cx + Double(k) * Double(px), y: cy - Double(px), width: Double(px), height: Double(px))) }
        }
        // çimen ve toprak blokları
        for x in stride(from: 0, to: W, by: Int(px)) {
            c.setFillColor(col(120, 80, 40).cgColor); c.fill(CGRect(x: CGFloat(x), y: 400, width: px, height: CGFloat(H - 400)))
            if r() > 0.6 { c.setFillColor(col(90, 60, 30).cgColor); c.fill(CGRect(x: CGFloat(x), y: 420 + CGFloat(Int(r() * 6)) * px, width: px, height: px)) }
            c.setFillColor(col(70, 170, 60).cgColor); c.fill(CGRect(x: CGFloat(x), y: 380, width: px, height: r() > 0.5 ? 20 : 30))
        }
        var L = Renderer.Layout(bg: bg)
        let dark = col(20, 30, 70)
        date(&L, s, 140, dark, font: 4)
        let ck = clk(4, 120, W - 60, .white, .white)
        putClock(&L, ck, 170)
        info(&L, s, 440)
        return L
    }

    // MARK: Fitbit

    static func fbForest(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        Themes.paint(bg) { _, y in Themes.lerp([255, 200, 150], [120, 160, 170], min(1, y / 300)) }
        let c = bg.ctx, r = rng(44)
        for layer in 0..<3 {
            let base = 300 + CGFloat(layer) * 60
            c.setFillColor(uc([60 - Double(layer) * 20, 90 - Double(layer) * 28, 80 - Double(layer) * 24]).cgColor)
            c.fill(CGRect(x: 0, y: base, width: CGFloat(W), height: CGFloat(H) - base))
            var x: CGFloat = -10
            while x < CGFloat(W) {
                let h = CGFloat(60 + r() * 70), w = h * 0.45
                c.move(to: CGPoint(x: x, y: base + 2)); c.addLine(to: CGPoint(x: x + w / 2, y: base - h)); c.addLine(to: CGPoint(x: x + w, y: base + 2)); c.closePath(); c.fillPath()
                x += w * 0.7
            }
        }
        var L = Renderer.Layout(bg: bg)
        let dark = col(50, 40, 40)
        dayDate(&L, 30, 40, 26, dark, dark)
        let ck = clk(3, 140, W - 60, col(60, 40, 40), col(110, 70, 60))
        putClock(&L, ck, 90)
        info(&L, s, H - 60)
        return L
    }

    static func fbBokeh(_ s: Design) -> Renderer.Layout {
        let a = accRGB(s)
        let bg = Bitmap(W, H)
        Themes.paint(bg) { _, y in Themes.lerp([a[0] * 0.25, a[1] * 0.25, a[2] * 0.25], [6, 6, 12], y / Double(H)) }
        let c = bg.ctx, r = rng(8)
        let pal = [uc(a), col(255, 120, 180), col(120, 200, 255), col(255, 210, 120)]
        for _ in 0..<22 {
            let x = r() * Double(W), y = r() * Double(H), rr = 16 + r() * 50
            let pc = pal[Int(r() * 4) % 4]
            c.setFillColor(pc.withAlphaComponent(0.12 + CGFloat(r()) * 0.2).cgColor)
            c.fillEllipse(in: CGRect(x: x - rr, y: y - rr, width: rr * 2, height: rr * 2))
            c.setStrokeColor(pc.withAlphaComponent(0.35).cgColor); c.setLineWidth(1.5)
            c.strokeEllipse(in: CGRect(x: x - rr, y: y - rr, width: rr * 2, height: rr * 2))
        }
        var L = Renderer.Layout(bg: bg)
        date(&L, s, 60, .white)
        let ck = clk(s.font, 160, W - 60, .white, uc([min(255, a[0] + 100), min(255, a[1] + 100), min(255, a[2] + 100)]))
        putClock(&L, ck, 130)
        info(&L, s, H - 80)
        return L
    }

    static func fbZen(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let stone = CGPoint(x: 300, y: 360), sx = 300.0, sy = 360.0
        Themes.paint(bg) { x, y in
            let d = hypot(x - sx, y - sy)
            let wave = d < 150 ? sin(d / 7) : sin(y / 7 + sin(x / 60) * 1.2)
            let v = 214 + 10 * wave
            return [v, v - 8, v - 26]
        }
        let c = bg.ctx
        c.setFillColor(col(90, 90, 96).cgColor); c.fillEllipse(in: CGRect(x: stone.x - 46, y: stone.y - 34, width: 92, height: 68))
        c.setFillColor(col(130, 130, 136).cgColor); c.fillEllipse(in: CGRect(x: stone.x - 34, y: stone.y - 30, width: 52, height: 30))
        var L = Renderer.Layout(bg: bg)
        let dark = col(60, 50, 40)
        date(&L, s, 50, dark)
        let ck = clk(3, 140, W - 60, dark, dark)
        putClock(&L, ck, 96)
        info(&L, s, 96 + ck.dh + 24, dark)
        return L
    }
}
