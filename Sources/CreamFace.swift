import UIKit

/// Krem hava: Ali'nin gönderdiği fotoğrafın aynısı. Krem zemin, solda tarih ve üç halka, sağda gri saat, altta üç satır hava.
/// Fotoğraftan fazlası: semt, en altta dijital saat ve havanın güncellendiği saat (kendisi istedi).
/// Design: Ali Kıyak
enum CreamFace {
    static let name = "Krem hava"
    private static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor { UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: 1) }

    /// Büyük harf yüksekliği `cap` piksel olan iPhone yazısı
    private static func font(_ w: UIFont.Weight, _ cap: CGFloat) -> UIFont {
        let f = UIFont.systemFont(ofSize: 100, weight: w)
        return UIFont.systemFont(ofSize: cap * 100 / f.capHeight, weight: w)
    }
    /// On rakam, eşit genişlikte; yazı çizgisi üstten cap + 4 aşağıda
    private static func digits(_ f: UIFont, _ cap: CGFloat, _ col: UIColor) -> (imgs: [Bitmap], w: Int, h: Int) {
        let w = Int(ceil((0..<10).map { Renderer.advance(f, String($0)) }.max() ?? 10)), h = Int(ceil(cap)) + 8
        return ((0..<10).map { (i: Int) -> Bitmap in
            let b = Bitmap(w, h), t = String(i)
            Renderer.drawText(b, t, f, (CGFloat(w) - Renderer.advance(f, t)) / 2, ceil(cap) + 4, col)
            return b
        }, w, h)
    }
    /// Saatin 24 hava resmine karşılık tek renk simgeler (Weather.names ile aynı sıra)
    private static let symbols = ["wind.snow", "moon.fill", "cloud.fill", "cloud.rain.fill", "cloud.fog.fill", "cloud.sleet.fill", "cloud.snow.fill", "thermometer",
                                  "cloud.bolt.rain.fill", "cloud.sleet.fill", "questionmark", "cloud.sun.fill", "cloud.moon.fill", "cloud.bolt.fill", "cloud.sleet.fill", "cloud.snow.fill",
                                  "cloud.snow.fill", "cloud.snow.fill", "sun.max.fill", "cloud.bolt.rain.fill", "tropicalstorm", "sun.dust.fill", "tornado", "wind"]

    static func layout(_ s: Design) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, ud = UserDefaults.standard
        let ink = rgb(22, 21, 19), gray = rgb(92, 89, 82), soft = rgb(196, 191, 180), mid = rgb(70, 67, 61)
        let bg = Bitmap(W, H), c = bg.ctx
        c.setFillColor(rgb(226, 221, 211).cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        var L = Renderer.Layout(bg: bg)
        let t = Templates.now()

        // tarih
        c.setFillColor(rgb(205, 201, 189).cgColor); c.fillEllipse(in: CGRect(x: 41, y: 35, width: 96, height: 96))
        let df = font(.semibold, 14.5), dw = 62
        let days = Renderer.days.map { (n: String) -> Bitmap in
            let b = Bitmap(dw, 34)
            Renderer.drawText(b, n, df, (CGFloat(dw) - Renderer.advance(df, n)) / 2, 25, rgb(120, 117, 108))
            return b
        }
        L.items.append(Renderer.Item(5, days, 89 - dw / 2, 68 - 25, type: DataType.weekday, sample: t.dow))
        let nd = digits(font(.semibold, 30), 30, ink)
        L.items.append(Renderer.Item(6, nd.imgs, 89, 108 - 34, type: DataType.day, align: Align.center, dw: nd.w, dh: nd.h, sample: t.day))

        // halkalar: dıştan içe adım, nabız, pil
        for (d, type, n) in [(96, Templates.gaugeSteps, 8), (68, Templates.gaugeHeart, 5), (40, Templates.gaugeBattery, 8)] {
            L.items.append(Renderer.Item(5, Gallery.fullRing(d, 6, mid, soft), 86 - d / 2, 212 - d / 2, type: type, sample: n))
        }

        // kadran
        let cx = 277, cy = 150, X = CGFloat(cx), Y = CGFloat(cy)
        c.setFillColor(rgb(188, 185, 172).cgColor); c.fillEllipse(in: CGRect(x: X - 121, y: Y - 121, width: 242, height: 242))
        for i in 0..<60 {
            let big = i % 5 == 0, a = CGFloat(i) * .pi / 30, r1: CGFloat = big ? 118 : 119, r2: CGFloat = big ? 99 : 111
            c.setStrokeColor((big ? ink : rgb(112, 109, 99)).cgColor); c.setLineWidth(big ? 4.6 : 2.2)
            c.move(to: CGPoint(x: X + r1 * sin(a), y: Y - r1 * cos(a))); c.addLine(to: CGPoint(x: X + r2 * sin(a), y: Y - r2 * cos(a))); c.strokePath()
        }

        // semt: havanın hemen üstünde, canlı
        let list = LiveText.cities, sy = 299
        func cityFont(_ names: [String]) -> UIFont {
            var cap: CGFloat = 15.5
            while cap > 10, (names.map { Renderer.advance(font(.medium, cap), $0) }.max() ?? 0) > 340 { cap -= 0.5 }
            return font(.medium, cap)
        }
        if LiveText.on, !list.isEmpty {
            let f = cityFont(list), w = Int(ceil(list.map { Renderer.advance(f, $0) }.max() ?? 10)) + 4
            let imgs = (0..<10).map { (i: Int) -> Bitmap in
                let b = Bitmap(w, 32)
                Renderer.drawText(b, list[i < list.count ? i : 0], f, 1, 23, gray)
                return b
            }
            let it = Renderer.Item(6, imgs, 24, sy - 23, type: LiveText.typeCity, align: Align.left, dw: w, dh: 32, sample: LiveText.index(list))
            it.tag = "sabit_konum"
            L.items.append(it)
        } else {
            let city = ud.string(forKey: "xCity") ?? ""
            Renderer.drawText(bg, city, cityFont([city]), 25, CGFloat(sy), gray)
        }

        // hava: simge, derece, havanın adı. Derecenin solunda bir haneye yer var
        let base = 338
        let icons = symbols.map { (n: String) -> Bitmap in
            let b = Bitmap(40, 36)
            Gallery.symAny(b, [n, "cloud.fill"], 25, ink, cx: 20, cy: 18)
            return b
        }
        let ic = Renderer.Item(5, icons, 22, base - 12 - 18, type: Weather.typeIcon, sample: WxStamp.nowSlot)
        ic.tag = "sabit_hava"
        L.items.append(ic)
        let tf = font(.semibold, 25), td = digits(tf, 25, ink), now = ud.object(forKey: "cTemp") as? Int ?? 21
        let right = 72 + Glass.cells(now) * td.w
        let tp = Renderer.Item(6, td.imgs, right, base - 29, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: now)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(ink.cgColor)
        minus.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: CGFloat(td.w) * 0.2, y: CGFloat(td.h) / 2 - 1, width: CGFloat(td.w) * 0.62, height: 3.6), cornerRadius: 1.2).cgPath)
        minus.ctx.fillPath()
        tp.minus = minus; tp.tag = "sabit_hava"
        L.items.append(tp)
        Renderer.drawText(bg, "°", tf, CGFloat(right), CGFloat(base), ink)
        let wx = right + Int(Renderer.advance(tf, "° ")), ww = 392 - wx
        let words = Weather.liveNames.map { (n: String) -> Bitmap in
            var cap: CGFloat = 25
            while cap > 14, Renderer.advance(font(.semibold, cap), n) > CGFloat(ww - 2) { cap -= 0.5 }
            let b = Bitmap(ww, 44)
            Renderer.drawText(b, n, font(.semibold, cap), 1, 32, ink)
            return b
        }
        let wi = Renderer.Item(5, words, wx, base - 32, type: Weather.typeIcon, sample: WxStamp.nowSlot)
        wi.tag = "sabit_hava"
        L.items.append(wi)

        func line(_ t: String, _ w: UIFont.Weight, _ y: CGFloat, _ col: UIColor) {
            var cap: CGFloat = 22.5
            while cap > 14, Renderer.advance(font(w, cap), t) > 362 { cap -= 0.5 }
            Renderer.drawText(bg, t, font(w, cap), 25, y, col)
        }
        line("Düşük: \(ud.integer(forKey: "dLo"))°, Yüksek: \(ud.integer(forKey: "dHi"))°", .medium, 384, ink)
        line("Gün batımı: " + ((ud.stringArray(forKey: "xSet") ?? []).first ?? "--:--"), .regular, 428, gray)

        // en alt: dijital saat ve havanın güncellendiği saat
        let hd = digits(font(.semibold, 34), 34, ink), uf = font(.medium, 16), yb = 482, colon = 15
        let at = ud.object(forKey: "xAt") as? Date
        let ws = at == nil ? nil : WxStamp.timeParts(uf, gray, split: true)
        let x0 = 205 - (4 * hd.w + colon + (ws == nil ? 0 : 28 + 22 + ws!.w)) / 2
        c.setFillColor(ink.cgColor)
        for y in [yb - 6, yb - 24] { c.fillEllipse(in: CGRect(x: x0 + 2 * hd.w + (colon - 6) / 2, y: y, width: 6, height: 6)) }
        L.items.append(Renderer.Item(6, hd.imgs, x0, yb - 38, type: DataType.hour, dw: hd.w, dh: hd.h, sample: t.h, pad2: true))
        L.items.append(Renderer.Item(6, hd.imgs, x0 + 2 * hd.w + colon, yb - 38, type: DataType.minute, dw: hd.w, dh: hd.h, sample: t.m, pad2: true))
        if let w = ws, let d = at {
            let ux = x0 + 4 * hd.w + colon + 28
            Gallery.symAny(bg, ["arrow.clockwise"], 17, gray, cx: CGFloat(ux + 9), cy: CGFloat(yb - 9))
            for p in w.parts {
                let it = Renderer.Item(5, p.imgs, ux + 22 + p.dx, yb - 8 - w.h / 2, type: Weather.typeIcon, sample: WxStamp.slotAt(d, WxStamp.layoutStart))
                it.tag = "havakisa"
                L.items.append(it)
            }
        }

        // ibreler: beyaz çerçeveli siyah, ortaya doğru ince beyaz; saniye koyu gri
        let sec = Calendar(identifier: .gregorian).component(.second, from: Date())
        func add(_ b: Bitmap, _ py: Int, _ type: Int, _ angle: Int) {
            let it = Renderer.Item(8, [b], cx, cy, type: type, sample: angle)
            it.px = b.w / 2; it.py = py
            L.items.append(it)
        }
        func bar(_ b: Bitmap, _ w: CGFloat, _ y1: CGFloat, _ y2: CGFloat, _ col: UIColor) {
            b.ctx.setFillColor(col.cgColor)
            b.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: CGFloat(b.w) / 2 - w / 2, y: y1, width: w, height: y2 - y1), cornerRadius: w / 2).cgPath); b.ctx.fillPath()
        }
        let white = rgb(250, 250, 248)
        func hand(_ len: Int, _ type: Int, _ angle: Int) {
            let b = Bitmap(14, len + 10), o = CGFloat(len + 6)
            bar(b, 4, o - 22, o + 2, white); bar(b, 10, 1, o - 12, white); bar(b, 5, 3.5, o - 14.5, ink)
            add(b, len + 6, type, angle)
        }
        hand(63, DataType.handHour, (t.h % 12) * 30 + t.m / 2)
        hand(108, DataType.handMinute, t.m * 6)
        let sb = Bitmap(12, 134)
        bar(sb, 2.6, 1, 131, rgb(60, 58, 53))
        sb.ctx.setFillColor(rgb(60, 58, 53).cgColor); sb.ctx.fillEllipse(in: CGRect(x: 1, y: 109, width: 10, height: 10))
        add(sb, 114, DataType.handSecond, sec * 6)
        return L
    }
}

