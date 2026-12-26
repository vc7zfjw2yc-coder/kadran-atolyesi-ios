import UIKit

/// Kieslect Kr (yuvarlak, 360×360) kadran dosyası. KS Pro'dan ayrı bir sistemdir (UTE / GloryFit).
/// Yapı, saatin kabul ettiği bir mağaza kadranı (D15722001) ve GloryFit günlüğüyle doğrulandı (25.12.2026):
/// 24 baytlık başlık, her öğe için 24 baytlık kayıt, 2 boş bayt, sonra RGB565 (büyük uçlu) resimler.
/// 0x0000 saydamdır. İbreler ham, öbür resimler satır satır sıkıştırılmış durur.
/// Design: Ali Kıyak
enum KrDial {
    static let size = 360

    enum T {
        static let hourHand = 1, minuteHand = 2, secondHand = 3, hour = 4, minute = 5, battery = 8, preview = 10, monthName = 12, day = 13,
                   weekday = 15, background = 17, weather = 20, temp = 21, tempUnit = 22, steps = 25, batteryNum = 33
    }
    /// Rakam öğelerinin 14 resmi, saatin beklediği sırayla
    static let glyphs = ["-", ".", "/", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", ":"]

    struct Entry {
        let type: Int, w: Int, h: Int, x: Int, y: Int
        let frames: [[UInt8]]      // w*h*2 bayt
        var pivot: Int? = nil      // ibre: dönme noktasının resmin üstünden uzaklığı
    }

    // MARK: resim → RGB565

    /// under: yazı kenarlarının karışacağı zemin rengi (saatte yarı saydamlık yok). nil: resim opaktır
    static func raw(_ b: Bitmap, under: UIColor?) -> [UInt8] {
        let px = b.pixels()
        var out = [UInt8](repeating: 0, count: px.count * 2)
        var ur: CGFloat = 0, ug: CGFloat = 0, ub: CGFloat = 0, ua: CGFloat = 0
        (under ?? .black).getRed(&ur, green: &ug, blue: &ub, alpha: &ua)
        let u = [Double(ur) * 255, Double(ug) * 255, Double(ub) * 255]
        for (i, p) in px.enumerated() {
            let a = Double((p >> 24) & 0xff) / 255
            if under != nil, a < 0.08 { continue }   // saydam
            let r = Int((Double((p >> 16) & 0xff) * a + u[0] * (1 - a)).rounded())
            let g = Int((Double((p >> 8) & 0xff) * a + u[1] * (1 - a)).rounded())
            let bl = Int((Double(p & 0xff) * a + u[2] * (1 - a)).rounded())
            let r5: Int = min(31, (max(0, r) * 31 + 127) / 255), g6: Int = min(63, (max(0, g) * 63 + 127) / 255), b5: Int = min(31, (max(0, bl) * 31 + 127) / 255)
            var v: Int = (r5 << 11) | (g6 << 5) | b5
            if v == 0, under != nil, a > 0.5 { v = 0x0841 }   // siyah boya saydam sayılmasın
            out[2 * i] = UInt8(v >> 8); out[2 * i + 1] = UInt8(v & 0xff)
        }
        return out
    }

    // MARK: sıkıştırma

    /// Kare: [uzunluk u32][satır başları u32 × h][satırlar: adet, tekrar, adet × piksel]
    static func pack(_ f: [UInt8], _ w: Int, _ h: Int) -> [UInt8] {
        var rows: [Int] = [], body: [UInt8] = []
        for y in 0..<h {
            rows.append(4 * h + body.count)
            let o = y * w * 2
            var runs: [(UInt8, UInt8, Int)] = []
            for x in 0..<w {
                let a = f[o + 2 * x], b = f[o + 2 * x + 1]
                if let l = runs.last, l.0 == a, l.1 == b, l.2 < 255 { runs[runs.count - 1].2 += 1 } else { runs.append((a, b, 1)) }
            }
            var i = 0
            while i < runs.count {
                var j = i + 1
                while j < runs.count, runs[j].2 == runs[i].2, j - i < 255 { j += 1 }
                body.append(UInt8(j - i)); body.append(UInt8(runs[i].2))
                for k in i..<j { body.append(runs[k].0); body.append(runs[k].1) }
                i = j
            }
        }
        var out: [UInt8] = le32(4 * h + body.count)
        for r in rows { out += le32(r) }
        out += body
        return out
    }

    private static func le16(_ v: Int) -> [UInt8] { [UInt8(v & 0xff), UInt8((v >> 8) & 0xff)] }
    private static func le32(_ v: Int) -> [UInt8] { (0..<4).map { UInt8((v >> (8 * $0)) & 0xff) } }

    private static let crcTable: [UInt32] = (0..<256).map { (i: Int) -> UInt32 in
        var c = UInt32(i)
        for _ in 0..<8 { c = c & 1 == 1 ? 0xEDB88320 ^ (c >> 1) : c >> 1 }
        return c
    }
    static func crc32(_ d: ArraySlice<UInt8>) -> UInt32 {
        var c: UInt32 = 0xffffffff
        for b in d { c = crcTable[Int((c ^ UInt32(b)) & 0xff)] ^ (c >> 8) }
        return c ^ 0xffffffff
    }

    // MARK: dosya

    /// Ekran türü, zemin var, sıkıştırma 2… Kr'nin kabul ettiği mağaza kadranındakinin aynısı
    static let headTail: [UInt8] = [0, 1, 0xff, 2, 7, 0xff, 0xff, 0xff]

    static func build(id: Int, _ list: [Entry]) -> Data {
        let es = list.sorted { $0.type < $1.type }
        var at = 24 + 24 * es.count + 2
        var table: [UInt8] = [], pics: [UInt8] = []
        for e in es {
            let isRaw = e.type <= 3
            let data = e.frames.flatMap { isRaw ? $0 : pack($0, e.w, e.h) }
            table += le16(e.type); table += le16(e.w); table += le32(at)
            table += le16(e.h); table += le16(e.x); table += le16(e.y); table += le16(0)
            var tail = [UInt8](repeating: 0, count: 8)
            tail[0] = UInt8(e.frames.count)
            if let p = e.pivot { tail[5] = UInt8(e.h); tail[6] = UInt8(p); tail[7] = UInt8(e.w) }
            table += tail
            pics += data; at += data.count
        }
        var body: [UInt8] = table
        body += [UInt8](repeating: 0, count: 2); body += pics
        var file: [UInt8] = le32(id)
        file += le32(body.count); file += le32(Int(crc32(body[...]))); file += le16(size); file += le16(size)
        let kind = headTail
        file += kind; file += body
        return Data(file)
    }

    /// Göndermeden önce dosyayı baştan okuyup denetler; sorun yoksa nil
    static func problem(_ d: Data) -> String? {
        let b = [UInt8](d)
        func u16(_ o: Int) -> Int { Int(b[o]) | Int(b[o + 1]) << 8 }
        func u32(_ o: Int) -> Int { u16(o) | u16(o + 2) << 16 }
        guard b.count > 50, b.count <= 1_048_576 else { return "dosya boyu uygun değil (\(b.count))" }
        guard u32(4) == b.count - 24, u32(8) == Int(crc32(b[24...])), u16(12) == size, u16(14) == size, Array(b[16..<24]) == headTail else { return "başlık yanlış" }
        var o = 24, prev = 0, next: Int? = nil
        while u16(o) != 0 {
            let t = u16(o), w = u16(o + 2), start = u32(o + 4), h = u16(o + 8), n = Int(b[o + 16])
            guard t > prev, w > 0, h > 0, n > 0, next == nil || next == start else { return "öğe \(t) yanlış" }
            var p = start
            for _ in 0..<n {
                if t <= 3 { p += w * h * 2 } else if p + 4 <= b.count { p += 4 + u32(p) } else { p = b.count + 1 }
                if p > b.count { return "öğe \(t) taşıyor" }
            }
            prev = t; next = p; o += 24
        }
        return next == b.count ? nil : "dosya sonu tutmuyor"
    }
}

/// Kr'nin yuvarlak kadranları
enum KrFace: Int, CaseIterable, Identifiable {
    case orange = 1, sky = 2
    var id: Int { rawValue }
    var name: String { self == .orange ? "Turuncu saniye" : "Hava" }
    var info: String {
        self == .orange ? "Saat, tarih, derece ve ibreler canlı" : "Hava, derece, saat, tarih, pil ve adım canlı"
    }
    private var dialId: Int { 990_000_000 + rawValue }

