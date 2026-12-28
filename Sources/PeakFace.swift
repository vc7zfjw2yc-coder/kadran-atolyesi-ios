import UIKit

/// Dağ: Ali'nin gönderdiği fotoğraftaki düzen. Sağ üstte gün ve büyük saat, altta gece dağı; solda pil,
/// saatin altında semt, derece ve havanın güncellendiği saat. Design: Ali Kıyak
enum PeakFace {
    static let name = "Gece dağı"
    static func layout(_ s: Design) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, bg = Bitmap(W, H), c = bg.ctx, t = Templates.now(), ud = UserDefaults.standard
        c.setFillColor(UIColor.black.cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        // kendi fotoğrafı seçilince dağ çizilmez
        if FaceLook.now?.look.bg != FaceLook.photo, let u = Bundle.main.url(forResource: "dag_bg", withExtension: "png"), let im = UIImage(contentsOfFile: u.path)?.cgImage {
            bg.draw(im, CGRect(x: 0, y: 0, width: W, height: H))
        }
        var L = Renderer.Layout(bg: bg)
        let ink = Draw.rgb(236, 236, 241), R = 378
        let f = FaceLook.sys(ofSize: 23, weight: .semibold), d = Draw.Digits(f, ink), sp = Renderer.advance(f, " ")

        // büyük saat
        let big = Draw.Digits(FaceLook.sys(ofSize: 104, weight: .regular), ink), colon = 30, yb = 156, cap = CGFloat(big.up - 4), x0 = R + 4 - 4 * big.w - colon
        L.items.append(big.item(x0, yb, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(big.item(x0 + 2 * big.w + colon, yb, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.2, 0.72] as [CGFloat] { Draw.dot(c, CGFloat(x0 + 2 * big.w) + CGFloat(colon) / 2, CGFloat(yb) - cap * q, 6.4, 6.4, ink) }

        // pil: solda, günün hizasında
        let py = 62, bx: CGFloat = 36, by = CGFloat(py) - 16
        c.setStrokeColor(ink.cgColor); c.setLineWidth(2)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: bx, y: by, width: 30, height: 15), cornerRadius: 4.5).cgPath); c.strokePath()
        Draw.fill(c, UIBezierPath(roundedRect: CGRect(x: bx + 32.4, y: by + 4.5, width: 2.6, height: 6), cornerRadius: 1.2), ink)
        L.items.append(Renderer.Item(5, (0...10).map { (i: Int) -> Bitmap in
            let q = Bitmap(24, 9)
            if i > 0 { Draw.fill(q.ctx, UIBezierPath(roundedRect: CGRect(x: 0.6, y: 0.5, width: max(3, 2.28 * CGFloat(i)), height: 8), cornerRadius: 2), ink) }
            return q
        }, 39, py - 13, type: Templates.gaugeBattery, sample: 8))
        Renderer.drawText(bg, "%", f, 77, CGFloat(py), ink)
        L.items.append(d.item(77 + Int(ceil(Renderer.advance(f, "%"))), py, DataType.battery, Align.left, 82))

        // gün
        let df = FaceLook.sys(ofSize: 26, weight: .semibold), dd = Draw.Digits(df, ink), n = t.day > 9 ? 2 : 1, wd = Draw.words(Renderer.days, df, ink, align: 1)
        L.items.append(dd.item(R - n * dd.w, py, DataType.day, Align.left, t.day))
        L.items.append(Renderer.Item(5, wd.imgs, R - n * dd.w - Int(Renderer.advance(df, " ")) - wd.w + 2, py - wd.up, type: DataType.weekday, sample: t.dow))

        // semt ve derece
        let now = ud.object(forKey: "cTemp") as? Int ?? 21, yw = 192
        let deg = R - Int(ceil(Renderer.advance(f, "°")))
        let tp = d.item(deg, yw, Weather.typeTemp, Align.right, now)
        tp.tag = "sabit_hava"; L.items.append(tp)
        Renderer.drawText(bg, "°", f, CGFloat(deg), CGFloat(yw), ink)
        let end = CGFloat(deg - String(now).count * d.w) - sp, list = LiveText.cities
        func small(_ names: [String]) -> UIFont {
            var z: CGFloat = 23
            while z > 12, (names.map { Renderer.advance(FaceLook.sys(ofSize: z, weight: .semibold), $0) }.max() ?? 0) > end - 30 { z -= 0.5 }
            return FaceLook.sys(ofSize: z, weight: .semibold)
        }
        if LiveText.on, !list.isEmpty {
            let w = Draw.words(list, small(list), ink, align: 1)
            L.items.append(Renderer.Item(6, (0..<10).map { w.imgs[$0 < list.count ? $0 : 0] }, Int(end) - w.w + 2, yw - w.up, type: LiveText.typeCity, align: Align.left, dw: w.w, dh: w.h, sample: LiveText.index(list)))
        } else {
            let one = ud.string(forKey: "xCity") ?? "", g = small([one])
            Renderer.drawText(bg, one, g, end - Renderer.advance(g, one), CGFloat(yw), ink)
        }

        // havanın güncellendiği saat
        if let at = ud.object(forKey: "xAt") as? Date {
            let ws = AIFace.stamp(f, ink), ux = R + 2 - ws.w, uy = 222 - Int(f.capHeight / 2)
            Gallery.symAny(bg, ["arrow.clockwise"], 19, ink, cx: CGFloat(ux - 14), cy: CGFloat(uy))
            for p in ws.parts {
                let it = Renderer.Item(5, p.imgs, ux + p.dx, uy - ws.h / 2, type: Weather.typeIcon, sample: WxStamp.slotAt(at, WxStamp.layoutStart))
                it.tag = "havakisa"; L.items.append(it)
            }
        }
        return L
    }
}

