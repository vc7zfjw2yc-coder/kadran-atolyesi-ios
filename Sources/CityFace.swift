import SwiftUI
import UIKit

/// Ali'nin gönderdiği hava görsellerindeki düzen (31.12.2026): "Mavi gece hava" ve arkasında Ankara olan üç kadran.
/// Şehir değişince arka plan o ilin bilinen yeri olur (CityPic). Saat, tarih, semt ve derece canlı; tahminler çizili,
/// 3 saatte bir kadranla yenilenir (SkyAuto.hoursOld). Yönetici: Ali Kıyak
enum CityFace {
    static let night = "Mavi gece hava", dusk = "Ankara akşamı", castle = "Ankara Kalesi", tomb = "Anıtkabir"
    static let scenes = [dusk, castle, tomb], list = [night] + scenes
    static func build(_ n: String, _ s: Design) -> Renderer.Layout { n == night ? nightFace() : scene(n) }

    private static var ud: UserDefaults { .standard }
    private static let white = UIColor.white
    private static func sys(_ z: CGFloat, _ w: UIFont.Weight) -> UIFont { FaceLook.sys(ofSize: z, weight: w) }
    private static func mid(_ b: Bitmap, _ t: String, _ f: UIFont, _ x: CGFloat, _ base: CGFloat, _ c: UIColor) {
        Renderer.drawText(b, t, f, x - Renderer.advance(f, t) / 2, base, c)
    }
    private static func file(_ n: String, _ ext: String) -> CGImage? {
        Bundle.main.url(forResource: n, withExtension: ext).flatMap { UIImage(contentsOfFile: $0.path)?.cgImage }
    }

    // MARK: hava simgesi (görseldeki bulut ve güneş); kutu 250 x 150
    static func icon(_ b: Bitmap, _ code: Int, _ day: Bool, x: CGFloat, y: CGFloat, w: CGFloat, dim: Bool = false, glow: Bool = false) {
        let c = b.ctx, k = w / 250
        func disc(_ px: CGFloat, _ py: CGFloat, _ r: CGFloat) -> CGRect { CGRect(x: x + (px - r) * k, y: y + (py - r) * k, width: 2 * r * k, height: 2 * r * k) }
        func fade(_ path: CGPath, _ a: UIColor, _ z: UIColor, _ y0: CGFloat, _ y1: CGFloat) {
            c.saveGState(); c.addPath(path); c.clip()
            Renderer.linear(c, [a, z], [0, 1], CGPoint(x: 0, y: y + y0 * k), CGPoint(x: 0, y: y + y1 * k))
            c.restoreGState()
        }
        func light(_ px: CGFloat, _ py: CGFloat, _ r: CGFloat) {
            if day {
                if glow { Renderer.blob(c, x + px * k, y + py * k, r * 2.1 * k, Draw.rgb(255, 157, 44).withAlphaComponent(0.7)) }
                fade(CGPath(ellipseIn: disc(px, py, r), transform: nil), Draw.rgb(255, 210, 87), Draw.rgb(247, 154, 34), py - r, py + r)
            } else {
                RainModular.symbol(b, "moon.fill", [Draw.rgb(250, 228, 130)], r * 1.8 * k, x + px * k, y + py * k)
            }
        }
        if code == 0 { light(125, 75, 56); return }
        if code == 1 || code == 2 { if day { light(172, 44, 40) } else { light(186, 30, 46) } }
        let dark = code >= 95
        let p = CGMutablePath()
        for (px, py, r) in [(58, 84, 34), (106.5, 62, 47), (163, 70, 36), (188, 88, 31)] as [(CGFloat, CGFloat, CGFloat)] { p.addEllipse(in: disc(px, py, r)) }
        p.addRect(CGRect(x: x + 58 * k, y: y + 66 * k, width: 131 * k, height: 52 * k))
        let top = dark ? Draw.rgb(196, 201, 212) : dim ? Draw.rgb(236, 238, 242) : white
        let low = dark ? Draw.rgb(128, 134, 150) : dim ? Draw.rgb(169, 173, 184) : Draw.rgb(196, 200, 210)
        fade(p, top, low, 15, 119)
        let blue = Draw.rgb(110, 185, 255)
        c.setLineCap(.round)
        switch code {
        case 45, 48:
            c.setStrokeColor(Draw.rgb(205, 212, 224).cgColor); c.setLineWidth(9 * k)
            for (n, q) in [CGFloat(133), 151].enumerated() {
                c.move(to: CGPoint(x: x + (n == 0 ? 50 : 78) * k, y: y + q * k)); c.addLine(to: CGPoint(x: x + (n == 0 ? 180 : 208) * k, y: y + q * k)); c.strokePath()
            }
        case 71...77, 85, 86:
            for (px, py) in [(76, 138), (124, 148), (172, 138)] as [(CGFloat, CGFloat)] { c.setFillColor(white.cgColor); c.fillDot(in: disc(px, py, 10)) }
        case 51...67, 80...82, 95...99:
            c.setStrokeColor(blue.cgColor); c.setLineWidth(10 * k)
            for px in (dark ? [72, 178] : [72, 124, 176]) as [CGFloat] {
                c.move(to: CGPoint(x: x + (px + 7) * k, y: y + 132 * k)); c.addLine(to: CGPoint(x: x + (px - 5) * k, y: y + 157 * k)); c.strokePath()
            }
            if dark { RainModular.symbol(b, "bolt.fill", [Draw.rgb(255, 208, 70)], 56 * k, x + 124 * k, y + 138 * k) }
        default: break
        }
    }

