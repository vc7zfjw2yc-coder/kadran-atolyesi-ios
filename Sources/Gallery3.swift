import UIKit

/// Tema galerisi, üçüncü paket: daha işlenmiş analog ve canlı hava temaları. Design: Ali Kıyak
extension Gallery {
    static let extra2: [(String, String, Build)] = [
        ("Kronograf", "Analog", { chrono($0) }),
        ("Siyah seramik", "Analog", { ceramic($0) }),
        ("Vintage yeşil", "Analog", { vintage($0) }),
        ("İskelet", "Analog", { skeleton($0) }),
        ("Pusula", "Analog", { compass($0) }),
        ("Hava analog", "Canlı hava", { wxAnalog($0) }),
        ("Hava kartları", "Canlı hava", { wxCards($0) }),
        ("Cam pencere", "Canlı hava", { wxWindow($0) }),
        ("Dev sıcaklık", "Canlı hava", { wxBigTemp($0) }),
        ("Hava neon", "Canlı hava", { wxNeon($0) }),
    ]

    /// Kadran gönderilirken hava durumu da gönderilmesi gerekenler
    static func needsWeather(_ t: Int) -> Bool { (9...13).contains(t) || all.first { $0.template == t }?.cat == "Canlı hava" || ["Modüler", "Yardımcı", "İnfograf", "Modüler ikili", "Meridyen", "Rota", "Köşeli klasik", "Modüler Ultra", "Yol bulucu", "Ultra mavi", "Galaxy klasik", "GTS dijital", "Kartlar", "Gün batımı", "Okyanus", "Modüler sade", "İnfograf modüler", "Gün batımı modüler", "Hava şeridi", "Halka sayaçları", "Güneşli hava", "Sade melez", "Turuncu pusula", "Ultra modüler pusula", "Meşhur yer", "Meşhur yer büyük", "Hava kartı ve halkalar", "Analog ve saatlik yağış", "Büyük saat ve güneş", "Hava kartı ve değerler", "Halkalar ve değerler", "Hava ve 3 gün", "Takvim yaprağı", "Modüler kutular", "Klasik analog", "Hava odaklı", "Fotoğraf ve saat", "Sağlık panosu", "İnce çizgi", "Pil halkası", "Büyük tarih", "Dört köşe", "Dikey bilgiler", "Hava ve 3 halka", "Güneş saati"].contains(name(t)) || extra24Names.contains(name(t) ?? "") || ["Dakika çizgileri", "Üst üste bilgi", "Kompakt modüler", "İnfograf köşe", "Faydalı", "Meridyen ak", "Yol bulucu turuncu", "Aktivite dijital yeni", "Modüler ikili yeni", "Ultra modüler yeni", "Gradyan mor mavi", "Saat odası", "Tam ekran saat", "Ufuk", "Dört köşe infograf dijital", "Modüler büyük saat", "Su altı", "Büyük tarih modüler", "Hava modüler", "Sade modüler", "Dikey çizgiler", "Gece kuşu", "İnfograf modüler büyük", "Turkuaz modüler", "Sabah kahvesi", "Kırmızı modüler", "Pembe modüler", "Dijital ince mavi", "Mor gradyan analog", "Hava dev simge", "İkili analog dijital", "Sade beyaz modüler", "Gece modüler", "Mavi halka saat", "Sıcak tonlu modüler", "Pastel mavi modüler", "Analog halkalar köşe", "Mor modüler", "Minimal bilgi", "Lacivert altın modüler", "Saat ve hava kartları", "Sakin gece", "Pastel pembe modüler", "Hava ve halkalar", "Gece sağlık modüler", "Büyük gün ve saat", "Gün batımı modüler yeni", "İnfograf saatlik hava", "İnfograf gün özeti", "Çelik bilgi", "Rakamlı yardımcı", "Gerçek hava", "Hareketli hava", "Sade yardımcı", "Modüler sade hava", "Gökyüzü hava", "Gökyüzü hava sabit", "Gökyüzü hava 2", "Gökyüzü hava 2 sabit", "Modüler tahmin", "Harita Pro", "Hava ekranı"].contains(name(t) ?? "") || extra35Names.contains(name(t) ?? "") || extra36Names.contains(name(t) ?? "") || extra37Names.contains(name(t) ?? "") || extra38Names.contains(name(t) ?? "") }
    /// Arka planı o anki havaya göre çizilenler (hava değişince kadran yeniden gönderilir)
    static func baked(_ t: Int) -> Bool { [10, 12, 13].contains(t) || ["Cam pencere", "Hava paneli", "Çayır", "Renkli tahmin", "Ay evresi", "Güneş grafiği", "Ay takvimi", "Rüzgâr pusulası", "Modüler mavi", "Takvimli yığın", "İnfograf modüler", "Gün batımı modüler", "Hava şeridi", "Halka sayaçları", "Güneşli hava", "Sade melez", "Turuncu nabız", "Turuncu pusula", "Ultra modüler pusula", "Turuncu çift pil", "Mavi halka hava", "Analog takvim", "Haftalık ajanda", "İnfograf canlı", "Modüler hava grafiği", "Modüler ajanda", "Dağ manzarası", "Etkinlik paneli", "Tek kart hava", "İnfograf ajanda", "İnfograf analog", "Galata gecesi", "Fiorino", "Gerçek hava", "Hareketli hava", "Güneş yolu", "Gökyüzü hava", "Gökyüzü hava sabit", "Gökyüzü hava 2", "Gökyüzü hava 2 sabit", "Modüler tahmin", "Hava ekranı", "Sade gökyüzü", "Gökyüzü hava 3", "Gökyüzü hava 3 sabit", "Gökyüzü hava 4"].contains(name(t)) || (name(t) ?? "").hasPrefix("Harita") }

