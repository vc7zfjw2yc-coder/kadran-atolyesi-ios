import SwiftUI
import WidgetKit

/// Yirminci paket (2.1.2027): sekiz tema kadranı ve yenilenen Kumsal. Hepsi tek sabit fotoğraf ve üstünde canlı yazılar: çalıştığı görülen "Kale gecesi" yapısı.
/// Kumsal'ın güneş yayı (10 kez değişen beş parça zemin) saati dondurdu, bu yapı temalarda kullanılmaz. Ön izleme: tools dışında, ciz8.py.
/// Fotoğraflar (Wikimedia, kırpıldı, tonlandı): palmiye Senur senadeera (CC BY-SA 4.0), tünel Klaus Wessel (CC BY 2.0), kündekâri Mustafa Duman (CC BY 3.0),
/// Kapadokya cankurtaran (CC BY 3.0), Galata Nevit Dilmen (CC BY-SA 3.0), göl Giles Laurent (CC BY-SA 4.0), orman Dreamy Pixel (CC BY 4.0). Yönetici: Ali Kıyak
enum ThemeFace {
    private static var ud: UserDefaults { .standard }
    private static let white = UIColor.white
    private static func pop(_ n: String, _ z: CGFloat) -> UIFont { FaceLook.fit(UIFont(name: "Poppins-" + n, size: z) ?? UIFont.systemFont(ofSize: z)) }
    private static func sys(_ z: CGFloat, _ w: UIFont.Weight) -> UIFont { PackFace.sys(z, w) }
    private static var year: Int { Calendar.current.component(.year, from: Date()) }
    private static func ground(_ n: String) -> Bitmap {
        if let g = FaceLook.ground() { return g }
        let b = Bitmap(Renderer.W, Renderer.H)
        b.draw(PicFace.pic("tm_" + n), 0, 0)
        return b
    }
    static func key(_ n: String) -> String {
        let d = Prayer.dayKey(Date()), t = "-\(SunArc.cells)"
        switch n {
        case PackFace.tunnel, PackFace.carved: return "m\(Templates.now().month)" + t
        default: return d + t
        }
    }
    static func build(_ n: String) -> Renderer.Layout {
        switch n {
        case PackFace.palm: return palm()
        case PackFace.flip: return flip()
        case PackFace.tunnel: return mono()
        case PackFace.carved: return carved()
        case PackFace.balloon: return plain("kapadokya", 181, UIColor(red: 0.08, green: 0.08, blue: 0.2, alpha: 0.3))
        case PackFace.galata: return plain("galata", 0, UIColor(red: 0.24, green: 0.1, blue: 0, alpha: 0.38))
        case PackFace.lake: return plain("gol", 0, UIColor(red: 0.02, green: 0.07, blue: 0.11, alpha: 0.5))
        case PackFace.snow: return plain("orman", 117, UIColor(red: 0.03, green: 0.07, blue: 0.15, alpha: 0.58))
        default: return plain("kumsal", 0, UIColor(red: 0.05, green: 0.1, blue: 0.22, alpha: 0.3))
        }
    }