    struct Made { let file: Data; let preview: Bitmap }

    func make() -> Made { Maker(self).run(dialId) }

    static var city: String {
        let c = UserDefaults.standard.string(forKey: "xCity") ?? ""
        return c.split(separator: ",").first.map(String.init) ?? "Mamak"
    }

    private final class Maker {
        let face: KrFace
        let S = KrDial.size
        let bg: Bitmap
        var shot: Bitmap
        var items: [KrDial.Entry] = []
        init(_ f: KrFace) { face = f; bg = Bitmap(KrDial.size, KrDial.size); shot = Bitmap(1, 1) }

        /// Büyük harf yüksekliği cap olan yazı tipi
        func font(_ n: String, _ cap: CGFloat) -> UIFont {
            let f = UIFont(name: n, size: 100) ?? UIFont.systemFont(ofSize: 100, weight: .semibold)
            return f.withSize(cap * 100 / f.capHeight)
        }
        /// KS Pro'nun hava kadranlarındaki yazı (iPhone'un kendi yazısı)
        func sys(_ w: UIFont.Weight, _ cap: CGFloat) -> UIFont {
            let f = UIFont.systemFont(ofSize: 100, weight: w)
            return UIFont.systemFont(ofSize: cap * 100 / f.capHeight, weight: w)
        }
        func text(_ t: String, _ f: UIFont, _ x: CGFloat, _ base: CGFloat, _ c: UIColor = .white, center: Bool = false) {
            Renderer.drawText(bg, t, f, center ? x - Renderer.advance(f, t) / 2 : x, base, c)
        }
        /// Zeminin bu bölgedeki ortalama rengi
        func around(_ x: Int, _ y: Int, _ w: Int, _ h: Int) -> UIColor {
            let p = bg.pixels(); var r = 0, g = 0, b = 0, n = 0
            for yy in max(0, y)..<min(S, y + h) { for xx in max(0, x)..<min(S, x + w) {
                let v = p[yy * S + xx]; r += Int((v >> 16) & 0xff); g += Int((v >> 8) & 0xff); b += Int(v & 0xff); n += 1 } }
            guard n > 0 else { return .black }
            return UIColor(red: CGFloat(r) / CGFloat(255 * n), green: CGFloat(g) / CGFloat(255 * n), blue: CGFloat(b) / CGFloat(255 * n), alpha: 1)
        }
        /// Resimli öğe ekler, önizlemeye seçilen kareleri çizer. shown: (kare, x)
        func add(_ type: Int, _ frames: [Bitmap], _ x: Int, _ y: Int, span: Int = 1, shown: [(Int, Int)]) {
            let w = frames[0].w, h = frames[0].h, u = around(x, y, w * span, h)
            items.append(KrDial.Entry(type: type, w: w, h: h, x: x, y: y, frames: frames.map { KrDial.raw($0, under: u) }))
            for s in shown { shot.draw(frames[s.0], CGFloat(s.1), CGFloat(y)) }
        }
        /// 14'lük rakam takımı; yazı çizgisi üstten cap + 3 aşağıda
        func digits(_ f: UIFont, _ cap: CGFloat, cell: Int? = nil, _ c: UIColor = .white) -> [Bitmap] {
            let w = cell ?? Int(ceil((0..<10).map { Renderer.advance(f, String($0)) }.max() ?? 8))
            return KrDial.glyphs.map { (g: String) -> Bitmap in
                let b = Bitmap(w, Int(ceil(cap)) + 6)
                Renderer.drawText(b, g, f, (CGFloat(w) - Renderer.advance(f, g)) / 2, ceil(cap) + 3, c)
                return b
            }
        }
        /// align: -1 sola, 1 sağa dayalı; yazı çizgisi üstten cap + 8 aşağıda
        func words(_ list: [String], _ f: UIFont, _ cap: CGFloat, align: Int) -> [Bitmap] {
            let w = Int(ceil(list.map { Renderer.advance(f, $0) }.max() ?? 10)) + 2
            return list.map { (t: String) -> Bitmap in
                let b = Bitmap(w, Int(ceil(cap)) + 15)
                Renderer.drawText(b, t, f, align < 0 ? 1 : CGFloat(w) - 1 - Renderer.advance(f, t), ceil(cap) + 8, .white)
                return b
            }
        }
        func number(_ type: Int, _ set: [Bitmap], _ x: Int, _ base: Int, cap: Int, max m: Int, value: String, centered: Bool = false) {
            let w = set[0].w, ch = value.map { KrDial.glyphs.firstIndex(of: String($0)) ?? 3 }
            let x0 = centered ? x + (m - ch.count) * w / 2 : x
            add(type, set, x, base - cap - 3, span: m, shown: ch.enumerated().map { ($0.element, x0 + $0.offset * w) })
        }
        /// Derece işaretinin yeri saatte sabit: −10 ve altı bekleniyorsa üç haneye yer açılır
        var tempCells: Int {
            let u = UserDefaults.standard
            let low = min(u.object(forKey: "cTemp") as? Int ?? 20, u.object(forKey: "dLo") as? Int ?? 20)
            return low <= -10 ? 3 : 2
        }
        /// Pazar'dan başlar; aynı yedi ad iki dil için de yazılır
        func weekdays(_ up: Bool) -> [String] {
            let l = up ? ["PAZ", "PZT", "SAL", "ÇAR", "PER", "CUM", "CMT"] : ["Paz", "Pzt", "Sal", "Çar", "Per", "Cum", "Cmt"]
            return l + l
        }
        func months(_ up: Bool) -> [String] {
            let l = up ? Renderer.months : ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]
            return l + l
        }