    // MARK: ortak canlı parçalar
    /// Rakam hücresi yazının kendi genişliğinde: aralar açık durmaz
    private struct Tight {
        let imgs: [Bitmap], w: Int, h: Int, up: Int
        init(_ f: UIFont, _ col: UIColor) {
            let cell = Int(ceil((0..<10).map { Renderer.advance(f, String($0)) }.max() ?? 10)), top = Int(ceil(f.capHeight)) + 4
            w = cell; up = top; h = top + 4
            imgs = (0..<10).map { (n: Int) -> Bitmap in
                let b = Bitmap(cell, top + 4), t = String(n)
                Renderer.drawText(b, t, f, (CGFloat(cell) - Renderer.advance(f, t)) / 2, CGFloat(top), col)
                return b
            }
        }
        func item(_ x: Int, _ base: Int, _ type: Int, _ align: Int, _ sample: Int, pad2: Bool = false) -> Renderer.Item {
            Renderer.Item(6, imgs, x, base - up, type: type, align: align, dw: w, dh: h, sample: sample, pad2: pad2)
        }
    }
    /// Yer işareti: yuvarlak başlı, altı sivri, ortası delik
    private static func pin(_ c: CGContext, _ x: CGFloat, _ y: CGFloat) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: x, y: y + 22))
        p.addCurve(to: CGPoint(x: x - 8.5, y: y + 8.5), control1: CGPoint(x: x, y: y + 22), control2: CGPoint(x: x - 8.5, y: y + 14))
        p.addArc(center: CGPoint(x: x, y: y + 8.5), radius: 8.5, startAngle: .pi, endAngle: 2 * .pi, clockwise: false)
        p.addCurve(to: CGPoint(x: x, y: y + 22), control1: CGPoint(x: x + 8.5, y: y + 14), control2: CGPoint(x: x, y: y + 22))
        p.closeSubpath()
        p.addEllipse(in: CGRect(x: x - 3.5, y: y + 5, width: 7, height: 7))
        c.setFillColor(white.cgColor); c.addPath(p); c.fillPath(using: .evenOdd)
    }
    /// Saat; right verilirse sağ kenarı, verilmezse ortası 205
    private static func clock(_ L: inout Renderer.Layout, _ f: UIFont, _ base: Int, gap: Int, right: Int? = nil) {
        let t = Templates.now(), d = Tight(f, white), all = 4 * d.w + gap, x0 = right.map { $0 - all } ?? 205 - all / 2
        L.items.append(d.item(x0, base, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(d.item(x0 + 2 * d.w + gap, base, DataType.minute, Align.left, t.m, pad2: true))
        let cw = Renderer.advance(f, ":")
        Renderer.drawText(L.bg, ":", f, CGFloat(x0 + 2 * d.w) + (CGFloat(gap) - cw) / 2, CGFloat(base) - f.pointSize * 0.04, white)
    }
    /// Derece, sol kenarı x; bittiği yer döner. Basamak sayısı değişince kadran yenilenir (Glass.tick)
    private static func temp(_ L: inout Renderer.Layout, _ f: UIFont, _ x: Int, _ base: Int) -> CGFloat {
        let now = ud.object(forKey: "cTemp") as? Int ?? 21, d = Tight(f, white), right = x + String(now).count * d.w
        let it = d.item(right, base, Weather.typeTemp, Align.right, now), m = Bitmap(d.w, d.h), th = max(3, f.pointSize * 0.07)
        m.ctx.setFillColor(white.cgColor)
        m.ctx.fillBox(CGRect(x: CGFloat(d.w) * 0.22, y: CGFloat(d.up) - f.capHeight * 0.45 - th / 2, width: CGFloat(d.w) * 0.6, height: th))
        it.minus = m; it.tag = "sabit_hava"
        L.items.append(it)
        Renderer.drawText(L.bg, "°", f, CGFloat(right), CGFloat(base), white)
        return CGFloat(right) + Renderer.advance(f, "°")
    }
    private static var code: Int { ud.object(forKey: "cCode") as? Int ?? 2 }

    // MARK: 1 · Mavi gece hava
    /// Önümüzdeki 8 saatte değişen hava; yoksa bugünün en yükseği ve en düşüğü
    static func news() -> (String, String) {
        let h = TrioFace.hours()
        func kind(_ c: Int) -> Int { switch c { case 51...67, 80...82: return 1; case 71...77, 85, 86: return 2; case 95...99: return 3; default: return 0 } }
        let now = kind(code), names = ["", "yağmur", "kar", "gök gürültüsü"]
        if h.codes.count > 1 {
            for n in 1..<min(9, h.codes.count) {
                let k = kind(h.codes[n])
                if now == 0, k > 0 { return ("\(n) saat içinde", names[k]) }
                if now > 0, k == 0 { return ("\(n) saat sonra", now == 2 ? "kar diniyor" : "yağış diniyor") }
            }
        }
        if ud.integer(forKey: "xWind") >= 40 { return ("Kuvvetli rüzgâr", "\(ud.integer(forKey: "xWind")) km/sa") }
        guard let hi = ud.object(forKey: "dHi") as? Int, let lo = ud.object(forKey: "dLo") as? Int else { return (WeatherFetcher.name(code), "") }
        return (WeatherFetcher.name(code), "En çok \(hi)°, en az \(lo)°")
    }
    private static func nightFace() -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H
        let bg: Bitmap = FaceLook.ground() ?? {
            let b = Bitmap(W, H)
            Renderer.linear(b.ctx, [Draw.rgb(23, 24, 29), Draw.rgb(11, 12, 16), Draw.rgb(10, 23, 48), Draw.rgb(23, 86, 196), Draw.rgb(63, 134, 242)], [0, 0.4, 0.74, 0.92, 1], .zero, CGPoint(x: 0, y: H))
            if let im = file("sehir_duman", "png") { b.draw(im, CGRect(x: 0, y: 0, width: im.width, height: im.height)) }
            return b
        }()
        var L = Renderer.Layout(bg: bg)
        let day = WeatherFetcher.dayNow
        icon(bg, code, day, x: 92, y: 158, w: 222, dim: true, glow: true)
        _ = temp(&L, sys(String(ud.object(forKey: "cTemp") as? Int ?? 21).count > 2 ? 66 : 78, .light), 36, 126)
        Draw.city(&L, { sys($0, .semibold) }, 22, 206, 83, white, maxW: 170, left: true)
        let n = news(), grey = Draw.rgb(176, 180, 192)
        Renderer.drawText(bg, n.0, sys(17, .regular), 206, 109, grey)
        Renderer.drawText(bg, n.1, sys(17, .regular), 206, 130, grey)
        clock(&L, sys(70, .light), 368, gap: 20)
        // beş saatlik tahmin
        let h = TrioFace.hours(), start = ud.integer(forKey: "hStart"), temps = ud.array(forKey: "hTemp") as? [Int] ?? []
        let off = (h.hour - start + 24) % 24
        for k in 0..<5 {
            let x: CGFloat = 18 + 74.8 * (CGFloat(k) + 0.5), i = k + 1
            mid(bg, String(format: "%02d", (h.hour + i) % 24), sys(17, .regular), x, 408, Draw.rgb(207, 224, 255))
            if i < h.codes.count { icon(bg, h.codes[i], i < h.days.count ? h.days[i] == 1 : day, x: x - 19, y: 417, w: 38) }
            let ok = !h.codes.isEmpty && off + i < temps.count
            mid(bg, ok ? "\(temps[off + i])°" : "--", sys(19, .bold), x + (ok ? 2 : 0), 462, white)
        }
        return L
    }

    // MARK: 2, 3, 4 · Arkada şehir
    private static func card(_ b: Bitmap, _ r: CGRect, _ tint: UIColor) {
        let c = b.ctx
        c.setFillColor(tint.cgColor); c.fillPart(UIBezierPath(roundedRect: r, cornerRadius: 26))
        c.setStrokeColor(UIColor(white: 1, alpha: 0.23).cgColor); c.setLineWidth(1.5)
        c.strokePart(UIBezierPath(roundedRect: r.insetBy(dx: 0.75, dy: 0.75), cornerRadius: 25.25))
    }
    /// Altta şehrin ve resimdeki yerin adı; okunsun diye alt kenar hafif kararır
    private static func label(_ b: Bitmap, _ name: String) {
        let il = CityPic.shown, spot = il == CityPic.home ? (name == castle ? castle : name == tomb ? tomb : "") : CityPic.spot(il)
        Renderer.linear(b.ctx, [UIColor(white: 0, alpha: 0), UIColor(white: 0, alpha: 0), UIColor(white: 0, alpha: 0.62)], [0, 0.82, 1], .zero, CGPoint(x: 0, y: CGFloat(Renderer.H)))
        func put(_ t: String, _ size: CGFloat, _ w: UIFont.Weight, _ base: CGFloat, _ maxW: CGFloat) {
            var z = size
            while z > 11, Renderer.advance(sys(z, w), t) > maxW { z -= 0.5 }
            mid(b, t, sys(z, w), 206, base + 1, UIColor(white: 0, alpha: 0.55))
            mid(b, t, sys(z, w), 205, base, white)
        }
        put(il, 22, .semibold, spot.isEmpty ? 474 : 464, 240)
        if !spot.isEmpty { put(spot, 15, .medium, 484, 200) }
    }
    static var testNight: Bool?
    private static func scene(_ name: String) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H
        var tint = name == dusk ? Glass.color(0x4A434B, 0.55) : Glass.color(0x29405D, 0.6)
        let bg: Bitmap
        if let own = FaceLook.ground() { bg = own; tint = UIColor(white: 0.12, alpha: 0.5) }
        else if CityPic.on, let im = CityPic.picture() { bg = CityPic.compose(im); tint = CityPic.tint(bg) }
        else {
            bg = Bitmap(W, H)
            // gün batınca aynı yerin gece fotoğrafı. Bu saatte hava simgesi de değiştiği için kadran zaten bir kez yenilenir
            let dark = name != dusk && CityPic.night && (testNight ?? !WeatherFetcher.dayNow)
            if dark { tint = Glass.color(name == castle ? 0x14233F : 0x141B30, 0.62) }
            if let im = file(name == dusk ? "sehir_aksam" : (name == castle ? "sehir_kale" : "sehir_anit") + (dark ? "_gece" : ""), "jpg") { bg.draw(im, CGRect(x: 0, y: 0, width: W, height: H)) }
        }
        if FaceLook.now?.look.bg == nil, CityPic.named { label(bg, name) }
        let c = bg.ctx, t = Templates.now(), day = WeatherFetcher.dayNow
        card(bg, CGRect(x: 14, y: 26, width: 382, height: 252), tint)
        card(bg, CGRect(x: 14, y: 288, width: 382, height: 108), tint)
        var L = Renderer.Layout(bg: bg)

        // yer, tarih, saat
        pin(c, 43, 45)
        Draw.city(&L, { sys($0, .semibold) }, 26, 60, 66, white, maxW: 168, left: true)
        let f = sys(17, .medium), soft = UIColor(white: 1, alpha: 0.88), d = Tight(f, soft), sp = Int(ceil(Renderer.advance(f, " "))) + 1
        let wd = Draw.words(Renderer.days, f, soft, align: -1), mo = Draw.words(Gallery.monthsTitle.map { $0.uppercased(with: Locale(identifier: "tr_TR")) }, f, soft, align: -1)
        let dx = 34 + Int(ceil(Renderer.advance(f, Renderer.days[t.dow]))) + sp
        L.items.append(Renderer.Item(5, wd.imgs, 32, 92 - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(d.item(dx, 92, DataType.day, Align.left, t.day))
        L.items.append(Renderer.Item(5, mo.imgs, dx + (t.day > 9 ? 2 : 1) * d.w + sp - 2, 92 - mo.up, type: DataType.month, sample: t.month))
        clock(&L, sys(54, .medium), 86, gap: 15, right: 379)

        // şu an
        let wet = code >= 45   // altında damla ya da kar olan simge yazıya değmesin
        icon(bg, code, day, x: wet ? 36 : 32, y: wet ? 98 : 104, w: wet ? 112 : 122)
        var cs: CGFloat = 18
        let word = WeatherFetcher.name(code)
        while cs > 13, Renderer.advance(sys(cs, .medium), word) > 164 { cs -= 0.5 }
        Renderer.drawText(bg, word, sys(cs, .medium), 38, 195, white)
        let now = ud.object(forKey: "cTemp") as? Int ?? 21, end = temp(&L, sys(String(now).count > 2 ? 46 : 58, .medium), 36, 248)
        if let feel = ud.object(forKey: "xFeel") as? Int {
            let x = max(130, end + 4)
            Renderer.drawText(bg, "hissedilen", sys(x > 134 ? 13 : 15, .regular), x, 242, soft)
            Renderer.drawText(bg, "\(feel)°", sys(15, .medium), x, 260, soft)
        }
        c.setFillColor(UIColor(white: 1, alpha: 0.33).cgColor); c.fillBox(CGRect(x: 210, y: 116, width: 1, height: 146))
        let sun = Draw.rgb(255, 154, 60), hum = ud.object(forKey: "xHum") as? Int, wind = ud.object(forKey: "xWind") as? Int
        let rows: [([String], UIColor, String, CGFloat)] = [
            (["sunrise.fill"], sun, (ud.array(forKey: "xRise") as? [String])?.first ?? "--:--", 129),
            (["sunset.fill"], sun, (ud.array(forKey: "xSet") as? [String])?.first ?? "--:--", 162),
            (["drop"], white, hum.map { "%\($0)" } ?? "--", 198),
            (["wind"], white, wind.map { "\($0) km/sa" } ?? "--", 231)]
        for r in rows {
            Gallery.symAny(bg, r.0, 19, r.1, cx: 239, cy: r.3 - 7)
            Renderer.drawText(bg, r.2, sys(20, .bold), 260, r.3, white)
        }

        // beş günlük tahmin
        var fc = ((ud.array(forKey: "xFc") as? [[Int]]) ?? []).filter { $0.count >= 4 }
        if let i = fc.firstIndex(where: { $0[3] == t.dow }), i > 0 { fc = Array(fc[i...]) }
        let short = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]
        for k in 0..<5 {
            let x: CGFloat = 14 + 76.4 * (CGFloat(k) + 0.5)
            if k > 0 { c.setFillColor(UIColor(white: 1, alpha: 0.2).cgColor); c.fillBox(CGRect(x: 14 + 76.4 * CGFloat(k), y: 297, width: 1, height: 90)) }
            mid(bg, short[(t.dow + k) % 7], sys(17, .medium), x, 312, white)
            guard k < fc.count else { mid(bg, "--", sys(20, .bold), x, 363, white); continue }
            icon(bg, fc[k][0], true, x: x - 19, y: 318, w: 38)
            mid(bg, "\(fc[k][1])°", sys(20, .bold), x + 2, 363, white)
            mid(bg, "\(fc[k][2])°", sys(16, .regular), x + 2, 385, soft)
        }
        return L
    }
}