/// Saatlik yağmur: Ali'nin gönderdiği fotoğraftaki düzen. Solda rüzgâr, sağda büyük saat, semt ve yağmur ihtimali, beş saatlik tahmin,
/// altta derece, havanın güncellendiği saat ve pil. Tahmin çizilidir, 3 saatte bir kadranla yenilenir (SkyAuto.hoursOld). Design: Ali Kıyak
enum RainModular {
    static let name = "Saatlik yağmur"
    private static let tr = Locale(identifier: "tr_TR")

    private static func icon(_ code: Int, _ day: Bool) -> (String, Bool) {
        switch code {
        case 0: return (day ? "sun.max.fill" : "moon.stars.fill", false)
        case 1, 2: return (day ? "cloud.sun.fill" : "cloud.moon.fill", false)
        case 3: return ("cloud.fill", false)
        case 45, 48: return ("cloud.fog.fill", false)
        case 51...57: return ("cloud.drizzle.fill", true)
        case 61...67, 80...82: return ("cloud.rain.fill", true)
        case 71...77, 85, 86: return ("cloud.snow.fill", true)
        default: return ("cloud.bolt.rain.fill", true)
        }
    }
    private static func symbol(_ b: Bitmap, _ n: String, _ cols: [UIColor], _ size: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        let conf = UIImage.SymbolConfiguration(pointSize: size, weight: .medium).applying(UIImage.SymbolConfiguration(paletteColors: cols))
        guard let im = UIImage(systemName: n, withConfiguration: conf) else { return }
        b.withUIKit { im.draw(in: CGRect(x: x - im.size.width / 2, y: y - im.size.height / 2, width: im.size.width, height: im.size.height)) }
    }

