import UIKit
import CoreText

/// Liquid Glass ailesinin 2.–5. partisi (Ali'nin seçtiği numaralar): 8 10 12 13 · 15 17 18 21 · 24 26 32 33 · 37 38 39 40 · 19 (deneme).
/// Design: Ali Kıyak
extension Glass {
    static let family2: [(name: String, dark: Bool, make: (Design, Bool) -> Renderer.Layout)] = [
        ("Liquid Glass pil halkası", true, { batteryRing($0, $1) }),
        ("Liquid Glass büyük hava", true, { bigWeather($0, $1) }),
        ("Liquid Glass baloncuk", false, { bubbles($0, $1) }),
        ("Liquid Glass takvim", false, { dayFace($0, $1) }),
        ("Liquid Glass analog dijital", true, { twin($0, $1) }),
        ("Liquid Glass güneş yolu", true, { sunPath($0, $1) }),
        ("Liquid Glass çapraz", false, { diagonal($0, $1) }),
        ("Liquid Glass dört kutu", false, { fourBoxes($0, $1) }),
        ("Liquid Glass yağmur", true, { rain($0, $1) }),
        ("Liquid Glass ay", true, { moonFace($0, $1) }),
        ("Liquid Glass hafta", false, { week($0, $1) }),
        ("Liquid Glass büyük analog", true, { bigAnalog($0, $1) }),
        ("Liquid Glass kapaklı", true, { flip($0, $1) }),
        ("Liquid Glass gösterge", true, { gauge($0, $1) }),
        ("Liquid Glass vitray", true, { stained($0, $1) }),
        ("Liquid Glass hareket", false, { activity($0, $1) }),
        ("Liquid Glass iki hap", true, { pills2($0, $1) }),
        ("Liquid Glass gökyüzü 3", true, { sky3($0, $1) }),
        ("Liquid Glass hava ekranı", true, { screen($0, $1) }),
        ("Liquid Glass sade gökyüzü", true, { plainSky($0, $1) }),
        ("Liquid Glass modüler tahmin", true, { modular($0, $1) }),
        ("Liquid Glass hava dev simge", true, { bigIcon($0, $1) }),
    ]
    /// Manzarası kendisine ait olanlar: arka plan seçimi yok
    static let scenes: Set<String> = ["Liquid Glass yağmur", "Liquid Glass ay", "Liquid Glass vitray", "Liquid Glass gökyüzü 3", "Liquid Glass hava ekranı", "Liquid Glass sade gökyüzü", "Liquid Glass hava dev simge"]
    static let green = UIColor(red: 0.29, green: 0.89, blue: 0.48, alpha: 1)