/// Bulunduğun ilin bilinen yerinin fotoğrafı: Türkçe Vikipedi'deki ilgili sayfanın resmi. Bir kez indirilir, telefonda saklanır.
/// Yolda geçilen illerde kadran değişmesin diye yeni ilde yarım saate yakın kalınınca değişir. Ankara'da kadranın kendi resmi kalır.
enum CityPic {
    private static var ud: UserDefaults { .standard }
    static let home = "Ankara"
    static var on: Bool { get { ud.object(forKey: "cityBg") as? Bool ?? true } set { ud.set(newValue, forKey: "cityBg") } }

    /// Kadranın altına şehir ve yer adı yazılsın mı
    static var named: Bool { get { ud.object(forKey: "cityName") as? Bool ?? true } set { ud.set(newValue, forKey: "cityName") } }
    /// Anıtkabir ve Kale kadranında akşam olunca gece fotoğrafı
    static var night: Bool { get { ud.object(forKey: "cityNight") as? Bool ?? true } set { ud.set(newValue, forKey: "cityNight") } }
    /// Resimdeki yerin adı: "Taşköprü (Adana)" → "Taşköprü". Şehrin kendi resmiyse boş
    static func spot(_ il: String) -> String {
        if il == home { return "Anıtkabir" }
        let t = (ud.dictionary(forKey: "cityCredit") as? [String: String])?[il] ?? pages[il]?.first ?? ""
        let s = (t.components(separatedBy: " (").first ?? t).components(separatedBy: ", ").first ?? t
        return plain(s) == plain(il) ? "" : s
    }