        func run(_ id: Int) -> Made {
            let c = bg.ctx
            c.setFillColor(UIColor.black.cgColor); c.fill(CGRect(x: 0, y: 0, width: S, height: S))
            let cal = Calendar(identifier: .gregorian), now = Date()
            let hh = String(format: "%02d", cal.component(.hour, from: now)), mm = String(format: "%02d", cal.component(.minute, from: now))
            let dd = String(format: "%02d", cal.component(.day, from: now)), wd = cal.component(.weekday, from: now) - 1, mo = cal.component(.month, from: now) - 1
            let temp = String(UserDefaults.standard.object(forKey: "cTemp") as? Int ?? 20)
            if face == .orange { orange(hh, mm, dd, wd, mo, temp, cal, now) } else { sky(hh, mm, dd, wd, mo, temp) }
            items.append(KrDial.Entry(type: KrDial.T.background, w: S, h: S, x: 0, y: 0, frames: [KrDial.raw(bg, under: nil)]))
            items.append(KrDial.Entry(type: KrDial.T.preview, w: S, h: S, x: 0, y: 0, frames: [KrDial.raw(shot, under: nil)]))
            return Made(file: KrDial.build(id: id, items), preview: shot)
        }

        func orange(_ hh: String, _ mm: String, _ dd: String, _ wd: Int, _ mo: Int, _ temp: String, _ cal: Calendar, _ now: Date) {
            let c = bg.ctx, or = DinFace.orange
            c.setStrokeColor(UIColor(white: 0.19, alpha: 1).cgColor); c.setLineWidth(2)
            for i in 0..<12 {
                let a = CGFloat(i) * .pi / 6
                c.move(to: CGPoint(x: 180 + 150 * sin(a), y: 180 - 150 * cos(a))); c.addLine(to: CGPoint(x: 180 + 173 * sin(a), y: 180 - 173 * cos(a))); c.strokePath()
            }
            c.setFillColor(UIColor.white.cgColor)
            for y in [111, 92] { c.fill(CGRect(x: 161, y: y, width: 6, height: 6)) }   // iki nokta
            text(KrFace.city, font("Gidole-Regular", 16), 180, 276, center: true)
            shot = bg.copy()
            let big = digits(font("BarlowSemiCondensed-Light", 45), 45, cell: 33)
            number(KrDial.T.hour, big, 92, 117, cap: 45, max: 2, value: hh)
            number(KrDial.T.minute, big, 170, 117, cap: 45, max: 2, value: mm)
            let g18 = font("Gidole-Regular", 18), g19 = font("Gidole-Regular", 19)
            let td = digits(g19, 19), tw = td[0].w
            let tn = tempCells, dgx = 236 + tn * tw
            number(KrDial.T.temp, td, 236, 91, cap: 19, max: tn, value: temp)
            let deg = ["°", "°"].map { (t: String) -> Bitmap in let b = Bitmap(10, 25); Renderer.drawText(b, t, g19, 0, 22, .white); return b }
            add(KrDial.T.tempUnit, deg, dgx, 69, shown: [(0, dgx)])
            let wn = words(weekdays(true), font("Barlow-Bold", 18), 18, align: -1), mn = words(months(true), g18, 18, align: -1), od = digits(g18, 18, or)
            let mx = 93 + wn[0].w + 10, nx = mx + mn[0].w + 9
            add(KrDial.T.weekday, wn, 93, 146 - 26, shown: [(wd, 93)])
            add(KrDial.T.monthName, mn, mx, 146 - 26, shown: [(mo, mx)])
            number(KrDial.T.day, od, nx, 146, cap: 18, max: 2, value: dd)

            // ibreler: dönme noktası ekranın ortası. Göbek saniye ibresinin resmindedir
            let h = cal.component(.hour, from: now), m = cal.component(.minute, from: now), s = cal.component(.second, from: now)
            func hand(_ type: Int, _ len: Int, _ w: CGFloat, _ col: UIColor, _ deg: CGFloat, hub: Bool = false) {
                let W = hub ? 26 : 14, p = len + 1, b = Bitmap(W, p + (hub ? 13 : 2)), cx = CGFloat(W) / 2
                b.ctx.setFillColor(col.cgColor); b.ctx.fill(CGRect(x: cx - w / 2, y: 1, width: w, height: CGFloat(len)))
                if hub {
                    b.ctx.setFillColor(UIColor(red: 0.18, green: 0.16, blue: 0.15, alpha: 1).cgColor); b.ctx.fillEllipse(in: CGRect(x: cx - 11, y: CGFloat(p) - 11, width: 22, height: 22))
                    b.ctx.setFillColor(col.cgColor); b.ctx.fillEllipse(in: CGRect(x: cx - 7, y: CGFloat(p) - 7, width: 14, height: 14))
                }
                items.append(KrDial.Entry(type: type, w: W, h: b.h, x: 180, y: 180, frames: [KrDial.raw(b, under: .black)], pivot: p))
                let k = shot.ctx
                k.saveGState(); k.translateBy(x: 180, y: 180); k.rotate(by: deg * .pi / 180)
                shot.draw(b, -cx, -CGFloat(p)); k.restoreGState()
            }
            let dark = UIColor(white: 0.23, alpha: 1)
            hand(KrDial.T.hourHand, 74, 5, dark, CGFloat(h % 12 * 30) + CGFloat(m) / 2)
            hand(KrDial.T.minuteHand, 108, 4, dark, CGFloat(m * 6))
            hand(KrDial.T.secondHand, 128, 2.6, or, CGFloat(s * 6), hub: true)
        }

