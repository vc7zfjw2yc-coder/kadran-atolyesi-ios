import AppIntents
import SwiftUI
import UIKit

// On ikinci paket (01.01.2027): Kilit ekranı, Eski bilgisayar, Masaüstü, Telefon, Sade kilit. Yönetici: Ali Kıyak

extension PackFace {
    static let twelve = [lock, term, desk, phone, plain]
    /// Kendi resmi (Profil sırası) ya da hazır zemin
    private static func wall(_ slot: Int, _ cols: [UIColor], _ at: [CGFloat]) -> Bitmap {
        let b = Bitmap(Renderer.W, Renderer.H), all = CGRect(x: 0, y: 0, width: 410, height: 502)
        if let im = Profil.image(slot)?.cgImage {
            fill(b, im, all, UIBezierPath(rect: all))
            b.ctx.setFillColor(UIColor(white: 0, alpha: 0.24).cgColor); b.ctx.fillBox(all)
        } else {
            Renderer.linear(b.ctx, cols, at, .zero, CGPoint(x: 410, y: 502))
            Draw.dot(b.ctx, 325, 90, 180, 180, UIColor(white: 1, alpha: 0.06))
        }
        return b
    }
    private static func tileIcon(_ b: Bitmap, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat, _ col: UIColor, _ sym: [String], _ size: CGFloat, _ ink: UIColor = .white) {
        box(b, CGRect(x: x, y: y, width: z, height: z), z * 0.24, col)
        Gallery.symAny(b, sym, size, ink, cx: x + z / 2, cy: y + z / 2)
    }
    private static func face(_ b: Bitmap, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat) {
        let r = CGRect(x: x, y: y, width: z, height: z), p = UIBezierPath(roundedRect: r, cornerRadius: z * 0.24)
        if let im = Profil.image(0)?.cgImage { fill(b, im, r, p, 0.5); return }
        box(b, r, z * 0.24, Draw.rgb(22, 32, 60))
        let f = sys(z * 0.4, .heavy); mid(b, Profil.letters, f, r.midX, r.midY + f.capHeight / 2, white)
    }
    /// "4°" ortalı, canlı
    private static func degree(_ L: inout Renderer.Layout, _ d: Draw.Digits, _ f: UIFont, _ x: CGFloat, _ base: Int, _ col: UIColor) {
        let n = Glass.cells(Profil.temp) * d.w, r = Int(x) - n / 2 + n
        let it = d.item(r, base, Weather.typeTemp, Align.right, Profil.temp); it.tag = "sabit_hava"; L.items.append(it)
        Renderer.drawText(L.bg, "°", f, CGFloat(r), CGFloat(base), col)
    }
    private static func percent(_ L: inout Renderer.Layout, _ d: Draw.Digits, _ f: UIFont, _ x: CGFloat, _ base: Int, _ col: UIColor) {
        let p = Renderer.advance(f, "%"), a = x - (p + CGFloat(2 * d.w)) / 2
        Renderer.drawText(L.bg, "%", f, a, CGFloat(base), col)
        L.items.append(d.item(Int(a + p), base, DataType.battery, Align.left, 84))
    }
    private static func dateMid(_ L: inout Renderer.Layout, _ f: UIFont, _ base: Int, _ col: UIColor) { _ = dateLeft(&L, f, Int(205 - dateWidth(f) / 2), base, col) }

    // MARK: 460 · Kilit ekranı
    static func lockFace() -> Renderer.Layout {
        let bg: Bitmap
        if Profil.image(8) == nil, let u = Bundle.main.url(forResource: "sehir_kale_gece", withExtension: "jpg"), let im = UIImage(contentsOfFile: u.path)?.cgImage {
            bg = Bitmap(Renderer.W, Renderer.H); bg.draw(im, CGRect(x: 0, y: 0, width: 410, height: 502))
        } else { bg = wall(8, [Draw.rgb(12, 29, 77), Draw.rgb(42, 91, 208)], [0, 1]) }
        var L = Renderer.Layout(bg: bg)
        dateMid(&L, sys(26, .semibold), 66, white)
        time(&L, sys(118, .semibold), 205, 182, white)
        let f = sys(27, .bold), d = Draw.Digits(f, white), s = sys(17, .regular), soft = UIColor(white: 1, alpha: 0.88)
        for (i, q) in [("figure.walk", "Adım"), ("heart.fill", "Nabız"), ("cloud.sun.fill", Profil.place)].enumerated() {
            let x = 25 + CGFloat(i) * 124, m = x + 56
            box(bg, CGRect(x: x, y: 352, width: 112, height: 112), 28, UIColor(red: 0.04, green: 0.06, blue: 0.11, alpha: 0.55))
            Gallery.symAny(bg, [q.0], 29, i == 2 ? Draw.rgb(255, 212, 77) : white, cx: m, cy: 382)
            let n = fit(q.1, 17, .regular, 98, least: 11); mid(bg, n.1, i == 2 ? n.0 : s, m, 449, soft)
            if i == 0 { L.items.append(d.item(Int(m), 426, DataType.steps, Align.center, 6240)) }
            if i == 1 { L.items.append(d.item(Int(m), 426, DataType.heart, Align.center, 72)) }
            if i == 2 { degree(&L, d, f, m, 426, white) }
        }
        return L
    }