    static let pages: [String: [String]] = [
        "Adana": ["Taşköprü (Adana)"], "Adıyaman": ["Nemrut Dağı"], "Afyonkarahisar": ["Afyonkarahisar Kalesi"], "Ağrı": ["İshak Paşa Sarayı"], "Aksaray": ["Ihlara, Güzelyurt"],
        "Amasya": ["Amasya", "Amasya Kalesi"], "Antalya": ["Hadrian Kapısı"], "Ardahan": ["Şeytan Kalesi", "Posof"], "Artvin": ["Artvin"], "Aydın": ["Didyma"],
        "Balıkesir": ["Ayvalık", "Balıkesir"], "Bartın": ["Amasra"], "Batman": ["Hasankeyf"], "Bayburt": ["Bayburt Kalesi"], "Bilecik": ["Şeyh Edebali Türbesi"], "Bingöl": ["Bingöl"],
        "Bitlis": ["Ahlat Selçuklu Mezarlığı"], "Bolu": ["Abant Gölü"], "Burdur": ["Sagalassos"], "Bursa": ["Yeşil Türbe", "Bursa Ulu Camii"], "Çanakkale": ["Çanakkale Şehitleri Anıtı"],
        "Çankırı": ["Çankırı"], "Çorum": ["Çorum Saat Kulesi"], "Denizli": ["Pamukkale"], "Diyarbakır": ["Diyarbakır Kalesi"], "Düzce": ["Efteni Gölü", "Düzce"], "Edirne": ["Selimiye Camii"],
        "Elazığ": ["Harput Kalesi"], "Erzincan": ["Girlevik Şelalesi"], "Erzurum": ["Çifte Minareli Medrese (Erzurum)"], "Eskişehir": ["Odunpazarı"], "Gaziantep": ["Gaziantep Kalesi"],
        "Giresun": ["Giresun Kalesi"], "Gümüşhane": ["Karaca Mağarası"], "Hakkari": ["Cilo Dağı", "Hakkâri"], "Hatay": ["Hatay", "Antakya"], "Iğdır": ["Ağrı Dağı"], "Isparta": ["Eğirdir Gölü"],
        "İstanbul": ["Galata Kulesi"], "İzmir": ["İzmir Saat Kulesi"], "Kahramanmaraş": ["Kahramanmaraş Kalesi"], "Karabük": ["Safranbolu"], "Karaman": ["Karaman Kalesi"], "Kars": ["Ani", "Kars Kalesi"],
        "Kastamonu": ["Kastamonu Kalesi"], "Kayseri": ["Erciyes", "Kayseri Kalesi"], "Kilis": ["Kilis"], "Kırıkkale": ["Kırıkkale"], "Kırklareli": ["Kırklareli"], "Kırşehir": ["Kırşehir"],
        "Kocaeli": ["İzmit Saat Kulesi"], "Konya": ["Mevlânâ Müzesi"], "Kütahya": ["Aizanoi"], "Malatya": ["Malatya", "Battalgazi"], "Manisa": ["Sardis"], "Mardin": ["Mardin", "Mardin Kalesi"],
        "Mersin": ["Kızkalesi, Erdemli"], "Muğla": ["Bodrum Kalesi"], "Muş": ["Murat Köprüsü", "Muş"], "Nevşehir": ["Uçhisar Kalesi"], "Niğde": ["Gümüşler Manastırı"], "Ordu": ["Yason Burnu", "Ordu (şehir)"],
        "Osmaniye": ["Kastabala"], "Rize": ["Ayder"], "Sakarya": ["Sapanca Gölü"], "Samsun": ["Samsun Saat Kulesi", "Atakum"], "Siirt": ["Botan Vadisi Millî Parkı"], "Sinop": ["Sinop Kalesi"],
        "Sivas": ["Gök Medrese (Sivas)"], "Şanlıurfa": ["Balıklıgöl"], "Şırnak": ["Şırnak"], "Tekirdağ": ["Tekirdağ"], "Tokat": ["Ballıca Mağarası"], "Trabzon": ["Uzungöl", "Trabzon"],
        "Tunceli": ["Munzur Vadisi Millî Parkı"], "Uşak": ["Ulubey Kanyonu"], "Van": ["Akdamar Kilisesi"], "Yalova": ["Yalova"], "Yozgat": ["Yozgat Saat Kulesi", "Çapanoğlu Camii"], "Zonguldak": ["Zonguldak"]]

