import UIKit

/// Yeni kadranların ortak çizim parçaları
enum Draw {
    static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor { UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: 1) }
    /// Yazı, x'e ortalı
    static func text(_ b: Bitmap, _ t: String, _ f: UIFont, _ x: CGFloat, _ base: CGFloat, _ c: UIColor) {
        Renderer.drawText(b, t, f, x - Renderer.advance(f, t) / 2, base, c)
    }
    struct Digits {
        let imgs: [Bitmap], w: Int, h: Int, up: Int   // up: yazı çizgisinin resmin üstünden uzaklığı
        init(_ f: UIFont, _ c: UIColor) {
            let d = CreamFace.digits(f, f.capHeight, c)
            imgs = d.imgs; w = d.w; h = d.h; up = Int(ceil(f.capHeight)) + 4
        }
        func item(_ x: Int, _ base: Int, _ type: Int, _ align: Int, _ sample: Int, pad2: Bool = false) -> Renderer.Item {
            Renderer.Item(6, imgs, x, base - up, type: type, align: align, dw: w, dh: h, sample: sample, pad2: pad2)
        }
    }
    /// Sözcükler aynı genişlikte; align: -1 sola, 0 ortalı, 1 sağa dayalı. Yazı çizgisi üstten `up` aşağıda
    static func words(_ list: [String], _ f: UIFont, _ c: UIColor, align: Int) -> (imgs: [Bitmap], w: Int, h: Int, up: Int) {
        let w = Int(ceil(list.map { Renderer.advance(f, $0) }.max() ?? 10)) + 4, up = Int(ceil(f.capHeight)) + 9, h = up + 10
        return (list.map { (t: String) -> Bitmap in
            let b = Bitmap(w, h), a = Renderer.advance(f, t)
            Renderer.drawText(b, t, f, align < 0 ? 2 : align > 0 ? CGFloat(w) - 2 - a : (CGFloat(w) - a) / 2, CGFloat(up), c)
            return b
        }, w, h, up)
    }
    /// Canlı semt, x'e ortalı; en çok maxW genişlik
    static func city(_ L: inout Renderer.Layout, _ make: (CGFloat) -> UIFont, _ size: CGFloat, _ x: Int, _ base: Int, _ c: UIColor, maxW: CGFloat, left: Bool = false) {
        let list = LiveText.cities
        func fit(_ names: [String]) -> UIFont {
            var s = size
            while s > 9, (names.map { Renderer.advance(make(s), $0) }.max() ?? 0) > maxW { s -= 0.5 }
            return make(s)
        }
        if LiveText.on, !list.isEmpty {
            let w = words(list, fit(list), c, align: left ? -1 : 0)
            let it = Renderer.Item(6, (0..<10).map { w.imgs[$0 < list.count ? $0 : 0] }, left ? x - 2 : x - w.w / 2, base - w.up, type: LiveText.typeCity, align: Align.left, dw: w.w, dh: w.h, sample: LiveText.index(list))
            it.tag = "sabit_konum"
            L.items.append(it)
        } else {
            let t = UserDefaults.standard.string(forKey: "xCity") ?? ""
            if left { Renderer.drawText(L.bg, t, fit([t]), CGFloat(x), CGFloat(base), c) } else { text(L.bg, t, fit([t]), CGFloat(x), CGFloat(base), c) }
        }
    }
    /// Havanın güncellendiği saat, x solda; genişliği döner
    static func stampWidth(_ f: UIFont, _ c: UIColor) -> Int { WxStamp.timeParts(f, c, split: true).w }
    static func stamp(_ L: inout Renderer.Layout, _ f: UIFont, _ c: UIColor, _ x: Int, _ cy: Int) {
        guard let at = UserDefaults.standard.object(forKey: "xAt") as? Date else { return }
        let w = WxStamp.timeParts(f, c, split: true)
        for p in w.parts {
            let it = Renderer.Item(5, p.imgs, x + p.dx, cy - w.h / 2, type: Weather.typeIcon, sample: WxStamp.slotAt(at, WxStamp.layoutStart))
            it.tag = "havakisa"
            L.items.append(it)
        }
    }
    static func curve(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ p: [[CGFloat]]) -> UIBezierPath {
        let u = UIBezierPath()
        for (i, s) in p.enumerated() {
            func q(_ j: Int) -> CGPoint { CGPoint(x: x + s[j] * k, y: y + s[j + 1] * k) }
            if i == 0 { u.move(to: q(0)) }
            u.addCurve(to: q(6), controlPoint1: q(2), controlPoint2: q(4))
        }
        u.close()
        return u
    }
    static func fill(_ c: CGContext, _ p: UIBezierPath, _ col: UIColor) { c.setFillColor(col.cgColor); c.addPath(p.cgPath); c.fillPath() }
    static func dot(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ col: UIColor) {
        c.setFillColor(col.cgColor); c.fillEllipse(in: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry))
    }
    static let heart: [[CGFloat]] = [[0, -15, -4, -25, -18, -23, -17, -11], [-17, -11, -16, -3, -6, 3, 0, 9], [0, 9, 6, 3, 16, -3, 17, -11], [17, -11, 18, -23, 4, -25, 0, -15]]
}