    // MARK: 464 · Sade kilit
    /// Çizilen hava en çok üç saatte bir değişir, kadran sık yüklenmesin
    struct Sky: Codable, Equatable { var at = Date.distantPast, code = 0, day = true, low: Int?, top: Int?, place = "" }
    static func sky(_ now: Date = Date()) -> Sky {
        let ud = UserDefaults.standard, old = ud.data(forKey: "sadeHava").flatMap { try? JSONDecoder().decode(Sky.self, from: $0) }
        if let o = old, now.timeIntervalSince(o.at) < 3 * 3600, o.day == WeatherFetcher.dayNow, o.place == Profil.place { return o }
        let t = Templates.now(), fc = ((ud.array(forKey: "xFc") as? [[Int]]) ?? []).first { $0.count >= 4 && $0[3] == t.dow }
        let s = Sky(at: now, code: ud.object(forKey: "cCode") as? Int ?? 0, day: WeatherFetcher.dayNow, low: fc?[2], top: fc?[1], place: Profil.place)
        ud.set(try? JSONEncoder().encode(s), forKey: "sadeHava")
        return s
    }
    static var plainKey: String { let s = sky(); return "\(s.code)\(s.day)\(s.low ?? 0)\(s.top ?? 0)" }   // alarm burada yok: değişince kadran yüklenmez, yazısı bir sonraki yüklemede yenilenir (Ali, 1.1.2027)
    private static func skyIcon(_ c: Int, _ day: Bool) -> String {
        switch c {
        case 0: return day ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: return day ? "cloud.sun.fill" : "cloud.moon.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...67, 80...82: return "cloud.rain.fill"
        case 71...77, 85, 86: return "cloud.snow.fill"
        case 95...: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }
    static func plainFace() -> Renderer.Layout {
        let bg = Bitmap(Renderer.W, Renderer.H), c = bg.ctx, all = CGRect(x: 0, y: 0, width: 410, height: 502), t = Templates.now()
        let own = Profil.image(8) ?? Bundle.main.url(forResource: "sehir_kale_gece", withExtension: "jpg").flatMap { UIImage(contentsOfFile: $0.path) }
        if let im = own?.cgImage { fill(bg, im, all, UIBezierPath(rect: all)) }
        Renderer.linear(c, [UIColor(white: 0, alpha: 0.42), UIColor(white: 0, alpha: 0), UIColor(white: 0, alpha: 0), UIColor(white: 0, alpha: 0.62), UIColor(white: 0, alpha: 0.72)], [0, 0.24, 0.62, 0.8, 1], .zero, CGPoint(x: 0, y: 502))
        var L = Renderer.Layout(bg: bg)
        // "01:21  01 Oca Cum"
        let days = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"], mon = ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]
        let f = sys(33, .semibold), d = Draw.Digits(f, white), cw = Int(Renderer.advance(f, ":")), sp = Int(Renderer.advance(f, " ")), mw = Int(Renderer.advance(f, mon[t.month])), ww = Int(Renderer.advance(f, days[t.dow]))
        var x = 205 - (6 * d.w + cw + 16 + 2 * sp + mw + ww) / 2
        L.items.append(d.item(x, 62, DataType.hour, Align.left, t.h, pad2: true)); x += 2 * d.w
        Renderer.drawText(bg, ":", f, CGFloat(x), 60, white); x += cw
        L.items.append(d.item(x, 62, DataType.minute, Align.left, t.m, pad2: true)); x += 2 * d.w + 16
        L.items.append(d.item(x, 62, DataType.day, Align.left, t.day)); x += 2 * d.w + sp
        let mo = Draw.words(mon, f, white, align: -1), wd = Draw.words(days, f, white, align: -1)
        L.items.append(Renderer.Item(5, mo.imgs, x - 2, 62 - mo.up, type: DataType.month, sample: t.month)); x += mw + sp
        L.items.append(Renderer.Item(5, wd.imgs, x - 2, 62 - wd.up, type: DataType.weekday, sample: t.dow))
        // hava
        let s = sky()
        Gallery.symAny(bg, [skyIcon(s.code, s.day), "cloud.fill"], 34, white, cx: 62, cy: 421)
        let wf = sys(24, .semibold), n = Draw.Digits(wf, white), r = 92 + Glass.cells(Profil.temp) * n.w, it = n.item(r, 407, Weather.typeTemp, Align.right, Profil.temp)
        it.tag = "sabit_hava"; L.items.append(it)
        Renderer.drawText(bg, "°", wf, CGFloat(r), 407, white)
        let px = CGFloat(r) + Renderer.advance(wf, "° "), p = fit(s.place, 24, .semibold, 284 - px, least: 14)
        Renderer.drawText(bg, p.1, p.0, px, 407, white)
        let w = fit(WeatherFetcher.name(s.code), 19, .medium, 190); Renderer.drawText(bg, w.1, w.0, 92, 430, white)
        if let a = s.low, let b = s.top { Renderer.drawText(bg, "D \(a)° Y \(b)°", sys(18, .medium), 92, 452, white) }
        L.wxTimeY = 436   // "↻ 10:25" derece satırına yapışmasın
        // iPhone'un alarmı (Kestirmeler getirir); kurulmadıysa saatin kendi alarmı
        Draw.dot(c, 336, 430, 41, 41, UIColor(white: 1, alpha: 0.27))
        Gallery.symAny(bg, ["alarm.fill"], 23, white, cx: 336, cy: 411)
        if let a = PhoneAlarm.next() { mid(bg, String(format: "%02d:%02d", a / 60, a % 60), sys(25, .regular), 336, 449, white) } else { mid(bg, "Yok", sys(22, .regular), 336, 448, white) }
        return L
    }

    // MARK: 461 · Eski bilgisayar
    static func termFace() -> Renderer.Layout {
        let bg = Bitmap(Renderer.W, Renderer.H), c = bg.ctx, ink = Draw.rgb(61, 255, 124), dim = Draw.rgb(40, 162, 80), t = Templates.now(), tr = Locale(identifier: "tr_TR")
        c.setFillColor(Draw.rgb(2, 10, 5).cgColor); c.fillBox(CGRect(x: 0, y: 0, width: 410, height: 502))
        func mono(_ z: CGFloat, _ w: UIFont.Weight) -> UIFont { UIFont.monospacedSystemFont(ofSize: z, weight: w) }
        let who = "C:\\" + (Profil.name.split(separator: " ").first.map(String.init) ?? "ALİ").uppercased(with: tr) + ">", pf = mono(20, .regular), rf = mono(23, .regular), vf = mono(23, .bold)
        let cmd = who + " SAAT"; Renderer.drawText(bg, cmd, pf, 40, 62, dim)
        var L = Renderer.Layout(bg: bg)
        time(&L, mono(102, .bold), 205, 162, ink)
        c.setStrokeColor(dim.withAlphaComponent(0.7).cgColor); c.setLineWidth(2); c.setLineDash(phase: 0, lengths: [8, 6]); c.move(to: CGPoint(x: 36, y: 190)); c.addLine(to: CGPoint(x: 374, y: 190)); c.strokePath(); c.setLineDash(phase: 0, lengths: [])
        // satır arası dördün katı: çizgiler her satırda aynı yere gelir
        let d = Draw.Digits(vf, ink), x = 152, base = { (i: Int) in 226 + 36 * i }
        for (i, n) in ["GÜN", "TARİH", "ADIM", "NABIZ", "HAVA", "PİL"].enumerated() { Renderer.drawText(bg, n, rf, 40, CGFloat(base(i)), dim) }
        let days = Gallery.trDaysFull.map { $0.uppercased(with: tr) }, months = Gallery.monthsTitle.map { $0.uppercased(with: tr) }
        let wd = Draw.words(days, vf, ink, align: -1), mo = Draw.words(months, vf, ink, align: -1), sp = Int(Renderer.advance(vf, " "))
        L.items.append(Renderer.Item(5, wd.imgs, x - 2, base(0) - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(d.item(x, base(1), DataType.day, Align.left, t.day))
        L.items.append(Renderer.Item(5, mo.imgs, x + 2 * d.w + sp - 2, base(1) - mo.up, type: DataType.month, sample: t.month))
        L.items.append(d.item(x, base(2), DataType.steps, Align.left, 6240))
        L.items.append(d.item(x, base(3), DataType.heart, Align.left, 72))
        let r = x + Glass.cells(Profil.temp) * d.w, it = d.item(r, base(4), Weather.typeTemp, Align.right, Profil.temp); it.tag = "sabit_hava"; L.items.append(it)
        let place = "° " + Profil.place.uppercased(with: tr); var z: CGFloat = 23
        while z > 13, Renderer.advance(mono(z, .bold), place) > CGFloat(378 - r) { z -= 0.5 }
        Renderer.drawText(bg, place, mono(z, .bold), CGFloat(r), CGFloat(base(4)), ink)
        Renderer.drawText(bg, "%", vf, CGFloat(x), CGFloat(base(5)), ink)
        L.items.append(d.item(x + Int(Renderer.advance(vf, "%")), base(5), DataType.battery, Align.left, 84))
        Renderer.drawText(bg, who, pf, 40, 448, dim)
        c.setFillColor(ink.cgColor); c.fillBox(CGRect(x: 46 + Renderer.advance(pf, who), y: 432, width: 13, height: 20))
        // eski ekran çizgileri: zeminde ve canlı sayılarda aynı hizada
        func lines(_ b: Bitmap, _ y0: Int, _ atop: Bool) {
            let g = b.ctx; g.saveGState(); if atop { g.setBlendMode(.sourceAtop) }
            g.setFillColor(UIColor(white: 0, alpha: 0.28).cgColor)
            var y = (4 - ((y0 % 4) + 4) % 4) % 4
            while y < b.h { g.fill(CGRect(x: 0, y: CGFloat(y), width: CGFloat(b.w), height: 1.5)); y += 4 }
            g.restoreGState()
        }
        lines(bg, 0, false)
        var made: [ObjectIdentifier: Bitmap] = [:]
        for it in L.items {
            it.imgs = it.imgs.map { m in
                if let k = made[ObjectIdentifier(m)] { return k }
                let k = m.copy(); lines(k, it.y, true); made[ObjectIdentifier(m)] = k
                return k
            }
        }
        return L
    }

    // MARK: 462 · Masaüstü
    static func deskFace() -> Renderer.Layout {
        let bg = wall(6, [Draw.rgb(12, 29, 77), Draw.rgb(42, 91, 208), Draw.rgb(88, 180, 232)], [0, 0.55, 1]), c = bg.ctx, dark = Draw.rgb(18, 24, 42), soft = Draw.rgb(76, 84, 104)
        var L = Renderer.Layout(bg: bg)
        tileIcon(bg, 36, 50, 62, Draw.rgb(47, 174, 102), ["figure.walk"], 33); tileIcon(bg, 125, 50, 62, Draw.rgb(229, 65, 79), ["heart.fill"], 33)
        tileIcon(bg, 214, 50, 62, Draw.rgb(46, 135, 230), ["cloud.sun.fill"], 33); tileIcon(bg, 303, 50, 62, Draw.rgb(106, 86, 216), ["battery.75", "battery.100"], 33)
        let f = sys(20, .semibold), d = Draw.Digits(f, white)
        L.items.append(d.item(67, 136, DataType.steps, Align.center, 6240)); L.items.append(d.item(156, 136, DataType.heart, Align.center, 72))
        degree(&L, d, f, 245, 136, white); percent(&L, d, f, 334, 136, white)
        // pencere
        let win = CGRect(x: 28, y: 162, width: 354, height: 216)
        box(bg, win, 16, Draw.rgb(247, 248, 251))
        shade(bg, UIBezierPath(roundedRect: win, cornerRadius: 16), [Draw.rgb(227, 232, 242), Draw.rgb(227, 232, 242), Draw.rgb(247, 248, 251), Draw.rgb(247, 248, 251)], [0, 0.176, 0.177, 1], CGPoint(x: 0, y: 162), CGPoint(x: 0, y: 378))
        Draw.dot(c, 52, 181, 10, 10, Draw.rgb(42, 91, 208))
        let n = fit(Profil.name, 19, .medium, 195); Renderer.drawText(bg, n.1, n.0, 70, 188, dark)
        c.setStrokeColor(Draw.rgb(58, 66, 84).cgColor); c.setLineWidth(2.4); c.setLineCap(.round)
        for (a, b) in [(CGPoint(x: 284, y: 182), CGPoint(x: 297, y: 182)), (CGPoint(x: 345, y: 175), CGPoint(x: 357, y: 187)), (CGPoint(x: 357, y: 175), CGPoint(x: 345, y: 187))] { c.move(to: a); c.addLine(to: b); c.strokePath() }
        c.strokePart(UIBezierPath(roundedRect: CGRect(x: 315, y: 175, width: 12, height: 12), cornerRadius: 2))
        time(&L, sys(92, .semibold), 205, 304, dark)
        dateMid(&L, sys(25, .regular), 348, soft)
        // alt çubuk
        box(bg, CGRect(x: 20, y: 398, width: 370, height: 62), 18, Draw.rgb(236, 240, 248))
        face(bg, 38, 408, 42); tileIcon(bg, 92, 408, 42, Draw.rgb(125, 135, 152), ["magnifyingglass"], 22); tileIcon(bg, 146, 408, 42, Draw.rgb(240, 171, 46), ["folder.fill"], 22)
        let p = fit(Profil.place, 19, .semibold, 160); right(bg, p.1, p.0, 372, 425, dark)
        let cal = Calendar.current, tail = String(format: ".%02d.%d", cal.component(.month, from: now), cal.component(.year, from: now)), tf = sys(18, .regular), td = Draw.Digits(tf, soft)
        right(bg, tail, tf, 372, 448, soft)
        L.items.append(td.item(Int(372 - Renderer.advance(tf, tail)) - 2 * td.w, 448, DataType.day, Align.left, Templates.now().day))
        return L
    }

    // MARK: 463 · Telefon
    static func phoneFace() -> Renderer.Layout {
        let bg = wall(7, [Draw.rgb(43, 26, 94), Draw.rgb(176, 70, 126), Draw.rgb(243, 162, 92)], [0, 0.5, 1]), c = bg.ctx, t = Templates.now()
        var L = Renderer.Layout(bg: bg)
        let sf = sys(21, .semibold), sd = Draw.Digits(sf, white), p = fit(Profil.place, 21, .semibold, 102, least: 12)
        Renderer.drawText(bg, p.1, p.0, 42, 52, white)
        box(bg, CGRect(x: 150, y: 30, width: 110, height: 30), 15, .black); Draw.dot(c, 242, 45, 6, 6, Draw.rgb(28, 36, 64))
        let pw = Renderer.advance(sf, "%"), bx = 330 - pw - CGFloat(2 * sd.w)
        Renderer.drawText(bg, "%", sf, bx, 52, white)
        // %100 olunca pil simgesine binmesin: sağa dayalı
        L.items.append(sd.item(330, 52, DataType.battery, Align.right, 84))
        c.setStrokeColor(white.cgColor); c.setLineWidth(2); c.strokePart(UIBezierPath(roundedRect: CGRect(x: 336, y: 36, width: 32, height: 17), cornerRadius: 5.5))
        box(bg, CGRect(x: 339, y: 39, width: 22, height: 11), 3, white); box(bg, CGRect(x: 370, y: 41, width: 3, height: 7), 1.5, white)
        box(bg, CGRect(x: 24, y: 78, width: 362, height: 150), 34, UIColor(white: 0, alpha: 0.34))
        time(&L, sys(88, .semibold), 205, 172, white)
        dateMid(&L, sys(23, .regular), 208, white)
        tileIcon(bg, 30, 246, 68, Draw.rgb(47, 174, 102), ["figure.walk"], 37); tileIcon(bg, 124, 246, 68, Draw.rgb(229, 65, 79), ["heart.fill"], 37); tileIcon(bg, 218, 246, 68, Draw.rgb(46, 135, 230), ["cloud.sun.fill"], 37)
        box(bg, CGRect(x: 312, y: 246, width: 68, height: 68), 16.3, Draw.rgb(240, 147, 43))
        let f = sys(18, .medium), d = Draw.Digits(f, white), nd = Draw.Digits(sys(37, .bold), white)
        L.items.append(d.item(64, 336, DataType.steps, Align.center, 6240)); L.items.append(d.item(158, 336, DataType.heart, Align.center, 72)); degree(&L, d, f, 252, 336, white)
        L.items.append(nd.item(346 - nd.w, 293, DataType.day, Align.left, t.day))
        let mo = Draw.words(Gallery.monthsTitle, f, white, align: 0); L.items.append(Renderer.Item(5, mo.imgs, 346 - mo.w / 2, 336 - mo.up, type: DataType.month, sample: t.month))
        box(bg, CGRect(x: 24, y: 362, width: 362, height: 100), 34, UIColor(white: 1, alpha: 0.24))
        face(bg, 44, 378, 68); tileIcon(bg, 128, 378, 68, Draw.rgb(25, 167, 160), ["text.bubble.fill", "bubble.left.fill"], 35); tileIcon(bg, 212, 378, 68, Draw.rgb(139, 85, 224), ["music.note"], 35); tileIcon(bg, 296, 378, 68, Draw.rgb(107, 116, 134), ["camera.fill"], 33)
        return L
    }
}
/// iPhone'un açık alarmları: Saat uygulaması kapanınca Kestirmeler verir
enum PhoneAlarm {
    private static var ud: UserDefaults { .standard }
    /// Günün dakikaları; nil: hiç kurulmadı
    static var list: [Int]? { get { ud.array(forKey: "telAlarm") as? [Int] } set { ud.set(newValue, forKey: "telAlarm") } }
    /// Alarmların adları: dakika ve ad. Kestirmede "Alarm isimleri" alanı doldurulduysa gelir
    static var names: [Int: String] {
        get { var o: [Int: String] = [:]; for (k, v) in ud.dictionary(forKey: "telAlarmAd") as? [String: String] ?? [:] { if let m = Int(k) { o[m] = v } }; return o }
        set { var o: [String: String] = [:]; for (k, v) in newValue { o[String(k)] = v }; ud.set(o, forKey: "telAlarmAd") }
    }
    /// Saat, dakika ve ad listeleri sırayla eşlenir; sayıları tutmazsa ad yazılmaz. Adı boş olan "Alarm" kalır
    static func named(_ hours: String, _ minutes: String, _ names: String) -> [Int: String] {
        func nums(_ s: String) -> [Int] { s.components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap { Int($0) } }
        let h = nums(hours), m = nums(minutes), n = h.count == 1 ? [names] : names.components(separatedBy: .newlines)
        guard h.count == m.count, h.count == n.count else { return [:] }
        var o: [Int: String] = [:]
        for i in h.indices where h[i] < 24 && m[i] < 60 {
            let s = n[i].trimmingCharacters(in: .whitespacesAndNewlines)
            if !s.isEmpty { o[h[i] * 60 + m[i]] = String(s.prefix(24)) }
        }
        return o
    }
    static var at: Date? { get { ud.object(forKey: "telAlarmAn") as? Date } set { ud.set(newValue, forKey: "telAlarmAn") } }
    /// Kestirmeler'den gelen yazı (ayar sayfasında görünür)
    static var raw: String { get { ud.string(forKey: "telAlarmYazi") ?? "" } set { ud.set(String(newValue.prefix(300)), forKey: "telAlarmYazi") } }
    /// Metindeki bütün saatler: "07:59", "1 Oca 2001 07:59", "07.59"
    static func parse(_ s: String) -> [Int] {
        guard let r = try? NSRegularExpression(pattern: "(?<![0-9:.])([0-9]{1,2})[:.]([0-9]{2})(?![0-9.])") else { return [] }
        let n = s as NSString
        let a = r.matches(in: s, range: NSRange(location: 0, length: n.length)).compactMap { m -> Int? in
            guard let h = Int(n.substring(with: m.range(at: 1))), let k = Int(n.substring(with: m.range(at: 2))), h < 24, k < 60 else { return nil }
            return h * 60 + k
        }
        // "hour: 7 minute: 59" ya da "7 sa 59 dk" diye de gelebilir
        var all = a
        if a.isEmpty, let q = try? NSRegularExpression(pattern: "([0-9]{1,2})\\s*(?:sa|saat|h)\\w*[^0-9]{1,6}([0-9]{1,2})\\s*(?:dk|dakika|m)|hour:?\\s*([0-9]{1,2})[^0-9]{1,20}minute:?\\s*([0-9]{1,2})", options: [.caseInsensitive]) {
            for m in q.matches(in: s, range: NSRange(location: 0, length: n.length)) {
                let i = m.range(at: 1).location == NSNotFound ? 3 : 1
                if let h = Int(n.substring(with: m.range(at: i))), let k = Int(n.substring(with: m.range(at: i + 1))), h < 24, k < 60 { all.append(h * 60 + k) }
            }
        }
        return Array(Set(all)).sorted()
    }
    /// Kestirmeler saati ve dakikayı ayrı listeler hâlinde verir: "7 / 8 / 17" ve "59 / 0 / 59" sırayla eşlenir
    static func pair(_ hours: String, _ minutes: String) -> [Int] {
        func nums(_ s: String) -> [Int] { s.components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap { Int($0) } }
        let h = nums(hours), m = nums(minutes)
        guard h.count == m.count else { return [] }
        var all: [Int] = []
        for i in h.indices where h[i] < 24 && m[i] < 60 { all.append(h[i] * 60 + m[i]) }
        return Array(Set(all)).sorted()
    }
    /// Dakika alanı boş kalmış: gelen yazı yalnız saatlerden oluşuyor
    static var half: Bool { !raw.isEmpty && !raw.contains(":") && !raw.contains("|") }
    /// Sıradaki alarm
    static func next(_ now: Date = PackFace.now) -> Int? {
        guard let l = list else { return GoodNight.alarm }
        let c = Calendar.current, m = c.component(.hour, from: now) * 60 + c.component(.minute, from: now)
        return l.first { $0 > m } ?? l.first
    }
    static func text(_ m: Int) -> String { String(format: "%02d:%02d", m / 60, m % 60) }
}
struct PhoneAlarmIntent: AppIntent {
    static var title: LocalizedStringResource = "Alarmı kadrana yaz"
    static var description = IntentDescription("Verilen alarm saatlerinden sıradakini Sade kilit kadranında gösterir. Saat uygulaması kapanınca çalışan otomasyonda kullan.")
    static var openAppWhenRun = false
    @Parameter(title: "Alarm saatleri") var times: String?
    @Parameter(title: "Alarm dakikaları") var minutes: String?
    @Parameter(title: "Alarm isimleri") var labels: String?
    @MainActor func perform() async throws -> some IntentResult {
        // Kestirmeler birden çok alarmı tek tek de yollayabilir: peş peşe gelenler birleşir
        let more = PhoneAlarm.at.map { Date().timeIntervalSince($0) < 8 } ?? false, part = (minutes ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let got = part.isEmpty ? times ?? "" : (times ?? "") + " | " + part
        let found: [Int] = part.isEmpty ? PhoneAlarm.parse(got) : PhoneAlarm.pair(times ?? "", part)
        let old: [Int] = more ? PhoneAlarm.list ?? [] : []
        let names = PhoneAlarm.named(times ?? "", part, labels ?? "")
        PhoneAlarm.names = more ? PhoneAlarm.names.merging(names) { $1 } : names
        PhoneAlarm.raw = more ? PhoneAlarm.raw + " · " + got : got
        PhoneAlarm.list = Array(Set(old + found)).sorted(); PhoneAlarm.at = Date()
        // kadran yüklenmez; yalnız önizleme yenilenir
        if Gallery.name(Model.shared.d.template) == PackFace.plain { Model.shared.render() }
        // alarmlar tek tek de gelebilir: sonuncusu beklenir, sonra saatin kendi alarmına yazılır
        try? await Task.sleep(nanoseconds: 2_500_000_000)
        PhoneAlarmSync.resume()
        return .result()
    }
}
struct AlarmSteps: View {
    @Environment(\.openURL) private var openURL
    private let steps = ["Kestirmeler'de altta Otomasyon, sonra +, Uygulama. Saat'i seç, Kapatıldı ve Hemen Çalıştır'ı işaretle, Açıldı'yı kaldır. Boş otomasyon oluştur.",
                         "Bul: Alarmlar eylemini ekle, Filtre Ekle'den Etkin olanları seç.",
                         "Alarmı kadrana yaz eylemini ekle. Alarm saatleri'ne Alarmlar'ı koy, üstüne basıp Saat'i seç.",
                         "Alarm dakikaları'na da Alarmlar'ı koy, üstüne basıp Dakika'yı seç.",
                         "Alarmın adı da gelsin istersen Alarm isimleri'ne Alarmlar'ı koy, üstüne basıp Etiket'i (ya da Ad'ı) seç."]
    private static func hm(_ d: Date) -> String { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: d) }
    var body: some View {
        Section {
            HStack { Text("iPhone alarmı"); Spacer(); Text(PhoneAlarm.list == nil ? "Kurulmadı" : PhoneAlarm.next().map(PhoneAlarm.text) ?? "Açık alarm yok").foregroundColor(.gray) }
            if let t = PhoneAlarm.at, PhoneAlarm.list?.isEmpty ?? true { Text(PhoneAlarm.raw.isEmpty ? "Kestirme \(Self.hm(t)) çalıştı ama alarm göndermedi." : PhoneAlarm.half ? "Yalnız saatler geldi. Kestirmede Alarm dakikaları alanına Alarmlar'ı koy, üstüne basıp Dakika'yı seç." : "Kestirmeden gelen: \(PhoneAlarm.raw)").font(.subheadline).foregroundColor(.gray) }
            DisclosureGroup("iPhone alarmı nasıl gelir") {
                ForEach(steps.indices, id: \.self) { i in HStack(alignment: .top, spacing: 12) { Text("\(i + 1)").fontWeight(.semibold).foregroundColor(ContentView.violet).frame(width: 18); Text(steps[i]) } }
                Button("Kestirmeler'i aç") { if let u = URL(string: "shortcuts://") { openURL(u) } }.tint(ContentView.violet)
            }.tint(ContentView.violet)
        } footer: { Text("Bir kez kurulur. Alarmı değiştirip Saat uygulamasından çıkınca saatteki alarm yüklemesiz değişir. Kadrandaki alarm yazısı bir sonraki yüklemede yenilenir. Uyku programının alarmı gelmez.") }
    }
}

/// Kestirmeler'deki duvar kâğıdı otomasyonu aynı resmi buraya da verir: telefonla saat birlikte değişir
struct LockPhotoIntent: AppIntent {
    static var title: LocalizedStringResource = "Saatin kilit resmini değiştir"
    static var description = IntentDescription("Verilen resmi Kilit ekranı ve Sade kilit kadranlarının arka planı yapar. Telefonun duvar kâğıdını değiştiren kestirmenin sonuna ekle.")
    static var openAppWhenRun = false
    @Parameter(title: "Resim", supportedTypeIdentifiers: ["public.image"]) var photo: IntentFile
    @MainActor func perform() async throws -> some IntentResult {
        if let im = UIImage(data: photo.data) { Profil.save(im, 8); PackFace.changed(PackFace.lock); PackFace.changed(PackFace.plain) }
        return .result()
    }
}
struct LockSteps: View {
    @Environment(\.openURL) private var openURL
    private let steps = ["Kestirmeler'de Otomasyon, sonra +, Günün Saati. Saati seç, Hemen Çalıştır'ı işaretle.",
                         "Fotoğrafları Bul eylemini ekle. Albümünü seç, sıralamayı Rastgele, sınırı 1 yap.",
                         "Duvar kâğıdı fotoğrafını ayarlayan eylemi ekle, Kilitli Ekran'ı seç.",
                         "Saatin kilit resmini değiştir eylemini ekle, resim olarak bulunan fotoğrafı ver."]
    var body: some View {
        Section {
            DisclosureGroup("Telefonla aynı anda değişsin") {
                ForEach(steps.indices, id: \.self) { i in HStack(alignment: .top, spacing: 12) { Text("\(i + 1)").fontWeight(.semibold).foregroundColor(ContentView.violet).frame(width: 18); Text(steps[i]) } }
                Button("Kestirmeler'i aç") { if let u = URL(string: "shortcuts://") { openURL(u) } }.tint(ContentView.violet)
            }.tint(ContentView.violet)
        } footer: { Text("Bir kez kurulur. Sonra her gün telefonun kilit ekranı ve saat aynı fotoğrafa geçer, saat bir kez yüklenir.") }
    }
}

extension FaceCheck {
    static func adlar(_ lines: inout [String]) {
        func s(_ d: [Int: String]) -> String { d.sorted { $0.key < $1.key }.map { PhoneAlarm.text($0.key) + "=" + $0.value }.joined(separator: ", ") }
        lines.append("AD|\(s(PhoneAlarm.named("7\n8\n17", "59\n0\n59", "İş\n\nİlaç saati")))|tek \(s(PhoneAlarm.named("7", "50", "Sabah")))|eksik [\(s(PhoneAlarm.named("7\n8", "59\n1", "İş")))]|yok [\(s(PhoneAlarm.named("7", "59", "")))]")
        var x = WatchAlarm(); x.number = 3; x.hour = 7; x.minute = 51; x.on = true
        let p = PhoneAlarmSync.plan([471, 480], [3], [x], [471: "Sabah", 480: "İş"])
        lines.append("ADYAZ|yaz \(p.write.map { "\($0.number)=\($0.name)" })|ekle \(p.add.map { $0.name })")
    }
    static func pack12(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        let ud = UserDefaults.standard
        for i in 0..<9 { Profil.remove(i) }
        ud.set("Mamak, Misket", forKey: "xCity"); ud.set(4, forKey: "cTemp")
        for k in ["sadeHava", "xFc", "geceAlarm", "telAlarm"] { ud.removeObject(forKey: k) }
        for n in PackFace.twelve { one(n, "a", nil, Look1()) }
        ud.removeObject(forKey: "sadeHava"); PhoneAlarm.list = PhoneAlarm.parse("1 Oca 2001 07:59\n1 Oca 2001 06:30");
        for t in ["07:59", "1 Oca 2001 07:59\n01.01.2001 22:15:00", "7:05", "", "25:00 Alarm", "07.59", "hour: 7 minute: 59 isLeapMonth: false", "7 sa 59 dk"] { lines.append("ALARMLAR|\(t.replacingOccurrences(of: "\n", with: "/"))|\(PhoneAlarm.parse(t).map(PhoneAlarm.text))") }
        ud.set(2, forKey: "cCode"); ud.set((0..<7).map { [2, 7, -2, $0] }, forKey: "xFc")
        for (i, n) in [(0, "sehir_anit"), (6, "sehir_kale"), (7, "sehir_aksam"), (8, "sehir_anit")] { if let u = Bundle.main.url(forResource: n, withExtension: "jpg"), let im = UIImage(contentsOfFile: u.path) { Profil.save(im, i) } }
        lines.append("CIFT|\(PhoneAlarm.pair("7\n8\n17", "59\n0\n59").map(PhoneAlarm.text))|\(PhoneAlarm.pair("7", "59").map(PhoneAlarm.text))|\(PhoneAlarm.pair("7\n8", "59"))")
        adlar(&lines)
        ud.set(Date(), forKey: "xAt"); one(PackFace.plain, "saat", nil, Look1())
        ud.set("Yenimahalle", forKey: "xCity"); ud.set(-12, forKey: "cTemp")
        for n in PackFace.twelve { one(n, "foto", nil, Look1()) }
    }
}