    // MARK: hangi il
    private static func plain(_ s: String) -> String {
        s.lowercased(with: Locale(identifier: "tr_TR")).replacingOccurrences(of: "ı", with: "i").folding(options: .diacriticInsensitive, locale: Locale(identifier: "tr_TR"))
    }
    static func match(_ raw: String) -> String? {
        let p = plain(raw)
        return ([home] + pages.keys).first { p == plain($0) || p.hasPrefix(plain($0) + " ") }
    }
    static var province: String { ud.string(forKey: "cityIl") ?? home }
    /// Konum her bulunduğunda; yeni il yarım saate yakın değişmeden kalırsa geçerli olur
    static func note(_ raw: String?, at: Date = Date()) {
        guard let r = raw, let il = match(r) else { return }
        if ud.string(forKey: "cityIl") == nil || il == province { ud.set(il, forKey: "cityIl"); ud.removeObject(forKey: "cityIlNew"); return }
        if ud.string(forKey: "cityIlNew") == il, let since = ud.object(forKey: "cityIlAt") as? Date {
            guard at.timeIntervalSince(since) >= 25 * 60 else { return }
            ud.set(il, forKey: "cityIl"); ud.removeObject(forKey: "cityIlNew")
            Model.keepLog("Şehir değişti: \(il)")
        } else { ud.set(il, forKey: "cityIlNew"); ud.set(at, forKey: "cityIlAt") }
    }