    // MARK: yardımcılar

    /// Dauphine ibre: ışık alan ve gölgede kalan iki yarı (üç boyutlu görünüm)
    static func dauphine(_ w: Int, _ len: Int, _ tail: Int, _ light: UIColor, _ dark: UIColor) -> Bitmap {
        let b = Bitmap(w, len + tail)
        let fw = CGFloat(w), fl = CGFloat(len), base = CGFloat(len + tail)
        poly(b.ctx, [(fw / 2, 0), (0, fl * 0.86), (fw / 2, base)], light)
        poly(b.ctx, [(fw / 2, 0), (fw, fl * 0.86), (fw / 2, base)], dark)
        return b
    }

    /// Kabartma çubuk gösterge: bir yarısı açık, bir yarısı koyu
    static func applied(_ c: CGContext, _ deg: CGFloat, _ r1: CGFloat, _ r2: CGFloat, _ w: CGFloat, _ light: UIColor, _ dark: UIColor) {
        c.saveGState()
        c.translateBy(x: CGFloat(CX), y: CGFloat(CY)); c.rotate(by: deg * .pi / 180)
        c.setFillColor(UIColor(white: 0, alpha: 0.35).cgColor); c.fill(CGRect(x: -w / 2 + 2, y: -r1 + 2, width: w, height: r1 - r2))
        c.setFillColor(light.cgColor); c.fill(CGRect(x: -w / 2, y: -r1, width: w / 2, height: r1 - r2))
        c.setFillColor(dark.cgColor); c.fill(CGRect(x: 0, y: -r1, width: w / 2, height: r1 - r2))
        c.restoreGState()
    }

    /// Ortadan dışa koyulaşan (fumé) kadran zemini
    static func fume(_ center: [Double], _ edge: [Double], _ reach: Double = 330) -> Bitmap {
        let b = Bitmap(W, H)
        Themes.paint(b) { x, y in
            let d = hypot(x - Double(CX), y - Double(CY)) / reach
            return Themes.lerp(center, edge, min(1, d * d))
        }
        return b
    }

