import UIKit

/// Tema galerisi, dördüncü paket: ayrıntılı hava kadranları (Hava paneli, Çayır). Design: Ali Kıyak
/// Canlı: saat, tarih, hava simgesi/sıcaklık/durum, pil, adım. Sabit çizilen (her gönderimde güncel):
/// şehir, nem, rüzgâr, gün doğumu/batımı, yağış olasılığı, UV, 4 günlük tahmin, en düşük/en yüksek, ay evresi.
extension Gallery {
    static let extra3: [(String, String, Build)] = [
        ("Hava paneli", "Canlı hava", { wxPanel($0) }),
        ("Çayır", "Canlı hava", { wxMeadow($0) }),
        ("Dişli hava", "Canlı hava", { wxGear($0) }),
        ("Renkli tahmin", "Canlı hava", { wxColor($0) }),
    ]

    // MARK: veri

    struct Extra {
        var city = "Konum", hum = -1, wind = -1, wdir = "", rise = "--:--", set = "--:--", pop = -1, uv = -1
        var lo = 0, hi = 0, hasLoHi = false
        var fc: [[Int]] = []   // [wmo, en yüksek, en düşük, gün (0 = PZT)]
        var code = 2, day = true
        var nextIsSet = true, nextTime = "--:--", sunFrac: CGFloat = 0.5
    }

    static func wxExtra() -> Extra {
        let d = UserDefaults.standard
        var e = Extra()
        if let c = d.string(forKey: "xCity") { e.city = c }
        if d.object(forKey: "xHum") != nil { e.hum = d.integer(forKey: "xHum") }
        if d.object(forKey: "xWind") != nil { e.wind = d.integer(forKey: "xWind") }
        e.wdir = d.string(forKey: "xWdir") ?? ""
        if d.object(forKey: "xPop") != nil { e.pop = d.integer(forKey: "xPop") }
        if d.object(forKey: "xUV") != nil { e.uv = d.integer(forKey: "xUV") }
        if d.object(forKey: "dLo") != nil { e.lo = d.integer(forKey: "dLo"); e.hi = d.integer(forKey: "dHi"); e.hasLoHi = true }
        e.code = d.object(forKey: "cCode") as? Int ?? 2
        e.day = d.object(forKey: "cDay") as? Bool ?? true
        var fc = (d.array(forKey: "xFc") as? [[Int]]) ?? []
        // tahmin bugün alınmadıysa ilk günü atla
        let cal = Calendar(identifier: .gregorian)
        let today = (cal.component(.weekday, from: Date()) + 5) % 7
        if let i = fc.firstIndex(where: { $0.count == 4 && $0[3] == today }) {
            if let lohi = fc.first(where: { $0[3] == today }) { e.hi = lohi[1]; e.lo = lohi[2]; e.hasLoHi = true }
            fc = Array(fc[(i + 1)...])
        }
        e.fc = Array(fc.prefix(4))
        let rises = d.stringArray(forKey: "xRise") ?? [], sets = d.stringArray(forKey: "xSet") ?? []
        if let r = rises.first { e.rise = r }
        if let s = sets.first { e.set = s }
        func mins(_ t: String) -> Int? { let p = t.split(separator: ":"); return p.count == 2 ? (Int(p[0]) ?? 0) * 60 + (Int(p[1]) ?? 0) : nil }
        let now = cal.component(.hour, from: Date()) * 60 + cal.component(.minute, from: Date())
        if let r = mins(e.rise), let s = mins(e.set), s > r {
            if now < r { e.nextIsSet = false; e.nextTime = e.rise }
            else if now < s { e.nextIsSet = true; e.nextTime = e.set }
            else { e.nextIsSet = false; e.nextTime = rises.count > 1 ? rises[1] : e.rise }
            e.sunFrac = CGFloat(max(0, min(1, Double(now - r) / Double(s - r))))
        }
        return e
    }

    /// Ay evresi: 0 = yeni ay, 0.5 = dolunay
    static func moonPhase(_ date: Date = Date()) -> Double {
        let ref = Date(timeIntervalSince1970: 947182440)   // 6 Ocak 2000 18:14 UTC yeni ay
        let syn = 29.530588853
        var p = (date.timeIntervalSince(ref) / 86400).truncatingRemainder(dividingBy: syn) / syn
        if p < 0 { p += 1 }
        return p
    }

    static func moonName(_ p: Double) -> String {
        switch p {
        case ..<0.03, 0.97...: return "YENİ AY"
        case ..<0.22: return "BÜYÜYEN HİLAL"
        case ..<0.28: return "İLK DÖRDÜN"
        case ..<0.47: return "BÜYÜYEN AY"
        case ..<0.53: return "DOLUNAY"
        case ..<0.72: return "KÜÇÜLEN AY"
        case ..<0.78: return "SON DÖRDÜN"
        default: return "KÜÇÜLEN HİLAL"
        }
    }