    // MARK: resim
    static func url(_ il: String) -> URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("sehir-\(plain(il)).jpg") }
    /// Bulunulan ilin indirilmiş resmi; Ankara'da ve resim yoksa nil (kadranın kendi resmi)
    static func picture() -> CGImage? {
        guard province != home else { return nil }
        return UIImage(contentsOfFile: url(province).path)?.cgImage
    }
    static var shown: String { on && province != home && FileManager.default.fileExists(atPath: url(province).path) ? province : home }
    static var credit: String? { shown == home ? nil : (ud.dictionary(forKey: "cityCredit") as? [String: String])?[province] }

    private static func ask(_ u: URL, _ done: @escaping (Data?) -> Void) {
        var r = URLRequest(url: u, timeoutInterval: 20)
        r.setValue("KadranAtolyesi/1.0 (iOS; github.com/vc7zfjw2yc-coder/kadran-atolyesi-ios)", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: r) { d, resp, _ in done((resp as? HTTPURLResponse)?.statusCode == 200 ? d : nil) }.resume()
    }
    static func fetch(_ il: String, _ done: @escaping (Bool) -> Void) {
        let list = pages[il] ?? []
        func attempt(_ i: Int) {
            guard i < list.count else { done(false); return }
            var q = URLComponents(string: "https://tr.wikipedia.org/w/api.php")!
            q.queryItems = ["action": "query", "format": "json", "formatversion": "2", "redirects": "1", "prop": "pageimages", "piprop": "thumbnail|name", "pithumbsize": "960", "titles": list[i]]
                .map { URLQueryItem(name: $0.key, value: $0.value) }
            ask(q.url!) { data in
                let j = data.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
                let page = ((j?["query"] as? [String: Any])?["pages"] as? [[String: Any]])?.first
                let name = (page?["pageimage"] as? String ?? "").lowercased()
                guard name.hasSuffix(".jpg") || name.hasSuffix(".jpeg"), let src = (page?["thumbnail"] as? [String: Any])?["source"] as? String, let u = URL(string: src) else { attempt(i + 1); return }
                ask(u) { img in
                    guard let d = img, let im = UIImage(data: d), im.size.width > 200, let jpg = im.jpegData(compressionQuality: 0.9), (try? jpg.write(to: url(il))) != nil else { attempt(i + 1); return }
                    DispatchQueue.main.async {
                        var c = (ud.dictionary(forKey: "cityCredit") as? [String: String]) ?? [:]
                        c[il] = list[i]; ud.set(c, forKey: "cityCredit")
                    }
                    done(true)
                }
            }
        }
        attempt(0)
    }

    /// Resim genişliğine sığar ve ortası alttaki boşluğa gelir; üstü gökyüzünün renkleriyle dolar
    static func compose(_ im: CGImage) -> Bitmap {
        let W = Renderer.W, H = Renderer.H, b = Bitmap(W, H), fw = CGFloat(W), fh = CGFloat(H)
        let h: CGFloat = fw * CGFloat(im.height) / CGFloat(im.width)
        let top: CGFloat = max(fh - h, 412 - h / 2)
        // gökyüzü: resmin üst kenarının üç rengi (sol, orta, sağ) yumuşak geçişle
        if top > 0, let cut = im.cropping(to: CGRect(x: 0, y: 0, width: im.width, height: max(1, im.height / 24))) {
            let s = Bitmap(3, 1)
            s.ctx.interpolationQuality = .medium
            s.draw(cut, CGRect(x: 0, y: 0, width: 3, height: 1))
            let px = s.pixels().map { (v: UInt32) -> [CGFloat] in [CGFloat((v >> 16) & 0xff), CGFloat((v >> 8) & 0xff), CGFloat(v & 0xff)] }
            let mean = (0..<3).map { (k: Int) -> CGFloat in (px[0][k] + px[1][k] + px[2][k]) / 3 }
            let cols = px.map { (q: [CGFloat]) -> UIColor in Draw.rgb((q[0] + mean[0]) / 2, (q[1] + mean[1]) / 2, (q[2] + mean[2]) / 2) }
            Renderer.linear(b.ctx, cols, [0, 0.5, 1], .zero, CGPoint(x: fw, y: 0))
        }
        let p = Bitmap(W, H), g = p.ctx
        g.interpolationQuality = .high
        p.draw(im, CGRect(x: 0, y: top, width: fw, height: h))
        if top > 0, let q = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [UIColor(white: 0, alpha: 0).cgColor, UIColor(white: 0, alpha: 1).cgColor] as CFArray, locations: [0, 1]) {
            g.saveGState(); g.setBlendMode(.destinationIn)
            g.drawLinearGradient(q, start: CGPoint(x: 0, y: top), end: CGPoint(x: 0, y: top + min(70, h * 0.25)), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            g.restoreGState()
        }
        b.draw(p, 0, 0)
        return b
    }
    /// Kartların rengi: resmin ortalama renginin koyusu
    static func tint(_ b: Bitmap) -> UIColor {
        let s = Bitmap(1, 1)
        s.ctx.interpolationQuality = .medium
        s.draw(b.cgImage, CGRect(x: 0, y: 0, width: 1, height: 1))
        let v = s.pixels()[0]
        func k(_ n: UInt32) -> CGFloat { CGFloat((v >> n) & 0xff) * 0.42 }
        return Draw.rgb(k(16), k(8), k(0)).withAlphaComponent(0.62)
    }

    // MARK: dakikalık kontrol
    private static var trying = Date.distantPast
    static func sent() { ud.set(shown, forKey: "cityDrawn") }
    static func load() {
        guard on, province != home, !FileManager.default.fileExists(atPath: url(province).path), Date().timeIntervalSince(trying) >= 900 else { return }
        trying = Date()
        let il = province
        fetch(il) { ok in
            DispatchQueue.main.async { Model.keepLog(ok ? "\(il) resmi indirildi" : "\(il) resmi indirilemedi, sonra yeniden denenecek"); if ok { Model.shared.objectWillChange.send() } }
        }
    }
    static func tick() {
        let t = Model.shared.d.template
        guard CityFace.scenes.contains(Gallery.name(t) ?? "") else { return }
        load()
        guard ud.object(forKey: "faceTpl") as? Int == t, !ud.bool(forKey: "facePending"), (ud.string(forKey: "cityDrawn") ?? home) != shown else { return }
        FaceSame.pend("Şehir değişti (\(shown)): kadranın arka planı yenilenecek") { sent() }
    }
}