extension FaceCheck {
    static func cream(_ lines: inout [String], _ dir: URL) {
        let ud = UserDefaults.standard
        guard let t = Gallery.all.first(where: { $0.name == CreamFace.name })?.template else { lines.append("KREM|YOK"); return }
        ud.set(["17:28"], forKey: "xSet"); ud.set(Date(), forKey: "xAt")
        LiveText.building = ["Mamak, Misket", "Mamak", "Çankaya, Kızılay", "Çankaya"]
        defer { LiveText.building = nil }
        for (i, v) in [(6, 3, 3, 8), (11, 2, 5, 13), (-12, 73, -14, -10)].enumerated() {
            ud.set(v.0, forKey: "cTemp"); ud.set(v.1, forKey: "cCode"); ud.set(v.2, forKey: "dLo"); ud.set(v.3, forKey: "dHi")
            var d = Design(); d.template = t; d.showWxTime = false; d.wxShort = true; d.showLoc = true; d.showMissed = true
            let L = Renderer.layout(d, photo: nil), b = Renderer.bakeSet(L)
            let live = L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count, size = Renderer.buildFile(d, photo: nil).count
            lines.append("KREM|\(i)|no=\(FaceNumber.of(t) ?? 0)|şablon=\(t)|öğe=\(live)|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|düşen=\(Renderer.lastDropped.joined(separator: ","))|damga=\(WxStamp.isStamped(L))")
            if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-krem-\(i).png")) }
        }
    }
}