    // MARK: parçalar
    /// Derece: soldan x'te başlar (center ise x'e ortalanır). Basamak sayısı değişince kadran bir kez yenilenir
    private static func temp(_ L: inout Renderer.Layout, _ f: UIFont, _ c: UIColor, _ x: CGFloat, _ base: Int, center: Bool = false, unit: String = "°") {
        let d = Draw.Digits(f, c), w = CGFloat(SunArc.cells * d.w), u = Renderer.advance(f, unit), left = center ? x - (w + u) / 2 : x
        let it = d.item(Int(left + w), base, Weather.typeTemp, Align.right, ud.object(forKey: "cTemp") as? Int ?? 21)
        it.tag = "sabit_hava"
        L.items.append(it)
        Renderer.drawText(L.bg, unit, f, left + w, CGFloat(base), c)
    }
    private static func icon(_ L: inout Renderer.Layout, _ cx: Int, _ cy: Int, _ h: Int) {
        let w = h * 294 / 164
        var made: [String: Bitmap] = [:]
        for n in Set(GlassWx.live) { made[n] = small(n, w, h) }
        L.items.append(Renderer.Item(5, GlassWx.live.compactMap { made[$0] }, cx - w / 2, cy - h / 2, type: Weather.typeIcon, sample: WxStamp.nowSlot))
    }
    private static func small(_ n: String, _ w: Int, _ h: Int) -> Bitmap {
        let b = Bitmap(w, h)
        b.ctx.interpolationQuality = .high
        b.draw(PicFace.pic("kh_" + n).cgImage, CGRect(x: 0, y: 0, width: w, height: h))
        return b
    }
    private static func words(_ L: inout Renderer.Layout, _ f: UIFont, _ c: UIColor, _ x: Int, _ base: Int, right: Bool = false) {
        let all = Array(Set(GlassWx.words.values)).sorted(), w = Draw.words(all, f, c, align: right ? 1 : -1)
        L.items.append(Renderer.Item(5, GlassWx.live.map { w.imgs[all.firstIndex(of: GlassWx.words[$0] ?? "Bulutlu") ?? 0] }, right ? x - w.w + 2 : x - 2, base - w.up, type: Weather.typeIcon, sample: WxStamp.nowSlot))
    }
    /// "02 Ocak 2027": gün ve ay canlı. Dönen değer: yazının bittiği yer
    @discardableResult
    private static func date(_ L: inout Renderer.Layout, _ f: UIFont, _ c: UIColor, _ x: Int, _ base: Int, year y: Bool, upper: Bool = false) -> Int {
        let t = Templates.now(), d = Draw.Digits(f, c), sp = Int(ceil(Renderer.advance(f, " ")))
        let names = Gallery.monthsTitle.map { (upper ? $0.uppercased(with: Locale(identifier: "tr_TR")) : $0) + (y ? " \(year)" : "") }, mo = Draw.words(names, f, c, align: -1)
        L.items.append(d.item(x, base, DataType.day, Align.left, t.day, pad2: true))
        L.items.append(Renderer.Item(5, mo.imgs, x + 2 * d.w + sp - 2, base - mo.up, type: DataType.month, sample: t.month))
        return x + 2 * d.w + sp + Int(ceil(Renderer.advance(f, names[t.month])))
    }
    private static func weekday(_ L: inout Renderer.Layout, _ f: UIFont, _ c: UIColor, _ x: Int, _ base: Int, align: Int = -1) {
        let w = Draw.words(Gallery.trDaysFull, f, c, align: align)
        L.items.append(Renderer.Item(5, w.imgs, align < 0 ? x - 2 : x - w.w / 2, base - w.up, type: DataType.weekday, sample: Templates.now().dow))
    }
    private static func clock(_ L: inout Renderer.Layout, _ f: UIFont, _ c: UIColor, _ x: Int, _ base: Int, dot: CGFloat) {
        let d = Draw.Digits(f, c), t = Templates.now(), gap = Int(dot * 2 + f.pointSize * 0.1)
        L.items.append(d.item(x, base, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(d.item(x + 2 * d.w + gap, base, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.12, 0.72] as [CGFloat] { Draw.dot(L.bg.ctx, CGFloat(x + 2 * d.w) + CGFloat(gap) / 2, CGFloat(base) - f.capHeight * q, dot, dot, c) }
    }
    /// Önümüzdeki üç gün: kısa gün adı, hava, en yüksek derece
    static func days() -> [(String, String, String)] {
        let dow = Templates.now().dow, short = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]
        var fc = ((ud.array(forKey: "xFc") as? [[Int]]) ?? []).filter { $0.count >= 4 }
        if let i = fc.firstIndex(where: { $0[3] == dow }), i > 0 { fc = Array(fc[i...]) }
        return (1...3).map { k in (short[(dow + k) % 7], k < fc.count ? GlassWx.name(fc[k][0], true) : "bulut", k < fc.count ? "\(fc[k][1])°" : "--") }
    }
    private static var hiLo: String { "\((ud.object(forKey: "dHi") as? Int).map { "\($0)°" } ?? "--") / \((ud.object(forKey: "dLo") as? Int).map { "\($0)°" } ?? "--")" }

    // MARK: 1 · Palmiye
    private static func palm() -> Renderer.Layout {
        let bg = ground("palmiye"), ink = Draw.rgb(20, 44, 56), cyan = Draw.rgb(140, 222, 238)
        var L = Renderer.Layout(bg: bg)
        clock(&L, pop("Light", 78), ink, 40, 218, dot: 3.4)
        PackFace.box(bg, CGRect(x: 265, y: 155, width: 108, height: 34), 17, cyan)
        weekday(&L, pop("Medium", 17), ink, 319, 178, align: 0)
        Draw.dot(bg.ctx, 101, 313, 61, 61, Draw.rgb(24, 50, 60))
        temp(&L, pop("Light", SunArc.cells > 2 ? 33 : 42), cyan, 104, 305, center: true)
        icon(&L, 101, 336, 44)
        let f = pop("Medium", 16)
        for (k, d) in days().enumerated() {
            let x = 179 + 66 * CGFloat(k)
            PackFace.box(bg, CGRect(x: x, y: 252, width: 57, height: 122), 28, cyan)
            PackFace.mid(bg, d.0, f, x + 28.5, 277, ink)
            bg.draw(small(d.1, 52, 29).cgImage, CGRect(x: x + 2.5, y: 298, width: 52, height: 29))
            PackFace.mid(bg, d.2, f, x + 29.5, 359, ink)
        }
        let a = pop("Medium", 18), b = pop("Medium", 18), bd = Draw.Digits(a, ink), px = 250 + Int(ceil(Renderer.advance(a, "Pil %")))
        date(&L, a, ink, 41, 406, year: true)
        words(&L, a, ink, 41, 433)
        PackFace.right(bg, "Pil %", a, CGFloat(px), 433, ink)
        L.items.append(bd.item(px, 433, DataType.battery, Align.left, 84))
        Draw.city(&L, { b.withSize($0) }, 18, 250, 406, ink, maxW: 124, left: true)
        return L
    }

    // MARK: 2 · Yaprak saat
    private static func flip() -> Renderer.Layout {
        let bg = ground("yaprak"), c = bg.ctx, gray = Draw.rgb(202, 202, 204), orange = Draw.rgb(238, 140, 50), t = Templates.now()
        var L = Renderer.Layout(bg: bg)
        let f = sys(54, .semibold), d = Draw.Digits(f, white), base = Int(75 + 44 + f.capHeight / 2)
        for (i, v) in [(0, (DataType.hour, t.h)), (1, (DataType.minute, t.m))] {
            let x = 38 + 109 * i
            PackFace.box(bg, CGRect(x: x, y: 75, width: 99, height: 88), 12, Draw.rgb(28, 28, 29))
            L.items.append(d.item(x + 50 - d.w, base, v.0, Align.left, v.1, pad2: true))
        }
        // kanadın ortasındaki çizgi, rakamların üstünde
        let bar = Bitmap(91, 3)
        bar.ctx.setFillColor(Draw.rgb(66, 66, 68).cgColor); bar.ctx.fillBox(CGRect(x: 0, y: 0, width: 91, height: 3))
        for x in [42, 151] { L.items.append(Renderer.Item(4, [bar], x, 118)) }
        Renderer.drawText(bg, "Alarm", sys(18, .medium), 262, 107, gray)
        Renderer.drawText(bg, PhoneAlarm.next().map { PhoneAlarm.text($0) } ?? "Yok", sys(24, .medium), 262, 134, orange)
        date(&L, sys(24, .semibold), gray, 38, 219, year: true)
        weekday(&L, sys(20, .regular), gray, 38, 246)
        PackFace.box(bg, CGRect(x: 38, y: 268, width: 226, height: 97), 48, Draw.rgb(36, 36, 37))
        temp(&L, sys(SunArc.cells > 2 ? 34 : 42, .regular), gray, 106, 332, center: true, unit: "°C")
        let cx: CGFloat = 213, cy: CGFloat = 316.5
        Draw.dot(c, cx, cy, 41, 41, Draw.rgb(120, 110, 100)); Draw.dot(c, cx, cy, 39.6, 39.6, Draw.rgb(50, 50, 52))
        icon(&L, 213, 316, 40)
        func at(_ r: CGFloat, _ a: CGFloat) -> CGPoint { CGPoint(x: cx + r * cos(a * .pi / 180), y: cy + r * sin(a * .pi / 180)) }
        let p = CGMutablePath(), o = Array(stride(from: CGFloat(-84), through: 62, by: 2))
        p.addLines(between: o.map { at(112, $0) } + o.reversed().map { at(61, $0) }); p.closeSubpath()
        c.addPath(p); c.setFillColor(Draw.rgb(22, 22, 22).cgColor); c.fillPath()
        c.addPath(p); c.setStrokeColor(orange.cgColor); c.setLineWidth(1.6); c.strokePath()
        let lf = sys(20, .medium)
        for (s, a) in zip(["P", "İ", "L"], [-64, -44, -25] as [CGFloat]) {
            let q = at(86, a)
            c.saveGState(); c.translateBy(x: q.x, y: q.y); c.rotate(by: (a + 90) * .pi / 180)
            Renderer.drawText(bg, s, lf, -Renderer.advance(lf, s) / 2, lf.capHeight / 2, orange)
            c.restoreGState()
        }
        let bf = sys(18, .medium), bd = Draw.Digits(bf, orange), pw = Renderer.advance(bf, "%")
        let bx = 295 - (pw + CGFloat(2 * bd.w)) / 2
        Renderer.drawText(bg, "%", bf, bx, 346, orange)
        L.items.append(bd.item(Int(bx + pw), 346, DataType.battery, Align.left, 84))
        Draw.city(&L, { sys($0, .medium) }, 20, 150, 450, gray, maxW: 130)
        PackFace.mid(bg, hiLo, sys(20, .medium), 272, 450, gray)
        return L
    }

    // MARK: 3 · Siyah beyaz
    private static func mono() -> Renderer.Layout {
        let bg = ground("siyahbeyaz"), ink = Draw.rgb(14, 14, 14), t = Templates.now(), cx: CGFloat = 205, cy: CGFloat = 138, r: CGFloat = 90
        var L = Renderer.Layout(bg: bg)
        Draw.dot(bg.ctx, cx, cy, r + 3, r + 3, UIColor(white: 0.08, alpha: 0.75))
        Draw.dot(bg.ctx, cx, cy, r, r, UIColor(white: 0.95, alpha: 1))
        for i in 0..<12 {
            let a: CGFloat = CGFloat(i) * .pi / 6 - .pi / 2, step: CGFloat = 0.055 + 0.075 * CGFloat(12 - i) / 11, q: CGFloat = r * (i == 0 ? 0.13 : step)
            Draw.dot(bg.ctx, cx + r * 0.78 * cos(a), cy + r * 0.78 * sin(a), q, q, ink)
        }
        PackFace.box(bg, CGRect(x: 46, y: 278, width: 318, height: 182), 3, Draw.rgb(224, 225, 227))
        clock(&L, sys(32, .bold), ink, 62, 320, dot: 2.6)
        // hava yazısı sağa dayalı, yanında derece
        let f = sys(18, .medium), d = Draw.Digits(f, ink), w = SunArc.cells * d.w, deg = Int(ceil(Renderer.advance(f, "°")))
        temp(&L, f, ink, CGFloat(349 - w - deg), 320)
        words(&L, f, ink, 349 - w - deg - 6, 320, right: true)
        PackFace.box(bg, CGRect(x: 62, y: 332, width: 287, height: 3), 0, ink)
        let bf = sys(40, .bold)
        for (i, s) in ["B", "U", "G", "Ü", "N"].enumerated() {
            let x = 62 + 58.6 * CGFloat(i)
            PackFace.box(bg, CGRect(x: x, y: 346, width: 52.6, height: 56), 6, ink)
            PackFace.mid(bg, s, bf, x + 26.3, 374 + bf.capHeight / 2, white)
        }
        let e = date(&L, sys(21, .medium), ink, 62, 438, year: true)
        weekday(&L, sys(21, .medium), ink, e + 8, 438)
        // ibreler
        func stick(_ len: CGFloat, _ w: CGFloat) -> Bitmap {
            let b = Bitmap(14, Int(len) + 8), g = b.ctx
            g.setStrokeColor(Draw.rgb(225, 20, 45).cgColor); g.setLineWidth(w); g.setLineCap(.round)
            g.move(to: CGPoint(x: 7, y: len + 1)); g.addLine(to: CGPoint(x: 7, y: 5)); g.strokePath()
            return b
        }
        for h in [(stick(42, 5), 43, DataType.handHour, (t.h % 12) * 30 + t.m / 2), (stick(66, 3.4), 67, DataType.handMinute, t.m * 6)] {
            let it = Renderer.Item(8, [h.0], 205, 138, type: h.2, sample: h.3)
            it.px = 7; it.py = h.1
            L.items.append(it)
        }
        let hub = Bitmap(12, 12)
        Draw.dot(hub.ctx, 6, 6, 5, 5, ink)
        L.items.append(Renderer.Item(4, [hub], 199, 132))
        return L
    }

    // MARK: 4 · Kündekâri
    private static func carved() -> Renderer.Layout {
        let bg = ground("kundekari"), pale = Draw.rgb(236, 236, 234), orange = Draw.rgb(245, 82, 30), gray = Draw.rgb(128, 128, 126)
        var L = Renderer.Layout(bg: bg)
        clock(&L, pop("Medium", 48), pale, 45, 200, dot: 3)
        // gün adı iki renk
        let f = pop("Medium", 60), up = Int(ceil(f.capHeight)) + 16, w = Int(ceil(Gallery.trDaysFull.map { Renderer.advance(f, $0) }.max() ?? 280)) + 6
        let imgs: [Bitmap] = Gallery.trDaysFull.map { s in
            let b = Bitmap(w, up + 16), cut = s == "Pazartesi" ? 5 : 4, a = String(s.prefix(cut)), z = String(s.dropFirst(cut))
            Renderer.drawText(b, a, f, 2, CGFloat(up), orange)
            if !z.isEmpty { Renderer.drawText(b, z, f, 2 + Renderer.advance(f, a), CGFloat(up), gray) }
            return b
        }
        L.items.append(Renderer.Item(5, imgs, 43, 320 - up, type: DataType.weekday, sample: Templates.now().dow))
        date(&L, pop("Medium", 21), pale, 124, 356, year: true, upper: true)
        let g = pop("Light", 20)
        temp(&L, g, pale, 45, 392)
        words(&L, g, pale, 45 + SunArc.cells * Draw.Digits(g, pale).w + Int(Renderer.advance(g, "° ")) + 4, 392)
        Draw.city(&L, { g.withSize($0) }, 20, 45, 421, pale, maxW: 300, left: true)
        return L
    }

    // MARK: 5-8 ve Kumsal · fotoğraf, büyük saat, hava kartı
    private static func plain(_ n: String, _ dy: Int, _ glass: UIColor) -> Renderer.Layout {
        let bg = ground(n)
        var L = Renderer.Layout(bg: bg)
        clock(&L, sys(104, .light), white, 36, 129 + dy, dot: 5)
        let f = sys(23, .medium), e = date(&L, f, white, 42, 166 + dy, year: false)
        weekday(&L, f, white, e + Int(Renderer.advance(f, " ")), 166 + dy)
        PackFace.box(bg, CGRect(x: 35, y: 189 + dy, width: 340, height: 91), 30, glass)
        temp(&L, sys(SunArc.cells > 2 ? 38 : 50, .light), white, 54, 253 + dy)
        icon(&L, 186, 235 + dy, 40)
        Draw.city(&L, { sys($0, .semibold) }, 20, 298, 230 + dy, white, maxW: 132)
        PackFace.mid(bg, hiLo, sys(19, .regular), 300, CGFloat(257 + dy), white)
        return L
    }
}

// MARK: - Ana ekrandaki büyük widget
enum ThemeShare {
    /// Seçili tema ve sıradaki alarm widget'a gider
    static func push() {
        let s = "\(ThemePair.current?.id ?? 3)|" + (PhoneAlarm.next().map { PhoneAlarm.text($0) } ?? "Yok")
        guard s != UserDefaults.standard.string(forKey: "temaGitti") || ThemeCard.link.read() == nil else { return }
        UserDefaults.standard.set(s, forKey: "temaGitti")
        ThemeCard.link.write(s); WidgetCenter.shared.reloadTimelines(ofKind: "OrtakTema")
    }
}

extension FaceCheck {
    static func pack20(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void, _ dir: URL) {
        let ud = UserDefaults.standard, dow = Templates.now().dow
        func set(_ t: Int, _ code: Int) {
            ud.set(t, forKey: "cTemp"); ud.set(code, forKey: "cCode"); ud.set(t + 5, forKey: "dHi"); ud.set(t - 2, forKey: "dLo"); ud.removeObject(forKey: "yayBasamak")
            let codes: [Int] = [3, 61, 2, 0, 73]
            var fc: [[Int]] = []
            for k in 0..<5 { let hi: Int = t + 2 + k, lo: Int = t - 6 - k, d: Int = (dow + k) % 7; fc.append([codes[k], hi, lo, d]) }
            ud.set(fc, forKey: "xFc")
        }
        ud.set("Mamak", forKey: "xCity")
        set(3, 2); for n in PackFace.themes { one(n, "a", nil, Look1()) }
        ud.set("Yenimahalle, Batıkent", forKey: "xCity"); set(-12, 73); for n in PackFace.themes { one(n, "b-eksi", nil, Look1()) }
        set(6, 2); for n in [PackFace.arc, PackFace.arcPhoto] { one(n, "a", nil, Look1()) }
        for id in 0..<ThemePair.all.count {
            let v = ThemeCard(theme: id, alarm: "07:55", data: .sample).frame(width: 338, height: 354).environment(\.locale, Locale(identifier: "tr_TR"))
            let draw = { MainActor.assumeIsolated {
                let r = ImageRenderer(content: v); r.scale = 1.4
                if let p = r.uiImage?.pngData() { try? p.write(to: dir.appendingPathComponent(String(format: "zz-yeni-w%02d.png", id))) }
                let q = ThemeLock.image(ThemePair.all[id], .sample).preparingThumbnail(of: CGSize(width: 390, height: 844))
                if let p = q?.pngData() { try? p.write(to: dir.appendingPathComponent(String(format: "zz-yeni-k%02d.png", id))) }
            } }
            if Thread.isMainThread { draw() } else { DispatchQueue.main.sync(execute: draw) }
        }
        lines.append("TEMA|" + ThemePair.all.map { "\($0.name) \($0.template.map { FaceNumber.of($0) ?? 0 } ?? -1) \($0.wall.size)" }.joined(separator: ", "))
    }
}