/// Kadranın görünüm ayarında: şehir değişince arka plan
struct CityRows: View {
    @ObservedObject var m: Model
    let acc: Color
    @State private var on = CityPic.on
    @State private var named = CityPic.named
    @State private var all = false
    @State private var night = CityPic.night
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Şehir değişince arka plan da değişsin", isOn: Binding(get: { on }, set: { v in on = v; CityPic.on = v; CityPic.load(); m.objectWillChange.send() })).font(.system(size: 15, weight: .medium)).tint(acc)
            Text(on ? "Başka bir ile gidip yarım saat kalınca, arkaya o ilin bilinen bir yeri gelir. Bunun için kadran bir kez saate yüklenir. Kendi fotoğrafını seçersen hep o kalır." : "Arkada hep bu kadranın kendi resmi kalır.")
                .font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
            Toggle("Altta şehir ve yer adı yazsın", isOn: Binding(get: { named }, set: { v in named = v; CityPic.named = v; m.render() })).font(.system(size: 15, weight: .medium)).tint(acc)
            if [CityFace.castle, CityFace.tomb].contains(Gallery.name(m.d.template) ?? "") { Toggle("Akşam olunca gece resmi gelsin", isOn: Binding(get: { night }, set: { v in night = v; CityPic.night = v; m.render() })).font(.system(size: 15, weight: .medium)).tint(acc) }
            Button { all = true } label: { Label("Bütün şehir resimlerini gör", systemImage: "photo.on.rectangle").font(.system(size: 15, weight: .medium)) }.tint(acc)
                .sheet(isPresented: $all) { NavigationView { CityListPage().toolbar { Button("Bitti") { all = false } } }.navigationViewStyle(.stack) }
            if on, let c = CityPic.credit { Text("Şu an: \(CityPic.province). Fotoğraf: Vikipedi, \(c)").font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true) }
        }.onAppear { CityPic.load() }
    }
}

