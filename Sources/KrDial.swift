import UIKit

/// Kieslect Kr (yuvarlak, 360×360) kadran dosyası. KS Pro'dan ayrı bir sistemdir (UTE / GloryFit).
/// Yapı, saatin kabul ettiği bir mağaza kadranı (D15722001) ve GloryFit günlüğüyle doğrulandı (25.12.2026):
/// 24 baytlık başlık, her öğe için 24 baytlık kayıt, 2 boş bayt, sonra RGB565 (büyük uçlu) resimler.
/// 0x0000 saydamdır. İbreler ham, öbür resimler satır satır sıkıştırılmış durur.
/// Yönetici: Ali Kıyak
/// Bu sistemi kullanan saatlerim. screen: 26 01 yanıtının 10. baytı ve kadran başlığının 16. baytı (0 yuvarlak, 1 dikdörtgen)
enum KrModel: String {
    case kr, qcy
    var w: Int { self == .kr ? 360 : 240 }
    var h: Int { self == .kr ? 360 : 280 }
    var screen: UInt8 { self == .kr ? 0 : 1 }
    var title: String { self == .kr ? "Kr" : "QCY" }
    var faces: [KrFace] { KrFace.allCases.filter { $0.model == self } }
    func owns(_ name: String) -> Bool { self == .kr ? Uploader.isKr(name) : name.lowercased().hasPrefix("qcy watch gts") }
    /// UserDefaults anahtarı: krDev, qcyDev…
    func key(_ k: String) -> String { rawValue + k }
}

enum KrDial {

    enum T {
        static let hourHand = 1, minuteHand = 2, secondHand = 3, hour = 4, minute = 5, battery = 8, preview = 10, monthName = 12, day = 13,
                   weekday = 15, background = 17, heart = 19, weather = 20, temp = 21, tempUnit = 22, steps = 25, batteryNum = 33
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
    static func headTail(_ m: KrModel) -> [UInt8] { [m.screen, 1, 0xff, 2, 7, 0xff, 0xff, 0xff] }

    static func build(id: Int, _ list: [Entry], _ m: KrModel) -> Data {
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
        file += le32(body.count); file += le32(Int(crc32(body[...]))); file += le16(m.w); file += le16(m.h)
        let kind = headTail(m)
        file += kind; file += body
        return Data(file)
    }