    static func moonDisk(_ size: Int, _ p: Double) -> Bitmap {
        let b = Bitmap(size, size)
        let c = b.ctx
        let r = CGFloat(size) / 2
        c.setFillColor(UIColor(white: 0.18, alpha: 1).cgColor); c.fillEllipse(in: CGRect(x: 0, y: 0, width: r * 2, height: r * 2))
        let k = CGFloat(cos(2 * .pi * p))
        c.setFillColor(UIColor(white: 0.97, alpha: 1).cgColor)
        for yy in 0..<size {
            let ny = (CGFloat(yy) + 0.5 - r) / r
            let w = sqrt(max(0, 1 - ny * ny))
            let (a, z): (CGFloat, CGFloat) = p < 0.5 ? (w * k, w) : (-w, -w * k)
            if z > a { c.fill(CGRect(x: r + a * r, y: CGFloat(yy), width: (z - a) * r, height: 1)) }
        }
        return b
    }

    // MARK: küçük simgeler

    static func sunHalf(_ c: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, rising: Bool) {
        let y = UIColor(red: 1, green: 0.8, blue: 0.25, alpha: 1)
        c.saveGState()
        c.clip(to: CGRect(x: cx - r * 2.2, y: cy - r * 2.2, width: r * 4.4, height: r * 2.2))
        c.setFillColor(y.cgColor); c.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        c.setStrokeColor(y.cgColor); c.setLineWidth(2); c.setLineCap(.round)
        for i in 0...4 {
            let a = CGFloat.pi + CGFloat(i) * .pi / 4
            c.move(to: CGPoint(x: cx + cos(a) * r * 1.35, y: cy + sin(a) * r * 1.35))
            c.addLine(to: CGPoint(x: cx + cos(a) * r * 1.8, y: cy + sin(a) * r * 1.8)); c.strokePath()
        }
        c.restoreGState()
        c.setStrokeColor(UIColor(white: 1, alpha: 0.85).cgColor); c.setLineWidth(2)
        for k in 0..<2 {
            let yy = cy + 3 + CGFloat(k) * 5
            c.move(to: CGPoint(x: cx - r * 1.6 + CGFloat(k) * 4, y: yy)); c.addLine(to: CGPoint(x: cx + r * 1.6 - CGFloat(k) * 4, y: yy)); c.strokePath()
        }
        // yön oku
        let ay = cy - r * 2.4
        c.setStrokeColor(y.cgColor); c.setLineWidth(2)
        c.move(to: CGPoint(x: cx, y: ay - 5)); c.addLine(to: CGPoint(x: cx, y: ay + 5)); c.strokePath()
        let tip: CGFloat = rising ? ay - 6 : ay + 6, back: CGFloat = rising ? ay - 1 : ay + 1
        c.move(to: CGPoint(x: cx - 4, y: back)); c.addLine(to: CGPoint(x: cx, y: tip)); c.addLine(to: CGPoint(x: cx + 4, y: back)); c.strokePath()
    }

    static func drop(_ c: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ h: CGFloat, _ color: UIColor) {
        let r = h * 0.34
        let p = CGMutablePath()
        p.move(to: CGPoint(x: cx, y: cy - h / 2))
        p.addCurve(to: CGPoint(x: cx + r, y: cy + h / 2 - r), control1: CGPoint(x: cx + r * 0.3, y: cy - h * 0.15), control2: CGPoint(x: cx + r, y: cy))
        p.addArc(center: CGPoint(x: cx, y: cy + h / 2 - r), radius: r, startAngle: 0, endAngle: .pi, clockwise: false)
        p.addCurve(to: CGPoint(x: cx, y: cy - h / 2), control1: CGPoint(x: cx - r, y: cy), control2: CGPoint(x: cx - r * 0.3, y: cy - h * 0.15))
        c.addPath(p); c.setFillColor(color.cgColor); c.fillPath()
    }

    static func turbine(_ c: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ h: CGFloat, _ color: UIColor) {
        let hub = CGPoint(x: cx, y: cy - h * 0.25)
        c.setStrokeColor(color.cgColor); c.setLineCap(.round)
        c.setLineWidth(3); c.move(to: hub); c.addLine(to: CGPoint(x: cx, y: cy + h / 2)); c.strokePath()
        c.setLineWidth(2.5)
        for i in 0..<3 {
            let a = -CGFloat.pi / 2 + CGFloat(i) * 2 * .pi / 3 + 0.3
            c.move(to: hub); c.addLine(to: CGPoint(x: hub.x + cos(a) * h * 0.42, y: hub.y + sin(a) * h * 0.42)); c.strokePath()
        }
    }