extension FaceCheck {
    /// (-yeni3): hava kadranları, farklı havalar ve 80 ilin resimleri tek sayfada
    static func city(_ lines: inout [String], _ dir: URL, _ one: (String, String, UIImage?, Look1) -> Void) {
        let ud = UserDefaults.standard, h = Calendar.current.component(.hour, from: Date()), dow = Templates.now().dow
        func set(_ code: Int, _ temp: Int, _ codes: [Int]) {
            ud.set(code, forKey: "cCode"); ud.set(temp, forKey: "cTemp"); ud.set(temp - 2, forKey: "xFeel"); ud.set(true, forKey: "cDay")
            ud.set(codes, forKey: "hCodes"); ud.set([Int](repeating: 1, count: 12), forKey: "hDay"); ud.set((0..<12).map { temp - $0 / 2 }, forKey: "hTemp"); ud.set(h, forKey: "hStart")
            ud.set(["08:06"], forKey: "xRise"); ud.set(["17:32"], forKey: "xSet"); ud.set(73, forKey: "xHum"); ud.set(10, forKey: "xWind"); ud.set(temp + 1, forKey: "dHi"); ud.set(temp - 9, forKey: "dLo")
            let sky = [3, 1, 61, 73, 0, 95, 45]
            var fc: [[Int]] = []
            for i in 0..<7 { fc.append([sky[i], temp + i, temp - 9 + i, (dow + i) % 7]) }
            ud.set(fc, forKey: "xFc")
        }
        ud.removeObject(forKey: "cityIl")
        set(2, 21, [2, 2, 61, 61, 3, 0, 95, 73, 45, 3, 3, 3])
        for n in CityFace.list { one(n, "a", nil, Look1()) }
        set(73, -12, [73, 73, 73, 3, 3, 0, 0, 0, 0, 0, 0, 0])
        for n in [CityFace.night, CityFace.tomb] { one(n, "eksi", nil, Look1()) }
        set(95, 4, [Int](repeating: 95, count: 12))
        for n in [CityFace.night, CityFace.castle] { one(n, "tek", nil, Look1(font: 6)) }
        set(3, 10, [Int](repeating: 3, count: 12))
        // il geçişi: yarım saat dolmadan değişmez
        let t0 = Date()
        CityPic.note("Ankara", at: t0); CityPic.note("Konya", at: t0); CityPic.note("Konya", at: t0.addingTimeInterval(600))
        let early = CityPic.province
        CityPic.note("Konya", at: t0.addingTimeInterval(1800))
        lines.append("ŞEHİR|10 dk: \(early)|30 dk: \(CityPic.province)|\(CityPic.match("Hakkâri") ?? "-")|\(CityPic.match("İstanbul Province") ?? "-")|\(CityPic.match("Iğdır") ?? "-")")
        let all = CityPic.pages.keys.sorted { $0.compare($1, locale: Locale(identifier: "tr_TR")) == .orderedAscending }
        let sheet = Bitmap(14 * 140, 6 * 204), f = UIFont.systemFont(ofSize: 15, weight: .semibold)
        for (i, il) in all.enumerated() {
            let w = DispatchSemaphore(value: 0)
            var ok = false
            CityPic.fetch(il) { ok = $0; w.signal() }
            _ = w.wait(timeout: .now() + 45)
            if !ok { lines.append("ŞEHİR|\(il)|resim yok") }
            let x = CGFloat(i % 14 * 140), y = CGFloat(i / 14 * 204)
            if let im = UIImage(contentsOfFile: CityPic.url(il).path)?.cgImage { sheet.draw(CityPic.compose(im).cgImage, CGRect(x: x + 3, y: y + 3, width: 134, height: 164)) }
            Renderer.drawText(sheet, il, f, x + 6, y + 182, .white)
            Renderer.drawText(sheet, CityPic.spot(il), UIFont.systemFont(ofSize: 10.5), x + 6, y + 194, UIColor(white: 0.75, alpha: 1))
        }
        if let png = UIImage(cgImage: sheet.cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-iller.png")) }
        for (il, n) in [("Konya", CityFace.tomb), ("İstanbul", CityFace.dusk), ("Kars", CityFace.castle), ("Nevşehir", CityFace.tomb)] { ud.set(il, forKey: "cityIl"); one(n, "il-\(il.prefix(2))", nil, Look1()) }
        ud.removeObject(forKey: "cityIl")
    }
}