    static func layout(_ s: Design) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, t = Templates.now(), ud = UserDefaults.standard
        let bg: Bitmap = FaceLook.ground() ?? {
            let b = Bitmap(W, H)
            b.ctx.setFillColor(Draw.rgb(42, 42, 43).cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
            return b
        }()
        let c = bg.ctx, ink = Draw.rgb(222, 231, 246), own = FaceLook.now?.look.bg == nil
        let blue = own ? Draw.rgb(125, 163, 218) : Draw.rgb(160, 200, 255), soft = own ? Draw.rgb(188, 197, 212) : Draw.rgb(214, 222, 236)
        var L = Renderer.Layout(bg: bg)
        func mid(_ x: String, _ f: UIFont, _ cx: CGFloat, _ base: CGFloat, _ col: UIColor) { Renderer.drawText(bg, x, f, cx - Renderer.advance(f, x) / 2, base, col) }

        // rüzgâr
        mid(ud.string(forKey: "xWdir") ?? "K", FaceLook.sys(ofSize: 19, weight: .medium), 72, 96, blue)
        mid(ud.object(forKey: "xWind") == nil ? "--" : "\(ud.integer(forKey: "xWind"))", FaceLook.sys(ofSize: 33, weight: .semibold), 72, 126, ink)
        mid("KM/S", FaceLook.sys(ofSize: 18, weight: .semibold), 72, 147, ink)

        // büyük saat
        let big = Draw.Digits(FaceLook.sys(ofSize: 96, weight: .regular), ink), colon = 28, yb = 164, cap = CGFloat(big.up - 4), x0 = 386 - 4 * big.w - colon
        L.items.append(big.item(x0, yb, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(big.item(x0 + 2 * big.w + colon, yb, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.2, 0.72] as [CGFloat] { Draw.dot(c, CGFloat(x0 + 2 * big.w) + CGFloat(colon) / 2, CGFloat(yb) - cap * q, 6, 6, ink) }

        // saatlik veriler
        let codes = ud.array(forKey: "hCodes") as? [Int] ?? [], days = ud.array(forKey: "hDay") as? [Int] ?? [], pops = ud.array(forKey: "hPop") as? [Int] ?? []
        let start = ud.integer(forKey: "hStart")
        var off = (Calendar.current.component(.hour, from: Date()) - start + 24) % 24
        if off > 11 { off = 0 }
        func pop(_ i: Int) -> String { i < pops.count ? "%\(pops[i])" : "%--" }

        // semt ve şu anki yağmur ihtimali
        Gallery.symAny(bg, ["location.fill"], 19, blue, cx: 38, cy: 204)
        let snow: Bool = off < codes.count && [71, 73, 75, 77, 85, 86].contains(codes[off])
        let city = (ud.string(forKey: "xCity") ?? "").uppercased(with: tr), parts = [city.isEmpty ? "" : city + " ", pop(off) + " ", snow ? "KAR" : "YAĞMUR"]
        var z: CGFloat = 25
        while z > 14, parts.reduce(CGFloat(0), { $0 + Renderer.advance(FaceLook.sys(ofSize: z, weight: .semibold), $1) }) > 328 { z -= 0.5 }
        let hf = FaceLook.sys(ofSize: z, weight: .semibold)
        var hx: CGFloat = 54
        for (i, x) in parts.enumerated() { Renderer.drawText(bg, x, hf, hx, 212, i == 1 ? blue : ink); hx += Renderer.advance(hf, x) }

        // beş sütun
        c.setFillColor(UIColor(white: 1, alpha: 0.2).cgColor)
        for i in 0..<6 { c.fill(CGRect(x: 25 + i * 72, y: 225, width: 1, height: 109)) }
        let sf = FaceLook.sys(ofSize: 18, weight: .medium)
        for n in 0..<5 {
            let i = off + n, x = CGFloat(61 + 72 * n)
            mid(pop(i), sf, x, 242, soft)
            if i < codes.count {
                let k = icon(codes[i], i < days.count ? days[i] == 1 : WeatherFetcher.dayNow)
                symbol(bg, k.0, [ink, k.1 ? blue : ink], 29, x, 281)
            }
            mid(String(format: "%02d:00", (start + i) % 24), sf, x, 328, soft)
        }

        // derece: en düşük ile en yüksek arasında nokta
        let y: CGFloat = 404, temp = ud.object(forKey: "cTemp") as? Int ?? 21, lo = ud.object(forKey: "dLo") as? Int, hi = ud.object(forKey: "dHi") as? Int
        c.setLineCap(.round); c.setStrokeColor(ink.cgColor); c.setLineWidth(7.5)
        let a0 = CGFloat.pi * 140 / 180, a1 = CGFloat.pi * 400 / 180
        func arc(_ from: CGFloat, _ to: CGFloat) { c.addArc(center: CGPoint(x: 72, y: y), radius: 41.25, startAngle: from, endAngle: to, clockwise: false); c.strokePath() }
        if let lo = lo, let hi = hi, hi > lo {
            let q = a0 + (a1 - a0) * CGFloat(min(1, max(0, Double(temp - lo) / Double(hi - lo)))), gap: CGFloat = 0.27
            if q - gap > a0 { arc(a0, q - gap) }
            if q + gap < a1 { arc(q + gap, a1) }
            Draw.dot(c, 72 + 41.25 * cos(q), y + 41.25 * sin(q), 4.6, 4.6, ink)
        } else { arc(a0, a1) }
        let mf = FaceLook.sys(ofSize: 17, weight: .semibold)
        if let lo = lo, let hi = hi { mid("\(lo)", mf, 56, y + 43, ink); mid("\(hi)", mf, 89, y + 43, ink) }
        let nf = FaceLook.sys(ofSize: 31, weight: .medium), nd = Draw.Digits(nf, blue), dw = Renderer.advance(nf, "°")
        let tx = 72 + (String(temp).count * nd.w + Int(dw)) / 2 - Int(dw)
        let tp = nd.item(tx, Int(y) + 11, Weather.typeTemp, Align.right, temp)
        tp.tag = "sabit_hava"; L.items.append(tp)
        Renderer.drawText(bg, "°", nf, CGFloat(tx), y + 11, blue)

        // havanın güncellendiği saat
        c.setLineCap(.butt); c.setLineWidth(2.2)
        for i in 0..<24 {
            let a = CGFloat(i) * .pi / 12
            c.setStrokeColor((i % 2 == 0 ? ink : ink.withAlphaComponent(0.45)).cgColor)
            c.move(to: CGPoint(x: 205 + cos(a) * 37, y: y + sin(a) * 37)); c.addLine(to: CGPoint(x: 205 + cos(a) * 45, y: y + sin(a) * 45)); c.strokePath()
        }
        mid("HAVA", FaceLook.sys(ofSize: 14.5, weight: .semibold), 205, y - 6, ink)
        if let at = ud.object(forKey: "xAt") as? Date {
            let uf = FaceLook.sys(ofSize: 21, weight: .medium), ws = AIFace.stamp(uf, blue)
            for p in ws.parts {
                let it = Renderer.Item(5, p.imgs, 205 - ws.w / 2 + p.dx, Int(y + 17 - uf.capHeight / 2) - ws.h / 2, type: Weather.typeIcon, sample: WxStamp.slotAt(at, WxStamp.layoutStart))
                it.tag = "havakisa"; L.items.append(it)
            }
        }

        // pil
        let ring = Renderer.Item(5, Gallery.fullRingFrames(92, 7.5, ink, ink.withAlphaComponent(0.2)), 292, Int(y) - 46, type: Templates.gaugeBattery, sample: 8)
        ring.tag = "sabit_halka"; L.items.append(ring)
        L.items.append(nd.item(338, Int(y) + 11, DataType.battery, Align.center, 82))
        return L
    }
}