        func sky(_ hh: String, _ mm: String, _ dd: String, _ wd: Int, _ mo: Int, _ temp: String) {
            let b = Bitmap(Renderer.W, Renderer.H)
            _ = Gallery.hwSky(b, real: true, moon: CGPoint(x: 335, y: 174))
            bg.draw(b.cgImage, CGRect(x: -25, y: -56, width: Renderer.W, height: Renderer.H))
            bg.ctx.setFillColor(UIColor(white: 0, alpha: 0.24).cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: S, height: S))
            text(KrFace.city, sys(.regular, 17), 180, 52, center: true)
            text("adım", sys(.regular, 11), 257, 287, UIColor(white: 0.86, alpha: 1))
            let big = sys(.light, 66), bw = Int(ceil((0..<10).map { Renderer.advance(big, String($0)) }.max() ?? 50)), x0 = 180 - (4 * bw + 22) / 2
            bg.ctx.setFillColor(UIColor.white.cgColor)
            for y in [202, 169] { bg.ctx.fillEllipse(in: CGRect(x: x0 + 2 * bw + 6, y: y, width: 10, height: 10)) }
            shot = bg.copy()

            let set = digits(big, 66, cell: bw)
            number(KrDial.T.hour, set, x0, 214, cap: 66, max: 2, value: hh)
            number(KrDial.T.minute, set, x0 + 2 * bw + 22, 214, cap: 66, max: 2, value: mm)
            // hava: saatin 16 durumu (açık, parçalı, kapalı, çisenti, yağmur, fırtına, şiddetli yağmur, karla karışık, kar ×3, rüzgâr, toz ×2, sis, pus)
            let day = WeatherFetcher.dayNow
            let icons = [day ? 18 : 1, day ? 11 : 12, 2, 3, 14, 19, 9, 16, 15, 15, 15, 4, 4, 4, 4, 4].map { Weather.icon($0, 54) }
            let code = UserDefaults.standard.object(forKey: "cCode") as? Int ?? 2
            let k: Int
            switch code { case 0: k = 0; case 1, 2: k = 1; case 3: k = 2; case 45, 48: k = 14; case 51...57: k = 3; case 65, 82: k = 6; case 61...67, 80, 81: k = 4; case 71...77, 85, 86: k = 9; default: k = 5 }
            add(KrDial.T.weather, icons, 104, 72, shown: [(k, 104)])
            let tf = sys(.light, 38), td = digits(tf, 38)
            number(KrDial.T.temp, td, 170, 118, cap: 38, max: tempCells, value: temp)
            let deg = ["°", "°"].map { (t: String) -> Bitmap in let q = Bitmap(24, 58); Renderer.drawText(q, t, tf, 0, 55, .white); return q }
            let dx = 170 + tempCells * td[0].w + 1
            add(KrDial.T.tempUnit, deg, dx, 118 - 55, shown: [(0, dx)])
            // Cum 25 Ara
            let f = sys(.medium, 17), dn = digits(f, 17), wn = words(weekdays(false), f, 18, align: 1), mn = words(months(false), f, 18, align: -1)
            let x1 = 180 - dn[0].w
            add(KrDial.T.weekday, wn, x1 - 7 - wn[0].w, 248 - 26, shown: [(wd, x1 - 7 - wn[0].w)])
            number(KrDial.T.day, dn, x1, 248, cap: 17, max: 2, value: dd)
            add(KrDial.T.monthName, mn, 180 + dn[0].w + 7, 248 - 26, shown: [(mo, 180 + dn[0].w + 7)])
            // pil: 5 kademe
            let bat = (0..<5).map { (i: Int) -> Bitmap in
                let q = Bitmap(38, 18), c = q.ctx
                c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(1.6)
                c.addPath(UIBezierPath(roundedRect: CGRect(x: 1, y: 1, width: 32, height: 16), cornerRadius: 5).cgPath); c.strokePath()
                c.setFillColor(UIColor.white.cgColor); c.fill(CGRect(x: 34, y: 6, width: 2, height: 6))
                c.setFillColor((i == 0 ? UIColor(red: 1, green: 0.3, blue: 0.25, alpha: 1) : UIColor(red: 0.29, green: 0.87, blue: 0.43, alpha: 1)).cgColor)
                c.addPath(UIBezierPath(roundedRect: CGRect(x: 4, y: 4, width: 26 * CGFloat(i + 1) / 5, height: 10), cornerRadius: 2.5).cgPath); c.fillPath()
                return q
            }
            add(KrDial.T.battery, bat, 92, 271, shown: [(4, 92)])
            let sn = digits(sys(.semibold, 15), 15)
            number(KrDial.T.batteryNum, sn, 132, 287, cap: 15, max: 3, value: "83", centered: true)
            number(KrDial.T.steps, sn, 182, 287, cap: 15, max: 5, value: "6248", centered: true)
        }
    }
}
