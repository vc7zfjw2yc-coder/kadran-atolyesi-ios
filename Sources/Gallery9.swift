import UIKit

/// Tema galerisi, dokuzuncu paket: Apple tarzı (Ay takvimi, Rüzgâr pusulası, Ultra mavi). Design: Ali Kıyak
extension Gallery {
    static let extra8: [(String, String, Build)] = [
        ("Ay takvimi", "Apple tarzı", { apMoonWeek($0) }),
        ("Rüzgâr pusulası", "Apple tarzı", { apWindCompass($0) }),
        ("Ultra mavi", "Apple tarzı", { apUltraBlue($0) }),
        ("Modüler mavi", "Apple tarzı", { apModBlue($0) }),
    ]

    /// Modüler mavi: sol üstte aktivite halkaları, mavi saat, ortada büyük bilgi, altta güneş, ay ve pil
    static func apModBlue(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let blue = col(30, 170, 255)
        let e = wxExtra()
        text(bg, "Adım", 2, 30, blue, cx: 64, cy: 206)
        // alt sıra: sıradaki gün doğumu/batımı, ay evresi, pil
        sunHalf(c, 80, 398, 12, rising: !e.nextIsSet)
        text(bg, e.nextTime, 2, 26, .white, cx: 80, cy: 440)
        bg.draw(moonDisk(62, moonPhase()), CX - 31, 382)
        bg.draw(Renderer.icon(2, 26, blue), W - 93, 382)
        var L = Renderer.Layout(bg: bg)
        // iç içe üç halka (tek grup: boyut ve yer birlikte değişir)
        for r in [(96, Templates.gaugeSteps, col(255, 40, 90), 7), (70, Templates.gaugeBattery, col(150, 255, 0), 8), (44, Templates.gaugeHeart, col(0, 220, 255), 6)] as [(Int, Int, UIColor, Int)] {
            let it = Renderer.Item(5, fullRing(r.0, 11, r.2, r.2.withAlphaComponent(0.25)), 72 - r.0 / 2, 76 - r.0 / 2, type: r.1, sample: r.3)
            it.tag = "halka"
            L.items.append(it)
        }
        let ck = clk(s.font, 96, W - 150, blue, col(20, 140, 230))
        putClock(&L, ck, 36, x: W - 22 - (4 * ck.dw + ck.cw))
        _ = numberItem(&L, 96, .white, 28, 228, DataType.steps, 6240, Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 26), .white, .white)
        Templates.pctNumber(&L, nd, Renderer.textImage(Renderer.font(2, 18), "%", .white), W - 80 + nd.w / 2 + 4, 428, DataType.battery, 85)
        if s.showLink { let ic = Renderer.linkIcons(14); L.items.append(Renderer.Item(5, ic, 40, 150, type: Renderer.typeLink, sample: 1)) }
        if s.showWeather { _ = weatherChip(&L, right: W - 24, y: 150, size: 26) }
        L.wxTimeY = 336
        return L
    }

    // MARK: Ay takvimi: büyük saat, haftanın ay evreleri, kısa not

    static func apMoonWeek(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let lime = col(170, 255, 60), cyan = col(60, 230, 230)
        // sol üst: aktivite simgesi dairesi
        c.setFillColor(col(34, 34, 36).cgColor); c.fillEllipse(in: CGRect(x: 18, y: 22, width: 96, height: 96))
        bg.draw(Renderer.icon(0, 50, lime), 43, 45)
        // ay evresi adı ve hafta şeridi (bugünden başlayarak 7 gün)
        let cal = Calendar.current
        text(bg, moonName(moonPhase()).capitalized(with: Locale(identifier: "tr_TR")), 2, 26, col(190, 230, 120), cx: CGFloat(W) / 2, cy: 160)
        let colW = CGFloat(W - 30) / 7
        for k in 0..<7 {
            let d = cal.date(byAdding: .day, value: k, to: moonDay)!
            let x = 15 + colW * (CGFloat(k) + 0.5)
            c.setStrokeColor(UIColor(white: 1, alpha: 0.35).cgColor); c.setLineWidth(1.5)
            if k > 0 { c.move(to: CGPoint(x: 15 + colW * CGFloat(k), y: 186)); c.addLine(to: CGPoint(x: 15 + colW * CGFloat(k), y: 300)); c.strokePath() }
            text(bg, "\(cal.component(.day, from: d))", 2, 18, UIColor(white: 1, alpha: k == 0 ? 1 : 0.6), cx: x, cy: 200)
            bg.draw(moonDisk(34, moonPhase(d)), Int(x) - 17, 226)
            let wd = (cal.component(.weekday, from: d) + 5) % 7
            text(bg, String(Renderer.days[wd].prefix(1)), 2, 20, .white, cx: x, cy: 286)
        }
        // alt: kendi notun ya da sabit söz
        let note = (s.noteText?.trimmingCharacters(in: .whitespaces)).flatMap { $0.isEmpty ? nil : String($0.prefix(30)) }
        text(bg, "Farkındalık", 2, 28, cyan, cx: 130, cy: 348)
        let lines = note.map { [$0] } ?? ["Bir dakikanı", "kendine ayır"]
        for (i, l) in lines.enumerated() { leftText(bg, l, 2, 32, .white, x: 24, cy: 396 + CGFloat(i) * 42) }
        var L = Renderer.Layout(bg: bg)
        if s.showLink { let ic = Renderer.linkIcons(14); L.items.append(Renderer.Item(5, ic, 66 - ic[0].w / 2, 126, type: Renderer.typeLink, sample: 1)) }
        let ck = clk(s.font, 104, W - 150, .white, .white)
        putClock(&L, ck, 20, x: W - 18 - (4 * ck.dw + ck.cw))
        return L
    }

    // MARK: Rüzgâr pusulası: ibreli kadran, rüzgâr yönü şeridi

    static func apWindCompass(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let cen = CGPoint(x: CGFloat(CX), y: CGFloat(CY)), acc = Renderer.ui(s)
        let orange = col(255, 110, 40)
        // kadran (ortada, ibreler ortadan döner)
        c.setFillColor(col(22, 22, 24).cgColor); c.fillEllipse(in: CGRect(x: cen.x - 128, y: cen.y - 128, width: 256, height: 256))
        for i in 0..<60 {
            let (dx, dy) = ang(CGFloat(i) * 6)
            let big = i % 5 == 0
            c.setStrokeColor(UIColor(white: 1, alpha: big ? 0.9 : 0.35).cgColor); c.setLineWidth(big ? 3 : 1)
            c.move(to: CGPoint(x: cen.x + dx * 124, y: cen.y + dy * 124)); c.addLine(to: CGPoint(x: cen.x + dx * (big ? 108 : 116), y: cen.y + dy * (big ? 108 : 116))); c.strokePath()
        }
        // sol üst: müzik ve hareket simgeleri
        for (k, ic) in [(0, 1), (1, 0)] {
            let y = 24 + CGFloat(k) * 84
            c.setFillColor(col(34, 34, 36).cgColor); c.fillEllipse(in: CGRect(x: 16, y: y, width: 70, height: 70))
            bg.draw(Renderer.icon(ic, 34, k == 0 ? .white : col(170, 255, 60)), 34, Int(y) + 18)
        }
        // alt: rüzgâr yönü şeridi (son alınan havadan)
        let ud = UserDefaults.standard
        let dirs = ["K", "KD", "D", "GD", "G", "GB", "B", "KB"]
        let wdir = ud.string(forKey: "xWdir") ?? "K"
        let deg = Double((dirs.firstIndex(of: wdir) ?? 0) * 45)
        let wind = ud.object(forKey: "xWind") as? Int
        leftText(bg, "\(Int(deg))° \(wdir)" + (wind.map { "  \($0) km/s" } ?? ""), 2, 24, orange, x: 20, cy: 408)
        let sy: CGFloat = 470, span: CGFloat = 120   // şeritte görünen derece aralığı
        for k in stride(from: -60, through: 60, by: 5) {
            let x = CGFloat(W) / 2 + CGFloat(k) / span * CGFloat(W - 40)
            let dd = (Int(deg) + k + 360) % 360
            let big = dd % 30 == 0
            c.setStrokeColor(UIColor(white: 1, alpha: big ? 0.9 : 0.4).cgColor); c.setLineWidth(big ? 2.5 : 1.2)
            c.move(to: CGPoint(x: x, y: sy)); c.addLine(to: CGPoint(x: x, y: sy - (big ? 22 : 12))); c.strokePath()
            if big {
                let lbl = dd % 90 == 0 ? ["K", "D", "G", "B"][dd / 90] : "\(dd)"
                text(bg, lbl, 2, 14, UIColor(white: 1, alpha: 0.75), cx: x, cy: sy - 36)
            }
        }
        c.setFillColor(orange.cgColor); c.fill(CGRect(x: CGFloat(W) / 2 - 5, y: sy - 18, width: 10, height: 18))
        var L = Renderer.Layout(bg: bg)
        hands(&L, hour: baton(10, 66, 12, .white), hourLen: 66, minute: baton(8, 104, 14, .white), minuteLen: 104,
              second: needle(112, 20, orange, 2), secondLen: 112, cap: orange)
        if s.showLink { let ic = Renderer.linkIcons(14); L.items.append(Renderer.Item(5, ic, W - 24 - ic[0].w, 24, type: Renderer.typeLink, sample: 1)) }
        _ = acc
        return L
    }

    // MARK: Ultra mavi: kenarda çizgiler, dev saat, etrafında bilgi daireleri

    static func apUltraBlue(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let blue = col(110, 170, 255), dim = col(50, 80, 140)
        edgeTicks(c, blue, dim)
        let spots: [CGPoint] = [CGPoint(x: 84, y: 96), CGPoint(x: CGFloat(W) - 84, y: 96), CGPoint(x: 84, y: CGFloat(H) - 96), CGPoint(x: CGFloat(CX), y: CGFloat(H) - 74), CGPoint(x: CGFloat(W) - 84, y: CGFloat(H) - 96)]
        for p in spots {
            c.setStrokeColor(dim.cgColor); c.setLineWidth(4)
            c.addEllipse(in: CGRect(x: p.x - 36, y: p.y - 36, width: 72, height: 72)); c.strokePath()
        }
        text(bg, "°", 2, 18, blue, cx: spots[0].x + 22, cy: spots[0].y - 8)
        bg.draw(Renderer.icon(1, 16, blue), Int(spots[3].x) - 8, Int(spots[3].y) - 30)
        bg.draw(Renderer.icon(0, 16, blue), Int(spots[2].x) - 8, Int(spots[2].y) - 30)
        var L = Renderer.Layout(bg: bg)
        if s.date { Templates.date(&L, s, 2, CX, 56, 26, center: true, dayColor: blue) }
        let ck = clk(s.font, 130, W - 50, col(200, 225, 255), blue)
        putClock(&L, ck, CY - ck.dh / 2 - 6)
        // sıcaklık
        let nd = Renderer.digitSet(Renderer.font(2, 28), .white, .white)
        let minus = Bitmap(nd.w, nd.h); minus.ctx.setFillColor(UIColor.white.cgColor); minus.ctx.fill(CGRect(x: CGFloat(nd.w) * 0.15, y: CGFloat(nd.h) * 0.46, width: CGFloat(nd.w) * 0.7, height: CGFloat(nd.h) * 0.1))
        let t = Renderer.Item(6, nd.imgs, Int(spots[0].x), Int(spots[0].y) - nd.h / 2, type: Weather.typeTemp, align: Align.center, dw: nd.w, dh: nd.h, sample: 4)
        t.minus = minus
        L.items.append(t)
        // pil halkası + yüzde
        L.items.append(Renderer.Item(5, fullRing(72, 6, blue, dim), Int(spots[1].x) - 36, Int(spots[1].y) - 36, type: Templates.gaugeBattery, sample: 8))
        _ = numberItem(&L, 26, .white, Int(spots[1].x), Int(spots[1].y) - 15, DataType.battery, 85, Align.center)
        // adım, nabız, kalori
        _ = numberItem(&L, 18, .white, Int(spots[2].x), Int(spots[2].y) - 2, DataType.steps, 6240, Align.center)
        _ = numberItem(&L, 24, .white, Int(spots[3].x), Int(spots[3].y) - 6, DataType.heart, 72, Align.center)
        _ = numberItem(&L, 22, .white, Int(spots[4].x), Int(spots[4].y) - 13, DataType.kcal, 245, Align.center)
        return L
    }
}