    private static func R(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> (CGRect, CGFloat) { (CGRect(x: x, y: y, width: w, height: h), r) }
    /// Her açılışta aynı dağılımı veren sayı üretici (damla, yıldız, cam parçaları)
    private struct Dice {
        var s: UInt64
        mutating func next(_ a: CGFloat, _ b: CGFloat) -> CGFloat {
            s = s &* 6364136223846793005 &+ 1442695040888963407
            return a + (b - a) * CGFloat((s >> 33) % 100_000) / 100_000
        }
    }

    // MARK: ibreler

    private static func hands(_ k: Sheet, cx: Int, cy: Int, hour: (Int, Int), minute: (Int, Int), second: (Int, Int), stem: Int, color sc: UIColor, cap: Int) {
        let cal = Calendar(identifier: .gregorian), now = Date()
        let h = cal.component(.hour, from: now) % 12, m = cal.component(.minute, from: now), s = cal.component(.second, from: now)
        func add(_ b: Bitmap, _ py: Int, _ type: Int, _ angle: Int) {
            let it = Renderer.Item(8, [b], cx, cy, type: type, sample: angle)
            it.px = b.w / 2; it.py = py
            k.top.append(it)
        }
        func bar(_ w: Int, _ len: Int) -> Bitmap {
            let b = Bitmap(w, len + 4), g = b.ctx
            g.setFillColor(UIColor.white.cgColor)
            g.fill(CGRect(x: CGFloat(w) / 2 - 2.5, y: CGFloat(len - stem) - 6, width: 5, height: CGFloat(stem) + 8))
            g.addPath(UIBezierPath(roundedRect: CGRect(x: 1, y: 1, width: CGFloat(w) - 2, height: CGFloat(len - stem)), cornerRadius: CGFloat(w) / 2 - 1).cgPath); g.fillPath()
            return b
        }
        add(bar(hour.0, hour.1), hour.1, DataType.handHour, h * 30 + m / 2)
        add(bar(minute.0, minute.1), minute.1, DataType.handMinute, m * 6)
        let sb = Bitmap(6, second.0 + second.1)
        sb.ctx.setFillColor(sc.cgColor)
        sb.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 1.5, y: 0, width: 3, height: CGFloat(sb.h)), cornerRadius: 1.5).cgPath); sb.ctx.fillPath()
        add(sb, second.0, DataType.handSecond, s * 6)
        let c = Bitmap(cap, cap), q = CGFloat(cap)
        c.ctx.setFillColor(sc.cgColor); c.ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: q, height: q))
        c.ctx.setFillColor(UIColor(white: 0.12, alpha: 1).cgColor); c.ctx.fillEllipse(in: CGRect(x: q / 3, y: q / 3, width: q / 3, height: q / 3))
        k.top.append(Renderer.Item(4, [c], cx - cap / 2, cy - cap / 2))
    }
    private static func ticks(_ b: Bitmap, cx: CGFloat, cy: CGFloat, outer: CGFloat, short: (CGFloat, CGFloat), long: (CGFloat, CGFloat)) {
        let c = b.ctx
        c.setLineCap(.round); c.setStrokeColor(UIColor.white.cgColor)
        for i in 0..<12 {
            let a = CGFloat(i) * .pi / 6, t = i % 3 == 0 ? long : short, r0 = outer - t.0
            c.setLineWidth(t.1)
            c.move(to: CGPoint(x: cx + r0 * sin(a), y: cy - r0 * cos(a)))
            c.addLine(to: CGPoint(x: cx + outer * sin(a), y: cy - outer * cos(a)))
            c.strokePath()
        }
    }

    // MARK: 8 · Pil halkası

    static func batteryRing(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, [R(35, 24, 340, 340, 170), R(46, 382, 96, 96, 48), R(157, 382, 96, 96, 48), R(268, 382, 96, 96, 48)])
        k.stamp(19, cx: 250, cy: 292)
        let d = 314
        k.live.append(Renderer.Item(5, Gallery.fullRing(d, 14, green, UIColor(white: 1, alpha: 0.2)), 205 - d / 2, 194 - d / 2, type: Templates.gaugeBattery, sample: 8))
        k.date(24, cy: 126)
        k.clock(92, cy: 187, maxW: 250)
        k.number(DataType.battery, 30, cx: 205, cy: 247, sample: 80)
        k.temp(k.cells == 3 ? 24 : 30, cx: 162, cy: 292)
        for (i, q) in [(["heart.fill"], color(0xFF4F6D), DataType.heart, 78), (Sheet.shoe, Sheet.yellow, DataType.steps, 7998), (["flame.fill"], color(0xFF8A3C), DataType.kcal, 86)].enumerated() {
            let x = 94 + 111 * i
            k.symbol(q.0, 24, q.1, x, 414)
            k.number(q.2, 24, cx: x, cy: 446, sample: q.3)
        }
        return k.layout
    }

    // MARK: 10 · Büyük hava

    static func bigWeather(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, open: [CGRect(x: 40, y: 85, width: 330, height: 215)], [R(24, 18, 362, 58, 29), R(18, 316, 374, 168, 46)])
        let ud = UserDefaults.standard
        k.weatherIconFirst(icon: 120, k.cells == 1 ? 124 : k.cells == 2 ? 104 : 84, cx: 205, cy: 206)
        k.words(26, cx: 205, cy: 288, maxW: 340, suffix: "  ·  D:\(ud.integer(forKey: "dLo"))° Y:\(ud.integer(forKey: "dHi"))°")
        k.stamp(20, cx: 205, cy: 130)
        k.clock(34, cx: 112, cy: 47, maxW: 110)
        k.link(18, cx: 218, cy: 47)
        k.pill(40, cx: 288, cy: 47)
        k.number(DataType.battery, 24, cx: 334, cy: 47, sample: 80)
        k.city(26, cx: 205, cy: 100, maxW: 300)

        k.daily(y: 352, step: 47, size: 23, icon: 34, day: 48, iconX: 151, lowX: 220, bar: (232, 312), highX: 366)
        return k.layout
    }

    // MARK: 12 · Baloncuk

    static func bubbles(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, [R(20, 86, 300, 300, 150), R(268, 18, 112, 112, 56), R(318, 262, 80, 80, 40), R(270, 366, 118, 118, 59), R(152, 398, 96, 88, 44), R(62, 394, 72, 72, 36)])
        k.icon(48, 324, 54)
        k.stamp(19, cx: 170, cy: 332)
        k.temp(30, cx: 324, cy: 97)
        k.date(23, cx: 170, cy: 166)
        k.clock(92, cx: 170, cy: 233, maxW: 264)
        k.city(21, cx: 170, cy: 298, maxW: 220)
        k.symbol(["phone.fill"], 20, AppleMissed.red, 358, 286)
        k.missed(24, cx: 358, cy: 317)
        k.ring(106, 8, 32, cx: 329, cy: 425)
        k.symbol(Sheet.shoe, 23, Sheet.yellow, 200, 426)
        k.number(DataType.steps, 23, cx: 200, cy: 457, sample: 7998)
        k.link(20, cx: 98, cy: 430)
        return k.layout
    }

    // MARK: 13 · Takvim

    static func dayFace(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, open: [CGRect(x: 60, y: 20, width: 290, height: 60), CGRect(x: 60, y: 440, width: 290, height: 40)], [R(40, 340, 330, 88, 44)])
        let t = Templates.now(), f = Gallery.hwSys(250, .heavy)
        k.weatherIconFirst(icon: 30, k.cells == 3 ? 20 : 25, cx: 126, cy: 458)
        k.stamp(18, cx: 214, cy: 458)
        let dw = Renderer.wordSet(Gallery.hwSys(38, .semibold), ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"], .white)
        k.live.append(Renderer.Item(5, dw.imgs, 205 - dw.w / 2, 48 - dw.h / 2, type: DataType.weekday, sample: t.dow))
        // cam rakam: düz saydam dolgu ve beyaz kenar (renk geçişi dosyayı çok büyütür)
        let mw = (0..<10).map { Renderer.advance(f, String($0)) }.max() ?? 150
        let w = Int(ceil(mw)) + 6, h = Int(ceil(Renderer.glyphHeight(f, "0"))) + 14
        let imgs = (0..<10).map { (n: Int) -> Bitmap in
            let b = Bitmap(w, h)
            glassText(b, String(n), f)
            return b
        }
        k.live.append(Renderer.Item(6, imgs, 205, 180 - h / 2, type: DataType.day, align: Align.center, dw: w, dh: h, sample: t.day))
        let mo = Renderer.wordSet(Gallery.hwSys(30, .semibold), Gallery.monthsTitle, .white)
        k.live.append(Renderer.Item(5, mo.imgs, 205 - mo.w / 2, 306 - mo.h / 2, type: DataType.month, sample: t.month))
        k.clock(76, cy: 384, maxW: 290)
        k.pill(34, cx: 278, cy: 458)
        k.number(DataType.battery, 22, cx: 314, cy: 458, sample: 80)
        return k.layout
    }
    /// Saydam beyaz dolgulu, beyaz kenarlı yazı (ortalı)
    private static func glassText(_ b: Bitmap, _ t: String, _ f: UIFont) {
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: t, attributes: [.font: f]))
        let path = CGMutablePath()
        for run in (CTLineGetGlyphRuns(line) as? [CTRun]) ?? [] {
            let n = CTRunGetGlyphCount(run)
            var gs = [CGGlyph](repeating: 0, count: n), ps = [CGPoint](repeating: .zero, count: n)
            CTRunGetGlyphs(run, CFRange(location: 0, length: 0), &gs); CTRunGetPositions(run, CFRange(location: 0, length: 0), &ps)
            for i in 0..<n {
                if let p = CTFontCreatePathForGlyph(f as CTFont, gs[i], nil) { path.addPath(p, transform: CGAffineTransform(translationX: ps[i].x, y: ps[i].y)) }
            }
        }
        let r = path.boundingBox
        guard !r.isNull else { return }
        // yazı yolu yukarı doğru çizilir, Bitmap'in y ekseni aşağı bakar
        var m = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: CGFloat(b.w) / 2 - r.midX, ty: CGFloat(b.h) / 2 + r.midY)
        guard let q = path.copy(using: &m) else { return }
        // rakamın yolu kendi üstünden geçebiliyor: önce kenar çizilir, içi boşaltılır, sonra saydam doldurulur (içeride çizgi kalmaz)
        let c = b.ctx
        c.addPath(q); c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(6); c.setLineJoin(.round); c.strokePath()
        c.saveGState(); c.setBlendMode(.clear); c.addPath(q); c.setFillColor(UIColor.black.cgColor); c.fillPath(); c.restoreGState()
        c.addPath(q); c.setFillColor(UIColor(white: 1, alpha: 0.42).cgColor); c.fillPath()
    }

    // MARK: 15 · Analog + dijital

    static func twin(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, [R(26, 26, 224, 224, 112), R(264, 40, 118, 96, 42), R(264, 146, 118, 96, 42), R(20, 264, 370, 134, 46), R(52, 410, 306, 68, 34)])
        ticks(k.bg, cx: 138, cy: 138, outer: 98, short: (10, 4), long: (18, 6))
        k.icon(40, 323, 67)
        k.stamp(18, cx: 205, cy: 461)
        k.temp(28, cx: 323, cy: 109)
        k.ring(80, 7, 26, cx: 323, cy: 194)
        k.clock(118, cy: 331, maxW: 336)
        k.date(23, cy: 433)
        hands(k, cx: 138, cy: 138, hour: (12, 54), minute: (9, 80), second: (90, 18), stem: 12, color: color(0xFF9F3C), cap: 15)
        return k.layout
    }

    // MARK: 17 · Güneş yolu

    static func sunPath(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, open: [CGRect(x: 50, y: 25, width: 310, height: 130)], [R(18, 186, 374, 196, 46), R(52, 398, 146, 72, 36), R(212, 398, 146, 72, 36)])
        let ud = UserDefaults.standard, c = k.bg.ctx
        func first(_ key: String, _ d: String) -> String { (ud.stringArray(forKey: key) ?? []).first ?? d }
        func mins(_ t: String) -> Double { let p = t.split(separator: ":").compactMap { Double($0) }; return p.count == 2 ? p[0] * 60 + p[1] : 0 }
        let rise = first("xRise", "07:00"), set = first("xSet", "18:00")
        let t = Templates.now(), now = Double(t.h * 60 + t.m), a = mins(rise), z = max(a + 60, mins(set))
        let cx: CGFloat = 205, base: CGFloat = 328, rx: CGFloat = 122, ry: CGFloat = 104
        c.setLineCap(.round); c.setStrokeColor(UIColor(white: 1, alpha: 0.55).cgColor); c.setLineWidth(4)
        for i in 0...26 {
            let q = CGFloat.pi * CGFloat(i) / 26, p = CGPoint(x: cx - rx * cos(q), y: base - ry * sin(q))
            c.move(to: p); c.addLine(to: CGPoint(x: p.x + 0.5, y: p.y)); c.strokePath()
        }
        c.setLineWidth(2); c.move(to: CGPoint(x: 52, y: base)); c.addLine(to: CGPoint(x: 358, y: base)); c.strokePath()
        let up = now >= a && now <= z, q = CGFloat.pi * CGFloat(min(1, max(0, (now - a) / (z - a))))
        let sun = CGPoint(x: cx - rx * cos(q), y: base - ry * sin(q))
        let col = up ? color(0xFFD23C) : color(0xC9D2E6)
        c.setFillColor(col.withAlphaComponent(0.3).cgColor); c.fillEllipse(in: CGRect(x: sun.x - 23, y: sun.y - 23, width: 46, height: 46))
        c.setFillColor(col.cgColor); c.fillEllipse(in: CGRect(x: sun.x - 14, y: sun.y - 14, width: 28, height: 28))
        k.text(rise, 20, 52, 356, Align.left); k.text(set, 20, 358, 356, Align.right)
        k.stamp(19, cx: 205, cy: 356)
        k.temp(50, cx: 205, cy: 286)
        k.date(25, cy: 38)
        k.clock(120, cy: 108, maxW: 340)
        k.pill(44, cx: 104, cy: 434); k.number(DataType.battery, 27, cx: 152, cy: 434, sample: 80)
        k.symbol(["phone.fill"], 25, AppleMissed.red, 265, 434); k.missed(28, cx: 304, cy: 434)
        return k.layout
    }

    // MARK: 18 · Çapraz

    static func diagonal(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, [R(22, 22, 232, 196, 56), R(156, 284, 232, 196, 56), R(266, 38, 122, 82, 41), R(266, 130, 122, 82, 41),
                                      R(40, 229, 330, 44, 22), R(22, 290, 122, 82, 41), R(22, 382, 122, 82, 41)])
        k.weatherIconFirst(icon: 32, 27, cx: 327, cy: 67)
        k.stamp(17, cx: 327, cy: 99)
        let t = Templates.now()
        k.pair(DataType.hour, 158, cx: 138, cy: 120, sample: t.h, maxW: 212)
        k.pair(DataType.minute, 158, cx: 272, cy: 382, sample: t.m, maxW: 212)
        k.pill(40, cx: 304, cy: 171); k.number(DataType.battery, 26, cx: 350, cy: 171, sample: 80)
        k.date(23, cy: 251)
        k.symbol(["phone.fill"], 25, AppleMissed.red, 64, 331); k.missed(29, cx: 101, cy: 331)
        k.symbol(Sheet.shoe, 21, Sheet.yellow, 83, 407); k.number(DataType.steps, 23, cx: 83, cy: 438, sample: 7998)
        return k.layout
    }

    // MARK: 21 · Dört kutu

    static func fourBoxes(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, open: [CGRect(x: 100, y: 30, width: 210, height: 34)],
                      [R(34, 72, 166, 156, 48), R(210, 72, 166, 156, 48), R(34, 238, 166, 156, 48), R(210, 238, 166, 156, 48), R(60, 404, 138, 74, 37), R(212, 404, 138, 74, 37)])
        k.weatherIconFirst(icon: 34, 28, cx: 129, cy: 430)
        k.stamp(17, cx: 129, cy: 461)
        let t = Templates.now(), d = Glass.digits(Gallery.hwSys(140, .bold), cell: 176)
        k.live.append(Renderer.Item(6, d.imgs, 117 - 88, 150 - d.h / 2, type: DataType.hour, dw: 176, dh: d.h, sample: t.h, pad2: true))
        k.live.append(Renderer.Item(6, d.imgs, 117 - 88, 316 - d.h / 2, type: DataType.minute, dw: 176, dh: d.h, sample: t.m, pad2: true))
        k.date(24, cy: 47)
        k.pill(42, cx: 256, cy: 441); k.number(DataType.battery, 27, cx: 306, cy: 441, sample: 80)
        return k.layout
    }

    // MARK: 24 · Yağmur damlası

    static func rain(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, scene: { b in
            Gallery.hwGrad(b, [(0, color(0x22384F)), (0.6, color(0x3A6076)), (1, color(0x1C3040))])
            var r = Dice(s: 8), drops: [(CGFloat, CGFloat, CGFloat)] = [], tries = 0
            let keep = [CGRect(x: 22, y: 56, width: 366, height: 186), CGRect(x: 36, y: 326, width: 338, height: 158)]
            while drops.count < 64, tries < 4000 {
                tries += 1
                let sizes: [CGFloat] = [4, 5, 6, 7, 9, 12, 16]
                let q: (CGFloat, CGFloat, CGFloat) = (r.next(4, 406), r.next(4, 498), sizes[Int(r.next(0, 6.99))])
                if keep.contains(where: { $0.insetBy(dx: -q.2 - 2, dy: -q.2 - 2).contains(CGPoint(x: q.0, y: q.1)) }) { continue }
                if drops.contains(where: { hypot($0.0 - q.0, $0.1 - q.1) < $0.2 + q.2 + 4 }) { continue }
                drops.append(q)
            }
            let c = b.ctx
            for d in drops {
                let e = CGRect(x: d.0 - d.2, y: d.1 - d.2, width: 2 * d.2, height: 2.1 * d.2)
                c.setFillColor(UIColor(white: 0, alpha: 0.25).cgColor); c.fillEllipse(in: e.offsetBy(dx: 0, dy: d.2 * 0.22))
                c.setFillColor(color(0x5E8598).cgColor); c.fillEllipse(in: e)
                c.setStrokeColor(UIColor(white: 1, alpha: 0.5).cgColor); c.setLineWidth(max(1, d.2 * 0.13)); c.strokeEllipse(in: e.insetBy(dx: d.2 * 0.08, dy: d.2 * 0.08))
                c.setFillColor(UIColor(white: 1, alpha: 0.9).cgColor); c.fillEllipse(in: CGRect(x: d.0 - d.2 * 0.5, y: d.1 - d.2 * 0.62, width: d.2 * 0.42, height: d.2 * 0.36))
            }
        }, [R(40, 334, 330, 88, 44), R(92, 430, 226, 52, 26)])
        k.weatherIconFirst(icon: 52, 42, cx: 130, cy: 378)
        k.words(23, cx: 338, cy: 364, maxW: 132, align: Align.right)
        k.stamp(20, cx: 339, cy: 395, align: Align.right)
        k.date(25, cy: 76)
        k.clock(134, cy: 157, maxW: 364)
        k.pill(38, cx: 146, cy: 456); k.number(DataType.battery, 24, cx: 188, cy: 456, sample: 80)
        k.symbol(["phone.fill"], 20, AppleMissed.red, 246, 456); k.missed(24, cx: 277, cy: 456)
        return k.layout
    }

    // MARK: 26 · Ay

    static func moonFace(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, scene: { b in
            Gallery.hwGrad(b, [(0, color(0x1B2654)), (0.5, color(0x141B40)), (1, color(0x070A1C))])
            var r = Dice(s: 5)
            for _ in 0..<100 {
                let z = r.next(0.8, 1.9)
                b.ctx.setFillColor(UIColor(white: 1, alpha: r.next(0.3, 0.95)).cgColor)
                b.ctx.fillEllipse(in: CGRect(x: r.next(0, 410), y: r.next(0, 502), width: 2 * z, height: 2 * z))
            }
            // o günkü gerçek evre; kraterler yalnız aydınlık yüzü koyultur
            let m = Gallery.moonDisk(192, Gallery.moonPhase())
            m.ctx.setBlendMode(.multiply)
            m.ctx.setFillColor(color(0xF3EFE0).cgColor); m.ctx.fillEllipse(in: CGRect(x: 0.5, y: 0.5, width: 191, height: 191))
            let spots: [(CGFloat, CGFloat, CGFloat)] = [(62, 66, 21), (130, 52, 13), (112, 112, 25), (44, 118, 12), (154, 92, 10), (88, 34, 8), (76, 148, 14), (142, 142, 9)]
            for q in spots {
                m.ctx.setFillColor(color(0xD9D4C2).cgColor); m.ctx.fillEllipse(in: CGRect(x: q.0 - q.2, y: q.1 - q.2, width: 2 * q.2, height: 2 * q.2))
                m.ctx.setFillColor(color(0xF0EDE2).cgColor); m.ctx.fillEllipse(in: CGRect(x: q.0 - q.2 * 0.55, y: q.1 - q.2 * 0.5, width: 1.2 * q.2, height: 1.2 * q.2))
            }
            m.ctx.setBlendMode(.normal)
            b.draw(m, 109, 26)
        }, [R(26, 176, 358, 176, 50), R(44, 366, 154, 90, 45), R(212, 366, 154, 90, 45)])
        k.weatherIconFirst(icon: 42, 34, cx: 121, cy: 397)
        k.stamp(19, cx: 121, cy: 433)
        k.clock(118, cy: 245, maxW: 330)
        k.date(25, cy: 322)
        k.pill(42, cx: 263, cy: 396); k.number(DataType.battery, 27, cx: 313, cy: 396, sample: 80)
        k.symbol(["phone.fill"], 19, AppleMissed.red, 274, 432); k.missed(23, cx: 303, cy: 432)
        return k.layout
    }

    // MARK: 32 · Hafta

    static func week(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, open: [CGRect(x: 40, y: 25, width: 330, height: 160)], [R(18, 214, 374, 106, 46), R(18, 332, 374, 72, 36), R(56, 416, 298, 62, 31)])
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2
        let now = Date(), t = Templates.now(), c = k.bg.ctx
        k.text("\(Gallery.monthsTitle[t.month]) \(cal.component(.year, from: now))", 26, 205, 42)
        for (i, n) in ["Pt", "Sa", "Ça", "Pe", "Cu", "Ct", "Pz"].enumerated() {
            let x = CGFloat(55 + i * 50), on = i == t.dow
            if on {
                c.setFillColor(UIColor(white: 1, alpha: 0.93).cgColor)
                c.addPath(UIBezierPath(roundedRect: CGRect(x: x - 23, y: 227, width: 46, height: 80), cornerRadius: 23).cgPath); c.fillPath()
            }
            let ink = on ? color(0x1B2233) : UIColor.white
            let day = cal.component(.day, from: cal.date(byAdding: .day, value: i - t.dow, to: now) ?? now)
            Gallery.hwText(k.bg, n, Gallery.hwSys(17, .semibold), x, 251, ink)
            Gallery.hwText(k.bg, "\(day)", Gallery.hwSys(24, .semibold), x, 281, ink)
        }
        k.weatherIconFirst(icon: 44, 34, cx: 106, cy: 368)
        k.words(23, cx: 364, cy: 356, maxW: 150, align: Align.right)
        k.stamp(19, cx: 365, cy: 383, align: Align.right)
        k.clock(134, cy: 121, maxW: 364)
        k.pill(42, cx: 107, cy: 447); k.number(DataType.battery, 26, cx: 156, cy: 447, sample: 80)
        k.symbol(["phone.fill"], 23, AppleMissed.red, 219, 447); k.missed(26, cx: 253, cy: 447)
        k.link(17, cx: 312, cy: 447)
        return k.layout
    }

    // MARK: 33 · Büyük analog

    static func bigAnalog(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let cx = 205, cy = 203
        let k = Sheet(s, dark: dark, [R(18, 16, 374, 374, 187), R(74, 410, 262, 60, 30)])
        ticks(k.bg, cx: CGFloat(cx), cy: CGFloat(cy), outer: 168, short: (18, 6), long: (28, 11))
        for y in [120, 286] {
            let r = CGRect(x: cx - 39, y: y - 39, width: 78, height: 78)
            k.bg.ctx.setFillColor(UIColor(white: 1, alpha: 0.10).cgColor); k.bg.ctx.fillEllipse(in: r)
            k.bg.ctx.setStrokeColor(UIColor(white: 1, alpha: 0.5).cgColor); k.bg.ctx.setLineWidth(1.5); k.bg.ctx.strokeEllipse(in: r)
        }
        k.icon(32, cx, 105)
        k.stamp(18, cx: 118, cy: cy)
        k.temp(k.cells == 3 ? 19 : 23, cx: cx, cy: 137)
        k.ring(70, 6, 22, cx: cx, cy: 286)
        k.date(24, cy: 440)
        hands(k, cx: cx, cy: cy, hour: (18, 98), minute: (14, 144), second: (160, 30), stem: 20, color: color(0xFFB13C), cap: 18)
        return k.layout
    }

    // MARK: 37 · Kapaklı saat

    static func flip(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, open: [CGRect(x: 100, y: 25, width: 210, height: 34)], [R(17, 70, 182, 214, 40), R(211, 70, 182, 214, 40), R(24, 300, 362, 88, 44), R(56, 402, 298, 66, 33)])
        let c = k.bg.ctx, t = Templates.now()
        for x: CGFloat in [17, 211] {
            c.setFillColor(UIColor(white: 0, alpha: 0.38).cgColor); c.fill(CGRect(x: x + 2, y: 175, width: 178, height: 4))
            c.setFillColor(UIColor(white: 1, alpha: 0.3).cgColor); c.fill(CGRect(x: x + 2, y: 179, width: 178, height: 1))
            c.setFillColor(UIColor(white: 1, alpha: 0.75).cgColor)
            for h in [x - 3, x + 176] { c.addPath(UIBezierPath(roundedRect: CGRect(x: h, y: 163, width: 9, height: 28), cornerRadius: 4).cgPath) }
            c.fillPath()
        }
        k.weatherIconFirst(icon: 52, 40, cx: 122, cy: 344)
        k.words(24, cx: 356, cy: 330, maxW: 150, align: Align.right)
        k.stamp(20, cx: 357, cy: 361, align: Align.right)
        // rakamların ortasındaki ince yarık kapağın birleşme yeridir
        var fs: CGFloat = 132
        var d = Glass.digits(Gallery.hwSys(fs, .bold))
        while 2 * d.w > 162 { fs -= 2; d = Glass.digits(Gallery.hwSys(fs, .bold)) }
        for b in d.imgs { b.ctx.clear(CGRect(x: 0, y: d.h / 2 - 2, width: b.w, height: 4)) }
        k.live.append(Renderer.Item(6, d.imgs, 108 - d.w, 177 - d.h / 2, type: DataType.hour, dw: d.w, dh: d.h, sample: t.h, pad2: true))
        k.live.append(Renderer.Item(6, d.imgs, 302 - d.w, 177 - d.h / 2, type: DataType.minute, dw: d.w, dh: d.h, sample: t.m, pad2: true))
        k.date(25, cy: 42)
        k.pill(42, cx: 107, cy: 435); k.number(DataType.battery, 26, cx: 156, cy: 435, sample: 80)
        k.symbol(["phone.fill"], 23, AppleMissed.red, 219, 435); k.missed(26, cx: 253, cy: 435)
        k.link(17, cx: 312, cy: 435)
        return k.layout
    }

    // MARK: 38 · Gösterge

    static func gauge(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, [R(28, 16, 354, 354, 177), R(30, 386, 110, 88, 44), R(150, 386, 110, 88, 44), R(270, 386, 110, 88, 44)])
        let cx: CGFloat = 205, cy: CGFloat = 193, r: CGFloat = 154, lw: CGFloat = 16, c = k.bg.ctx
        c.setLineCap(.butt); c.setStrokeColor(UIColor(white: 1, alpha: 0.85).cgColor)
        for n in 0...10 {
            let a = CGFloat(-125 + 25 * n) * .pi / 180
            c.setLineWidth(n % 5 == 0 ? 4 : 2)
            c.move(to: CGPoint(x: cx + 128 * sin(a), y: cy - 128 * cos(a))); c.addLine(to: CGPoint(x: cx + 138 * sin(a), y: cy - 138 * cos(a))); c.strokePath()
        }
        k.icon(34, 85, 412)
        k.stamp(20, cx: 205, cy: 316)
        // yay: üstten başlayıp en alt ucuna kadar olan kutu
        let w = Int(2 * r + lw) + 4, h = Int(r + lw + r * cos(55 * .pi / 180)) + 6, m = CGPoint(x: CGFloat(w) / 2, y: r + lw / 2 + 2)
        let frames = (0...10).map { (f: Int) -> Bitmap in
            let b = Bitmap(w, h), g = b.ctx
            g.setLineCap(.round); g.setLineWidth(lw)
            func arc(_ to: CGFloat, _ col: UIColor) {
                g.setStrokeColor(col.cgColor)
                g.addArc(center: m, radius: r, startAngle: (-125 - 90) * .pi / 180, endAngle: (to - 90) * .pi / 180, clockwise: false); g.strokePath()
            }
            arc(125, UIColor(white: 1, alpha: 0.2))
            if f > 0 { arc(-125 + 25 * CGFloat(f), green) }
            return b
        }
        k.live.append(Renderer.Item(5, frames, Int(cx) - w / 2, Int(cy - m.y), type: Templates.gaugeBattery, sample: 8))
        k.date(23, cy: 118)
        k.clock(88, cy: 178, maxW: 240)
        k.number(DataType.battery, 40, cx: 205, cy: 244, sample: 80)
        k.text("Pil", 19, 205, 280)
        k.temp(25, cx: 85, cy: 449)
        k.symbol(Sheet.shoe, 24, Sheet.yellow, 205, 414); k.number(DataType.steps, 23, cx: 205, cy: 447, sample: 7998)
        k.symbol(["phone.fill"], 21, AppleMissed.red, 325, 413); k.missed(25, cx: 325, cy: 447)
        return k.layout
    }

    // MARK: 39 · Vitray

    static func stained(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, scene: { b in
            let xs: [CGFloat] = [0, 86, 170, 250, 334, 410], ys: [CGFloat] = [0, 84, 170, 252, 336, 420, 502]
            let cols: [UInt32] = [0xD24A5E, 0xD6863C, 0xD8B548, 0x37B07E, 0x2B99C4, 0x3A5EDB, 0x7A49D2, 0xC2469F]
            var r = Dice(s: 41)
            var pts: [[CGPoint]] = []
            for (j, y) in ys.enumerated() {
                var line: [CGPoint] = []
                for (i, x) in xs.enumerated() {
                    let dx: CGFloat = i > 0 && i < 5 ? r.next(-24, 24) : 0
                    let dy: CGFloat = j > 0 && j < 6 ? r.next(-24, 24) : 0
                    line.append(CGPoint(x: x + dx, y: y + dy))
                }
                pts.append(line)
            }
            let c = b.ctx
            c.setLineJoin(.round); c.setLineWidth(4); c.setStrokeColor(color(0x15172C).cgColor)
            var last = -1
            for j in 0..<6 {
                for i in 0..<5 {
                    let q = [pts[j][i], pts[j][i + 1], pts[j + 1][i + 1], pts[j + 1][i]]
                    let tri: [[Int]] = (i + j) % 2 == 1 ? [[0, 1, 2], [0, 2, 3]] : [[0, 1, 3], [1, 2, 3]]
                    for t in tri {
                        var n = Int(r.next(0, 7.99))
                        if n == last { n = (n + 3) % 8 }
                        last = n
                        c.setFillColor(color(cols[n]).cgColor)
                        c.move(to: q[t[0]]); c.addLine(to: q[t[1]]); c.addLine(to: q[t[2]]); c.closePath()
                        c.drawPath(using: .fillStroke)
                    }
                }
            }
        }, tint: UIColor(red: 0.05, green: 0.06, blue: 0.19, alpha: 0.6), [R(24, 104, 362, 186, 54), R(36, 304, 338, 96, 46)])
        k.weatherIconFirst(icon: k.cells == 3 ? 38 : 44, k.cells == 3 ? 27 : 34, cx: 103, cy: 336)
        k.stamp(19, cx: 103, cy: 374)
        k.clock(120, cy: 178, maxW: 336)
        k.date(25, cy: 260)
        k.pill(42, cx: 200, cy: 352); k.number(DataType.battery, 26, cx: 248, cy: 352, sample: 80)
        k.symbol(["phone.fill"], 24, AppleMissed.red, 304, 352); k.missed(27, cx: 337, cy: 352)
        return k.layout
    }

    // MARK: 40 · Hareket

    static func activity(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, open: [CGRect(x: 50, y: 85, width: 310, height: 110)], [R(82, 20, 246, 48, 24), R(20, 218, 370, 124, 50), R(20, 356, 116, 122, 42), R(147, 356, 116, 122, 42), R(274, 356, 116, 122, 42)])
        k.stamp(19, cx: 325, cy: 308)
        k.date(23, cy: 44)
        k.clock(122, cy: 142, maxW: 344)
        k.symbol(Sheet.shoe, 44, Sheet.yellow, 76, 280)
        let d = Glass.digits(Gallery.hwSys(48, .semibold))
        k.live.append(Renderer.Item(6, d.imgs, 118, 268 - d.h / 2, type: DataType.steps, align: Align.left, dw: d.w, dh: d.h, sample: 7998))
        k.text("Adım", 22, 120, 313, Align.left)
        k.temp(34, cx: 325, cy: 262)
        for (i, q) in [(["heart.fill"], color(0xFF4F6D), DataType.heart, 78, "Nabız"), (["flame.fill"], color(0xFF8A3C), DataType.kcal, 86, "Kalori")].enumerated() {
            let x = 78 + 127 * i
            k.symbol(q.0, 27, q.1, x, 386)
            k.number(q.2, 28, cx: x, cy: 423, sample: q.3)
            k.text(q.4, 17, CGFloat(x), 455)
        }
        k.pill(44, cx: 332, cy: 386); k.number(DataType.battery, 28, cx: 332, cy: 423, sample: 80); k.text("Pil", 17, 332, 455)
        return k.layout
    }

    // MARK: 19 · İki hap (deneme)

    /// Rakamlar alt alta. Saat iki basamağı hep yan yana yazar; burada her basamak bir resim listesidir:
    /// saatin 24, dakikanın 60 değeri için o basamağın resmi seçilir. Resimler ortaktır, dosyaya 10 rakam girer.
    /// Saat solda, dakika sağda. İki rakam yan yana tek sayı öğesi: alt alta dizmek için denenen liste öğesi
    /// (saat/dakika türünde 24 ve 60 resim) saatte 00:00'da takılı kaldı (25.12.2026).
    static func pills2(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, open: [CGRect(x: 100, y: 22, width: 210, height: 34)],
                      [R(26, 72, 174, 190, 75), R(210, 72, 174, 190, 75), R(26, 280, 358, 96, 48), R(46, 392, 200, 76, 38), R(262, 392, 102, 76, 38)])
        k.weatherIconFirst(icon: 58, 50, cx: 124, cy: 328)
        k.stamp(25, cx: 296, cy: 328)
        let t = Templates.now()
        k.pair(DataType.hour, 118, cx: 113, cy: 167, sample: t.h, maxW: 150)
        k.pair(DataType.minute, 118, cx: 297, cy: 167, sample: t.m, maxW: 150)
        k.date(25, cy: 40)
        k.pill(50, cx: 112, cy: 430); k.number(DataType.battery, 31, cx: 178, cy: 430, sample: 80)
        k.link(24, cx: 313, cy: 430)
        return k.layout
    }

    // MARK: Gökyüzü hava 3 sabit'in camlısı

    /// Düzeni ve gökyüzü resimleri Gökyüzü hava 3 sabit'ten; gökyüzü değişince kadran bir kez yenilenir (SkyAuto)
    static func sky3(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, scene: { _ = Gallery.hwSky($0, real: true, moon: CGPoint(x: 340, y: 236)) },
                      [R(20, 18, 80, 80, 40), R(110, 22, 190, 72, 36), R(310, 18, 80, 80, 40), R(24, 108, 362, 270, 56), R(42, 392, 84, 84, 42), R(163, 392, 84, 84, 42), R(284, 392, 84, 84, 42)])
        k.icon(48, 350, 58)
        k.words(26, cx: 205, cy: 277, maxW: 320)
        k.lowHigh(23, cx: 205, cy: 309)
        k.stamp(20, cx: 205, cy: 341)
        k.ring(72, 6, 25, cx: 60, cy: 58)
        k.clock(54, cy: 58, maxW: 166)
        k.city(26, cx: 205, cy: 138, maxW: 310)
        k.temp(110, cx: 205, cy: 207)
        // UV ve nem çizilidir (gönderildiği andaki değer)
        let e = Gallery.wxExtra(), c = k.bg.ctx
        let uv = WeatherFetcher.dayNow ? max(0, k.ud.object(forKey: "cUV") as? Int ?? e.uv) : 0, hum = max(0, min(100, e.hum))
        func dial(_ cx: CGFloat, _ part: CGFloat, _ col: UIColor, _ t: String, _ label: String) {
            c.setLineCap(.round); c.setLineWidth(6)
            c.setStrokeColor(UIColor(white: 1, alpha: 0.24).cgColor); c.strokeEllipse(in: CGRect(x: cx - 34, y: 400, width: 68, height: 68))
            if part > 0 {
                c.setStrokeColor(col.cgColor)
                c.addArc(center: CGPoint(x: cx, y: 434), radius: 34, startAngle: -.pi / 2, endAngle: -.pi / 2 + 2 * .pi * min(0.9999, part), clockwise: false); c.strokePath()
            }
            k.text(t, 21, cx, 428); k.text(label, 13, cx, 449)
        }
        dial(84, CGFloat(uv) / 11, green, "\(uv)", "UV")
        dial(326, CGFloat(hum) / 100, color(0x5CC8FF), "%\(hum)", "NEM")
        k.link(20, cx: 205, cy: 434, maxW: 46)
        return k.layout
    }

    // MARK: Hava ekranı'nın camlısı

    /// Zemin havanın gerçek gökyüzü fotoğrafı; saatlik ve günlük tahmin cam kartlarda. 3 saatte bir yenilenir (SkyAuto.hoursOld)
    static func screen(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, open: [CGRect(x: 90, y: 72, width: 230, height: 80), CGRect(x: 90, y: 152, width: 230, height: 90)], scene: { b in
            // parçalı ve bulutlu gecenin fotoğrafında ay sağ altta: camların arkasında parlak leke oluyor, dereceler okunmuyordu
            let n = Gallery.skyPhotoName(), own = Gallery.skyOverride == nil
            let calm = ["parcali_gece", "bulutlu_gece"].contains(n) || (own && n == "bulutlu" && !WeatherFetcher.dayNow)
            if calm, !(own && WeatherFetcher.twilightNow) { _ = Gallery.hwSky(b, real: true, moon: CGPoint(x: 342, y: 140)) }
            else if let im = Gallery.skyPhoto("wx2") { b.draw(im, CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H)) } else { _ = Gallery.hwSky(b, real: true) }
        }, [R(24, 16, 362, 48, 24), R(16, 250, 378, 112, 36), R(16, 370, 378, 118, 38)])
        k.words(27, cx: 205, cy: 203, maxW: 320)
        k.lowHigh(22, cx: 205, cy: 231)
        k.text("Hava Koşulları", 16, 40, 269, Align.left)
        k.stamp(17, cx: 372, cy: 269, align: Align.right)
        k.hours(x: 60, step: 58, y: (290, 316, 343), hour: 18, icon: 30, temp: 19)
        k.daily(y: 395, step: 34, size: 20, icon: 28, day: 50, iconX: 142, lowX: 202, bar: (216, 306), highX: 360)
        k.clock(30, cx: 106, cy: 40, maxW: 100)
        k.link(16, cx: 205, cy: 40)
        k.pill(36, cx: 296, cy: 40)
        k.number(DataType.battery, 22, cx: 338, cy: 40, sample: 80)
        k.city(27, cx: 205, cy: 85, maxW: 310)
        k.temp(84, cx: 205, cy: 142)
        return k.layout
    }

    // MARK: Sade gökyüzü'nün camlısı

    static func plainSky(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, open: [CGRect(x: 90, y: 72, width: 230, height: 80), CGRect(x: 90, y: 152, width: 230, height: 90)],
                      scene: { _ = Gallery.hwSky($0, real: true, moon: CGPoint(x: 342, y: 140)) },
                      [R(24, 16, 362, 48, 24), R(20, 254, 370, 156, 50), R(62, 422, 286, 60, 30)])
        k.words(27, cx: 205, cy: 203, maxW: 300)
        k.lowHigh(22, cx: 205, cy: 231)
        k.stamp(17, cx: 205, cy: 467)
        k.symbol(["phone.fill"], 19, AppleMissed.red, 72, 40)
        k.missed(22, cx: 98, cy: 40)
        k.link(16, cx: 205, cy: 40)
        k.pill(36, cx: 296, cy: 40); k.number(DataType.battery, 23, cx: 339, cy: 40, sample: 80)
        k.city(25, cx: 205, cy: 85, maxW: 310)
        k.temp(84, cx: 205, cy: 142)
        k.clock(120, cy: 332, maxW: 344)
        k.date(23, cy: 441)   // rakamları pil yüzdesiyle aynı boyda: resimler ortak
        return k.layout
    }

    // MARK: Modüler tahmin'in camlısı

    /// Halkalar (adım, nabız, pil), saat, semt, beş saatlik tahmin, nabız, kendi fotoğrafı, rüzgâr. Tahmin ve rüzgâr çizilidir (SkyAuto.hoursOld).
    static func modular(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, [R(22, 20, 108, 108, 54), R(142, 20, 246, 108, 48), R(22, 140, 366, 52, 26), R(22, 204, 366, 158, 44),
                                      R(42, 378, 100, 100, 50), R(155, 378, 100, 100, 50), R(268, 378, 100, 100, 50)])
        let c = k.bg.ctx, ud = k.ud
        k.text("Saatlik tahmin", 17, 46, 224, Align.left)
        k.stamp(17, cx: 364, cy: 224, align: Align.right)
        let codes = ud.array(forKey: "hCodes") as? [Int] ?? [], days = ud.array(forKey: "hDay") as? [Int] ?? [], temps = ud.array(forKey: "hTemp") as? [Int] ?? []
        let start = ud.integer(forKey: "hStart")
        var off = (Calendar.current.component(.hour, from: Date()) - start + 24) % 24
        if off > 11 { off = 0 }
        c.setFillColor(UIColor(white: 1, alpha: 0.2).cgColor)
        for n in 1..<5 { c.fill(CGRect(x: 40 + 66 * n - 1, y: 240, width: 2, height: 104)) }
        for n in 0..<5 {
            let i = off + n, x = CGFloat(73 + 66 * n)
            k.text(i < temps.count ? "\(temps[i])°" : "--", 23, x + (i < temps.count ? 3 : 0), 254)
            if i < codes.count {
                let day = i < days.count ? days[i] == 1 : WeatherFetcher.dayNow
                k.bg.draw(Weather.icon(Weather.iconFor(codes[i], day), 42), x - 21, 270)
            }
            k.text(String(format: "%02d", (start + i) % 24), 18, x, 332)
        }
        // kendi fotoğrafın (uygulamada "Fotoğraf seç")
        let ph = CGRect(x: 162, y: 385, width: 86, height: 86)
        if Gallery.photo != nil {
            c.saveGState(); c.addEllipse(in: ph); c.clip(); Gallery.photoInto(k.bg, ph); c.restoreGState()
        } else { k.symbol(["photo.fill", "photo"], 34, .white, 205, 428) }
        // rüzgâr: çevrede çentikler, ortada hız ve yön
        c.setStrokeColor(color(0x8FD8FF).cgColor); c.setLineCap(.butt)
        for n in 0..<24 {
            let a = CGFloat(n) * .pi / 12, main = n % 6 == 0, r1: CGFloat = main ? 36 : 40
            c.setLineWidth(main ? 3 : 1.6)
            c.move(to: CGPoint(x: 318 + sin(a) * r1, y: 428 - cos(a) * r1)); c.addLine(to: CGPoint(x: 318 + sin(a) * 45, y: 428 - cos(a) * 45)); c.strokePath()
        }
        k.text("\(ud.integer(forKey: "xWind"))", 27, 318, 421); k.text(ud.string(forKey: "xWdir") ?? "K", 16, 318, 446)
        k.symbol(["heart.fill"], 29, color(0xFF4F6D), 92, 411)

        let rings: [(Int, UIColor, Int, Int)] = [(43, color(0xFF3B6B), Templates.gaugeSteps, 7), (30, color(0xB6FF3C), Templates.gaugeHeart, 6), (17, color(0x3CE0FF), Templates.gaugeBattery, 8)]
        for r in rings {
            let size = 2 * r.0 + 11
            let it = Renderer.Item(5, Gallery.fullRing(size, 10, r.1, r.1.withAlphaComponent(0.28)), 76 - size / 2, 74 - size / 2, type: r.2, sample: r.3)
            it.tag = "halka"
            k.live.append(it)
        }
        // tarih, derece ve nabız aynı boyda: rakam resimleri ortak (resim sayısı sınırı)
        k.date(24, cx: 265, cy: 43, short: true)
        k.clock(72, cx: 265, cy: 89, maxW: 214)
        k.city(23, cx: 128, cy: 166, maxW: 176)
        k.link(15, cx: 252, cy: 166)
        k.temp(24, cx: 338, cy: 166)
        k.number(DataType.heart, 24, cx: 92, cy: 446, sample: 72)
        return k.layout
    }

    // MARK: Hava dev simge'nin camlısı

    static func bigIcon(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        // ay simgenin arkasında ikinci bir ay gibi durmasın: ekranın dışına
        let k = Sheet(s, dark: dark, scene: { _ = Gallery.hwSky($0, real: true, moon: CGPoint(x: -300, y: -300)) },
                      [R(18, 22, 66, 66, 33), R(95, 18, 220, 72, 36), R(326, 22, 66, 66, 33), R(42, 102, 326, 290, 64), R(42, 404, 326, 76, 38)])
        k.icon(176, 205, 206)
        // "Güneşli ↻ 12:00": ikisi birlikte ortalı
        let f = Gallery.hwSys(20, .semibold), tw = Int(Renderer.advance(f, Weather.liveNames[WxStamp.nowSlot])), sw = 21 + Int(Renderer.advance(f, "00:00"))
        let x = 205 - (tw + 14 + sw) / 2
        k.words(20, cx: x + tw, cy: 459, maxW: tw + 6, align: Align.right)   // geniş tutulursa resim ekranın soluna taşıyor, saat hava öğelerini birlikte kaydırıyor
        k.stamp(20, cx: x + tw + 14, cy: 459, align: Align.left)
        k.link(18, cx: 51, cy: 55)
        k.clock(54, cy: 54, maxW: 190)
        k.ring(58, 6, 20, cx: 359, cy: 55)
        k.temp(76, cx: 205, cy: 344)
        k.city(24, cx: 205, cy: 430, maxW: 290)
        return k.layout
    }
}