/// Ana ekran: Ali'nin gönderdiği telefon ekranı düzeni, kendi çizimimiz olan simgelerle. Kutucuklar canlı bilgi gösterir.
/// Canlı 15 öğe (saatin sınırı): gün adı, gün, saat, dakika, derece, 2 halka, semt, adım, güncelleme saati (2), cevapsız, kalori, nabız, pil.
/// Design: Ali Kıyak
enum HomeFace {
    static let name = "Ana ekran"

    static func layout(_ s: Design) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, ud = UserDefaults.standard, white = UIColor.white, rgb = Draw.rgb
        let bg = Bitmap(W, H), c = bg.ctx, t = Templates.now()
        for y in 0..<H {
            let k = pow(CGFloat(y) / CGFloat(H), 1.2)
            c.setFillColor(rgb(6 + 10 * k, 8 + 36 * k, 24 + 96 * k).cgColor); c.fill(CGRect(x: 0, y: y, width: W, height: 1))
        }
        c.setFillColor(rgb(236, 206, 214).cgColor); c.fill(CGRect(x: 0, y: 384, width: W, height: H - 384))
        var L = Renderer.Layout(bg: bg)
        func font(_ z: CGFloat, _ w: UIFont.Weight) -> UIFont { FaceLook.sys(ofSize: z, weight: w) }
        /// Ortası y olan yazının çizgisi
        func base(_ y: CGFloat, _ z: CGFloat) -> CGFloat { y + z * 0.355 }
        func label(_ s: String, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat = 15, _ w: UIFont.Weight = .medium, _ col: UIColor = .white) {
            Draw.text(bg, s, font(z, w), x, base(y, z), col)
        }
        func mix(_ a: [CGFloat], _ to: CGFloat, _ k: CGFloat) -> UIColor { rgb(a[0] + (to - a[0]) * k, a[1] + (to - a[1]) * k, a[2] + (to - a[2]) * k) }
        func tile(_ x: CGFloat, _ y: CGFloat, _ d: CGFloat, _ r: CGFloat, _ col: [CGFloat]) {
            let box = CGRect(x: x - d / 2, y: y - d / 2, width: d, height: d), p = UIBezierPath(roundedRect: box, cornerRadius: r).cgPath
            c.saveGState()
            c.setShadow(offset: CGSize(width: 0, height: -1.5), blur: 5, color: UIColor(white: 0, alpha: 0.45).cgColor)
            c.setFillColor(rgb(col[0], col[1], col[2]).cgColor); c.addPath(p); c.fillPath(); c.restoreGState()
            c.saveGState(); c.addPath(p); c.clip()
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [mix(col, 255, 0.26).cgColor, mix(col, 0, 0.2).cgColor] as CFArray, locations: [0, 1]) {
                c.drawLinearGradient(g, start: CGPoint(x: x, y: box.minY), end: CGPoint(x: x, y: box.maxY), options: [])
            }
            c.restoreGState()
            c.setStrokeColor(UIColor(white: 1, alpha: 0.27).cgColor); c.setLineWidth(1)
            c.addPath(UIBezierPath(roundedRect: box.insetBy(dx: 1, dy: 1), cornerRadius: r - 1).cgPath); c.strokePath()
        }
        func line(_ a: CGPoint, _ b: CGPoint, _ w: CGFloat, _ col: UIColor) {
            c.setStrokeColor(col.cgColor); c.setLineWidth(w); c.setLineCap(.round); c.move(to: a); c.addLine(to: b); c.strokePath()
        }
        let X: [CGFloat] = [56, 155, 255, 354], R: [CGFloat] = [86, 186, 290], under: CGFloat = 46
        func app(_ i: Int, _ j: Int, _ col: [CGFloat], _ t: String?) {
            tile(X[i], R[j], 68, 18, col)
            if let t = t { label(t, X[i], R[j] + under) }
        }

        // durum satırı: saat ve pil
        let sf = font(20, .semibold), sd = Draw.Digits(sf, white), sb = Int(base(28, 20)), x0 = 30, colon = Int(Renderer.advance(sf, ":")) + 1
        L.items.append(sd.item(x0, sb, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(sd.item(x0 + 2 * sd.w + colon, sb, DataType.minute, Align.left, t.m, pad2: true))
        Draw.text(bg, ":", sf, CGFloat(x0 + 2 * sd.w) + CGFloat(colon) / 2, CGFloat(sb) - 1, white)
        let amber = rgb(255, 176, 64), bd = Draw.Digits(sf, amber)
        L.items.append(bd.item(342, sb, DataType.battery, Align.left, 80))
        Renderer.drawText(bg, "%", sf, 341 - Renderer.advance(sf, "%"), CGFloat(sb), amber)

        // takvim
        app(0, 0, [246, 243, 236], "Takvim")
        let dw = Draw.words(Renderer.days, font(14, .bold), rgb(196, 84, 40), align: 0)
        L.items.append(Renderer.Item(5, dw.imgs, 56 - dw.w / 2, Int(base(68, 14)) - dw.up, type: DataType.weekday, sample: t.dow))
        L.items.append(Draw.Digits(font(36, .medium), rgb(30, 30, 34)).item(56, Int(base(95, 36)), DataType.day, Align.center, t.day))

        // halkalar: dışta adım, içte pil
        app(1, 0, [24, 26, 38], "Halkalar")
        for (d, col, type) in [(55, rgb(255, 150, 60), Templates.gaugeSteps), (35, rgb(90, 215, 180), Templates.gaugeBattery)] {
            L.items.append(Renderer.Item(5, Gallery.fullRing(d, 7, col, col.withAlphaComponent(0.25)), 155 - d / 2, 86 - d / 2, type: type, sample: 8))
        }

        // hava: simge ve ad çizili, derece canlı
        let slot = WxStamp.nowSlot, now = ud.object(forKey: "cTemp") as? Int ?? 21
        app(0, 1, [58, 120, 200], nil)
        var wz: CGFloat = 15
        while wz > 10, Renderer.advance(font(wz, .medium), Weather.liveNames[slot]) > 98 { wz -= 0.5 }
        Draw.text(bg, Weather.liveNames[slot], font(wz, .medium), 56, base(R[1] + under, 15), white)
        Gallery.symAny(bg, [CreamFace.symbols[slot], "cloud.fill"], 25, white, cx: 56, cy: 172)
        let tz: CGFloat = Glass.cells(now) == 3 ? 20 : 25, tf = font(tz, .semibold), td = Draw.Digits(tf, white), deg = Renderer.advance(tf, "°"), right = 56 + (Glass.cells(now) * td.w - Int(deg * 0.35)) / 2
        let tp = td.item(right, Int(base(202, tz)), Weather.typeTemp, Align.right, now)
        tp.tag = "sabit_hava"
        L.items.append(tp)
        Renderer.drawText(bg, "°", tf, CGFloat(right), base(202, tz).rounded(.down), white)

        // semt
        app(1, 1, [24, 128, 112], nil)
        let pin = UIBezierPath(); pin.move(to: CGPoint(x: 141.5, y: 187)); pin.addLine(to: CGPoint(x: 168.5, y: 187)); pin.addLine(to: CGPoint(x: 155, y: 206)); pin.close()
        Draw.dot(c, 155, 180, 15, 15, white); Draw.fill(c, pin, white); Draw.dot(c, 155, 180, 6, 6, rgb(24, 128, 112))
        Draw.city(&L, { font($0, .medium) }, 15, 155, Int(base(R[1] + under, 15)), white, maxW: 98)

        // adım
        app(0, 2, [226, 120, 44], nil)
        for (dx, dy) in [(-10, 6), (10, -6)] as [(CGFloat, CGFloat)] {
            Draw.dot(c, 56 + dx, 284 + dy, 6.5, 10, white); Draw.dot(c, 56 + dx, 301 + dy, 5, 5, white)
        }
        L.items.append(Draw.Digits(font(15, .medium), white).item(56, Int(base(R[2] + under, 15)), DataType.steps, Align.center, 6248))

        // en çok / en az, gün batımı, güncelleme
        app(1, 2, [92, 84, 168], "En çok / az")
        label("\(ud.integer(forKey: "dHi"))°", 157, 276, 23, .semibold); label("\(ud.integer(forKey: "dLo"))°", 157, 305, 23, .semibold, rgb(214, 210, 244))
        line(CGPoint(x: 140, y: 290), CGPoint(x: 170, y: 290), 2, rgb(190, 184, 232))
        app(2, 2, [190, 72, 88], (ud.stringArray(forKey: "xSet") ?? []).first ?? "--:--")
        let sun = rgb(255, 214, 120)
        c.setFillColor(sun.cgColor); c.saveGState(); c.clip(to: CGRect(x: 235, y: 270, width: 40, height: 28)); c.fillEllipse(in: CGRect(x: 242, y: 285, width: 26, height: 26)); c.restoreGState()
        line(CGPoint(x: 232, y: 300), CGPoint(x: 278, y: 300), 3, white)
        for a in [-60, -20, 20, 60] as [CGFloat] {
            let q = a * .pi / 180
            line(CGPoint(x: 255 + 19 * sin(q), y: 298 - 19 * cos(q)), CGPoint(x: 255 + 26 * sin(q), y: 298 - 26 * cos(q)), 3, sun)
        }
        app(3, 2, [62, 70, 92], nil)
        Gallery.symAny(bg, ["arrow.clockwise"], 36, white, cx: 354, cy: 289)
        let uf = font(15, .medium), uw = ud.object(forKey: "xAt") == nil ? 0 : Draw.stampWidth(uf, white)
        Draw.stamp(&L, uf, white, 354 - uw / 2, Int(R[2] + under))

        // saat
        let cx = 305, cy = 140
        Draw.dot(c, 305, 140, 91, 91, rgb(246, 245, 242))
        let ink = rgb(28, 28, 32)
        for i in 1...12 { let a = CGFloat(i) * .pi / 6; label("\(i)", 305 + 74 * sin(a), 140 - 74 * cos(a), 20, .medium, ink) }

        // alt şerit
        for (i, col) in [[244, 245, 243], [222, 92, 40], [200, 52, 92], [40, 124, 176]].enumerated() { tile(X[i], 440, 70, 19, col.map { CGFloat($0) }) }
        let phone = Draw.curve(0, 0, 1, [[-25, 11, -28, -7, -15, -16, 0, -16], [0, -16, 15, -16, 28, -7, 25, 11], [25, 11, 24.5, 14.5, 22, 15.5, 19, 15], [19, 15, 15, 14.5, 12, 14, 10, 13],
                                         [10, 13, 7.5, 12, 7.5, 9, 8, 3], [8, 3, 8, -1, -8, -1, -8, 3], [-8, 3, -7.5, 9, -7.5, 12, -10, 13], [-10, 13, -12, 14, -15, 14.5, -19, 15], [-19, 15, -22, 15.5, -24.5, 14.5, -25, 11]])
        c.saveGState(); c.translateBy(x: 53, y: 443.5); c.rotate(by: -135 * .pi / 180); c.addPath(phone.cgPath); c.clip(); c.rotate(by: 135 * .pi / 180)
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [rgb(54, 180, 104).cgColor, rgb(24, 138, 76).cgColor] as CFArray, locations: [0, 1]) {
            c.drawLinearGradient(g, start: CGPoint(x: 0, y: -24), end: CGPoint(x: 0, y: 24), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        c.restoreGState()
        let flame: [[CGFloat]] = [[2, -27, 4, -17, 15, -13, 14, -2], [14, -2, 13, 7, 6, 10, 0, 10], [0, 10, -8, 10, -14, 5, -14, -3], [-14, -3, -14, -9, -10, -12, -8, -16], [-8, -16, -7, -12, -5, -11, -3, -11], [-3, -11, -3, -17, -2, -23, 2, -27]]
        Draw.fill(c, Draw.curve(155, 440, 1, flame), white); Draw.fill(c, Draw.curve(155, 444, 0.5, flame), rgb(236, 130, 70))
        Draw.fill(c, Draw.curve(255, 440, 1, Draw.heart), white)
        Draw.fill(c, Draw.curve(354, 440, 1, [[0, -28, 4, -20, 12, -13, 12, -5], [12, -5, 12, 3, 6, 7, 0, 7], [0, 7, -6, 7, -12, 3, -12, -5], [-12, -5, -12, -13, -4, -20, 0, -28]]), white)
        label("%\(max(0, min(100, ud.object(forKey: "xHum") as? Int ?? 50)))", 354, 460, 17, .semibold)
        L.items.append(sd.item(155, Int(base(461, 20)), DataType.kcal, Align.center, 214))
        L.items.append(sd.item(255, Int(base(461, 20)), DataType.heart, Align.center, 72))

        // cevapsız rozeti: yoksa görünmez
        func badge(_ n: Int) -> Bitmap {
            let b = Bitmap(30, 30)
            guard n > 0 else { return b }
            Draw.dot(b.ctx, 15, 15, 14, 14, rgb(214, 54, 44))
            let t = n > 3 ? "4+" : String(n)
            Draw.text(b, t, font(n > 3 ? 15 : 18, .semibold), 15, 15 + (n > 3 ? 15 : 18) * 0.355, white)
            return b
        }
        if LiveText.missedOK(s) {
            let none = Bitmap(30, 30)
            let it = Renderer.Item(6, [Bitmap](repeating: none, count: 6) + (1...4).map(badge), 86 - 15 - 30, 410 - 15, type: LiveText.typeMissed, align: Align.left, dw: 30, dh: 30, sample: LiveText.value(MissedCalls.count))
            it.tag = "cevapsiz"
            L.items.append(it)
        } else if MissedCalls.count > 0 { bg.draw(badge(MissedCalls.count), 71, 395) }

        // ibreler
        let sec = Calendar(identifier: .gregorian).component(.second, from: Date()), or = rgb(236, 120, 40)
        func hand(_ w: CGFloat, _ up: Int, _ down: Int, _ col: UIColor, _ type: Int, _ angle: Int, hub: CGFloat = 0) {
            let W = 14, b = Bitmap(W, up + down + 4), p = up + 2
            Draw.fill(b.ctx, UIBezierPath(roundedRect: CGRect(x: 7 - w / 2, y: 2 - w / 2 + 1, width: w, height: CGFloat(up + down) + w / 2), cornerRadius: w / 2), col)
            if hub > 0 { Draw.dot(b.ctx, 7, CGFloat(p), hub, hub, col) }
            let it = Renderer.Item(8, [b], cx, cy, type: type, sample: angle)
            it.px = 7; it.py = p
            L.items.append(it)
        }
        hand(7, 47, 3, ink, DataType.handHour, (t.h % 12) * 30 + t.m / 2)
        hand(6, 64, 3, ink, DataType.handMinute, t.m * 6)
        hand(2.4, 70, 14, or, DataType.handSecond, sec * 6, hub: 5)
        return L
    }
}

/// Sade gri: Ali'nin gönderdiği fotoğrafın aynısı. Siyah zemin, gri tonlar. Fotoğraftan fazlası: semt, derece, havanın güncellendiği saat.
/// Hiçbir bilgi zemine çizili değildir, hava değişince kadranın yüklenmesi gerekmez. Design: Ali Kıyak
enum GrayFace {
    static let name = "Sade gri"

    static func layout(_ s: Design) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, ud = UserDefaults.standard, bg = Bitmap(W, H), c = bg.ctx, t = Templates.now()
        c.setFillColor(UIColor.black.cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        func g(_ v: CGFloat) -> UIColor { Draw.rgb(v, v, v) }
        let a = g(214), b = g(168), d = g(128)
        func font(_ cap: CGFloat) -> UIFont {
            let f = UIFont(name: "KadranGri-Regular", size: 100) ?? UIFont.systemFont(ofSize: 100)
            return FaceLook.fit(f.withSize(cap * 100 / f.capHeight))
        }
        var L = Renderer.Layout(bg: bg)

        // pil
        c.setStrokeColor(d.cgColor); c.setLineWidth(2)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: 161, y: 89, width: 33, height: 20), cornerRadius: 4.5).cgPath); c.strokePath()
        Draw.fill(c, UIBezierPath(roundedRect: CGRect(x: 196, y: 95, width: 2.6, height: 8), cornerRadius: 1), d)
        L.items.append(Renderer.Item(5, (0...10).map { (i: Int) -> Bitmap in
            let q = Bitmap(27, 14)
            if i > 0 { Draw.fill(q.ctx, UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: max(4, 2.7 * CGFloat(i)), height: 14), cornerRadius: 2), d) }
            return q
        }, 164, 92, type: Templates.gaugeBattery, sample: 8))
        let pf = font(20.5), pd = Draw.Digits(pf, d)
        L.items.append(pd.item(206, 109, DataType.battery, Align.left, 84))
        // "%" sayının arkasında: %100'de bir hane sağa kayar (pil kademesinin son resmi), üst üste binmez
        let pc = Draw.words(["%"], pf, d, align: -1)
        let marks = (0...10).map { (i: Int) -> Bitmap in
            let q = Bitmap(pd.w + pc.w, pc.h)
            q.draw(pc.imgs[0], i == 10 ? pd.w : 0, 0)
            return q
        }
        let pm = Renderer.Item(5, marks, 206 + 2 * pd.w + 1 - 2, 109 - pc.up, type: Templates.gaugeBattery, sample: 8)
        pm.tag = "sabit_yuzde"
        L.items.append(pm)

        // saat
        let big = Draw.Digits(font(75), a), colon = 26, x0 = 205 - (4 * big.w + colon) / 2
        L.items.append(big.item(x0, 217, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(big.item(x0 + 2 * big.w + colon, 217, DataType.minute, Align.left, t.m, pad2: true))
        for y in [161, 199] as [CGFloat] { Draw.dot(c, CGFloat(x0 + 2 * big.w) + CGFloat(colon) / 2, y, 6.3, 6.3, a) }

        // tarih: CMT, ARA 26
        let df = font(21.5), wd = Draw.words(Renderer.days.map { $0 + "," }, df, b, align: 1), mo = Draw.words(Renderer.months, df, b, align: 0), dd = Draw.Digits(df, b)
        let dx = 205 - (wd.w + 5 + mo.w + 5 + 2 * dd.w) / 2
        L.items.append(Renderer.Item(5, wd.imgs, dx, 262 - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(5, mo.imgs, dx + wd.w + 5, 262 - mo.up, type: DataType.month, sample: t.month))
        L.items.append(dd.item(dx + wd.w + mo.w + 10, 262, DataType.day, Align.left, t.day))

        // halkalar: adım (dolar) ve nabız
        L.items.append(Renderer.Item(5, Gallery.fullRing(106, 7, g(110), g(44)), 143 - 53, 366 - 53, type: Templates.gaugeSteps, sample: 8))
        c.setStrokeColor(g(44).cgColor); c.setLineWidth(7); c.strokeEllipse(in: CGRect(x: 267 - 48.5, y: 366 - 48.5, width: 97, height: 97))
        let shoe: [[CGFloat]] = [[-15, -8, -13, -13, -8, -14, -5, -12], [-5, -12, -3, -6, 1, -7, 3, -9], [3, -9, 5, -3, 9, 1, 13, 3], [13, 3, 16, 5, 16, 9, 15, 11],
                                 [15, 11, 12, 12, 6, 12, 4, 11], [4, 11, -2, 8, -6, 2, -10, -1], [-10, -1, -13, -3, -15, -5, -15, -8]]
        Draw.fill(c, Draw.curve(145, 350, 0.95, shoe), d); Draw.fill(c, Draw.curve(269, 357, 0.85, Draw.heart), d)
        let nd = Draw.Digits(font(15), b)
        L.items.append(nd.item(143, 393, DataType.steps, Align.center, 8421))
        // nabız ve "bpm" halkanın içine sığacak kadar küçülür (üç haneli nabız da sığar)
        var hc: CGFloat = 15
        func wide(_ c: CGFloat) -> CGFloat { CGFloat(3 * Draw.Digits(font(c), b).w) + Renderer.advance(font(c), " bpm") }
        while hc > 9, wide(hc) > 74 { hc -= 0.5 }
        let nf = font(hc), hd = Draw.Digits(nf, b), hx = 267 + Int(wide(hc) / 2 - Renderer.advance(nf, " bpm"))
        L.items.append(hd.item(hx, 390, DataType.heart, Align.right, 72))
        Renderer.drawText(bg, " bpm", nf, CGFloat(hx), 390, b)

        // eklenenler: semt, derece, güncelleme saati
        Draw.city(&L, { font($0) }, 15.5, 205, 62, d, maxW: 230)
        let uf = font(15.5), now = ud.object(forKey: "cTemp") as? Int ?? 21, cells = Glass.cells(now), deg = Int(Renderer.advance(df, "°")), has = ud.object(forKey: "xAt") != nil
        let uw = has ? Draw.stampWidth(uf, d) : 0, w = cells * dd.w + deg + (has ? 26 + 20 + uw : 0), tx = 205 - w / 2 + cells * dd.w
        let tp = dd.item(tx, 466, Weather.typeTemp, Align.right, now)
        tp.tag = "sabit_hava"
        L.items.append(tp)
        Renderer.drawText(bg, "°", df, CGFloat(tx), 466, b)
        if has {
            Gallery.symAny(bg, ["arrow.clockwise"], 16, d, cx: CGFloat(tx + deg + 26 + 8), cy: 458)
            Draw.stamp(&L, uf, d, tx + deg + 26 + 20, 458)
        }
        return L
    }
}

extension FaceCheck {
    /// Yeni kadranların resmi ve ölçüleri
    static func fresh(_ lines: inout [String], _ dir: URL) {
        let ud = UserDefaults.standard
        let every = GalleryGroup.byDate.map { FaceNumber.label($0.template) + $0.name }
        lines.append("YENI|tümü|\(every.count)|ilk: " + every.prefix(4).joined(separator: ", ") + "|son: " + every.suffix(4).joined(separator: ", "))
        for o in GalleryGroup.Order.allCases {
            lines.append("YENI|sıra|\(o.rawValue)|" + GalleryGroup.every(o, "").prefix(4).map { FaceNumber.label($0.template) + $0.name }.joined(separator: ", "))
        }
        lines.append("YENI|filtre|" + GalleryGroup.filters.map { "\($0.rawValue)=\(GalleryGroup.every(.new, $0.rawValue).count)" }.joined(separator: " "))
        lines.append("YENI|bölüm|" + GalleryGroup.newest.map { FaceNumber.label($0.template) + $0.name }.joined(separator: ", "))
        // gece kadranı saatleri: 23:59 – 07:30
        let c = Calendar.current.dateComponents([.hour, .minute], from: Date()), nowMin = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        lines.append("YENI|gece|\(AutoFace.nightMin)-\(AutoFace.dayMin)|şimdi=\(nowMin)|gece mi=\(AutoFace.isNight)|beklenen=\(nowMin >= 1439 || nowMin < 450)|kadran=\(Gallery.name(Smart.nightFace) ?? "-")")
        lines += ChargeClock.check()
        lines.append("YENI|yazı tipi|\(UIFont(name: "KadranGri-Regular", size: 20) != nil)")
        ud.set(["17:28"], forKey: "xSet"); ud.set(["08:08"], forKey: "xRise"); ud.set([1, 2, 2, 1, 2, 5, 8], forKey: "dUV"); ud.set(Date(), forKey: "dUVat"); ud.set(Date(), forKey: "xAt"); ud.set(64, forKey: "xHum"); ud.set("Mamak, Misket", forKey: "xCity")
        LiveText.building = ["Mamak, Misket", "Mamak", "Çankaya, Kızılay", "Çankaya", "Altındağ", "Keçiören", "Etimesgut", "Yenimahalle"]
        defer { LiveText.building = nil }
        // Kendi kadranın: konum, boyut, yazı ve renk ayarları saati değiştirmeli
        if let t = Gallery.all.first(where: { $0.name == "Boş tuval" })?.template {
            ud.set(6, forKey: "cTemp"); ud.set(3, forKey: "cCode")
            for (i, v) in [(6, 0, 150, 1), (7, 1, 190, 0), (8, 2, 100, 3), (6, 1, 150, 2)].enumerated() {
                var d = Design(), cv = CanvasSpec()
                cv.bgMode = 0; d.cv = cv; d.template = t; d.font = v.0; d.position = v.1; d.size = v.2; d.fill = v.3
                d.showWeather = true; d.showWxTime = false; d.wxShort = true; d.showLoc = true
                let L = Renderer.layout(d, photo: nil), size = Renderer.buildFile(d, photo: nil).count
                lines.append("YENI|Boş tuval|\(i)|yazı=\(Renderer.fonts[v.0])|konum=\(v.1)|boyut=\(v.2)|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|düşen=\(Renderer.lastDropped.joined(separator: ","))")
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-tuval-\(i).png")) }
            }
        }
        if UserDefaults.standard.object(forKey: "carLastAt") == nil { UserDefaults.standard.set("Mamak, Misket", forKey: "carLastPlace"); UserDefaults.standard.set(Date(), forKey: "carLastAt") }
        for (n, name) in (TallFace.list + [PicFace.card, DinFace.sky] + PicFace.list).enumerated() {
            guard let t = Gallery.all.first(where: { $0.name == name })?.template else { lines.append("YENI|\(name)|YOK"); continue }
            for (i, v) in [(6, 3, 3, 8), (11, 2, 5, 13), (-12, 73, -14, -10)].enumerated() {
                ud.set(v.0, forKey: "cTemp"); ud.set(v.1, forKey: "cCode"); ud.set(v.2, forKey: "dLo"); ud.set(v.3, forKey: "dHi")
                var d = Design(); d.template = t; d.showWxTime = false; d.wxShort = true; d.showLoc = true; d.showMissed = true
                let L = Renderer.layout(d, photo: nil), b = Renderer.bakeSet(L), full = L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count
                for it in L.items where it.kind == 5 && it.imgs.count == 11 { it.sample = [9, 3, 6][i] }
                if name == GrayFace.name {   // %100, tek hane ve üç haneli nabızda taşma var mı
                    for it in L.items where it.type == Templates.gaugeBattery { it.sample = [10, 8, 0][i] }
                    for it in L.items where it.type == DataType.battery { it.sample = [100, 84, 7][i] }
                    for it in L.items where it.type == DataType.heart { it.sample = [0, 72, 128][i] }
                }
                if i == 0 { for it in L.items where it.tag == "cevapsiz" { it.sample = LiveText.value(1) } }
                let size = Renderer.buildFile(d, photo: nil).count
                lines.append("YENI|\(name)|\(i)|no=\(FaceNumber.of(t) ?? 0)|öğe=\(full)|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|küçültme=\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped.joined(separator: ","))|damga=\(WxStamp.isStamped(L))|semt=\(!LiveText.state(L).cities.isEmpty)|cevapsiz=\(LiveText.state(L).missed)")
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-yeni-\(n)-\(i).png")) }
            }
        }
    }
}