    static func sunOutline(_ c: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ color: UIColor) {
        c.setStrokeColor(color.cgColor); c.setLineWidth(1.8); c.setLineCap(.round)
        c.addEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)); c.strokePath()
        for i in 0..<12 {
            let a = CGFloat(i) * .pi / 6
            c.move(to: CGPoint(x: cx + cos(a) * r * 1.4, y: cy + sin(a) * r * 1.4))
            c.addLine(to: CGPoint(x: cx + cos(a) * r * 1.8, y: cy + sin(a) * r * 1.8)); c.strokePath()
        }
    }

    static func leftText(_ b: Bitmap, _ t: String, _ font: Int, _ size: CGFloat, _ color: UIColor, x: CGFloat, cy: CGFloat) {
        let f = Renderer.font(font, size)
        let gb = Renderer.glyphBounds(f, t)
        Renderer.drawText(b, t, f, x, cy + gb.height / 2, color)
    }

    // MARK: Hava paneli

    static func wxPanel(_ s: Design) -> Renderer.Layout {
        let e = wxExtra()
        let bg = Bitmap(W, H)
        let c = bg.ctx
        c.setFillColor(UIColor.black.cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        let blue = col(80, 160, 235), sf = Templates.smallFont(s)
        let soft = col(225, 232, 245)

        // kesikli çizgiler
        c.setStrokeColor(blue.cgColor); c.setLineWidth(2.5); c.setLineDash(phase: 0, lengths: [9, 6])
        let ac = CGPoint(x: CGFloat(CX), y: 206), ar: CGFloat = 140
        c.addArc(center: ac, radius: ar, startAngle: .pi, endAngle: 2 * .pi, clockwise: false); c.strokePath()
        c.move(to: CGPoint(x: 8, y: 214)); c.addLine(to: CGPoint(x: CGFloat(W) - 8, y: 214)); c.strokePath()
        c.move(to: CGPoint(x: 8, y: 334)); c.addLine(to: CGPoint(x: CGFloat(W) - 8, y: 334)); c.strokePath()
        c.setLineDash(phase: 0, lengths: [])
        // yaydaki güneş: gün içindeki konumu (gece ay)
        let sa = CGFloat.pi + e.sunFrac * .pi
        let sp = CGPoint(x: ac.x + cos(sa) * ar, y: ac.y + sin(sa) * ar)
        c.setFillColor(UIColor.black.cgColor); c.fillEllipse(in: CGRect(x: sp.x - 16, y: sp.y - 16, width: 32, height: 32))
        bg.draw(Weather.icon(e.day ? 18 : 1, 30), Int(sp.x) - 15, Int(sp.y) - 15)

        // şehir, doğum/batım, nem, rüzgâr (sabit)
        text(bg, e.city, sf, 20, .white, cx: CGFloat(CX), cy: 92)
        sunHalf(c, 118, 132, 11, rising: true)
        text(bg, e.rise, sf, 19, .white, cx: 118, cy: 166)
        sunHalf(c, 292, 132, 11, rising: false)
        text(bg, e.set, sf, 19, .white, cx: 292, cy: 166)
        drop(c, 34, 128, 24, blue)
        text(bg, "%", sf, 11, .white, cx: 34, cy: 131)
        text(bg, e.hum >= 0 ? "%\(e.hum)" : "--", sf, 18, .white, cx: 34, cy: 166)
        turbine(c, 372, 128, 34, col(120, 190, 245))
        text(bg, e.wdir, sf, 14, .white, cx: 392, cy: 138)
        text(bg, e.wind >= 0 ? "\(e.wind) km/s" : "--", sf, 15, .white, cx: 372, cy: 166)

        // alt: yağış, 4 günlük tahmin, UV (sabit)
        drop(c, 26, 362, 14, blue); drop(c, 40, 362, 14, blue); drop(c, 33, 378, 14, blue)
        text(bg, e.pop >= 0 ? "%\(e.pop)" : "--", sf, 17, .white, cx: 33, cy: 402)
        sunOutline(c, 378, 368, 8, blue)
        text(bg, e.uv >= 0 ? "\(e.uv)" : "-", sf, 17, .white, cx: 378, cy: 402)
        text(bg, "UV", sf, 11, blue, cx: 378, cy: 386)
        let colsX: [CGFloat] = [108, 176, 244, 312]
        for (i, f) in e.fc.enumerated() where f.count == 4 {
            let x = colsX[i]
            text(bg, Renderer.days[max(0, min(6, f[3]))], sf, 19, .white, cx: x, cy: 354)
            bg.draw(Weather.icon(Weather.iconFor(f[0], true), 46), Int(x) - 23, 368)
            let hi = "\(f[1])", lo = "/\(f[2])"
            let fb = Renderer.font(sf, 20), fs = Renderer.font(sf, 15)
            let tw = Renderer.advance(fb, hi) + Renderer.advance(fs, lo)
            let gb = Renderer.glyphBounds(fb, "0")
            Renderer.drawText(bg, hi, fb, x - tw / 2, 432 + gb.height / 2, .white)
            Renderer.drawText(bg, lo, fs, x - tw / 2 + Renderer.advance(fb, hi), 432 + gb.height / 2, soft)
        }
        if e.fc.isEmpty { text(bg, "Tahmin için kadranı gönder", sf, 16, soft, cx: CGFloat(CX), cy: 392) }

        // monogram
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(2.5)
        c.addEllipse(in: CGRect(x: 354, y: 252, width: 44, height: 44)); c.strokePath()
        text(bg, "AK", sf, 18, .white, cx: 376, cy: 274)

        var L = Renderer.Layout(bg: bg)
        // canlı hava
        liveIcon(&L, 58, CX - 29, 104)
        liveTemp(&L, Renderer.digitSet(Renderer.font(sf, 34), .white, .white), right: CX + 20, y: 164, unitFont: Renderer.font(sf, 16), color: .white, unitDY: 2)
        // tarih: üstte "07 ARA", altta gün adı
        if s.date {
            let wf = Renderer.font(sf, 22)
            let monW = Renderer.wordSet(wf, Renderer.months, .white)
            let dd = Renderer.digitSet(Renderer.font(sf, 24), .white, .white)
            let dayW = Renderer.wordSet(wf, Renderer.days, .white)
            let t = Templates.now()
            L.items.append(Renderer.Item(6, dd.imgs, 12, 246, type: DataType.day, align: Align.left, dw: dd.w, dh: dd.h, sample: t.day, pad2: true))
            L.items.append(Renderer.Item(5, monW.imgs, 12 + 2 * dd.w + 4, 246 + (dd.h - monW.h) / 2, type: DataType.month, sample: t.month))
            L.items.append(Renderer.Item(5, dayW.imgs, 12, 246 + dd.h + 4, type: DataType.weekday, sample: t.dow))
        }
        // saat
        let ck = clk(s.font, 92, 236, .white, .white)
        putClock(&L, ck, 274 - ck.dh / 2, x: 228 - (4 * ck.dw + ck.cw) / 2)
        // pil halkası
        if s.battery {
            let size = 54
            L.items.append(Renderer.Item(5, Templates.ring(size, col(80, 210, 110), UIColor(white: 1, alpha: 0.14)), CX - size / 2, H - size - 4, type: Templates.gaugeBattery, sample: 9))
            let nd = Renderer.digitSet(Renderer.font(sf, 15), .white, .white)
            let pct = Renderer.textImage(Renderer.font(sf, 11), "%", .white)
            Templates.pctNumber(&L, nd, pct, CX + 8, H - size / 2 - 4 - nd.h / 2, DataType.battery, 85)
        }
        if s.steps {
            let nd = Renderer.digitSet(Renderer.font(sf, 16), soft, soft)
            L.items.append(Renderer.Item(4, [Renderer.icon(0, 16, blue)], 56, H - 38))
            L.items.append(Renderer.Item(6, nd.imgs, 76, H - 40, type: DataType.steps, align: Align.left, dw: nd.w, dh: nd.h, sample: 6240))
        }
        return L
    }

    // MARK: Çayır

    static func meadowBg(_ e: Extra) -> Bitmap {
        let bg = Bitmap(W, H)
        Weather.scene(bg.ctx, e.code, e.day)
        let c = bg.ctx
        let dark = !e.day
        func g(_ v: [Double]) -> UIColor { dark ? uc([v[0] * 0.35, v[1] * 0.42, v[2] * 0.5]) : uc(v) }
        // arka tepeler
        func hill(_ base: CGFloat, _ amp: CGFloat, _ ph: CGFloat, _ top: [Double], _ bot: [Double]) {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 0, y: CGFloat(H)))
            var x: CGFloat = 0
            while x <= CGFloat(W) { p.addLine(to: CGPoint(x: x, y: base - amp * sin(x / CGFloat(W) * .pi * 1.3 + ph))); x += 6 }
            p.addLine(to: CGPoint(x: CGFloat(W), y: CGFloat(H))); p.closeSubpath()
            c.saveGState(); c.addPath(p); c.clip()
            let y0 = Int(base - amp - 2)
            for y in max(0, y0)..<H {
                let k = Double(y - y0) / Double(H - y0)
                c.setFillColor(g(Themes.lerp(top, bot, k)).cgColor); c.fill(CGRect(x: 0, y: y, width: W, height: 1))
            }
            c.restoreGState()
        }
        hill(300, 18, 0.4, [118, 160, 70], [80, 125, 45])
        hill(330, 14, 2.0, [104, 156, 50], [52, 100, 28])
        hill(372, 10, 1.1, [86, 140, 40], [34, 74, 18])
        // ağaç
        let tx: CGFloat = 338, ty: CGFloat = 318
        c.setFillColor(g([62, 42, 28]).cgColor)
        poly(c, [(tx - 6, ty + 40), (tx - 3, ty - 40), (tx + 3, ty - 40), (tx + 7, ty + 40)], g([62, 42, 28]))
        c.setStrokeColor(g([62, 42, 28]).cgColor); c.setLineWidth(4); c.setLineCap(.round)
        for (dx, dy) in [(-34, -64), (30, -70), (-14, -88), (42, -40), (-44, -36)] as [(CGFloat, CGFloat)] {
            c.move(to: CGPoint(x: tx, y: ty - 20)); c.addLine(to: CGPoint(x: tx + dx * 0.8, y: ty + dy * 0.8)); c.strokePath()
        }
        var seed: UInt64 = 7
        func r() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((seed >> 33) % 10000) / 10000 }
        let leaf: [[Double]] = [[150, 70, 30], [190, 95, 40], [215, 125, 55], [170, 80, 35], [120, 55, 25]]
        for _ in 0..<70 {
            let a = r() * 2 * .pi, d = sqrt(r())
            let x = tx + cos(a) * d * 62, y = ty - 72 + sin(a) * d * 40
            let rr = 9 + r() * 9
            c.setFillColor(g(leaf[Int(r() * 4.99)]).cgColor)
            c.fillEllipse(in: CGRect(x: x - rr, y: y - rr, width: rr * 2, height: rr * 2))
        }
        // ağacın gölgesi
        c.setFillColor(UIColor(white: 0, alpha: 0.18).cgColor)
        c.fillEllipse(in: CGRect(x: tx - 50, y: ty + 34, width: 100, height: 14))
        return bg
    }

    static func wxMeadow(_ s: Design) -> Renderer.Layout {
        let e = wxExtra()
        let bg = meadowBg(e)
        let c = bg.ctx
        let sf = Templates.smallFont(s)
        // üst okunabilirlik gölgesi
        for y in 0..<250 {
            c.setFillColor(UIColor(white: 0, alpha: 0.22 * (1 - CGFloat(y) / 250)).cgColor); c.fill(CGRect(x: 0, y: y, width: W, height: 1))
        }
        // dört kutu: UV, yağış, ay evresi, en düşük/en yüksek (sabit)
        let ty: CGFloat = 268, th: CGFloat = 84
        let boxes: [CGRect] = [CGRect(x: 10, y: ty, width: 66, height: th), CGRect(x: 82, y: ty, width: 66, height: th),
                               CGRect(x: 154, y: ty, width: 112, height: th), CGRect(x: 272, y: ty, width: 128, height: th)]
        for b in boxes {
            c.setFillColor(UIColor(white: 0.1, alpha: 0.38).cgColor)
            c.addPath(UIBezierPath(roundedRect: b, cornerRadius: 14).cgPath); c.fillPath()
        }
        let lab = UIColor(white: 1, alpha: 0.85)
        text(bg, "UV", sf, 15, lab, cx: boxes[0].midX, cy: ty + 16)
        text(bg, "endeks", sf, 9, lab, cx: boxes[0].midX, cy: ty + 30)
        text(bg, e.uv >= 0 ? "\(e.uv)" : "-", sf, 34, .white, cx: boxes[0].midX, cy: ty + 60)
        bg.draw(Weather.icon(14, 28), Int(boxes[1].midX) - 14, Int(ty) + 4)
        text(bg, "%", sf, 13, lab, cx: boxes[1].midX, cy: ty + 38)
        text(bg, e.pop >= 0 ? "\(e.pop)" : "-", sf, e.pop >= 100 ? 26 : 34, .white, cx: boxes[1].midX, cy: ty + 62)
        let mp = moonPhase()
        text(bg, "AY EVRESİ", sf, 14, lab, cx: boxes[2].midX, cy: ty + 14)
        text(bg, moonName(mp), sf, 10, lab, cx: boxes[2].midX, cy: ty + 29)
        bg.draw(moonDisk(36, mp), Int(boxes[2].midX) - 18, Int(ty) + 40)
        let lx = boxes[3].minX + 32, hx = boxes[3].maxX - 32
        text(bg, "EN DÜŞÜK", sf, 10, lab, cx: lx, cy: ty + 14)
        text(bg, "EN YÜKSEK", sf, 10, lab, cx: hx, cy: ty + 14)
        text(bg, "°C", sf, 11, lab, cx: lx, cy: ty + 28)
        text(bg, "°C", sf, 11, lab, cx: hx, cy: ty + 28)
        text(bg, e.hasLoHi ? "\(e.lo)" : "-", sf, 30, .white, cx: lx, cy: ty + 60)
        text(bg, e.hasLoHi ? "\(e.hi)" : "-", sf, 30, .white, cx: hx, cy: ty + 60)
        // üç halka
        let circ: [(CGFloat, CGFloat)] = [(88, 408), (CGFloat(CX), 452), (322, 408)]
        for (x, y) in circ {
            c.setFillColor(UIColor(white: 0.05, alpha: 0.28).cgColor); c.fillEllipse(in: CGRect(x: x - 46, y: y - 46, width: 92, height: 92))
            c.setStrokeColor(col(250, 248, 235).cgColor); c.setLineWidth(4)
            c.addEllipse(in: CGRect(x: x - 46, y: y - 46, width: 92, height: 92)); c.strokePath()
        }
        // orta halka: sıradaki gün doğumu/batımı (sabit)
        sunHalf(c, circ[1].0, circ[1].1 - 10, 9, rising: !e.nextIsSet)
        text(bg, e.nextTime, sf, 20, .white, cx: circ[1].0, cy: circ[1].1 + 18)

        var L = Renderer.Layout(bg: bg)
        // canlı: durum, simge + sıcaklık, tarih, saat
        liveWords(&L, s, 24, cx: CX, y: 8)
        liveIcon(&L, 50, CX - 78, 40)
        liveTemp(&L, Renderer.digitSet(Renderer.font(sf, 44), .white, .white), right: CX + 34, y: 42, unitFont: Renderer.font(sf, 22), color: .white, unitDY: 2)
        date(&L, s, 100, .white, size: 22)
        let ck = clk(s.font, 112, W - 60, .white, col(235, 240, 250), glow: UIColor(white: 0, alpha: 0.45))
        putClock(&L, ck, 134)
        // sol halka pil, sağ halka adım (canlı)
        if s.battery {
            L.items.append(Renderer.Item(4, [Renderer.icon(2, 24, .white)], Int(circ[0].0) - 12, Int(circ[0].1) - 30))
            let nd = Renderer.digitSet(Renderer.font(sf, 22), .white, .white)
            let pct = Renderer.textImage(Renderer.font(sf, 14), "%", .white)
            Templates.pctNumber(&L, nd, pct, Int(circ[0].0) + nd.w + nd.w / 2 - 4, Int(circ[0].1) - 2, DataType.battery, 85)
        }
        if s.steps {
            let nd = Renderer.digitSet(Renderer.font(sf, 22), .white, .white)
            L.items.append(Renderer.Item(6, nd.imgs, Int(circ[2].0), Int(circ[2].1) - 22, type: DataType.steps, align: Align.center, dw: nd.w, dh: nd.h, sample: 6588))
            let st = Renderer.textImage(Renderer.font(sf, 15), "Adım", UIColor(white: 1, alpha: 0.85))
            L.items.append(Renderer.Item(4, [st], Int(circ[2].0) - st.w / 2, Int(circ[2].1) + 8))
        }
        return L
    }

    // MARK: Dişli hava (endüstriyel çerçeve, gün halkası, kapsüller)

    static func metal(_ c: CGContext, _ r: CGRect, _ radius: CGFloat, _ top: [Double], _ bot: [Double]) {
        c.saveGState(); c.addPath(UIBezierPath(roundedRect: r, cornerRadius: radius).cgPath); c.clip()
        for y in Int(r.minY)..<Int(ceil(r.maxY)) {
            let k = Double(CGFloat(y) - r.minY) / Double(max(1, r.height))
            let m = 1 - abs(k - 0.35) * 1.2
            c.setFillColor(uc(Themes.lerp(bot, top, max(0, min(1, m)))).cgColor); c.fill(CGRect(x: r.minX, y: CGFloat(y), width: r.width, height: 1))
        }
        c.restoreGState()
    }

    static func wxGear(_ s: Design) -> Renderer.Layout {
        let bg = rows([34, 34, 38], [22, 22, 26])
        let c = bg.ctx
        let orange = col(255, 140, 30), sf = Templates.smallFont(s)
        // dış çerçeve ve dişler
        let frame = CGRect(x: 4, y: 4, width: W - 8, height: H - 8)
        c.setStrokeColor(col(120, 122, 128).cgColor); c.setLineWidth(10)
        c.addPath(UIBezierPath(roundedRect: frame.insetBy(dx: 5, dy: 5), cornerRadius: 70).cgPath); c.strokePath()
        c.setStrokeColor(col(70, 72, 78).cgColor); c.setLineWidth(3)
        c.addPath(UIBezierPath(roundedRect: frame.insetBy(dx: 14, dy: 14), cornerRadius: 62).cgPath); c.strokePath()
        for i in 0..<12 {
            let x = 60 + CGFloat(i) * 26
            metal(c, CGRect(x: x, y: 6, width: 12, height: 22), 2, [200, 202, 208], [110, 112, 118])
            metal(c, CGRect(x: x, y: CGFloat(H) - 28, width: 12, height: 22), 2, [200, 202, 208], [110, 112, 118])
        }
        for i in 0..<14 {
            let y = 74 + CGFloat(i) * 26
            metal(c, CGRect(x: 6, y: y, width: 22, height: 12), 2, [200, 202, 208], [110, 112, 118])
            metal(c, CGRect(x: CGFloat(W) - 28, y: y, width: 22, height: 12), 2, [200, 202, 208], [110, 112, 118])
        }
        // kadranın arkasındaki büyük dişli
        let dc = CGPoint(x: 140, y: CGFloat(CY))
        let gp = CGMutablePath()
        let n = 30 * 4
        for k in 0..<n {
            let a = CGFloat(k) / CGFloat(n) * 2 * .pi
            let rr: CGFloat = (k % 4 == 0 || k % 4 == 1) ? 150 : 138
            let p = CGPoint(x: dc.x + cos(a) * rr, y: dc.y + sin(a) * rr)
            if k == 0 { gp.move(to: p) } else { gp.addLine(to: p) }
        }
        gp.closeSubpath()
        c.addPath(gp); c.setFillColor(col(56, 57, 62).cgColor); c.fillPath()
        c.setFillColor(col(44, 45, 50).cgColor); c.fillEllipse(in: CGRect(x: dc.x - 128, y: dc.y - 128, width: 256, height: 256))

        // sağdaki kapsüller
        let rx: CGFloat = 196, rw: CGFloat = CGFloat(W) - 36 - rx
        let stepR = CGRect(x: rx, y: 150, width: rw, height: 52), clockR = CGRect(x: rx - 14, y: 206, width: rw + 14, height: 90)
        let kcalR = CGRect(x: rx, y: 300, width: rw, height: 52)
        for r in [stepR, kcalR] {
            metal(c, r, 26, [210, 212, 218], [120, 122, 130])
            c.setFillColor(col(30, 30, 34).cgColor)
            c.addPath(UIBezierPath(roundedRect: r.insetBy(dx: 4, dy: 4), cornerRadius: 22).cgPath); c.fillPath()
        }
        metal(c, clockR, 45, [245, 246, 248], [165, 168, 176])
        c.setStrokeColor(orange.cgColor); c.setLineWidth(3)
        c.addPath(UIBezierPath(roundedRect: clockR.insetBy(dx: 2, dy: 2), cornerRadius: 43).cgPath); c.strokePath()
        text(bg, "ADIM", sf, 13, col(200, 200, 205), cx: stepR.maxX - 34, cy: stepR.midY + 6)
        text(bg, "KCAL", sf, 13, col(200, 200, 205), cx: kcalR.maxX - 34, cy: kcalR.midY + 6)

        // turuncu sekmeler (tarih ve pil)
        let topTab = CGRect(x: dc.x - 46, y: dc.y - 132, width: 92, height: 40), botTab = CGRect(x: dc.x - 52, y: dc.y + 92, width: 104, height: 40)
        for t in [topTab, botTab] {
            c.setFillColor(orange.cgColor); c.addPath(UIBezierPath(roundedRect: t, cornerRadius: 18).cgPath); c.fillPath()
        }
        // gün halkası
        let ringR: CGFloat = 106
        c.setFillColor(col(16, 16, 18).cgColor); c.fillEllipse(in: CGRect(x: dc.x - ringR, y: dc.y - ringR, width: ringR * 2, height: ringR * 2))
        c.setStrokeColor(col(90, 92, 98).cgColor); c.setLineWidth(3)
        c.addEllipse(in: CGRect(x: dc.x - ringR, y: dc.y - ringR, width: ringR * 2, height: ringR * 2)); c.strokePath()
        c.setFillColor(col(36, 37, 42).cgColor); c.fillEllipse(in: CGRect(x: dc.x - 60, y: dc.y - 60, width: 120, height: 120))
        c.setStrokeColor(col(110, 112, 120).cgColor); c.setLineWidth(2)
        c.addEllipse(in: CGRect(x: dc.x - 60, y: dc.y - 60, width: 120, height: 120)); c.strokePath()
        func dayPos(_ i: Int) -> CGPoint {
            let a = -CGFloat.pi / 2 + CGFloat(i) * 2 * .pi / 7 - 0.45
            return CGPoint(x: dc.x + cos(a) * 83, y: dc.y + sin(a) * 83)
        }
        for i in 0..<7 { let p = dayPos(i); text(bg, Renderer.days[i], 1, 17, col(225, 225, 230), cx: p.x, cy: p.y) }

        var L = Renderer.Layout(bg: bg)
        // bugünün adı turuncu (canlı)
        let box = 224, ox = Int(dc.x) - box / 2, oy = Int(dc.y) - box / 2
        let dayImgs = (0..<7).map { i -> Bitmap in
            let b = Bitmap(box, box)
            let p = dayPos(i)
            text(b, Renderer.days[i], 1, 19, orange, cx: p.x - CGFloat(ox), cy: p.y - CGFloat(oy))
            return b
        }
        L.items.append(Renderer.Item(5, dayImgs, ox, oy, type: DataType.weekday, sample: Templates.now().dow))
        // ortada canlı hava
        liveIcon(&L, 50, Int(dc.x) - 25, Int(dc.y) - 50)
        liveTemp(&L, Renderer.digitSet(Renderer.font(sf, 28), .white, .white), right: Int(dc.x) + 14, y: Int(dc.y) + 4, unitFont: Renderer.font(sf, 15), color: .white, unitDY: 2)
        // tarih (gün) ve pil sekmeleri
        let dark = col(30, 24, 18)
        let dd = Renderer.digitSet(Renderer.font(1, 24), dark, dark)
        L.items.append(Renderer.Item(6, dd.imgs, Int(topTab.midX), Int(topTab.midY) - dd.h / 2, type: DataType.day, align: Align.center, dw: dd.w, dh: dd.h, sample: Templates.now().day))
        let bd = Renderer.digitSet(Renderer.font(1, 22), dark, dark)
        let pct = Renderer.textImage(Renderer.font(1, 16), "%", dark)
        Templates.pctNumber(&L, bd, pct, Int(botTab.midX) + bd.w / 2 + 6, Int(botTab.midY) - bd.h / 2, DataType.battery, 85)
        // adım ve kalori (canlı)
        let nd = Renderer.digitSet(Renderer.font(1, 26), .white, .white)
        L.items.append(Renderer.Item(4, [Renderer.icon(0, 22, orange)], Int(stepR.minX) + 16, Int(stepR.midY) - 11))
        L.items.append(Renderer.Item(6, nd.imgs, Int(stepR.minX) + 44, Int(stepR.midY) - nd.h / 2, type: DataType.steps, align: Align.left, dw: nd.w, dh: nd.h, sample: 6240))
        L.items.append(Renderer.Item(4, [Renderer.icon(3, 22, orange)], Int(kcalR.minX) + 16, Int(kcalR.midY) - 11))
        L.items.append(Renderer.Item(6, nd.imgs, Int(kcalR.minX) + 44, Int(kcalR.midY) - nd.h / 2, type: DataType.kcal, align: Align.left, dw: nd.w, dh: nd.h, sample: 245))
        // saat (koyu rakamlar)
        let ck = clk(s.font, 66, Int(clockR.width) - 36, col(28, 28, 32), col(60, 60, 66))
        putClock(&L, ck, Int(clockR.midY) - ck.dh / 2, x: Int(clockR.midX) - (4 * ck.dw + ck.cw) / 2 + 4)
        // bağlantı simgesi üst çerçevenin içinde
        if s.showLink { L.items.append(Renderer.Item(5, Renderer.linkIcons(16), Int(stepR.midX) - 20, 100, type: Renderer.typeLink, sample: 1)) }
        return L
    }

    // MARK: Renkli tahmin (renkli saat, tahmin paneli, ses dalgası)

    static func wxColor(_ s: Design) -> Renderer.Layout {
        let e = wxExtra()
        let bg = rows([6, 6, 10], [0, 0, 0])
        let c = bg.ctx
        let sf = Templates.smallFont(s)
        // tahmin paneli
        let panel = CGRect(x: 18, y: 196, width: W - 36, height: 166)
        c.setFillColor(col(28, 28, 34).cgColor); c.addPath(UIBezierPath(roundedRect: panel, cornerRadius: 26).cgPath); c.fillPath()
        c.setStrokeColor(UIColor(white: 1, alpha: 0.08).cgColor); c.setLineWidth(1.5)
        c.addPath(UIBezierPath(roundedRect: panel, cornerRadius: 26).cgPath); c.strokePath()
        c.setStrokeColor(UIColor(white: 1, alpha: 0.12).cgColor); c.setLineWidth(1)
        c.move(to: CGPoint(x: panel.minX + 20, y: panel.minY + 62)); c.addLine(to: CGPoint(x: panel.maxX - 20, y: panel.minY + 62)); c.strokePath()
        let colW = panel.width / 4
        for (i, f) in e.fc.enumerated() where f.count == 4 {
            let x = panel.minX + colW * (CGFloat(i) + 0.5)
            text(bg, Renderer.days[max(0, min(6, f[3]))], sf, 17, col(200, 200, 210), cx: x, cy: panel.minY + 80)
            bg.draw(Weather.icon(Weather.iconFor(f[0], true), 38), Int(x) - 19, Int(panel.minY) + 94)
            text(bg, "\(f[1])°", sf, 18, .white, cx: x, cy: panel.minY + 146)
            if i < 3 {
                c.setStrokeColor(UIColor(white: 1, alpha: 0.08).cgColor)
                c.move(to: CGPoint(x: panel.minX + colW * CGFloat(i + 1), y: panel.minY + 74)); c.addLine(to: CGPoint(x: panel.minX + colW * CGFloat(i + 1), y: panel.maxY - 12)); c.strokePath()
            }
        }
        if e.fc.isEmpty { text(bg, "Tahmin için kadranı gönder", sf, 15, col(200, 200, 210), cx: panel.midX, cy: panel.minY + 112) }
        // ses dalgası ve renkli küre
        let wy: CGFloat = 448
        let orb = CGRect(x: 40, y: wy - 30, width: 60, height: 60)
        c.saveGState(); c.addEllipse(in: orb); c.clip()
        Renderer.linear(c, [col(255, 70, 140), col(140, 80, 255), col(40, 200, 255)], [0, 0.5, 1], CGPoint(x: orb.minX, y: orb.minY), CGPoint(x: orb.maxX, y: orb.maxY))
        c.restoreGState()
        c.setFillColor(UIColor(white: 1, alpha: 0.85).cgColor); c.fillEllipse(in: orb.insetBy(dx: 22, dy: 22))
        c.setStrokeColor(UIColor(white: 1, alpha: 0.1).cgColor); c.setLineWidth(1)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: 26, y: wy - 44, width: CGFloat(W) - 52, height: 88), cornerRadius: 44).cgPath); c.strokePath()
        var seed: UInt64 = 5
        func r() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((seed >> 33) % 10000) / 10000 }
        var x: CGFloat = 120
        c.setLineCap(.round); c.setLineWidth(4)
        while x < CGFloat(W) - 48 {
            let k = (x - 120) / (CGFloat(W) - 168)
            let env = sin(k * .pi) * 0.8 + 0.2
            let h = (8 + r() * 40) * env
            let colr = Themes.lerp([255, 90, 160], [90, 160, 255], Double(k))
            c.setStrokeColor(uc(colr).cgColor)
            c.move(to: CGPoint(x: x, y: wy - h / 2)); c.addLine(to: CGPoint(x: x, y: wy + h / 2)); c.strokePath()
            x += 8
        }

        var L = Renderer.Layout(bg: bg)
        // tarih
        date(&L, s, 26, .white, size: 28)
        // renkli saat: saat turuncu-sarı, dakika pembe-mavi
        let a = clk(s.font, 104, W - 110, col(255, 200, 60), col(255, 110, 40))
        let b = clk(s.font, 104, W - 110, col(255, 110, 190), col(110, 140, 255))
        let ck = Templates.Clock(hd: a.hd, md: b.md, colon: a.colon, dw: a.dw, dh: a.dh, cw: a.cw)
        let cw = 4 * ck.dw + ck.cw
        let cx0 = (W - cw) / 2 - 22
        putClock(&L, ck, 70, x: cx0)
        // nabız
        if s.heart {
            L.items.append(Renderer.Item(4, [Renderer.icon(1, 24, col(255, 80, 130))], cx0 + cw + 6, 82))
            let nd = Renderer.digitSet(Renderer.font(sf, 20), .white, .white)
            L.items.append(Renderer.Item(6, nd.imgs, cx0 + cw + 6, 70 + ck.dh - nd.h - 6, type: DataType.heart, align: Align.left, dw: nd.w, dh: nd.h, sample: 72))
        }
        // panelin üstünde canlı hava
        liveIcon(&L, 44, Int(panel.midX) - 70, Int(panel.minY) + 9)
        liveTemp(&L, Renderer.digitSet(Renderer.font(sf, 32), .white, .white), right: Int(panel.midX) + 34, y: Int(panel.minY) + 12, unitFont: Renderer.font(sf, 18), color: .white, unitDY: 2)
        var t = s; t.heart = false
        battery(&L, t, CX - 46, 370)
        return L
    }
}

extension Bitmap {
    func draw(_ b: Bitmap, _ x: Int, _ y: Int) { draw(b, CGFloat(x), CGFloat(y)) }
}