    /// Göndermeden önce dosyayı baştan okuyup denetler; sorun yoksa nil
    static func problem(_ d: Data, _ m: KrModel) -> String? {
        let b = [UInt8](d)
        func u16(_ o: Int) -> Int { Int(b[o]) | Int(b[o + 1]) << 8 }
        func u32(_ o: Int) -> Int { u16(o) | u16(o + 2) << 16 }
        guard b.count > 50, b.count <= 1_048_576 else { return "dosya boyu uygun değil (\(b.count))" }
        guard u32(4) == b.count - 24, u32(8) == Int(crc32(b[24...])), u16(12) == m.w, u16(14) == m.h, Array(b[16..<24]) == headTail(m) else { return "başlık yanlış" }
        var o = 24, prev = 0, next: Int? = nil
        while u16(o) != 0 {
            let t = u16(o), w = u16(o + 2), start = u32(o + 4), h = u16(o + 8), n = Int(b[o + 16])
            guard t > prev, w > 0, h > 0, n > 0, next == nil || next == start else { return "öğe \(t) yanlış" }
            if t > 3, u16(o + 10) + w > m.w || u16(o + 12) + h > m.h { return "öğe \(t) ekrandan taşıyor" }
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

/// Kr'nin yuvarlak, QCY'nin dikdörtgen kadranları
enum KrFace: Int, CaseIterable, Identifiable {
    case orange = 1, sky = 2, graf = 3, unity, tea, pamuk, sun, cards, cream
    case qOrange = 11, qSky = 12, qBig = 13, qScreen = 14, qGraf = 15, qUnity, qTea, qPamuk, qSun, qCards, qCream, qMark, qNum, qHands
    case kRing = 31, kLion, kPlain, kMark, kNum, kHands
    var id: Int { rawValue }
    var model: KrModel { rawValue < 10 || rawValue > 30 ? .kr : .qcy }
    var name: String {
        switch self {
        case .orange, .qOrange: return "Turuncu saniye"
        case .sky, .qSky: return "Hava"
        case .qBig: return "Dev rakam"
        case .qScreen: return "Hava ekranı"
        case .graf, .qGraf: return "İnfograf modüler"
        case .unity, .qUnity: return "Birlik ışıkları"
        case .tea, .qTea: return PicFace.tea
        case .pamuk, .qPamuk: return PicFace.pamuk
        case .sun, .qSun: return "Güneş yolu"
        case .cards, .qCards: return CardFace.liveName
        case .cream, .qCream: return CreamFace.name
        case .kRing: return TrioFace.ring
        case .kLion: return TrioFace.lion
        case .kPlain: return TrioFace.plain
        case .kMark, .qMark: return MarkFace.name
        case .kNum, .qNum: return NumFace.one
        case .kHands, .qHands: return NumFace.plain
        }
    }
    var info: String {
        switch self {
        case .orange, .qOrange: return "Saat, tarih, derece ve ibreler canlı"
        case .sky, .qSky: return "Hava, derece, saat, tarih, pil ve adım canlı"
        case .qBig: return "Saat ve tarih canlı"
        case .qScreen: return "Saat, pil, derece ve hava yazısı canlı; tahmin gönderdiğin andaki"
        case .graf, .qGraf: return "Saat, derece, adım ve pil canlı; tahmin ve nem gönderdiğin andaki"
        case .unity, .qUnity: return "İbreler ve pil canlı"
        case .tea, .qTea: return "Çay, pille birlikte azalır"
        case .pamuk, .qPamuk: return "Pamuk havaya göre giyinir"
        case .sun, .qSun: return "Saat canlı; güneş gönderdiğin andaki yerinde"
        case .cards, .qCards: return "Hava, adım, nabız ve pil canlı"
        case .cream, .qCream: return "Saat, hava, tarih ve pil canlı"
        case .kRing: return "Saat, derece ve pil canlı; çember gönderdiğin andaki"
        case .kLion: return "Saat, tarih, nabız, adım, derece ve pil canlı"
        case .kPlain: return "Saat, tarih, nabız, derece ve pil canlı"
        case .kMark, .qMark: return "İbreler canlı, yazıyı sen seçersin"
        case .kNum, .qNum: return "Saatin rakamı ve ibreler canlı"
        case .kHands, .qHands: return "İbreler canlı, şimşek pilin rengini gösterir"
        }
    }
    private var dialId: Int { 990_000_000 + rawValue }

    /// Kadran resminin içinde sabit duran bilgilerin özeti: değişince kadran yeniden gönderilir. Semt ayrı tutulur
    var look: String {
        let u = UserDefaults.standard, day = WeatherFetcher.dayNow, cal = Calendar(identifier: .gregorian), now = Date(), h = cal.component(.hour, from: now), date = cal.component(.day, from: now)
        let sky = "\(day)|\(KrWeather.kind(u.object(forKey: "cCode") as? Int ?? 2))", range = "\(u.integer(forKey: "dLo"))|\(u.integer(forKey: "dHi"))"
        switch self {
        case .orange, .qOrange, .qBig, .unity, .qUnity, .tea, .qTea: return ""
        case .sky, .qSky: return sky
        case .pamuk, .qPamuk: return "\(day)"
        case .cards, .qCards: return "\(date)|" + range
        case .cream, .qCream: return "\(date)|\(day)|" + range
        case .kRing: return "\(date)|\(h / 3)|" + sky
        case .kLion, .kPlain, .kMark, .qMark, .kNum, .qNum, .kHands, .qHands: return ""
        case .sun, .qSun: return day ? "\(date)|\(h / 2)" : "gece"
        case .qScreen: return "\(date)|\(h / 3)|" + sky
        case .graf, .qGraf: return "\(date)|\(h / 6)|\(day)"
        }
    }
    var showsCity: Bool { ![.kMark, .qMark, .kNum, .qNum, .kHands, .qHands, .qBig, .unity, .qUnity, .sun, .qSun, .graf, .qGraf].contains(self) }

    struct Made { let file: Data; let preview: Bitmap }

    func make() -> Made { Maker(self).run(dialId) }
    /// Kadranın kendinde bulunan simgeler (KrIcons anahtarları)
    func native() -> Set<String> {
        let m = Maker(self); m.bare = true
        _ = m.run(dialId)
        let t = Set(m.items.map { $0.type })
        return Set(KrIcons.kinds.filter { !t.isDisjoint(with: $0.types) }.map { $0.key })
    }

    static var city: String {
        let c = UserDefaults.standard.string(forKey: "xCity") ?? ""
        return c.split(separator: ",").first.map(String.init) ?? "Mamak"
    }

    final class Maker {
        let face: KrFace
        let W: Int, H: Int
        let bg: Bitmap
        var shot: Bitmap
        var items: [KrDial.Entry] = []
        var bare = false   // yalnız kadranın kendi parçaları
        init(_ f: KrFace) { face = f; W = f.model.w; H = f.model.h; bg = Bitmap(f.model.w, f.model.h); shot = Bitmap(1, 1) }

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
            for yy in max(0, y)..<min(H, y + h) { for xx in max(0, x)..<min(W, x + w) {
                let v = p[yy * W + xx]; r += Int((v >> 16) & 0xff); g += Int((v >> 8) & 0xff); b += Int(v & 0xff); n += 1 } }
            guard n > 0 else { return .black }
            return UIColor(red: CGFloat(r) / CGFloat(255 * n), green: CGFloat(g) / CGFloat(255 * n), blue: CGFloat(b) / CGFloat(255 * n), alpha: 1)
        }
        /// Resimli öğe ekler, önizlemeye seçilen kareleri çizer. shown: (kare, x)
        func add(_ type: Int, _ frames: [Bitmap], _ x: Int, _ y: Int, span: Int = 1, under: UIColor? = nil, shown: [(Int, Int)]) {
            let w = frames[0].w, h = frames[0].h, u = under ?? around(x, y, w * span, h)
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
        func words(_ list: [String], _ f: UIFont, _ cap: CGFloat, align: Int, _ c: UIColor = .white) -> [Bitmap] {
            let w = Int(ceil(list.map { Renderer.advance(f, $0) }.max() ?? 10)) + 2
            return list.map { (t: String) -> Bitmap in
                let b = Bitmap(w, Int(ceil(cap)) + 15)
                Renderer.drawText(b, t, f, align < 0 ? 1 : CGFloat(w) - 1 - Renderer.advance(f, t), ceil(cap) + 8, c)
                return b
            }
        }
        func number(_ type: Int, _ set: [Bitmap], _ x: Int, _ base: Int, cap: Int, max m: Int, value: String, centered: Bool = false, right: Bool = false, under: UIColor? = nil) {
            let w = set[0].w, ch = value.map { KrDial.glyphs.firstIndex(of: String($0)) ?? 3 }
            let x0 = centered ? x + (m - ch.count) * w / 2 : right ? x + (m - ch.count) * w : x
            add(type, set, x, base - cap - 3, span: m, under: under, shown: ch.enumerated().map { ($0.element, x0 + $0.offset * w) })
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
            c.setFillColor(UIColor.black.cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
            let cal = Calendar(identifier: .gregorian), now = Date()
            let hh = String(format: "%02d", cal.component(.hour, from: now)), mm = String(format: "%02d", cal.component(.minute, from: now))
            let dd = String(format: "%02d", cal.component(.day, from: now)), wd = cal.component(.weekday, from: now) - 1, mo = cal.component(.month, from: now) - 1
            let temp = String(UserDefaults.standard.object(forKey: "cTemp") as? Int ?? 20)
            switch face {
            case .orange: orange(hh, mm, dd, wd, mo, temp, cal, now)
            case .sky: sky(hh, mm, dd, wd, mo, temp)
            case .qOrange: qOrange(hh, mm, dd, wd, mo, temp, cal, now)
            case .qSky: qSky(hh, mm, dd, wd, mo, temp)
            case .qBig: qBig(hh, mm, dd, wd, mo)
            case .qScreen: qScreen(hh, mm, temp, cal, now)
            case .kRing, .kLion, .kPlain: trio(hh, mm, dd, wd, mo, temp)
            case .kMark, .qMark: markDial()
            case .kNum, .qNum, .kHands, .qHands: numDial(hh)
            default: more(hh, mm, dd, wd, mo, temp, cal, now)
            }
            if !bare { extraIcons(dd, wd, temp) }
            items.append(KrDial.Entry(type: KrDial.T.background, w: W, h: H, x: 0, y: 0, frames: [KrDial.raw(bg, under: nil)]))
            items.append(KrDial.Entry(type: KrDial.T.preview, w: W, h: H, x: 0, y: 0, frames: [KrDial.raw(shot, under: nil)]))
            return Made(file: KrDial.build(id: id, items, face.model), preview: shot)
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
            number(KrDial.T.temp, td, 236, 91, cap: 19, max: tn, value: temp, right: true)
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
            bg.ctx.setFillColor(UIColor(white: 0, alpha: 0.24).cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
            text(KrFace.city, sys(.regular, 17), 180, 52, center: true)
            text("adım", sys(.regular, 11), 257, 287, UIColor(white: 0.86, alpha: 1))
            let big = sys(.light, 66), bw = Int(ceil((0..<10).map { Renderer.advance(big, String($0)) }.max() ?? 50)), x0 = 180 - (4 * bw + 22) / 2
            bg.ctx.setFillColor(UIColor.white.cgColor)
            for y in [202, 169] { bg.ctx.fillEllipse(in: CGRect(x: x0 + 2 * bw + 6, y: y, width: 10, height: 10)) }
            shot = bg.copy()

            let set = digits(big, 66, cell: bw)
            number(KrDial.T.hour, set, x0, 214, cap: 66, max: 2, value: hh)
            number(KrDial.T.minute, set, x0 + 2 * bw + 22, 214, cap: 66, max: 2, value: mm)
            let (icons, k) = skyIcons(54)
            add(KrDial.T.weather, icons, 104, 72, shown: [(k, 104)])
            let tf = sys(.light, 38), td = digits(tf, 38)
            number(KrDial.T.temp, td, 170, 118, cap: 38, max: tempCells, value: temp, right: true)
            let deg = ["°", "°"].map { (t: String) -> Bitmap in let q = Bitmap(24, 58); Renderer.drawText(q, t, tf, 0, 55, .white); return q }
            let dx = 170 + tempCells * td[0].w + 1
            add(KrDial.T.tempUnit, deg, dx, 118 - 55, shown: [(0, dx)])
            // Cum 25 Ara
            let f = sys(.medium, 17), dn = digits(f, 17), wn = words(weekdays(false), f, 18, align: 1), mn = words(months(false), f, 18, align: -1)
            let x1 = 180 - dn[0].w
            add(KrDial.T.weekday, wn, x1 - 7 - wn[0].w, 248 - 26, shown: [(wd, x1 - 7 - wn[0].w)])
            number(KrDial.T.day, dn, x1, 248, cap: 17, max: 2, value: dd)
            add(KrDial.T.monthName, mn, 180 + dn[0].w + 7, 248 - 26, shown: [(mo, 180 + dn[0].w + 7)])
            let bat = batteries()
            add(KrDial.T.battery, bat, 92, 271, shown: [(4, 92)])
            let sn = digits(sys(.semibold, 15), 15)
            number(KrDial.T.batteryNum, sn, 132, 287, cap: 15, max: 3, value: "83", centered: true)
            number(KrDial.T.steps, sn, 182, 287, cap: 15, max: 5, value: "6248", centered: true)
        }

        // MARK: ortak öğeler

        /// Resmin sırası = gönderilen hava durumu (KrWeather.kind). 26.12.2026'da Kr'de görüldü: 3 (kapalı) gönderilince 3. resim çıktı
        func skyIcons(_ size: Int) -> ([Bitmap], Int) { (skyIds.map { Weather.icon($0, size) }, kindNow) }
        var skyIds: [Int] { let day = WeatherFetcher.dayNow; return [2, day ? 18 : 1, day ? 11 : 12, 2, 16, 19, 17, 14, 9, 15, 4, 4, 23, 2, 2, 2] }
        /// Hava durumunun adı, skyIds ile aynı sırada
        let wxNames = ["Kapalı", "Açık", "Parçalı bulutlu", "Kapalı", "Sağanak", "Fırtına", "Karla karışık", "Hafif yağmur", "Kuvvetli yağmur", "Karlı", "Tozlu", "Sisli", "Rüzgârlı", "Kapalı", "Kapalı", "Kapalı"]
        var kindNow: Int { Int(KrWeather.kind(UserDefaults.standard.object(forKey: "cCode") as? Int ?? 2)) }
        /// Pil: 5 kademe
        func batteries() -> [Bitmap] {
            return (0..<5).map { (i: Int) -> Bitmap in
                let q = Bitmap(38, 18), c = q.ctx
                c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(1.6)
                c.addPath(UIBezierPath(roundedRect: CGRect(x: 1, y: 1, width: 32, height: 16), cornerRadius: 5).cgPath); c.strokePath()
                c.setFillColor(UIColor.white.cgColor); c.fill(CGRect(x: 34, y: 6, width: 2, height: 6))
                c.setFillColor((i == 0 ? UIColor(red: 1, green: 0.3, blue: 0.25, alpha: 1) : UIColor(red: 0.29, green: 0.87, blue: 0.43, alpha: 1)).cgColor)
                c.addPath(UIBezierPath(roundedRect: CGRect(x: 4, y: 4, width: 26 * CGFloat(i + 1) / 5, height: 10), cornerRadius: 2.5).cgPath); c.fillPath()
                return q
            }
        }
        /// Gün adı + gün + ay (Cmt 26 Ara), gün rakamları mid'in iki yanında
        func dateLine(_ f: UIFont, _ cap: Int, mid: Int, base: Int, dd: String, wd: Int, mo: Int) {
            let dn = digits(f, CGFloat(cap)), wn = words(weekdays(false), f, CGFloat(cap), align: 1), mn = words(months(false), f, CGFloat(cap), align: -1)
            let w = dn[0].w, x = mid - w, wx = x - 5 - wn[0].w, mx = mid + w + 5
            add(KrDial.T.weekday, wn, wx, base - cap - 8, shown: [(wd, wx)])
            number(KrDial.T.day, dn, x, base, cap: cap, max: 2, value: dd)
            add(KrDial.T.monthName, mn, mx, base - cap - 8, shown: [(mo, mx)])
        }
        /// Derece ve işareti; tek hane sağa dayanır. x verilmezse şimdiki derece ortalanır
        func temperature(_ f: UIFont, _ cap: Int, x given: Int? = nil, base: Int, value: String) {
            let td = digits(f, CGFloat(cap)), tw = td[0].w, w = Int(ceil(Renderer.advance(f, "°"))) + 2
            let x = given ?? W / 2 - (value.count * tw + w / 2) / 2 - (tempCells - value.count) * tw
            let dx = x + tempCells * tw + 1
            number(KrDial.T.temp, td, x, base, cap: cap, max: tempCells, value: value, right: true)
            let deg = ["°", "°"].map { (t: String) -> Bitmap in let q = Bitmap(w, cap + 6); Renderer.drawText(q, t, f, 0, CGFloat(cap) + 3, .white); return q }
            add(KrDial.T.tempUnit, deg, dx, base - cap - 3, shown: [(0, dx)])
        }
        /// Yer adı ortada; uzunsa sığana kadar küçülür
        func place(_ f: UIFont, _ base: CGFloat, _ maxW: CGFloat) {
            let t = KrFace.city, w = Renderer.advance(f, t)
            text(t, w > maxW ? f.withSize(f.pointSize * maxW / w) : f, CGFloat(W) / 2, base, center: true)
        }

        // MARK: QCY Watch GTS (240×280)

        func qOrange(_ hh: String, _ mm: String, _ dd: String, _ wd: Int, _ mo: Int, _ temp: String, _ cal: Calendar, _ now: Date) {
            let c = bg.ctx, or = DinFace.orange, cx: CGFloat = 120, cy: CGFloat = 140
            c.setStrokeColor(UIColor(white: 0.27, alpha: 1).cgColor); c.setLineWidth(2)
            for i in 0..<12 {   // çizgiler dikdörtgenin kenarına dayanır
                let a = CGFloat(i) * .pi / 6, dx = sin(a), dy = -cos(a)
                let rx: CGFloat = abs(dx) > 0.001 ? 116 / abs(dx) : 9999, ry: CGFloat = abs(dy) > 0.001 ? 136 / abs(dy) : 9999
                let r = min(rx, ry)
                c.move(to: CGPoint(x: cx + dx * (r - 17), y: cy + dy * (r - 17))); c.addLine(to: CGPoint(x: cx + dx * r, y: cy + dy * r)); c.strokePath()
            }
            c.setFillColor(UIColor.white.cgColor)
            for y in [80, 64] { c.fill(CGRect(x: 100, y: y, width: 5, height: 5)) }
            place(font("Gidole-Regular", 14), 216, 180)
            shot = bg.copy()
            let big = digits(font("BarlowSemiCondensed-Light", 36), 36, cell: 27)
            number(KrDial.T.hour, big, 44, 86, cap: 36, max: 2, value: hh)
            number(KrDial.T.minute, big, 107, 86, cap: 36, max: 2, value: mm)
            temperature(font("Gidole-Regular", 15), 15, x: 173, base: 66, value: temp)
            let g = font("Gidole-Regular", 14), wn = words(weekdays(true), font("Barlow-Bold", 14), 14, align: -1), mn = words(months(true), g, 14, align: -1)
            let mx = 44 + wn[0].w + 6
            add(KrDial.T.weekday, wn, 44, 88, shown: [(wd, 44)])
            add(KrDial.T.monthName, mn, mx, 88, shown: [(mo, mx)])
            number(KrDial.T.day, digits(g, 14, or), mx + mn[0].w + 6, 110, cap: 14, max: 2, value: dd)
            let h = cal.component(.hour, from: now), m = cal.component(.minute, from: now), s = cal.component(.second, from: now)
            func hand(_ type: Int, _ len: Int, _ w: CGFloat, _ col: UIColor, _ deg: CGFloat, hub: Bool = false) {
                let bw = hub ? 22 : 14, p = len + 1, b = Bitmap(bw, p + (hub ? 11 : 2)), mid = CGFloat(bw) / 2
                b.ctx.setFillColor(col.cgColor); b.ctx.fill(CGRect(x: mid - w / 2, y: 1, width: w, height: CGFloat(len)))
                if hub {
                    b.ctx.setFillColor(UIColor(red: 0.18, green: 0.16, blue: 0.15, alpha: 1).cgColor); b.ctx.fillEllipse(in: CGRect(x: mid - 9, y: CGFloat(p) - 9, width: 18, height: 18))
                    b.ctx.setFillColor(col.cgColor); b.ctx.fillEllipse(in: CGRect(x: mid - 6, y: CGFloat(p) - 6, width: 12, height: 12))
                }
                items.append(KrDial.Entry(type: type, w: bw, h: b.h, x: 120, y: 140, frames: [KrDial.raw(b, under: .black)], pivot: p))
                let k = shot.ctx
                k.saveGState(); k.translateBy(x: cx, y: cy); k.rotate(by: deg * .pi / 180)
                shot.draw(b, -mid, -CGFloat(p)); k.restoreGState()
            }
            let grey = UIColor(red: 0.43, green: 0.43, blue: 0.455, alpha: 1)
            hand(KrDial.T.hourHand, 52, 5, grey, CGFloat(h % 12 * 30) + CGFloat(m) / 2)
            hand(KrDial.T.minuteHand, 80, 4, grey, CGFloat(m * 6))
            hand(KrDial.T.secondHand, 96, 2.4, or, CGFloat(s * 6), hub: true)
        }

        /// KS Pro'nun gökyüzü (410×502), 240×280'e sığdırılır
        func qSkyBack(moon: CGPoint) -> (card: CGFloat, dim: UIColor) {
            let b = Bitmap(Renderer.W, Renderer.H), r = Gallery.hwSky(b, real: true, moon: moon)
            bg.draw(b.cgImage, CGRect(x: 0, y: -7, width: 240, height: 294))
            return r
        }

        func qSky(_ hh: String, _ mm: String, _ dd: String, _ wd: Int, _ mo: Int, _ temp: String) {
            _ = qSkyBack(moon: CGPoint(x: 365, y: 112))
            bg.ctx.setFillColor(UIColor(white: 0, alpha: 0.24).cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
            place(sys(.regular, 14), 36, 150)
            text("adım", sys(.regular, 10), 172, 240, UIColor(white: 0.87, alpha: 1))
            let big = sys(.light, 52), bw = Int(ceil((0..<10).map { Renderer.advance(big, String($0)) }.max() ?? 40)), x0 = 120 - (4 * bw + 16) / 2
            bg.ctx.setFillColor(UIColor.white.cgColor)
            for y in [154, 127] { bg.ctx.fillEllipse(in: CGRect(x: x0 + 2 * bw + 4, y: y, width: 8, height: 8)) }
            shot = bg.copy()
            let set = digits(big, 52, cell: bw)
            number(KrDial.T.hour, set, x0, 168, cap: 52, max: 2, value: hh)
            number(KrDial.T.minute, set, x0 + 2 * bw + 16, 168, cap: 52, max: 2, value: mm)
            let (icons, k) = skyIcons(50)
            add(KrDial.T.weather, icons, 46, 48, shown: [(k, 46)])
            temperature(sys(.light, 31), 31, x: 102, base: 88, value: temp)
            dateLine(sys(.medium, 14), 14, mid: 120, base: 200, dd: dd, wd: wd, mo: mo)
            add(KrDial.T.battery, batteries(), 32, 225, shown: [(4, 32)])
            let sn = digits(sys(.semibold, 13), 13)
            number(KrDial.T.batteryNum, sn, 70, 240, cap: 13, max: 3, value: "83", centered: true)
            number(KrDial.T.steps, sn, 114, 240, cap: 13, max: 5, value: "6248", centered: true)
        }

        func qBig(_ hh: String, _ mm: String, _ dd: String, _ wd: Int, _ mo: Int) {
            shot = bg.copy()
            let f = font("Anton-Regular", 92), y = digits(f, 92, UIColor(red: 1, green: 0.77, blue: 0.235, alpha: 1)), w = digits(f, 92)
            number(KrDial.T.hour, y, 120 - y[0].w, 112, cap: 92, max: 2, value: hh)
            number(KrDial.T.minute, w, 120 - w[0].w, 216, cap: 92, max: 2, value: mm)
            dateLine(sys(.semibold, 14), 14, mid: 120, base: 254, dd: dd, wd: wd, mo: mo)
        }

        /// KS Pro'daki Hava ekranı'nın küçük hali. Saat, pil, derece ve hava yazısı canlı; tahmin gönderildiği andaki
        func qScreen(_ hh: String, _ mm: String, _ temp: String, _ cal: Calendar, _ now: Date) {
            let u = UserDefaults.standard, c = bg.ctx, white = UIColor.white
            let sky = qSkyBack(moon: CGPoint(x: 350, y: 130)), dim = sky.dim
            func right(_ t: String, _ f: UIFont, _ x: CGFloat, _ base: CGFloat) { text(t, f, x - Renderer.advance(f, t), base) }
            func box(_ r: CGRect, _ k: CGFloat) -> CGPath { UIBezierPath(roundedRect: r, cornerRadius: k).cgPath }
            c.setFillColor(UIColor(white: 1, alpha: sky.card).cgColor)
            for y in [136, 207] { c.addPath(box(CGRect(x: 8, y: y, width: 224, height: 67), 11)); c.fillPath() }

            // üst satır: saat ve pil
            let cf = sys(.medium, 12), cd = digits(cf, 12), cw = cd[0].w
            c.setFillColor(white.cgColor)
            for y in [CGFloat(16.6), 22.6] { c.fillEllipse(in: CGRect(x: CGFloat(26 + 2 * cw) + 1.6, y: y, width: 2.8, height: 2.8)) }
            c.fill(CGRect(x: 211, y: 17, width: 2, height: 6))
            c.setStrokeColor(white.cgColor); c.setLineWidth(1.4); c.addPath(box(CGRect(x: 178.7, y: 12.7, width: 30.6, height: 14.6), 4)); c.strokePath()

            place(sys(.regular, 13), 47, 150)
            let lo = u.object(forKey: "dLo") as? Int, hi = u.object(forKey: "dHi") as? Int
            if let l = lo, let h = hi { text("D:\(l)°  Y:\(h)°", sys(.medium, 11), 120, 130, center: true) }

            // saatlik tahmin
            text("Hava Koşulları", sys(.medium, 8), 17, 148, dim)
            let codes = u.array(forKey: "hCodes") as? [Int] ?? [], hdays = u.array(forKey: "hDay") as? [Int] ?? [], temps = u.array(forKey: "hTemp") as? [Int] ?? []
            let start = u.integer(forKey: "hStart")
            var off = (cal.component(.hour, from: now) - start + 24) % 24
            if off > 11 { off = 0 }
            for k in 0..<6 {
                let i = off + 1 + k, x = 28 + CGFloat(k) * 36.8
                text(String(format: "%02d", (start + i) % 24), sys(.medium, 9), x, 162, center: true)
                if i < codes.count { bg.draw(Weather.icon(Weather.iconFor(codes[i], i < hdays.count ? hdays[i] == 1 : WeatherFetcher.dayNow), 20), x - 10, 165) }
                text(i < temps.count ? "\(temps[i])°" : "--", sys(.medium, 9.5), x, 198, center: true)
            }

            // günlük tahmin: bugün ve sonraki iki gün
            var fc = (u.array(forKey: "xFc") as? [[Int]] ?? []).filter { $0.count >= 4 }
            let today = (cal.component(.weekday, from: now) + 5) % 7
            if let i = fc.firstIndex(where: { $0[3] == today }) { fc = Array(fc[i...]) }
            let wlo = fc.map { $0[2] }.min() ?? 0, whi = max(wlo + 1, fc.map { $0[1] }.max() ?? 1), names = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"], f = sys(.medium, 10)
            func px(_ t: Int) -> CGFloat { 132 + 52 * CGFloat(min(max(t, wlo), whi) - wlo) / CGFloat(whi - wlo) }
            for (k, r) in fc.prefix(3).enumerated() {
                let y = CGFloat(223 + k * 21), by = y - 7
                text(k == 0 ? "Bugün" : names[r[3] % 7], f, 17, y)
                bg.draw(Weather.icon(Weather.iconFor(r[0], true), 20), 72, y - 15)
                text("\(r[2])°", f, 117, y, dim, center: true)
                c.setFillColor(UIColor(white: 0, alpha: 0.22).cgColor); c.addPath(box(CGRect(x: 132, y: by, width: 52, height: 3.5), 1.7)); c.fillPath()
                let a = min(px(r[2]), 180), b = max(px(r[1]), a + 4)
                c.saveGState(); c.addPath(box(CGRect(x: a, y: by, width: b - a, height: 3.5), 1.7)); c.clip()
                if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [Gallery.hwTempColor(r[2]).cgColor, Gallery.hwTempColor(r[1]).cgColor] as CFArray, locations: [0, 1]) {
                    c.drawLinearGradient(g, start: CGPoint(x: a, y: y), end: CGPoint(x: b, y: y), options: [])
                }
                c.restoreGState()
                if k == 0, let t = Int(temp) { let nx = min(max(px(t), a), b); c.setFillColor(white.cgColor); c.fillEllipse(in: CGRect(x: nx - 2.8, y: by - 1.05, width: 5.6, height: 5.6)) }
                right("\(r[1])°", f, 222, y)
            }
            shot = bg.copy()

            number(KrDial.T.hour, cd, 26, 26, cap: 12, max: 2, value: hh)
            number(KrDial.T.minute, cd, 26 + 2 * cw + 6, 26, cap: 12, max: 2, value: mm)
            let green = UIColor(red: 0.3, green: 0.8, blue: 0.38, alpha: 1)
            let fills = (0..<5).map { (i: Int) -> Bitmap in
                let q = Bitmap(26, 10)
                q.ctx.setFillColor((i == 0 ? UIColor(red: 1, green: 0.27, blue: 0.23, alpha: 1) : green).cgColor)
                q.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: 26 * CGFloat(i + 1) / 5, height: 10), cornerRadius: 2.5).cgPath); q.ctx.fillPath()
                return q
            }
            add(KrDial.T.battery, fills, 181, 15, shown: [(4, 181)])
            let bn = digits(sys(.semibold, 8), 8)
            number(KrDial.T.batteryNum, bn, 194 - bn[0].w * 3 / 2, 24, cap: 8, max: 3, value: "84", centered: true, under: green)
            temperature(sys(.light, 36), 36, base: 91, value: temp)
            // resmin sırası KrWeather.kind ile aynı
            let list = wxNames
            let wf = sys(.semibold, 12), ww = Int(ceil(list.map { Renderer.advance(wf, $0) }.max() ?? 100)) + 2
            let names2 = list.map { (t: String) -> Bitmap in let q = Bitmap(ww, 27); Renderer.drawText(q, t, wf, (CGFloat(ww) - Renderer.advance(wf, t)) / 2, 20, white); return q }
            add(KrDial.T.weather, names2, 120 - ww / 2, 92, shown: [(kindNow, 120 - ww / 2)])
        }
    }
}