    static func glowDigits(_ font: Int, _ size: CGFloat, _ color: UIColor, _ glow: UIColor) -> (imgs: [Bitmap], w: Int, h: Int) {
        let f = Renderer.font(font, size)
        var mw: CGFloat = 0
        for i in 0..<10 { mw = max(mw, Renderer.advance(f, String(i))) }
        let g = 10, zh = Renderer.glyphHeight(f, "0")
        let w = Int(ceil(mw)) + 4 + 2 * g, h = Int(ceil(zh)) + 8 + 2 * g
        let imgs = (0..<10).map { i -> Bitmap in
            let b = Bitmap(w, h)
            let t = String(i)
            b.ctx.setShadow(offset: .zero, blur: 12, color: glow.cgColor)
            Renderer.drawText(b, t, f, (CGFloat(w) - Renderer.advance(f, t)) / 2, (CGFloat(h) + zh) / 2, color)
            b.ctx.setShadow(offset: .zero, blur: 0, color: nil)
            Renderer.drawText(b, t, f, (CGFloat(w) - Renderer.advance(f, t)) / 2, (CGFloat(h) + zh) / 2, color)
            return b
        }
        return (imgs, w, h)
    }

    static func liveTemp(_ L: inout Renderer.Layout, _ d: (imgs: [Bitmap], w: Int, h: Int), right: Int, y: Int, unitFont: UIFont, color: UIColor, unitDY: Int = 4) {
        let h0 = d.h, d = Renderer.cold(d), y = y + (h0 - d.h) / 2
        let minus = Bitmap(d.w, d.h)
        minus.ctx.setFillColor(color.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(d.w) * 0.18, y: CGFloat(d.h) * 0.46, width: CGFloat(d.w) * 0.64, height: CGFloat(d.h) * 0.09))
        let temp = Renderer.Item(6, d.imgs, right, y, type: Weather.typeTemp, align: Align.right, dw: d.w, dh: d.h, sample: 24)
        temp.minus = minus
        L.items.append(temp)
        let units = Renderer.wordSet(unitFont, ["°C", "°F"], color)
        L.items.append(Renderer.Item(5, units.imgs, right + 2, y + unitDY, type: Weather.typeUnit, sample: 0))
    }

    static func liveIcon(_ L: inout Renderer.Layout, _ size: Int, _ x: Int, _ y: Int) {
        L.items.append(Renderer.Item(5, (0..<24).map { Weather.liveIcon($0, size) }, x, y, type: Weather.typeIcon, sample: 11))
    }

    static func liveWords(_ L: inout Renderer.Layout, _ s: Design, _ size: CGFloat, cx: Int, y: Int, _ color: UIColor = .white) {
        let words = Renderer.wordSet(Renderer.font(Templates.smallFont(s), size), Weather.liveNames, color)
        L.items.append(Renderer.Item(5, words.imgs, cx - words.w / 2, y, type: Weather.typeIcon, sample: 11))
    }

    // MARK: Analog

    static func chrono(_ s: Design) -> Renderer.Layout {
        let bg = fume([46, 48, 54], [10, 10, 12])
        let c = bg.ctx
        let silver = col(225, 228, 235), steel = col(150, 155, 165), red = col(230, 50, 45)
        // takimetre ölçeği
        c.setStrokeColor(UIColor(white: 1, alpha: 0.25).cgColor); c.setLineWidth(1.5)
        c.addEllipse(in: CGRect(x: CX - 178, y: CY - 178, width: 356, height: 356)); c.strokePath()
        for v in [60, 70, 80, 90, 100, 120, 150, 200, 300, 500] {
            let deg = CGFloat(3600 / v) * 6
            let (dx, dy) = ang(deg)
            text(bg, "\(v)", 2, 13, UIColor(white: 1, alpha: 0.75), cx: CGFloat(CX) + dx * 191, cy: CGFloat(CY) + dy * 191)
        }
        ticks(c, 176, 0, 6, silver, UIColor(white: 1, alpha: 0.5), 3, 1)
        for i in 0..<12 where i % 3 != 0 { applied(c, CGFloat(i) * 30, 172, 140, 9, silver, steel) }
        applied(c, 0, 172, 130, 9, silver, steel); applied(c, 0, 172, 130, 9, silver, steel)
        for d in [90, 270] as [CGFloat] { applied(c, d, 172, 146, 9, silver, steel) }
        text(bg, "KRONOGRAF", 2, 15, UIColor(white: 1, alpha: 0.7), cx: CGFloat(CX), cy: CGFloat(CY) - 104)
        var L = Renderer.Layout(bg: bg)
        // alt kadranlar: adım, pil, nabız (canlı seviye halkaları)
        let subs: [(Int, Int, Int, Int, UIColor)] = [(CX - 86, CY + 6, Templates.gaugeSteps, 0, silver), (CX + 86, CY + 6, Templates.gaugeBattery, 2, silver), (CX, CY + 92, Templates.gaugeHeart, 1, red)]
        let on = [s.steps, s.battery, s.heart]
        for (i, sb) in subs.enumerated() where on[i] {
            let size = 84
            c.setFillColor(col(14, 14, 16).cgColor); c.fillEllipse(in: CGRect(x: sb.0 - 46, y: sb.1 - 46, width: 92, height: 92))
            c.setStrokeColor(UIColor(white: 1, alpha: 0.2).cgColor); c.setLineWidth(1)
            c.addEllipse(in: CGRect(x: sb.0 - 46, y: sb.1 - 46, width: 92, height: 92)); c.strokePath()
            L.items.append(Renderer.Item(5, Templates.ring(size, sb.4, UIColor(white: 1, alpha: 0.12)), sb.0 - size / 2, sb.1 - size / 2, type: sb.2, sample: 7))
            L.items.append(Renderer.Item(4, [Renderer.icon(sb.3, 20, sb.4)], sb.0 - 10, sb.1 - 10))
        }
        if s.date { Analog.dateWindow(&L, s, CX - 60, CY - 86) }
        hands(&L, hour: dauphine(22, 102, 18, silver, steel), hourLen: 102, minute: dauphine(18, 160, 22, silver, steel), minuteLen: 160,
              second: needle(170, 36, red, 2), secondLen: 170, cap: red)
        return L
    }

    static func ceramic(_ s: Design) -> Renderer.Layout {
        let bg = fume([30, 30, 34], [4, 4, 6], 300)
        let c = bg.ctx
        let rose = col(236, 184, 160), roseD = col(170, 112, 92)
        ticks(c, 190, 0, 6, rose, UIColor(white: 1, alpha: 0.35), 3, 1.2)
        for i in 0..<12 {
            if i == 0 { applied(c, -4, 180, 136, 9, rose, roseD); applied(c, 4, 180, 136, 9, rose, roseD) }
            else { applied(c, CGFloat(i) * 30, 180, i % 3 == 0 ? 140 : 150, i % 3 == 0 ? 12 : 9, rose, roseD) }
        }
        text(bg, "SERAMİK", 5, 18, rose, cx: CGFloat(CX), cy: CGFloat(CY) - 70)
        text(bg, "Ali Kıyak", 5, 14, roseD, cx: CGFloat(CX), cy: CGFloat(CY) + 74)
        var L = Renderer.Layout(bg: bg)
        if s.date { Analog.dateWindow(&L, s, CX + 70, CY - 20) }
        hands(&L, hour: dauphine(22, 106, 16, rose, roseD), hourLen: 106, minute: dauphine(18, 164, 20, rose, roseD), minuteLen: 164,
              second: needle(172, 34, col(220, 60, 50), 2), secondLen: 172, cap: rose)
        battery(&L, s, CX - 46, H - 40, rose)
        return L
    }

    static func vintage(_ s: Design) -> Renderer.Layout {
        let bg = fume([40, 92, 62], [6, 22, 14])
        let c = bg.ctx
        let cream = col(236, 222, 186)
        ticks(c, 186, 0, 8, cream, cream.withAlphaComponent(0.6), 3, 1.5)
        for i in 0..<60 where i % 5 == 0 {
            let (dx, dy) = ang(CGFloat(i) * 6)
            c.setFillColor(cream.cgColor); c.fillEllipse(in: CGRect(x: CGFloat(CX) + dx * 182 - 3, y: CGFloat(CY) + dy * 182 - 3, width: 6, height: 6))
        }
        for (i, t) in [(0, "12"), (3, "3"), (6, "6"), (9, "9")] {
            let (dx, dy) = ang(CGFloat(i) * 30)
            text(bg, t, 0, 52, cream, cx: CGFloat(CX) + dx * 142, cy: CGFloat(CY) + dy * 142)
        }
        for i in 0..<12 where i % 3 != 0 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            let x = CGFloat(CX) + dx * 152, y = CGFloat(CY) + dy * 152
            c.saveGState(); c.translateBy(x: x, y: y); c.rotate(by: CGFloat(i) * .pi / 6)
            poly(c, [(0, 14), (-9, -14), (9, -14)], cream); c.restoreGState()
        }
        text(bg, "VINTAGE", 5, 18, cream.withAlphaComponent(0.8), cx: CGFloat(CX), cy: CGFloat(CY) - 64)
        var L = Renderer.Layout(bg: bg)
        if s.date { Analog.dateWindow(&L, s, CX - 60, CY + 50) }
        hands(&L, hour: sword(22, 100, 18, cream, lume: col(250, 240, 210)), hourLen: 100, minute: sword(18, 156, 22, cream, lume: col(250, 240, 210)), minuteLen: 156,
              second: needle(166, 34, col(220, 90, 50), 2), secondLen: 166, cap: cream)
        battery(&L, s, CX - 46, H - 40, cream)
        return L
    }

    static func gearShape(_ c: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ teeth: Int, _ color: UIColor, _ rot: CGFloat) {
        let path = CGMutablePath()
        let n = teeth * 4
        for k in 0..<n {
            let a = rot + CGFloat(k) / CGFloat(n) * 2 * .pi
            let rr = (k % 4 == 0 || k % 4 == 1) ? r : r * 0.86
            let p = CGPoint(x: cx + cos(a) * rr, y: cy + sin(a) * rr)
            if k == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.closeSubpath()
        c.addPath(path); c.setFillColor(color.cgColor); c.fillPath()
        c.setFillColor(col(8, 8, 10).cgColor)
        c.fillEllipse(in: CGRect(x: cx - r * 0.55, y: cy - r * 0.55, width: r * 1.1, height: r * 1.1))
        c.setStrokeColor(color.cgColor); c.setLineWidth(max(3, r * 0.12))
        for k in 0..<4 { let a = rot + CGFloat(k) * .pi / 2; c.move(to: CGPoint(x: cx, y: cy)); c.addLine(to: CGPoint(x: cx + cos(a) * r * 0.6, y: cy + sin(a) * r * 0.6)); c.strokePath() }
        c.setFillColor(color.cgColor); c.fillEllipse(in: CGRect(x: cx - r * 0.14, y: cy - r * 0.14, width: r * 0.28, height: r * 0.28))
    }

    static func skeleton(_ s: Design) -> Renderer.Layout {
        let bg = rows([14, 14, 18], [4, 4, 6])
        let c = bg.ctx
        let gold = col(214, 170, 96), silver = col(190, 194, 204)
        gearShape(c, CGFloat(CX) - 70, CGFloat(CY) + 60, 82, 18, gold.withAlphaComponent(0.9), 0.1)
        gearShape(c, CGFloat(CX) + 80, CGFloat(CY) - 30, 64, 14, silver.withAlphaComponent(0.85), 0.3)
        gearShape(c, CGFloat(CX) + 40, CGFloat(CY) + 120, 40, 10, gold.withAlphaComponent(0.8), 0.2)
        gearShape(c, CGFloat(CX) - 60, CGFloat(CY) - 100, 46, 12, silver.withAlphaComponent(0.75), 0.5)
        // dış bölüm halkası
        c.setStrokeColor(col(30, 30, 36).cgColor); c.setLineWidth(40)
        c.addEllipse(in: CGRect(x: CX - 172, y: CY - 172, width: 344, height: 344)); c.strokePath()
        let rom = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
        for i in 0..<12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            text(bg, rom[i], 5, 24, silver, cx: CGFloat(CX) + dx * 172, cy: CGFloat(CY) + dy * 172)
        }
        var L = Renderer.Layout(bg: bg)
        hands(&L, hour: baton(12, 104, 18, silver), hourLen: 104, minute: baton(9, 158, 22, silver), minuteLen: 158,
              second: needle(166, 32, gold, 2), secondLen: 166, cap: gold)
        battery(&L, s, CX - 46, H - 36, silver)
        return L
    }

    static func compass(_ s: Design) -> Renderer.Layout {
        let bg = fume([20, 36, 52], [4, 10, 18])
        let c = bg.ctx
        let ice = col(220, 232, 245), orange = col(255, 130, 50)
        // pusula gülü
        for k in 0..<8 {
            let a = CGFloat(k) * .pi / 4, long = k % 2 == 0
            let r: CGFloat = long ? 120 : 70, w: CGFloat = long ? 16 : 10
            let tip = CGPoint(x: CGFloat(CX) + sin(a) * r, y: CGFloat(CY) - cos(a) * r)
            let l = CGPoint(x: CGFloat(CX) + sin(a - .pi / 2) * w, y: CGFloat(CY) - cos(a - .pi / 2) * w)
            let rr = CGPoint(x: CGFloat(CX) + sin(a + .pi / 2) * w, y: CGFloat(CY) - cos(a + .pi / 2) * w)
            poly(c, [(tip.x, tip.y), (l.x, l.y), (CGFloat(CX), CGFloat(CY))], (k == 0 ? orange : ice).withAlphaComponent(0.28))
            poly(c, [(tip.x, tip.y), (rr.x, rr.y), (CGFloat(CX), CGFloat(CY))], (k == 0 ? orange : ice).withAlphaComponent(0.16))
        }
        // derece ölçeği
        for i in 0..<72 {
            let (dx, dy) = ang(CGFloat(i) * 5)
            let big = i % 6 == 0
            c.setStrokeColor(ice.withAlphaComponent(big ? 0.9 : 0.45).cgColor); c.setLineWidth(big ? 3 : 1.5)
            c.move(to: CGPoint(x: CGFloat(CX) + dx * 192, y: CGFloat(CY) + dy * 192))
            c.addLine(to: CGPoint(x: CGFloat(CX) + dx * (big ? 176 : 184), y: CGFloat(CY) + dy * (big ? 176 : 184))); c.strokePath()
        }
        for (i, t) in [(0, "K"), (3, "D"), (6, "G"), (9, "B")] {
            let (dx, dy) = ang(CGFloat(i) * 30)
            text(bg, t, 1, 34, i == 0 ? orange : ice, cx: CGFloat(CX) + dx * 152, cy: CGFloat(CY) + dy * 152)
        }
        for i in [1, 2, 4, 5, 7, 8, 10, 11] {
            let (dx, dy) = ang(CGFloat(i) * 30)
            text(bg, "\(i * 30)", 2, 14, ice.withAlphaComponent(0.7), cx: CGFloat(CX) + dx * 156, cy: CGFloat(CY) + dy * 156)
        }
        var L = Renderer.Layout(bg: bg)
        hands(&L, hour: sword(20, 100, 18, ice), hourLen: 100, minute: sword(16, 160, 22, ice), minuteLen: 160,
              second: needle(170, 36, orange, 3), secondLen: 170, cap: orange)
        battery(&L, s, CX - 46, H - 38, ice)
        return L
    }

    // MARK: Canlı hava

    static func wxAnalog(_ s: Design) -> Renderer.Layout {
        let bg = fume([30, 60, 110], [6, 12, 30])
        let c = bg.ctx
        let silver = col(225, 230, 240), steel = col(140, 150, 170)
        ticks(c, 190, 0, 6, silver, UIColor(white: 1, alpha: 0.4), 3, 1.2)
        for i in 0..<12 where i != 0 { applied(c, CGFloat(i) * 30, 186, i % 3 == 0 ? 150 : 160, 10, silver, steel) }
        // üstte hava penceresi
        let win = CGRect(x: CX - 74, y: CY - 160, width: 148, height: 92)
        c.setFillColor(UIColor(white: 0, alpha: 0.35).cgColor); c.addPath(UIBezierPath(roundedRect: win, cornerRadius: 22).cgPath); c.fillPath()
        c.setStrokeColor(UIColor(white: 1, alpha: 0.25).cgColor); c.setLineWidth(1.5); c.addPath(UIBezierPath(roundedRect: win, cornerRadius: 22).cgPath); c.strokePath()
        var L = Renderer.Layout(bg: bg)
        liveIcon(&L, 58, Int(win.minX) + 8, Int(win.midY) - 29)
        let sf = Templates.smallFont(s)
        liveTemp(&L, Renderer.digitSet(Renderer.font(sf, 34), .white, .white), right: Int(win.maxX) - 30, y: Int(win.midY) - 20, unitFont: Renderer.font(sf, 18), color: .white)
        liveWords(&L, s, 18, cx: CX, y: CY + 70, col(200, 215, 240))
        if s.date { Analog.dateWindow(&L, s, CX - 60, CY + 104) }
        hands(&L, hour: dauphine(22, 104, 18, silver, steel), hourLen: 104, minute: dauphine(18, 162, 22, silver, steel), minuteLen: 162,
              second: needle(172, 36, col(255, 170, 60), 2), secondLen: 172, cap: col(255, 170, 60))
        battery(&L, s, CX - 46, H - 38, silver)
        return L
    }

    static func wxCards(_ s: Design) -> Renderer.Layout {
        let bg = rows([12, 12, 16], [2, 2, 4])
        let c = bg.ctx
        func card(_ r: CGRect, _ top: [Double], _ bot: [Double]) {
            c.saveGState(); c.addPath(UIBezierPath(roundedRect: r, cornerRadius: 28).cgPath); c.clip()
            for y in Int(r.minY)..<Int(r.maxY) {
                let k = (CGFloat(y) - r.minY) / r.height
                c.setFillColor(uc(Themes.lerp(top, bot, Double(k))).cgColor); c.fill(CGRect(x: r.minX, y: CGFloat(y), width: r.width, height: 1))
            }
            c.restoreGState()
        }
        let a = CGRect(x: 14, y: 14, width: 184, height: 184), b = CGRect(x: 212, y: 14, width: 184, height: 184), w = CGRect(x: 14, y: 212, width: W - 28, height: H - 226)
        card(a, [40, 120, 230], [110, 180, 250])
        card(b, [40, 40, 52], [24, 24, 32])
        card(w, [30, 30, 40], [16, 16, 22])
        var L = Renderer.Layout(bg: bg)
        let sf = Templates.smallFont(s)
        liveIcon(&L, 70, Int(a.minX) + 14, Int(a.minY) + 14)
        liveTemp(&L, Renderer.digitSet(Renderer.font(sf, 46), .white, .white), right: Int(a.maxX) - 46, y: Int(a.maxY) - 70, unitFont: Renderer.font(sf, 22), color: .white)
        liveWords(&L, s, 22, cx: Int(b.midX), y: Int(b.minY) + 22)
        // sağ kart: pil halkası
        if s.battery {
            L.items.append(Renderer.Item(5, Templates.ring(110, col(90, 220, 130), UIColor(white: 1, alpha: 0.12)), Int(b.midX) - 55, Int(b.midY) - 40, type: Templates.gaugeBattery, sample: 8))
            let nd = Renderer.digitSet(Renderer.font(sf, 24), .white, .white)
            let pct = Renderer.textImage(Renderer.font(sf, 18), "%", .white)
            Templates.pctNumber(&L, nd, pct, Int(b.midX) + 18, Int(b.midY) + 2, DataType.battery, 85)
        }
        let ck = clk(s.font, 120, Int(w.width) - 40, .white, col(210, 215, 230))
        putClock(&L, ck, Int(w.minY) + 22)
        date(&L, s, Int(w.minY) + 22 + ck.dh + 6, Renderer.ui(s))
        var t = s; t.battery = false
        battery(&L, t, CX - 46, Int(w.maxY) - 44)
        return L
    }

    static func wxWindow(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let dd = UserDefaults.standard
        Weather.scene(bg.ctx, dd.object(forKey: "cCode") as? Int ?? 2, WeatherFetcher.dayNow)
        let c = bg.ctx
        let glass = CGRect(x: 16, y: H - 236, width: W - 32, height: 220)
        c.setFillColor(UIColor(white: 1, alpha: 0.16).cgColor); c.addPath(UIBezierPath(roundedRect: glass, cornerRadius: 34).cgPath); c.fillPath()
        c.setFillColor(UIColor(white: 0, alpha: 0.28).cgColor); c.addPath(UIBezierPath(roundedRect: glass, cornerRadius: 34).cgPath); c.fillPath()
        c.setStrokeColor(UIColor(white: 1, alpha: 0.4).cgColor); c.setLineWidth(1.5); c.addPath(UIBezierPath(roundedRect: glass, cornerRadius: 34).cgPath); c.strokePath()
        var L = Renderer.Layout(bg: bg)
        let sf = Templates.smallFont(s)
        let ck = clk(s.font, 96, Int(glass.width) - 40, .white, col(230, 235, 245))
        putClock(&L, ck, Int(glass.minY) + 18)
        liveIcon(&L, 54, Int(glass.minX) + 20, Int(glass.maxY) - 74)
        liveTemp(&L, Renderer.digitSet(Renderer.font(sf, 36), .white, .white), right: Int(glass.minX) + 160, y: Int(glass.maxY) - 66, unitFont: Renderer.font(sf, 18), color: .white)
        liveWords(&L, s, 22, cx: Int(glass.maxX) - 90, y: Int(glass.maxY) - 62)
        if s.date { Templates.date(&L, s, sf, W / 2, 30, 26, center: true, dayColor: .white) }
        var t = s; t.date = false
        battery(&L, t, CX - 46, 70)
        return L
    }

    static func wxBigTemp(_ s: Design) -> Renderer.Layout {
        let bg = fume([34, 24, 60], [6, 4, 14], 360)
        var L = Renderer.Layout(bg: bg)
        let sf = Templates.smallFont(s)
        let ck = clk(s.font, 64, W - 160, .white, col(220, 220, 235))
        putClock(&L, ck, 24)
        liveIcon(&L, 84, CX - 42, 110)
        let big = Renderer.digitSet(Renderer.font(0, 170), .white, col(200, 180, 255))
        liveTemp(&L, big, right: CX + big.w - 10, y: 196, unitFont: Renderer.font(sf, 40), color: col(220, 210, 255), unitDY: 18)
        liveWords(&L, s, 28, cx: CX, y: 196 + big.h + 4, col(220, 210, 255))
        date(&L, s, H - 82, col(200, 180, 255))
        battery(&L, s, CX - 46, H - 44)
        return L
    }

    static func wxNeon(_ s: Design) -> Renderer.Layout {
        let bg = rows([8, 6, 18], [0, 0, 4])
        let c = bg.ctx
        c.setShadow(offset: .zero, blur: 16, color: col(0, 220, 255).cgColor)
        c.setStrokeColor(col(120, 240, 255).cgColor); c.setLineWidth(4)
        c.addEllipse(in: CGRect(x: CX - 86, y: 40, width: 172, height: 172)); c.strokePath()
        c.setShadow(offset: .zero, blur: 0, color: nil)
        var L = Renderer.Layout(bg: bg)
        liveIcon(&L, 110, CX - 55, 126 - 55)
        let td = glowDigits(Templates.smallFont(s), 54, col(255, 140, 220), col(255, 40, 180))
        liveTemp(&L, td, right: CX + td.w - 14, y: 222, unitFont: Renderer.font(Templates.smallFont(s), 26), color: col(255, 140, 220), unitDY: 16)
        liveWords(&L, s, 22, cx: CX, y: 222 + td.h, col(120, 240, 255))
        let ck = clk(3, 86, W - 80, col(180, 250, 255), col(120, 230, 255), glow: col(0, 220, 255))
        putClock(&L, ck, H - ck.dh - 70)
        date(&L, s, H - 66, col(255, 140, 220))
        var t = s; t.date = false
        battery(&L, t, CX - 46, 14, col(180, 250, 255))
        return L
    }
}
