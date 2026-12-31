import UIKit
import CoreText

/// Sol üst köşeden başlayan (y aşağı) bir çizim yüzeyi. Yönetici: Ali Kıyak
final class Bitmap {
    let w: Int, h: Int
    let ctx: CGContext

    init(_ w: Int, _ h: Int) {
        self.w = max(1, w); self.h = max(1, h)
        ctx = CGContext(data: nil, width: self.w, height: self.h, bitsPerComponent: 8, bytesPerRow: self.w * 4,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
        ctx.translateBy(x: 0, y: CGFloat(self.h))
        ctx.scaleBy(x: 1, y: -1)
        ctx.setShouldAntialias(true)
        ctx.interpolationQuality = .high
    }

    var cgImage: CGImage { ctx.makeImage()! }

    func draw(_ b: Bitmap, _ x: CGFloat, _ y: CGFloat) {
        draw(b.cgImage, CGRect(x: x, y: y, width: CGFloat(b.w), height: CGFloat(b.h)))
    }

    /// Flip edilmiş bağlamda CGImage'i ters çevirmeden çizer
    func draw(_ img: CGImage, _ r: CGRect) { BakedParts.watch(ctx, r) { put(img, r) } }
    private func put(_ img: CGImage, _ r: CGRect) {
        ctx.saveGState()
        ctx.translateBy(x: r.minX, y: r.maxY)
        ctx.scaleBy(x: 1, y: -1)
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: r.width, height: r.height))
        ctx.restoreGState()
    }

    func withUIKit(_ f: () -> Void) {
        UIGraphicsPushContext(ctx); f(); UIGraphicsPopContext()
    }

    /// Alfa çarpılmamış ARGB pikseller
    func pixels() -> [UInt32] {
        let n = w * h
        guard let data = ctx.data else { return [UInt32](repeating: 0, count: n) }
        let p = data.bindMemory(to: UInt32.self, capacity: n)
        var out = [UInt32](repeating: 0, count: n)
        for i in 0..<n {
            let v = p[i]
            let a = (v >> 24) & 0xff
            if a == 0 { out[i] = 0; continue }
            if a == 255 { out[i] = v; continue }
            let r = min(255, ((v >> 16) & 0xff) * 255 / a)
            let g = min(255, ((v >> 8) & 0xff) * 255 / a)
            let b = min(255, (v & 0xff) * 255 / a)
            out[i] = (a << 24) | (r << 16) | (g << 8) | b
        }
        return out
    }

    func faceImage(alpha: Bool) -> FaceImage { FaceImage(w: w, h: h, argb: pixels(), alpha: alpha) }

    /// Fotoğraflı arka planı saate sığdırmak için: önce yumuşatır (küçültüp geri büyütür; RLE satır satır olduğu için yatayda daha çok),
    /// sonra her renk kanalını `bits` bite indirir. Aynı renkli komşular artar, RLE dosyası küçülür.
    func reduced(blurX fx: Int, blurY fy: Int, bits: Int) -> Bitmap {
        let b = (fx > 1 || fy > 1) ? scaled(max(1, w / fx), max(1, h / fy)).scaled(w, h) : copy()
        guard let data = b.ctx.data, bits < 8 else { return b }
        let n = b.w * b.h
        let p = data.bindMemory(to: UInt32.self, capacity: n)
        let m = UInt32((0xff << (8 - bits)) & 0xff)
        func q(_ c: UInt32) -> UInt32 { let v = c & m; return min(255, v | (v >> UInt32(bits)) | (v >> UInt32(2 * bits))) }
        for i in 0..<n {
            let v = p[i]
            guard (v >> 24) & 0xff == 255 else { continue }
            p[i] = 0xFF000000 | (q((v >> 16) & 0xff) << 16) | (q((v >> 8) & 0xff) << 8) | q(v & 0xff)
        }
        return b
    }

    func scaled(_ nw: Int, _ nh: Int) -> Bitmap {
        let b = Bitmap(nw, nh)
        b.draw(cgImage, CGRect(x: 0, y: 0, width: nw, height: nh))
        return b
    }

    func copy() -> Bitmap {
        let b = Bitmap(w, h)
        b.draw(cgImage, CGRect(x: 0, y: 0, width: w, height: h))
        return b
    }
}

struct Design: Codable {
    var style = 0, color = 0, font = 0, fill = 0, position = 0, template = 0
    var size = 150
    var glow = 70
    var date = true, steps = true, heart = true, battery = true
    var link: Bool? = nil
    var wx: Bool? = nil
    var linkStyle: Int? = nil, linkColor: Int? = nil
    var batStyle: Int? = nil, batColor: Int? = nil
    var digiOn: Bool? = nil, digiColor: Int? = nil, digiFont: Int? = nil   // her kadrana eklenebilen dijital saat
    var batOrder: Int? = nil   // 0: [simge] %85, 1: 85% [simge]
    var wxIconStyle: Int? = nil, wxIconColor: Int? = nil       // hava simgesi
    var wxIconAfter: Bool? = nil   // hava simgesi derecenin arkasında (tek haneli sıcaklıkta boşluk kalmaz)
    var stepStyle: Int? = nil, stepColor: Int? = nil           // adım simgesi
    var heartStyle: Int? = nil, heartColor: Int? = nil         // nabız simgesi   // pil simgesi: biçim ve renk (nil: kadranın kendi rengi)
    var cv: CanvasSpec? = nil   // kendi kadranın: zemin, katmanlar, öğe renkleri
    var wxTimeOn: Bool? = nil   // kadranda "Hava 13:05" (havanın en son güncellendiği saat)
    var showWxTime: Bool { get { wxTimeOn ?? false } set { wxTimeOn = newValue } }
    // kendi notun ve döviz/altın
    var noteOn: Bool? = nil, noteText: String? = nil, noteColor: Int? = nil, noteFont: Int? = nil, noteSize: Double? = nil, fxOn: Bool? = nil
    var moneyOn: Bool? = nil
    var showMoney: Bool { get { moneyOn ?? false } set { moneyOn = newValue } }
    var telPilOn: Bool? = nil, rainOn: Bool? = nil   // kadranda telefonun pili, ilk yağış saati
    var showTelPil: Bool { get { telPilOn ?? false } set { telPilOn = newValue } }
    var showRain: Bool { get { rainOn ?? false } set { rainOn = newValue } }
    var missedOn: Bool? = nil   // cevapsız arama gelince "Hava güncellendi" satırının yerinde sayısı yazar
    var telOn: Bool? = nil      // saatin alt tuşunun yanında telefon simgesi
    var showTel: Bool { get { telOn ?? false } set { telOn = newValue } }
    var showMissed: Bool { get { missedOn ?? true } set { missedOn = newValue } }
    /// kadranın içine yazılı, zamanla değişen bilgiler: kadran 30 dakikada bir yeniden gönderilir
    var liveFace: Bool { (showWxTime && !wxStamp) || showTelPil || showRain || extra("telpil") || extra("rain") || extra("fx") }
    var wxShortOn: Bool? = nil   // güncelleme saati yalnız sayı olarak, hava durumunun altında
    var wxShort: Bool { get { wxShortOn ?? false } set { wxShortOn = newValue } }
    var wxStampOn: Bool? = nil   // güncelleme saati kadran yüklenmeden, hava koduyla değişir (yalnız saat başı)
    var wxStamp: Bool { get { wxStampOn ?? false } set { wxStampOn = newValue } }
    var aiPlace: Int? = nil, aiRev: Int? = nil   // Yapay zekâ kadranı: saatin yeri, resim değişti
    var glass: Int? = nil       // Liquid Glass kadranlarının arka planı (nil: kendi rengi, 1…: renkler, 9: fotoğraf)
    var tallStyle: Int? = nil, tallH: Double? = nil, tallRev: Int? = nil, tallBg: Int? = nil, tallDim: Double? = nil   // Uzun rakam, Gün batımı köyü: yazı stili, yükseklik, fotoğraf değişti
    var numStyle: Int? = nil, numColor: Int? = nil   // "Tek rakam" kadranının rakam stili ve rengi
    var stepText: String? = nil, stepAt: Int? = nil, stepAll: Int? = nil   // "Yemek sayacı" kadranının yazısı ve adımı
    var markText: String? = nil   // "Yazılı analog" kadranının yazısı
    var badgeTop: String? = nil, badgeBottom: String? = nil, badgeColor: Int? = nil   // "Rozet"
    var looks: [String: Look1]? = nil   // kadran başına yazı stili ve arka plan (FaceLook)
    var extras: [String: [String]]? = nil   // kadran başına eklenen simge ve yazılar (FaceExtras)
    var locOn: Bool? = nil      // her kadranda konum (semt) yazısı
    var showLoc: Bool { get { locOn ?? false } set { locOn = newValue } }
    var showNote: Bool { get { noteOn ?? false } set { noteOn = newValue } }
    var showFx: Bool { get { fxOn ?? false } set { fxOn = newValue } }
    // namaz vakti ve vardiya
    var prayerOn: Bool? = nil, shiftOn: Bool? = nil, shiftCycle: String? = nil, shiftStart: Double? = nil
    var showPrayer: Bool { get { prayerOn ?? false } set { prayerOn = newValue } }
    var showShift: Bool { get { shiftOn ?? false } set { shiftOn = newValue } }
    var shiftText: String {
        if let t = ShiftSync.text() { return t }   // Araçlarım › Vardiya Takvimi'nden gelen gerçek vardiya
        let parts = (shiftCycle ?? "").split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard !parts.isEmpty else { return "Vardiya ayarlanmadı" }
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date(timeIntervalSince1970: shiftStart ?? Date().timeIntervalSince1970))
        let n = cal.dateComponents([.day], from: start, to: cal.startOfDay(for: Date())).day ?? 0
        func at(_ k: Int) -> String { parts[((k % parts.count) + parts.count) % parts.count] }
        return "Bugün \(at(n)) · Yarın \(at(n + 1))"
    }
    // "Kalan gün" kadranının iki günü
    var dT1: String? = nil, dT2: String? = nil
    var dD1: Double? = nil, dD2: Double? = nil
    /// Yazılmamışsa sıradaki 1 Ocak ve 23 Nisan
    private static func nextDay(_ month: Int, _ day: Int) -> Date {
        Calendar.current.nextDate(after: Calendar.current.startOfDay(for: Date()).addingTimeInterval(-1), matching: DateComponents(month: month, day: day), matchingPolicy: .nextTime) ?? Date()
    }
    var dayTitle1: String { dT1 ?? "Yılbaşı" }
    var dayTitle2: String { dT2 ?? "23 Nisan" }
    var dayDate1: Date { dD1.map { Date(timeIntervalSince1970: $0) } ?? Design.nextDay(1, 1) }
    var dayDate2: Date { dD2.map { Date(timeIntervalSince1970: $0) } ?? Design.nextDay(4, 23) }
    // sayaç: kadranda geri/ileri gün sayımı
    var counterOn: Bool? = nil, counterUp: Bool? = nil
    var counterTitle: String? = nil
    var counterDate: Double? = nil
    var showCounter: Bool { get { counterOn ?? false } set { counterOn = newValue } }
    var counterText: String {
        let cal = Calendar.current
        let target = cal.startOfDay(for: Date(timeIntervalSince1970: counterDate ?? Date().timeIntervalSince1970))
        let today = cal.startOfDay(for: Date())
        let n = cal.dateComponents([.day], from: today, to: target).day ?? 0
        let t = (counterTitle ?? "").trimmingCharacters(in: .whitespaces)
        if counterUp ?? false { return "\(t.isEmpty ? "Başlayalı" : t) \(max(0, -n)) gün" }
        if n == 0 { return "\(t.isEmpty ? "Gün" : t) bugün!" }
        return "\(t.isEmpty ? "Kalan" : t) \(max(0, n)) gün"
    }
    var linkSize: Double? = nil
    var hiddenMap: [String: [String]]? = nil   // kadran başına silinen öğe grupları (geri yüklenebilir)
    var hidden: [String] { hiddenMap?[String(template)] ?? [] }
    mutating func setHidden(_ g: String, _ on: Bool) {
        var m = hiddenMap ?? [:]; var a = m[String(template)] ?? []
        a.removeAll { $0 == g }; if on { a.append(g) }
        m[String(template)] = a.isEmpty ? nil : a; hiddenMap = m
    }
    mutating func restoreHidden() { hiddenMap?[String(template)] = nil }
    var sizes: [String: Double]? = nil   // öğe boyutları (tarih, adim, nabiz, pil, kalori, hava, baglanti); 1 = varsayılan
    func size(_ g: String) -> Double { sizes?[g] ?? (g == "baglanti" ? (linkSize ?? 1.5) / 1.5 : 1) }
    mutating func setSize(_ g: String, _ v: Double) { var d = sizes ?? [:]; d[g] = v; sizes = d }
    var showWeather: Bool { get { wx ?? false } set { wx = newValue } }
    var clockDX: Int? = nil, clockDY: Int? = nil   // eski (tüm kadranlar için ortak), artık kullanılmıyor
    var clockOffsets: [String: [Int]]? = nil       // kadran başına saatin elle kaydırılması
    /// Kadran başına öğe kaydırması; anahtar: saat için "şablon", diğerleri için "şablon:öğe"
    func offset(_ g: String) -> (Int, Int) {
        let o = clockOffsets?[g == "saat" ? String(template) : "\(template):\(g)"] ?? [0, 0]
        return (o.first ?? 0, o.count > 1 ? o[1] : 0)
    }
    mutating func setOffset(_ g: String, _ v: (Int, Int)) {
        var d = clockOffsets ?? [:]
        let k = g == "saat" ? String(template) : "\(template):\(g)"
        if v.0 == 0 && v.1 == 0 { d[k] = nil } else { d[k] = [v.0, v.1] }
        clockOffsets = d
    }
    var hasOffsets: Bool { (clockOffsets ?? [:]).keys.contains { $0 == String(template) || $0.hasPrefix("\(template):") } }
    mutating func resetOffsets() {
        clockOffsets = (clockOffsets ?? [:]).filter { !($0.key == String(template) || $0.key.hasPrefix("\(template):")) }
    }
    var clockOffset: (Int, Int) {
        get { let o = clockOffsets?[String(template)] ?? [0, 0]; return (o.first ?? 0, o.count > 1 ? o[1] : 0) }
        set {
            var d = clockOffsets ?? [:]
            if newValue.0 == 0 && newValue.1 == 0 { d[String(template)] = nil } else { d[String(template)] = [newValue.0, newValue.1] }
            clockOffsets = d
        }
    }
    var showLink: Bool { get { link ?? true } set { link = newValue } }
}

enum Renderer {
    static let W = FaceBuilder.W, H = FaceBuilder.H

    static let styles = ["Sıvı kenar", "Aurora", "Halkalar", "Gradyan", "Neon", "Yıldızlı", "Saf siyah", "Fotoğrafım"]
    static let stylePhoto = 7
    static let colorNames = ["Mor", "Mavi", "Turuncu", "Yeşil", "Pembe", "Buz", "Kırmızı", "Altın"]
    static let colors: [[CGFloat]] = [[139, 107, 255], [60, 140, 255], [255, 120, 40], [40, 220, 150],
                                      [255, 70, 160], [200, 220, 255], [235, 50, 60], [230, 185, 80]]
    static let fonts = ["Dar kalın", "Kalın", "Yarı kalın", "İnce", "Dijital", "Klasik", "iPhone", "iPhone ince", "iPhone kalın", "iPhone yuvarlak"]
    /// Seçim düğmelerinin sırası: önce iPhone yazıları
    static let fontOrder = [6, 7, 8, 9, 2, 1, 0, 3, 4, 5]
    static func isPhone(_ f: Int) -> Bool { f >= 6 }
    static let fontNames = ["Anton-Regular", "ArchivoBlack-Regular", "FiraSans-SemiBold", "FiraSans-ExtraLight",
                            "AnonymousPro-Bold", "CrimsonText-Bold"]
    static let fills = ["Gümüş", "Beyaz", "Renkli", "İki ton"]
    static let positions = ["Üstte", "Ortada", "Altta"]
    static let templates = ["Klasik", "Modüler", "Dev rakam", "Halka", "Minimal", "Analog", "Analog spor", "Karma", "Gradyan rakam", "Hava durumu", "Gökyüzü", "Süper Hava", "Hava kadranı", "Canlı bulut", "Kutup ışıkları", "Gün batımı", "Mermer", "Kozmos"]
    static let days = ["PZT", "SAL", "ÇAR", "PER", "CUM", "CMT", "PAZ"]
    static let months = ["OCA", "ŞUB", "MAR", "NİS", "MAY", "HAZ", "TEM", "AĞU", "EYL", "EKİ", "KAS", "ARA"]

    static func ui(_ s: Design, _ a: CGFloat = 1) -> UIColor {
        let c = colors[min(s.color, colors.count - 1)]
        return UIColor(red: c[0] / 255, green: c[1] / 255, blue: c[2] / 255, alpha: a)
    }

    static func mix(_ s: Design, _ t: CGFloat, _ a: CGFloat) -> UIColor {
        let c = colors[min(s.color, colors.count - 1)]
        return UIColor(red: (c[0] + (255 - c[0]) * t) / 255, green: (c[1] + (170 - c[1]) * t) / 255,
                       blue: (c[2] + (90 - c[2]) * t) / 255, alpha: a)
    }

    /// Apple tarzı kadranlar çizilirken iPhone'un kendi yazı tipi (SF) kullanılır: tasarımdaki yazının aynısı
    static var appleFonts = false

    static func font(_ f: Int, _ size: CGFloat) -> UIFont { FaceLook.fit(plainFont(f, size)) }
    private static func plainFont(_ f: Int, _ size: CGFloat) -> UIFont {
        switch f {
        case 6: return UIFont.systemFont(ofSize: size, weight: .semibold)
        case 7: return UIFont.systemFont(ofSize: size, weight: size < 40 ? .regular : .light)
        case 8: return UIFont.systemFont(ofSize: size, weight: .bold)
        case 9:
            let u = UIFont.systemFont(ofSize: size, weight: .semibold)
            return u.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? u
        default: break
        }
        if appleFonts {
            switch f {
            case 1: return UIFont.systemFont(ofSize: size, weight: .bold)
            case 2: return UIFont.systemFont(ofSize: size, weight: .semibold)
            case 3: return UIFont.systemFont(ofSize: size, weight: .light)
            default: break
            }
        }
        let i = max(0, min(f, fontNames.count - 1))
        return UIFont(name: fontNames[i], size: size) ?? UIFont.systemFont(ofSize: size, weight: .bold)
    }

    // MARK: - arka plan

    static func background(_ s: Design, photo: UIImage?) -> Bitmap {
        let b = Bitmap(W, H)
        let c = b.ctx
        c.setFillColor(UIColor.black.cgColor)
        c.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        let k = CGFloat(s.glow) / 100
        switch s.style {
        case 0: liquid(b, s, k)
        case 1:
            blob(c, 60, CGFloat(H) * 0.95, 300, ui(s, 0.9 * k))
            blob(c, CGFloat(W) - 30, CGFloat(H) * 0.85, 260, mix(s, 0.5, 0.63 * k))
            blob(c, CGFloat(W) / 2, CGFloat(H), 220, ui(s, 0.47 * k))
        case 2: rings(c, s, k)
        case 3:
            let col = colors[min(s.color, colors.count - 1)]
            let top = UIColor(red: col[0] / 255 * 0.55 * k, green: col[1] / 255 * 0.55 * k, blue: col[2] / 255 * 0.55 * k, alpha: 1)
            let mid = UIColor(red: col[0] / 255 * 0.18, green: col[1] / 255 * 0.18, blue: col[2] / 255 * 0.18, alpha: 1)
            linear(c, [top, mid, .black], [0, 0.55, 1], CGPoint(x: 0, y: 0), CGPoint(x: CGFloat(W) * 0.3, y: CGFloat(H)))
        case 4: neon(c, s, k)
        case 5: stars(c, s, k)
        case stylePhoto:
            if let ph = photo, let cg = ph.cgImage {
                let pw = CGFloat(cg.width), phh = CGFloat(cg.height)
                let sc = max(CGFloat(W) / pw, CGFloat(H) / phh)
                let w = pw * sc, h = phh * sc
                b.draw(cg, CGRect(x: (CGFloat(W) - w) / 2, y: (CGFloat(H) - h) / 2, width: w, height: h))
                c.setFillColor(UIColor(white: 0, alpha: (1 - k) * 0.9).cgColor)
                c.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
            }
        default: break
        }
        return b
    }

    static func linear(_ c: CGContext, _ cols: [UIColor], _ locs: [CGFloat], _ p0: CGPoint, _ p1: CGPoint) {
        let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: cols.map { $0.cgColor } as CFArray, locations: locs)!
        c.drawLinearGradient(g, start: p0, end: p1, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }

    static func blob(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ col: UIColor) {
        let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                           colors: [col.cgColor, col.withAlphaComponent(0).cgColor] as CFArray, locations: [0, 1])!
        c.drawRadialGradient(g, startCenter: CGPoint(x: x, y: y), startRadius: 0, endCenter: CGPoint(x: x, y: y), endRadius: r, options: [])
    }

    static func liquid(_ b: Bitmap, _ s: Design, _ k: CGFloat) {
        blob(b.ctx, CGFloat(W) / 2, CGFloat(H) * 0.80, 210, ui(s, 0.4 * k))
        // parlak kenar: ayrı katmanda çizilip dikeyde üst ve alta doğru güçlenen bir maskeyle birleştirilir
        let layer = Bitmap(W, H)
        let lc = layer.ctx
        let e: CGFloat = 16, R: CGFloat = 58
        for i in 0..<3 {
            let fi = CGFloat(i)
            let inset = e * 0.5 + fi * 2
            let path = UIBezierPath(roundedRect: CGRect(x: inset, y: inset, width: CGFloat(W) - 2 * inset, height: CGFloat(H) - 2 * inset),
                                    cornerRadius: R - fi * 2)
            lc.saveGState()
            lc.setShadow(offset: .zero, blur: e * (1.6 - fi * 0.5), color: ui(s, k).cgColor)
            lc.setStrokeColor(ui(s, k).cgColor)
            lc.setLineWidth(e * (0.9 - fi * 0.25))
            lc.addPath(path.cgPath)
            lc.strokePath()
            lc.restoreGState()
        }
        lc.setBlendMode(.destinationIn)
        linear(lc, [UIColor(white: 1, alpha: 1), UIColor(white: 1, alpha: 0.1), UIColor(white: 1, alpha: 0),
                    UIColor(white: 1, alpha: 0.1), UIColor(white: 1, alpha: 1)],
               [0, 0.2, 0.5, 0.8, 1], CGPoint(x: 0, y: 0), CGPoint(x: 0, y: CGFloat(H)))
        b.draw(layer, 0, 0)
        let c = b.ctx
        c.saveGState()
        c.setLineCap(.round); c.setLineWidth(3)
        c.setShadow(offset: .zero, blur: 3, color: UIColor(white: 1, alpha: 0.8 * k).cgColor)
        c.setStrokeColor(UIColor(white: 1, alpha: 0.8 * k).cgColor)
        c.move(to: CGPoint(x: CGFloat(W) * 0.32, y: e * 0.8)); c.addLine(to: CGPoint(x: CGFloat(W) * 0.72, y: e * 0.8))
        c.move(to: CGPoint(x: CGFloat(W) * 0.24, y: CGFloat(H) - e * 0.8)); c.addLine(to: CGPoint(x: CGFloat(W) * 0.6, y: CGFloat(H) - e * 0.8))
        c.strokePath()
        c.restoreGState()
    }

    static func rings(_ c: CGContext, _ s: Design, _ k: CGFloat) {
        c.saveGState()
        c.setLineCap(.round); c.setLineWidth(3)
        for i in 0..<9 {
            let fi = CGFloat(i)
            let r = 60 + fi * 24
            let a = k * (1 - fi / 12)
            let col = i % 2 == 0 ? ui(s, a) : mix(s, 0.5, 0.9 * a)
            c.setStrokeColor(col.cgColor)
            c.setShadow(offset: .zero, blur: 4, color: col.cgColor)
            let st = fi * 40 * .pi / 180, sw = (110 + fi * 18) * .pi / 180
            c.addArc(center: CGPoint(x: CGFloat(W) / 2, y: CGFloat(H) * 0.62), radius: r, startAngle: st, endAngle: st + sw, clockwise: false)
            c.strokePath()
        }
        c.restoreGState()
    }

    static func neon(_ c: CGContext, _ s: Design, _ k: CGFloat) {
        var rng = SeededRandom(seed: 4)
        c.saveGState()
        c.setLineCap(.round)
        for i in 0..<12 {
            let x0 = CGFloat(rng.next(W + 200)) - 200
            let col = i % 3 == 0 ? mix(s, 0.6, k) : ui(s, k)
            c.saveGState()
            c.setLineWidth(CGFloat(1 + rng.next(3)))
            c.move(to: CGPoint(x: x0, y: CGFloat(H) + 10))
            c.addLine(to: CGPoint(x: x0 + 330, y: CGFloat(H) - 420))
            c.replacePathWithStrokedPath()
            c.clip()
            linear(c, [col, col.withAlphaComponent(0)], [0, 1], CGPoint(x: x0, y: CGFloat(H)), CGPoint(x: x0 + 330, y: CGFloat(H) - 420))
            c.restoreGState()
        }
        c.restoreGState()
    }

    static func stars(_ c: CGContext, _ s: Design, _ k: CGFloat) {
        blob(c, CGFloat(W) * 0.75, CGFloat(H) * 0.2, 320, ui(s, 0.27 * k))
        var rng = SeededRandom(seed: 7)
        for _ in 0..<220 {
            let b = CGFloat(90 + rng.next(166)) / 255
            c.setFillColor(UIColor(white: 1, alpha: b * (0.4 + 0.6 * k)).cgColor)
            let rad = 0.6 + CGFloat(rng.next(1000)) / 1000 * 1.1
            let x = CGFloat(rng.next(1000)) / 1000 * CGFloat(W), y = CGFloat(rng.next(1000)) / 1000 * CGFloat(H)
            c.fillDot(in: CGRect(x: x - rad, y: y - rad, width: 2 * rad, height: 2 * rad))
        }
    }

    // MARK: - yazı ve rakam resimleri

    static func glyphHeight(_ f: UIFont, _ t: String) -> CGFloat {
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: t, attributes: [.font: f]))
        return CTLineGetBoundsWithOptions(line, .useGlyphPathBounds).height
    }

    static func glyphBounds(_ f: UIFont, _ t: String) -> CGRect {
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: t, attributes: [.font: f]))
        return CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    }

    static func advance(_ f: UIFont, _ t: String) -> CGFloat {
        NSAttributedString(string: t, attributes: [.font: f]).size().width
    }

    /// Metni, yazı çizgisi (baseline) by olacak şekilde çizer
    static func drawText(_ b: Bitmap, _ t: String, _ f: UIFont, _ x: CGFloat, _ baseline: CGFloat, _ col: UIColor) {
        let at = NSAttributedString(string: t, attributes: [.font: f, .foregroundColor: col]), go = { b.withUIKit { at.draw(at: CGPoint(x: x, y: baseline - f.ascender)) } }
        if b.w == W, b.h == H { let z = at.size(); BakedParts.watch(b.ctx, CGRect(x: x - 2, y: baseline - f.ascender, width: z.width + 4, height: z.height), go) } else { go() }
    }

    static func tint(_ b: Bitmap, _ top: UIColor, _ bottom: UIColor) {
        b.ctx.saveGState()
        b.ctx.setBlendMode(.sourceIn)
        linear(b.ctx, [top, bottom], [0, 1], CGPoint(x: 0, y: 0), CGPoint(x: 0, y: b.h))
        b.ctx.restoreGState()
    }

    static func digitSet(_ f: UIFont, _ top: UIColor, _ bottom: UIColor) -> (imgs: [Bitmap], w: Int, h: Int) {
        let zh = glyphHeight(f, "0")
        var mw: CGFloat = 0
        for i in 0..<10 { mw = max(mw, advance(f, String(i))) }
        let dw = Int(ceil(mw)) + 4, dh = Int(ceil(zh)) + 8
        let base = (CGFloat(dh) + zh) / 2
        var out: [Bitmap] = []
        for i in 0..<10 {
            let b = Bitmap(dw, dh)
            let t = String(i)
            drawText(b, t, f, (CGFloat(dw) - advance(f, t)) / 2, base, .white)
            tint(b, top, bottom)
            out.append(b)
        }
        return (out, dw, dh)
    }

    static func wordSet(_ f: UIFont, _ words: [String], _ col: UIColor) -> (imgs: [Bitmap], w: Int, h: Int) {
        let gb = glyphBounds(f, "ÇĞİŞÜAĞ")
        var mw: CGFloat = 0
        for w in words { mw = max(mw, advance(f, w)) }
        let ww = Int(ceil(mw)) + 6, wh = Int(ceil(gb.height)) + 8
        let base = 4 + gb.maxY
        var out: [Bitmap] = []
        for w in words {
            let b = Bitmap(ww, wh)
            drawText(b, w, f, (CGFloat(ww) - advance(f, w)) / 2, base, col)
            out.append(b)
        }
        return (out, ww, wh)
    }

    static func textImage(_ f: UIFont, _ t: String, _ col: UIColor) -> Bitmap {
        let gb = glyphBounds(f, t)
        let b = Bitmap(Int(ceil(advance(f, t))) + 4, Int(ceil(gb.height)) + 6)
        drawText(b, t, f, 2, 3 + gb.maxY, col)
        return b
    }

    /// Kadranda canlı pil göstergesine çevrilecek pil simgeleri (simge → boyut, renk); her çizimde sıfırlanır
    static var batteryIcons: [ObjectIdentifier: (Int, UIColor)] = [:]

    /// Pil simgesinin 101 hali (%0 … %100, %1 adım): saatte pil seviyesine göre dolar
    static func batteryFrames(_ size: Int, _ col: UIColor) -> [Bitmap] {
        // Saat pil listesini her zaman 11 kare sayar (%0, %10 … %100; yüzdeyi 10'a yuvarlar).
        // Daha çok kare verince %100'de bile 10. kareyi (kırmızı) gösteriyordu. Kare 0–2 kırmızı: yaklaşık %25'in altı
        (0...10).map { i in
            if i <= 2 {
                let keep = batColor; batColor = nil; defer { batColor = keep }
                return icon(2, size, UIColor(red: 1, green: 0.23, blue: 0.2, alpha: 1), level: CGFloat(i) / 10)
            }
            return icon(2, size, col, level: CGFloat(i) / 10)
        }
    }


    static func icon(_ which: Int, _ size: Int, _ col: UIColor, level: CGFloat? = nil) -> Bitmap {
        let b = Bitmap(size, size)
        if which == 2 && level == nil { batteryIcons[ObjectIdentifier(b)] = (size, col) }
        let c = b.ctx
        let s = CGFloat(size)
        c.setFillColor(col.cgColor); c.setStrokeColor(col.cgColor)
        if which == 0, let sc = stepColor { c.setFillColor(pal(sc).cgColor); c.setStrokeColor(pal(sc).cgColor) }
        if which == 1, let hc = heartColor { c.setFillColor(pal(hc).cgColor); c.setStrokeColor(pal(hc).cgColor) }
        func feet(_ k: CGFloat, _ ox: CGFloat, _ oy: CGFloat) {
            c.fillDot(in: CGRect(x: ox + s * 0.12 * k, y: oy + s * 0.30 * k, width: s * 0.30 * k, height: s * 0.48 * k))
            c.fillDot(in: CGRect(x: ox + s * 0.16 * k, y: oy + s * 0.80 * k, width: s * 0.22 * k, height: s * 0.18 * k))
            c.fillDot(in: CGRect(x: ox + s * 0.56 * k, y: oy + s * 0.04 * k, width: s * 0.30 * k, height: s * 0.48 * k))
            c.fillDot(in: CGRect(x: ox + s * 0.60 * k, y: oy + s * 0.54 * k, width: s * 0.22 * k, height: s * 0.18 * k))
        }
        func heartPath(_ k: CGFloat, _ ox: CGFloat, _ oy: CGFloat) {
            c.move(to: CGPoint(x: ox + s * 0.5 * k, y: oy + s * 0.92 * k))
            c.addCurve(to: CGPoint(x: ox + s * 0.5 * k, y: oy + s * 0.28 * k), control1: CGPoint(x: ox - s * 0.15 * k, y: oy + s * 0.45 * k), control2: CGPoint(x: ox + s * 0.18 * k, y: oy - s * 0.1 * k))
            c.addCurve(to: CGPoint(x: ox + s * 0.5 * k, y: oy + s * 0.92 * k), control1: CGPoint(x: ox + s * 0.82 * k, y: oy - s * 0.1 * k), control2: CGPoint(x: ox + s * 1.15 * k, y: oy + s * 0.45 * k))
        }
        func ecg(_ y: CGFloat, _ x0: CGFloat, _ x1: CGFloat, _ amp: CGFloat) {
            let w = x1 - x0
            c.setLineWidth(s * 0.08); c.setLineCap(.round); c.setLineJoin(.round)
            c.move(to: CGPoint(x: x0, y: y)); c.addLine(to: CGPoint(x: x0 + w * 0.3, y: y)); c.addLine(to: CGPoint(x: x0 + w * 0.4, y: y - amp))
            c.addLine(to: CGPoint(x: x0 + w * 0.52, y: y + amp)); c.addLine(to: CGPoint(x: x0 + w * 0.62, y: y - amp * 0.4)); c.addLine(to: CGPoint(x: x0 + w * 0.7, y: y))
            c.addLine(to: CGPoint(x: x1, y: y)); c.strokePath()
        }
        if which == 0 && stepStyle > 0 {
            switch stepStyle {
            case 1:   // oklar
                c.setLineWidth(s * 0.13); c.setLineCap(.round); c.setLineJoin(.round)
                for ox in [s * 0.12, s * 0.46] {
                    c.move(to: CGPoint(x: ox, y: s * 0.2)); c.addLine(to: CGPoint(x: ox + s * 0.3, y: s * 0.5)); c.addLine(to: CGPoint(x: ox, y: s * 0.8)); c.strokePath()
                }
            case 2:   // daireli
                c.setLineWidth(s * 0.07); c.strokeEllipse(in: CGRect(x: s * 0.04, y: s * 0.04, width: s * 0.92, height: s * 0.92))
                feet(0.6, s * 0.2, s * 0.2)
            default:  // yürüyüş: çöp adam
                c.setLineWidth(s * 0.1); c.setLineCap(.round); c.setLineJoin(.round)
                c.fillDot(in: CGRect(x: s * 0.44, y: s * 0.02, width: s * 0.2, height: s * 0.2))
                c.move(to: CGPoint(x: s * 0.52, y: s * 0.28)); c.addLine(to: CGPoint(x: s * 0.46, y: s * 0.6)); c.strokePath()
                c.move(to: CGPoint(x: s * 0.46, y: s * 0.6)); c.addLine(to: CGPoint(x: s * 0.28, y: s * 0.95)); c.strokePath()
                c.move(to: CGPoint(x: s * 0.46, y: s * 0.6)); c.addLine(to: CGPoint(x: s * 0.62, y: s * 0.76)); c.addLine(to: CGPoint(x: s * 0.66, y: s * 0.96)); c.strokePath()
                c.move(to: CGPoint(x: s * 0.24, y: s * 0.5)); c.addLine(to: CGPoint(x: s * 0.36, y: s * 0.32)); c.addLine(to: CGPoint(x: s * 0.52, y: s * 0.3)); c.addLine(to: CGPoint(x: s * 0.72, y: s * 0.46)); c.strokePath()
            }
            return b
        }
        if which == 1 && heartStyle > 0 {
            switch heartStyle {
            case 1: heartPath(1, 0, 0); c.setLineWidth(s * 0.09); c.strokePath()
            case 2: ecg(s * 0.5, s * 0.02, s * 0.98, s * 0.34)
            default:
                heartPath(1, 0, 0); c.fillPath()
                c.setBlendMode(.clear); ecg(s * 0.52, s * 0.14, s * 0.86, s * 0.2); c.setBlendMode(.normal)
            }
            return b
        }
        switch which {
        case 0:
            c.fillDot(in: CGRect(x: s * 0.12, y: s * 0.30, width: s * 0.30, height: s * 0.48))
            c.fillDot(in: CGRect(x: s * 0.16, y: s * 0.80, width: s * 0.22, height: s * 0.18))
            c.fillDot(in: CGRect(x: s * 0.56, y: s * 0.04, width: s * 0.30, height: s * 0.48))
            c.fillDot(in: CGRect(x: s * 0.60, y: s * 0.54, width: s * 0.22, height: s * 0.18))
        case 1:
            c.move(to: CGPoint(x: s * 0.5, y: s * 0.92))
            c.addCurve(to: CGPoint(x: s * 0.5, y: s * 0.28), control1: CGPoint(x: -s * 0.15, y: s * 0.45), control2: CGPoint(x: s * 0.18, y: -s * 0.1))
            c.addCurve(to: CGPoint(x: s * 0.5, y: s * 0.92), control1: CGPoint(x: s * 0.82, y: -s * 0.1), control2: CGPoint(x: s * 1.15, y: s * 0.45))
            c.fillPath()
        case 3:
            c.move(to: CGPoint(x: s * 0.5, y: s * 0.04))
            c.addCurve(to: CGPoint(x: s * 0.5, y: s * 0.96), control1: CGPoint(x: s * 0.95, y: s * 0.42), control2: CGPoint(x: s * 0.86, y: s * 0.96))
            c.addCurve(to: CGPoint(x: s * 0.36, y: s * 0.30), control1: CGPoint(x: s * 0.14, y: s * 0.96), control2: CGPoint(x: s * 0.05, y: s * 0.55))
            c.addCurve(to: CGPoint(x: s * 0.5, y: s * 0.04), control1: CGPoint(x: s * 0.38, y: s * 0.48), control2: CGPoint(x: s * 0.46, y: s * 0.52))
            c.fillPath()
        default:
            if let bc = batColor { let k = linkColors[min(bc, linkColors.count - 1)]; let u = UIColor(red: k[0] / 255, green: k[1] / 255, blue: k[2] / 255, alpha: 1); c.setFillColor(u.cgColor); c.setStrokeColor(u.cgColor) }
            func shell(_ r: CGRect, _ tip: CGRect) {
                c.setLineWidth(s * 0.09)
                c.strokePart(UIBezierPath(roundedRect: r, cornerRadius: s * 0.1))
                c.fill(tip)
            }
            func bolt(_ cx: CGFloat, _ cy: CGFloat, _ h: CGFloat) {
                c.move(to: CGPoint(x: cx + h * 0.12, y: cy - h / 2)); c.addLine(to: CGPoint(x: cx - h * 0.22, y: cy + h * 0.06))
                c.addLine(to: CGPoint(x: cx - h * 0.02, y: cy + h * 0.06)); c.addLine(to: CGPoint(x: cx - h * 0.12, y: cy + h / 2))
                c.addLine(to: CGPoint(x: cx + h * 0.22, y: cy - h * 0.06)); c.addLine(to: CGPoint(x: cx + h * 0.02, y: cy - h * 0.06)); c.closePath(); c.fillPath()
            }
            let lv = level ?? 1, live = level != nil
            switch batStyle {
            case 1:   // dolu
                if live {
                    shell(CGRect(x: s * 0.06, y: s * 0.24, width: s * 0.80, height: s * 0.52), CGRect(x: s * 0.87, y: s * 0.39, width: s * 0.10, height: s * 0.22))
                    if lv > 0 { c.fillPart(UIBezierPath(roundedRect: CGRect(x: s * 0.06, y: s * 0.24, width: s * 0.80 * lv, height: s * 0.52), cornerRadius: s * 0.1)) }
                } else {
                    c.fillPart(UIBezierPath(roundedRect: CGRect(x: s * 0.04, y: s * 0.24, width: s * 0.82, height: s * 0.52), cornerRadius: s * 0.13))
                    c.fillBox(CGRect(x: s * 0.87, y: s * 0.39, width: s * 0.10, height: s * 0.22))
                }
            case 2:   // dikey
                shell(CGRect(x: s * 0.28, y: s * 0.14, width: s * 0.44, height: s * 0.80), CGRect(x: s * 0.40, y: s * 0.03, width: s * 0.20, height: s * 0.10))
                let fh = s * 0.64 * (live ? lv : 0.6)
                if fh > 0 { c.fillBox(CGRect(x: s * 0.37, y: s * 0.86 - fh, width: s * 0.26, height: fh)) }
            case 3:   // şimşekli
                shell(CGRect(x: s * 0.06, y: s * 0.24, width: s * 0.80, height: s * 0.52), CGRect(x: s * 0.86, y: s * 0.40, width: s * 0.11, height: s * 0.20))
                if live && lv > 0 {
                    c.saveGState(); c.setAlpha(0.45); c.fillBox(CGRect(x: s * 0.14, y: s * 0.32, width: s * 0.64 * lv, height: s * 0.36)); c.restoreGState()
                }
                bolt(s * 0.46, s * 0.5, s * 0.42)
            case 4:   // bölmeli
                shell(CGRect(x: s * 0.06, y: s * 0.26, width: s * 0.80, height: s * 0.48), CGRect(x: s * 0.86, y: s * 0.40, width: s * 0.11, height: s * 0.20))
                let n = live ? Int((lv * 3).rounded(.up)) : 3
                for k in 0..<n { c.fillBox(CGRect(x: s * (0.15 + CGFloat(k) * 0.22), y: s * 0.36, width: s * 0.16, height: s * 0.28)) }
            case 5:   // yuvarlak
                c.setLineWidth(s * 0.09)
                if live {
                    c.saveGState(); c.setAlpha(0.25); c.strokeEllipse(in: CGRect(x: s * 0.08, y: s * 0.08, width: s * 0.84, height: s * 0.84)); c.restoreGState()
                    if lv > 0 {
                        c.setLineCap(.round)
                        c.addArc(center: CGPoint(x: s / 2, y: s / 2), radius: s * 0.42, startAngle: -.pi / 2, endAngle: -.pi / 2 + 2 * .pi * lv, clockwise: false); c.strokePath()
                    }
                } else { c.strokeEllipse(in: CGRect(x: s * 0.08, y: s * 0.08, width: s * 0.84, height: s * 0.84)) }
                bolt(s * 0.5, s * 0.5, s * 0.5)
            case 6:   // ince: Gece dağı ve Yükselti çizgileri kadranlarındaki pil
                let k = s * 0.96 / 34.6, x = s * 0.02, y = s / 2 - 7.5 * k
                c.setLineWidth(2 * k)
                c.strokePart(UIBezierPath(roundedRect: CGRect(x: x + k, y: y, width: 28.5 * k, height: 15 * k), cornerRadius: 4.5 * k))
                c.fillPart(UIBezierPath(roundedRect: CGRect(x: x + 32 * k, y: y + 4.5 * k, width: 2.6 * k, height: 6 * k), cornerRadius: 1.2 * k))
                let fw = 21.5 * k * (live ? lv : 0.8)
                if fw > 0 { c.fillPart(UIBezierPath(roundedRect: CGRect(x: x + 4.5 * k, y: y + 3.6 * k, width: max(fw, 3 * k), height: 7.8 * k), cornerRadius: min(2 * k, max(fw, 3 * k) / 2))) }
            default:
                shell(CGRect(x: s * 0.06, y: s * 0.26, width: s * 0.80, height: s * 0.48), CGRect(x: s * 0.86, y: s * 0.40, width: s * 0.11, height: s * 0.20))
                let fw = s * 0.66 * (live ? lv : 0.7)
                if fw > 0 { c.fillBox(CGRect(x: s * 0.16, y: s * 0.36, width: fw, height: s * 0.28)) }
            }
        }
        return b
    }

    // MARK: - yerleşim

    /// Rakam resminin en belirgin pikselinin rengini alır, o renkte rakam genişliğinde bir eksi çizer
    static func minusFor(_ digit: Bitmap, _ dw: Int, _ dh: Int) -> Bitmap {
        var r: CGFloat = 1, g: CGFloat = 1, b: CGFloat = 1
        if let data = digit.ctx.data {
            let px = data.bindMemory(to: UInt8.self, capacity: digit.w * digit.h * 4)
            var best = 0, bi = -1
            for i in 0..<(digit.w * digit.h) where Int(px[i * 4 + 3]) > best { best = Int(px[i * 4 + 3]); bi = i }
            if bi >= 0 && best > 0 {
                let a = CGFloat(best)
                b = CGFloat(px[bi * 4]) / a; g = CGFloat(px[bi * 4 + 1]) / a; r = CGFloat(px[bi * 4 + 2]) / a
            }
        }
        let w = max(1, dw), h = max(1, dh)
        let m = Bitmap(w, h)
        m.ctx.setFillColor(UIColor(red: min(1, r), green: min(1, g), blue: min(1, b), alpha: 1).cgColor)
        m.ctx.fillBox(CGRect(x: CGFloat(w) * 0.18, y: CGFloat(h) * 0.46, width: CGFloat(w) * 0.64, height: max(2, CGFloat(h) * 0.09)))
        return m
    }

    final class Item {
        let kind: Int
        var imgs: [Bitmap]
        var x: Int, y: Int
        let type: Int, align: Int
        var sample: Int
        var dw: Int, dh: Int
        var batIcon = false   // pil simgesinden çevrilmiş canlı gösterge (pil grubunda kalır)
        let pad2: Bool
        var minus: Bitmap? = nil   // sayı: eksi işareti (sıcaklık)
        var tag: String? = nil     // özel sabit öğeler (ör. "sayac") sürüklenebilsin
        var px = 0, py = 0   // ibre: resim içindeki dönme noktası (x, y = ekran merkezi)
        init(_ kind: Int, _ imgs: [Bitmap], _ x: Int, _ y: Int, type: Int = 0, align: Int = 0, dw: Int = 0, dh: Int = 0, sample: Int = 0, pad2: Bool = false) {
            self.kind = kind; self.imgs = imgs; self.x = x; self.y = y; self.type = type; self.align = align
            self.dw = dw; self.dh = dh; self.sample = sample; self.pad2 = pad2
        }
    }

    struct Layout {
        var bg: Bitmap
        var items: [Item] = []
        var wxTimeY: Int? = nil   // "Hava güncellendi" yazısının kadrana özel yeri
        var wxTimeSmall = false    // "Hava güncellendi" küçük, soluk bir satır olarak yazılsın
        var batSpot: (right: Int, y: Int)? = nil   // kadranda pil yoksa eklenecek pilin yeri
    }

    /// Saatin bağlantı durumu (KIE OS kadranından çıkarıldı): 0 = bağlı değil, 1 = bağlı
    static let typeLink = 181

    /// Bağlantı simgesi: gri (kopuk) ve beyaz (bağlı) iki resim
    static let linkStyles = ["Kapsül", "Bluetooth", "Telefon", "Zincir", "Nokta"]
    static let linkColors: [[CGFloat]] = [[77, 217, 102], [255, 255, 255], [60, 150, 255], [40, 220, 230], [255, 210, 40], [255, 140, 30], [255, 70, 80], [180, 110, 255]]
    static let linkColorNames = ["Yeşil", "Beyaz", "Mavi", "Turkuaz", "Sarı", "Turuncu", "Kırmızı", "Mor"]
    /// layout() sırasında kullanıcının seçtiği biçim ve renk
    static var linkStyle = 0, linkColor = 0
    static let batStyles = ["Klasik", "Dolu", "Dikey", "Şimşekli", "Bölmeli", "Yuvarlak", "İnce"]
    static var batStyle = 0, batColor: Int? = nil
    static let wxIconStyles = ["Renkli", "Tek renk", "Neon", "Daireli"]
    static let stepStyles = ["Ayak izi", "Oklar", "Daireli", "Yürüyüş"]
    static let heartStyles = ["Kalp", "Çizgi kalp", "Nabız çizgisi", "Kalp ve çizgi"]
    static var wxIconAfter = false
    static var wxIconStyle = 0, wxIconColor: Int? = nil, stepStyle = 0, stepColor: Int? = nil, heartStyle = 0, heartColor: Int? = nil

    static func pal(_ i: Int) -> UIColor { let k = linkColors[min(max(0, i), linkColors.count - 1)]; return UIColor(red: k[0] / 255, green: k[1] / 255, blue: k[2] / 255, alpha: 1) }

    /// Hava simgesine seçilen biçimi uygular
    static func styleWeatherIcon(_ b: Bitmap) -> Bitmap {
        let col = wxIconColor.map { pal($0) } ?? .white
        switch wxIconStyle {
        case 1: return b.tinted(col)
        case 2:
            let t = b.tinted(col), o = Bitmap(b.w, b.h)
            o.ctx.saveGState(); o.ctx.setShadow(offset: .zero, blur: CGFloat(b.w) * 0.18, color: col.cgColor)
            o.draw(t, 0, 0); o.draw(t, 0, 0); o.ctx.restoreGState()
            return o
        case 3:
            let o = Bitmap(b.w, b.h)
            o.ctx.setFillColor((wxIconColor.map { pal($0) } ?? UIColor(white: 1, alpha: 1)).withAlphaComponent(0.22).cgColor)
            o.ctx.fillDot(in: CGRect(x: 0, y: 0, width: b.w, height: b.h))
            let k = 0.78, sm = b.scaled(Int(Double(b.w) * k), Int(Double(b.h) * k))
            o.draw(sm, (b.w - sm.w) / 2, (b.h - sm.h) / 2)
            return o
        default: return b
        }
    }
    /// Son çizilen kadranın bütün öğe grupları (silinenler dahil): sil / geri yükle listesi için
    static var lastGroups: [(String, String)] = []
    /// Siyah ekran olmasın diye son çizimde kadrandan çıkarılan öğeler
    static var lastDropped: [String] = []
    static var linkScale = 1.5

    /// Bağlantı simgesi: [kopuk (gri), bağlı (seçilen renk)]
    static func linkIcons(_ h0: Int = 16) -> [Bitmap] {
        let h = Int(Double(h0) * linkScale)   // kullanıcının seçtiği boyut
        let cc = linkColors[min(linkColor, linkColors.count - 1)]
        let on = UIColor(red: cc[0] / 255, green: cc[1] / 255, blue: cc[2] / 255, alpha: 1)
        let off = PhoneLeft.red ? UIColor(red: 1, green: 0.27, blue: 0.23, alpha: 1) : UIColor(white: 0.5, alpha: 1)
        let fh = CGFloat(h)
        return [off, on].map { c in
            let connected = c !== off
            switch linkStyle {
            case 1: // Bluetooth işareti
                let w = Int(fh * 0.75) + 2
                let b = Bitmap(w, h + 2), x = b.ctx
                let cx = CGFloat(w) / 2, t: CGFloat = 1, bt = fh + 1, mx = cx + fh * 0.28, ml = cx - fh * 0.3
                x.setStrokeColor(c.cgColor); x.setLineWidth(max(1.6, fh * 0.12)); x.setLineCap(.round); x.setLineJoin(.round)
                x.move(to: CGPoint(x: ml, y: fh * 0.28)); x.addLine(to: CGPoint(x: mx, y: fh * 0.72)); x.addLine(to: CGPoint(x: cx, y: bt))
                x.addLine(to: CGPoint(x: cx, y: t)); x.addLine(to: CGPoint(x: mx, y: fh * 0.28)); x.addLine(to: CGPoint(x: ml, y: fh * 0.72)); x.strokePath()
                return b
            case 2: // telefon
                let w = Int(fh * 0.62) + 2
                let b = Bitmap(w, h), x = b.ctx
                let r = CGRect(x: 1.2, y: 1.2, width: CGFloat(w) - 2.4, height: fh - 2.4)
                x.setStrokeColor(c.cgColor); x.setLineWidth(2.2)
                x.strokePart(UIBezierPath(roundedRect: r, cornerRadius: fh * 0.14))
                if connected { x.setFillColor(c.withAlphaComponent(0.35).cgColor); x.fillPart(UIBezierPath(roundedRect: r.insetBy(dx: 1.5, dy: 1.5), cornerRadius: fh * 0.1)) }
                x.setFillColor(c.cgColor); x.fill(CGRect(x: CGFloat(w) * 0.35, y: fh - 5, width: CGFloat(w) * 0.3, height: 1.8))
                return b
            case 3: // zincir
                let w = h * 2
                let b = Bitmap(w, h), x = b.ctx
                x.setStrokeColor(c.cgColor); x.setLineWidth(max(2, fh * 0.14))
                let lw = CGFloat(w) * 0.56
                x.strokePart(UIBezierPath(roundedRect: CGRect(x: 1.5, y: fh * 0.22, width: lw, height: fh * 0.56), cornerRadius: fh * 0.28))
                if connected {
                    x.strokePart(UIBezierPath(roundedRect: CGRect(x: CGFloat(w) - lw - 1.5, y: fh * 0.22, width: lw, height: fh * 0.56), cornerRadius: fh * 0.28))
                } else {
                    x.strokePart(UIBezierPath(roundedRect: CGRect(x: CGFloat(w) - lw * 0.7 - 1.5, y: fh * 0.22, width: lw * 0.7, height: fh * 0.56), cornerRadius: fh * 0.28))
                }
                return b
            case 4: // nokta
                let b = Bitmap(h, h), x = b.ctx
                if connected { x.setFillColor(c.cgColor); x.fillDot(in: CGRect(x: 2, y: 2, width: fh - 4, height: fh - 4)) }
                else { x.setStrokeColor(c.cgColor); x.setLineWidth(2); x.strokeEllipse(in: CGRect(x: 2, y: 2, width: fh - 4, height: fh - 4)) }
                return b
            default: // kapsül
                let w = h * 5 / 2
                let b = Bitmap(w, h), x = b.ctx
                let r = CGRect(x: 1.5, y: 1.5, width: CGFloat(w) - 3, height: fh - 3)
                x.setStrokeColor(c.cgColor); x.setLineWidth(2.4)
                x.strokePart(UIBezierPath(roundedRect: r, cornerRadius: r.height / 2))
                if connected { x.setFillColor(c.withAlphaComponent(0.35).cgColor); x.fillPart(UIBezierPath(roundedRect: r.insetBy(dx: 1.2, dy: 1.2), cornerRadius: r.height / 2)) }
                x.setFillColor(c.cgColor); x.fill(CGRect(x: CGFloat(w) * 0.28, y: fh / 2 - 1.2, width: CGFloat(w) * 0.44, height: 2.4))
                return b
            }
        }
    }

    static func layout(_ s: Design, photo: UIImage?) -> Layout { let was = HideTimer.drawing; HideTimer.drawing = s.template; defer { HideTimer.drawing = was }; var L = FaceLook.with(s) { layoutAll(s, photo: photo) }; Festive.paint(&L, s); return L }
    private static func layoutAll(_ s: Design, photo: UIImage?) -> Layout {
        Gallery.photo = photo
        linkStyle = s.linkStyle ?? 0; linkColor = s.linkColor ?? 0; linkScale = 1.5
        batStyle = s.batStyle ?? 0; batColor = s.batColor
        wxIconStyle = s.wxIconStyle ?? 0; wxIconColor = s.wxIconColor; wxIconAfter = s.wxIconAfter ?? false
        stepStyle = s.stepStyle ?? 0; stepColor = s.stepColor; heartStyle = s.heartStyle ?? 0; heartColor = s.heartColor
        batteryIcons = [:]
        var dropped: [String] = []
        // öğe sürüklenmiş ya da silinmişse zemine çizili parçaları da onunla gider (BakedParts)
        let kept = BakedParts.record(!s.hidden.isEmpty || (s.clockOffsets ?? [:]).keys.contains { $0 == String(s.template) || $0.hasPrefix("\(s.template):") }) { baseLayout(s, photo: photo) }
        var L = kept.0
        let moved = BakedParts.lift(&L, s, kept.1)
        FaceLook.paint(&L)
        // Kendi kadranında iPhone yazısı seçiliyse semt, güncelleme saati gibi eklenen yazılar da onunla yazılır
        let phone = isPhone(s.font) && Gallery.name(s.template) == "Boş tuval"
        if phone { appleFonts = true }
        defer { if phone { appleFonts = false } }
        // pil açık ama kadranda pil yüzdesi yoksa: simge + sayı ekle (diğer eklerden önce, öncelikli)
        if open(s, "battery", s.battery) && !L.items.contains(where: { $0.kind == 6 && $0.type == DataType.battery }) {
            var sp = L.batSpot ?? (right: W / 2 + 40, y: H - 48)
            // bu iki analog kadranda rakamların üstüne binmesin: tarihin altı / ortanın altı
            if let y = [169: 362, 170: 290][s.template] { sp = (right: W / 2 + 50, y: y) }
            let firstBat = L.items.count
            let nd = digitSet(font(2, 26), .white, .white)
            let iz = 30
            let pc = textImage(font(2, 20), "%", .white)
            var room = true   // hiç boş yer yoksa pil başka yazının üstüne binmesin
            if s.offset("pil") == (0, 0) {
                let w = iz + 11 + pc.w + 3 * nd.w, r = CGRect(x: sp.right - 3 * nd.w - iz - 6, y: sp.y, width: w, height: nd.h), map = SpotMap(L, s)
                if !map.clear(r) {
                    if let p = map.find(w, nd.h, near: CGPoint(x: r.midX, y: r.midY)) { sp = (right: p.x + 3 * nd.w + iz + 6, y: p.y) } else { room = !map.hits(r) }
                }
            }
            let ic = icon(2, iz, ui(s)), ix = sp.right - 3 * nd.w - iz - 6, iy = sp.y + nd.h / 2 - iz / 2
            if !room { dropped.append("Pil") } else if (s.batOrder ?? 0) == 1 {
                // 85% [simge]: sayı sağa dayalı, ardından % ve simge (hane sayısı değişse de boşluk sola düşer, görünmez)
                let nr = ix + 3 * nd.w
                L.items.append(Item(6, nd.imgs, nr, sp.y, type: DataType.battery, align: Align.right, dw: nd.w, dh: nd.h, sample: 85))
                let px = nr + 2, py = sp.y + nd.h - pc.h - 3, icx = px + pc.w + 6
                if L.items.count + 2 <= 16 { L.items.append(Item(4, [pc], px, py)); L.items.append(Item(4, [ic], icx, iy)) }
                else { L.bg.draw(pc, px, py); L.bg.draw(ic, icx, iy) }
            } else {
                // [simge] %85: simge önde, % ardından, sayı sola dayalı
                let px = ix + iz + 6, py = sp.y + nd.h - pc.h - 3
                L.items.append(Item(6, nd.imgs, px + pc.w + 3, sp.y, type: DataType.battery, align: Align.left, dw: nd.w, dh: nd.h, sample: 85))
                if L.items.count + 2 <= 16 { L.items.append(Item(4, [ic], ix, iy)); L.items.append(Item(4, [pc], px, py)) }
                else { L.bg.draw(ic, ix, iy); L.bg.draw(pc, px, py) }
            }
            // simge, % ve sayı tek parça: birlikte sürüklenir, ayrı gruplara dağılmaz
            for it in L.items[firstBat...] { it.tag = "pil" }
        }
        // isteğe bağlı dijital saat: her kadrana (özellikle analoglara), sürüklenebilir, kendi boyutunda çizilir
        if s.digiOn == true && !Renderer.bare(s.template) && L.items.count + 3 <= 16 {
            let col = s.digiColor.map { pal($0) } ?? .white
            let k = s.size("dijital")
            let ck = Gallery.clk(s.digiFont ?? 2, Int(44 * k), W - 40, col, col)
            let w = 4 * ck.dw + ck.cw
            let x0 = W / 2 - w / 2, y0 = H - 70 - ck.dh / 2
            let before = L.items.count
            Templates.hhmm(&L, ck, x0, y0)
            for it in L.items[before...] { it.tag = "dijital" }
        } else if s.digiOn == true && !Renderer.bare(s.template) { dropped.append("Dijital saat") }
        if s.showWeather && !Renderer.bare(s.template) && !Gallery.hasWeather(L) && L.items.count + 3 <= 16 {
            Gallery.weatherChip(&L, right: W - 40, y: 18, size: 26)
        }
        if open(s, "link", s.showLink) && !L.items.contains(where: { $0.type == typeLink }) {
            let ic = linkIcons()
            // başka öğenin üstüne binecekse en yakın boş yere; hiç yer yoksa konmaz
            var at: (x: Int, y: Int)? = (56, 30)
            if s.offset("baglanti") == (0, 0) {
                let map = SpotMap(L, s), r = CGRect(x: 56, y: 30, width: ic[0].w, height: ic[0].h)
                if !map.clear(r) { at = map.find(ic[0].w, ic[0].h, near: CGPoint(x: r.midX, y: r.midY)) }
            }
            if let p = at { L.items.append(Item(5, ic, p.x, p.y, type: typeLink, sample: 1)) } else { dropped.append("Bağlantı simgesi") }
        }
        if s.showCounter && !Renderer.bare(s.template) {
            let f = font(2, 24)
            let img = textImage(f, s.counterText, ui(s))
            let it = Item(4, [img], W / 2 - img.w / 2, 14)
            it.tag = "sayac"
            L.items.append(it)
        }
        if open(s, "note", s.showNote), let t = s.noteText?.trimmingCharacters(in: .whitespaces), !t.isEmpty {
            let it = FaceNote.item(L, s, t)
            L.items.append(it)
        }
        if open(s, "fx", s.showFx) {
            let t = UserDefaults.standard.string(forKey: "fxText") ?? "Kurlar alınamadı"
            let img = textImage(font(2, 20), t, UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1))
            let it = Item(4, [img], W / 2 - img.w / 2, H - 96)
            it.tag = "doviz"
            L.items.append(it)
        }
        if open(s, "money", s.showMoney) {
            let lines = Money.faceLines()
            var y = H - (s.showFx ? 126 : 96) - max(0, lines.count - 1) * 26
            for (t, c) in lines {
                let img = textImage(font(2, 20), t, c)
                let it = Item(4, [img], W / 2 - img.w / 2, y)
                it.tag = "harcama"
                L.items.append(it)
                y += 26
            }
        }
        if s.showPrayer, !Renderer.bare(s.template) {
            let img = textImage(font(2, 22), Prayer.nextText(), UIColor(red: 0.55, green: 0.9, blue: 0.75, alpha: 1))
            let it = Item(4, [img], W / 2 - img.w / 2, 76)
            it.tag = "namaz"
            L.items.append(it)
        }
        if s.showShift, !Renderer.bare(s.template) {
            let img = textImage(font(2, 20), s.shiftText, UIColor(red: 0.75, green: 0.8, blue: 1, alpha: 1))
            let it = Item(4, [img], W / 2 - img.w / 2, H - 124)
            it.tag = "vardiya"
            L.items.append(it)
        }
        // kısa güncelleme saati: hava durumunun altında yalnız sayı ("↻ 20"). Uzun yazıdan bağımsız ayar
        _ = WxStamp.addShort(&L, s)
        if let fl = FaceLine.current(s), !Renderer.bare(s.template) {
            // cevapsız, yazı ya da araba: "Hava güncellendi" satırının yerine geçer, bitince hava yazısı geri gelir
            let wk = CGFloat(s.size("havasaat"))
            // en fazla hava yazısı kadar geniş olsun: o genişlik her kadranda sığıyor
            let maxW = advance(font(2, (L.wxTimeSmall ? 16 : 20) * wk), "Hava güncellendi 00:00")
            var fs = 20 * wk
            while fs > 11, advance(font(2, fs), fl.text) > maxW { fs -= 0.5 }
            let img = textImage(font(2, fs), fl.text, fl.color)
            let it = Item(4, [img], W / 2 - img.w / 2, (L.wxTimeY ?? (H - 122)) - (L.wxTimeSmall ? 2 : 0))
            it.tag = "havasaat"
            L.items.append(it)
        } else if s.showWxTime, s.wxStamp, UserDefaults.standard.object(forKey: "xAt") != nil, !Renderer.bare(s.template) {
            let wk = CGFloat(s.size("havasaat")), col = UIColor(white: 1, alpha: L.wxTimeSmall ? 0.55 : 0.75)
            var fs = (L.wxTimeSmall ? 16 : 20) * wk
            let maxW = advance(font(2, fs), "Hava güncellendi 00:00")
            while fs > 11, advance(font(2, fs), "Hava güncellendi 00:00") > maxW { fs -= 0.5 }
            let lab = textImage(font(2, fs), "Hava güncellendi", col)
            let ws = WxStamp.timeParts(font(2, fs), col, split: WxStamp.canSplit(L))
            let x0 = W / 2 - (lab.w + ws.w) / 2, y = L.wxTimeY ?? (H - 122)
            let at = UserDefaults.standard.object(forKey: "xAt") as? Date ?? Date()
            let a = Item(4, [lab], x0, y)
            a.tag = "havasaat"
            L.items.append(a)
            for p in ws.parts {
                let b = Item(5, p.imgs, x0 + lab.w + p.dx, y + (lab.h - ws.h) / 2, type: Weather.typeIcon, sample: WxStamp.slotAt(at, WxStamp.layoutStart))
                b.tag = "havasaat"
                L.items.append(b)
            }
        } else if s.showWxTime, !Renderer.bare(s.template) {
            let at = UserDefaults.standard.object(forKey: "xAt") as? Date
            let f = DateFormatter(); f.dateFormat = "HH:mm"
            let wk = CGFloat(s.size("havasaat"))   // kullanıcının seçtiği boyut: yazı bu büyüklükte çizilir (net kalsın)
            let img = textImage(font(2, (L.wxTimeSmall ? 16 : 20) * wk), at.map { "Hava güncellendi " + f.string(from: $0) } ?? "Hava güncellenmedi", UIColor(white: 1, alpha: L.wxTimeSmall ? 0.55 : 0.75))
            let it = Item(4, [img], W / 2 - img.w / 2, L.wxTimeY ?? (H - 122))
            it.tag = "havasaat"
            L.items.append(it)
        }
        // cevapsız sayısı canlı: yokken boş resim görünür
        LiveText.addMissed(&L, s)
        AppleMissed.add(&L, s)   // Apple tarzı kadranlar: boş bir yer bulunursa
        // telefon simgesi: saatin sağdaki alt tuşunun hizasında (dokunma yok, tuşun yerini gösterir)
        if open(s, "tel", s.showTel) {
            let b = Bitmap(38, 38)
            b.ctx.setFillColor(UIColor(red: 0.19, green: 0.82, blue: 0.35, alpha: 1).cgColor)
            b.ctx.fillDot(in: CGRect(x: 1, y: 1, width: 36, height: 36))
            Gallery.symAny(b, ["phone.fill"], 20, .white, cx: 19, cy: 19)
            let it = Item(4, [b], W - 50, 345)
            it.tag = "telsimge"
            L.items.append(it)
        }
        // konum (semt): her kadranda; zaten konum yazan kadranlarda iki kez yazılmaz
        if open(s, "loc", s.showLoc), bare(s.template) ? !FaceExtras.has("loc", L) : !Renderer.hasOwnCity(s.template) {
            let city = UserDefaults.standard.string(forKey: "xCity") ?? ""
            let cf = font(2, 20 * CGFloat(s.size("konum"))), cc = UIColor(red: 0.55, green: 0.8, blue: 1, alpha: 1)
            if let it = LiveText.cityItem(L, s, cf, cc) { L.items.append(it) } else {
            let img = textImage(cf, city.isEmpty ? "Konum bekleniyor" : "➤ " + city, cc)
            let spot = Renderer.freeSpot(L, img.w, img.h, prefY: s.showPrayer ? 104 : 80)
            let it = Item(4, [img], spot.0, spot.1)
            it.tag = "konum"
            L.items.append(it)
            }
        }
        // telefonun pili ve ilk yağış saati: boş bir satıra yerleşir
        if open(s, "telpil", s.showTelPil) {
            UIDevice.current.isBatteryMonitoringEnabled = true
            let lv = Int((UIDevice.current.batteryLevel * 100).rounded())
            let st = UIDevice.current.batteryState
            let t = lv < 0 ? "Telefon pili ?" : "Telefon %\(lv)" + (st == .charging || st == .full ? " şarjda" : "")
            let col = lv >= 0 && lv <= 20 && st != .charging ? UIColor(red: 1, green: 0.45, blue: 0.4, alpha: 1) : UIColor(red: 0.6, green: 0.95, blue: 0.65, alpha: 1)
            let img = textImage(font(2, 18 * CGFloat(s.size("telpil"))), t, col)
            let spot = Renderer.freeSpot(L, img.w, img.h, prefY: H - 70)
            let it = Item(4, [img], spot.0, spot.1)
            it.tag = "telpil"
            L.items.append(it)
        }
        if open(s, "rain", s.showRain) {
            let r = Renderer.rainText()
            let img = textImage(font(2, 18 * CGFloat(s.size("yagmur"))), r.0, r.1 ? UIColor(red: 0.55, green: 0.8, blue: 1, alpha: 1) : UIColor(white: 1, alpha: 0.55))
            let spot = Renderer.freeSpot(L, img.w, img.h, prefY: H - 100)
            let it = Item(4, [img], spot.0, spot.1)
            it.tag = "yagmur"
            L.items.append(it)
        }
        // kendi katmanların (yazı, şekil): ortada başlar, sürüklenir
        if let cv = s.cv, !Renderer.bare(s.template) {
            for l in cv.layers(on: s.template) {
                let img = Gallery.layerImage(l)
                let it = Item(4, [img], W / 2 - img.w / 2, H / 2 - img.h / 2)
                it.tag = "L\(l.id)"
                L.items.append(it)
            }
        }
        FaceExtras.add(&L, s, &dropped)
        // pil simgeleri canlı göstergeye: saatte pil seviyesine göre dolar (öğe sayısı değişmez)
        for (i, it) in L.items.enumerated() where it.kind == 4 {
            guard let meta = batteryIcons[ObjectIdentifier(it.imgs[0])] else { continue }
            let g = Item(5, batteryFrames(meta.0, meta.1), it.x, it.y, type: Templates.gaugeBattery, sample: 8)
            g.tag = it.tag; g.batIcon = true
            L.items[i] = g
        }
        batteryIcons = [:]
        BatteryRed.apply(L, s)   // hava kadranlarında pil azalınca halka kırmızı
        // silinen öğeler (kadran başına, geri yüklenebilir)
        lastGroups = groups(L).map { ($0.key, $0.name) } + (L.items.contains { $0.kind == 8 } ? [("ibre", "İbreler")] : [])
        let hid = s.hidden
        if !hid.isEmpty {
            var drop = Set<ObjectIdentifier>()
            for g in groups(L) where hid.contains(g.key) { for it in g.items { drop.insert(ObjectIdentifier(it)) } }
            if hid.contains("ibre") { for it in L.items where it.kind == 8 || (it.kind == 4 && it.x == W / 2 - 10 && it.y == H / 2 - 10 && it.imgs[0].w == 20) { drop.insert(ObjectIdentifier(it)) } }
            L.items.removeAll { drop.contains(ObjectIdentifier($0)) }
        }
        // eksi sıcaklık: eksi işareti olmayan her canlı sıcaklığa rakamların renginde "-" ekle (yoksa -1° saatte 1° görünür)
        // önizlemede örnek derece değil, bilinen son derece yazsın (saatte zaten canlı)
        if let now = UserDefaults.standard.object(forKey: "cTemp") as? Int {
            for it in L.items where it.kind == 6 && it.type == Weather.typeTemp { it.sample = now }
        }
        for it in L.items where it.kind == 6 && it.type == Weather.typeTemp && it.minus == nil && it.imgs.count >= 10 {
            it.minus = minusFor(it.imgs[8], it.dw, it.dh)
        }
        fitCold(L)
        if !Renderer.bare(s.template) { fixContrast(L, s) }
        // öğe renkleri
        if let tints = s.cv?.tints, !tints.isEmpty, !Renderer.bare(s.template) {   // birebir kadranlarda tasarım renkleri kalır
            for g in groups(L) {
                guard let t = tints[g.key] else { continue }
                let c = UIColor(rgb: t)
                for it in g.items where it.kind != 8 {
                    it.imgs = it.imgs.map { $0.tinted(c) }
                    if let mn = it.minus { it.minus = mn.tinted(c) }
                }
            }
        }
        // boyut: grubun ortasına göre büyüt/küçült
        for g in groups(L) where g.key != "saat" && g.key != "havasaat" && g.key != "dijital" && g.key != "kart" && !g.key.hasPrefix("sabit") && !Renderer.bare(s.template) {
            let k = s.size(g.key)
            guard abs(k - 1) > 0.01 else { continue }
            let cx = g.rect.midX, cy = g.rect.midY
            for it in g.items {
                it.imgs = it.imgs.map { $0.scaled(max(1, Int(Double($0.w) * k)), max(1, Int(Double($0.h) * k))) }
                if let mn = it.minus { it.minus = mn.scaled(max(1, Int(Double(mn.w) * k)), max(1, Int(Double(mn.h) * k))) }
                if it.kind == 6 { it.dw = max(1, Int(Double(it.dw) * k)); it.dh = max(1, Int(Double(it.dh) * k)) }
                it.x = Int(cx + (CGFloat(it.x) - cx) * CGFloat(k))
                it.y = Int(cy + (CGFloat(it.y) - cy) * CGFloat(k))
            }
        }
        // cevapsız ve alt yazı satırı en son yerleşir: sürüklenmiş saat, pil gibi öğelerin üstüne binmesin
        let all = groups(L)
        var went = Set<ObjectIdentifier>()
        shift(all.filter { $0.key != "cevapsiz" && $0.key != "havasaat" && $0.key != "telsimge" }, s, &went)
        shift(groups(L).filter { $0.key == "cevapsiz" || $0.key == "havasaat" || $0.key == "telsimge" }, s, &went)
        if Gallery.name(s.template) != HomeFace.name, Gallery.name(s.template) != CardFace.liveName, Gallery.name(s.template) != UltraFace.compass { unstack(L, "cevapsiz") }   // Ana ekranda rozet telefon simgesinin üstünde durur
        unstack(L, "havasaat")
        unstack(L, "telsimge")
        // hava kodu güncelleme saatini taşıyorsa hava simgesi ve hava yazısı canlı olamaz: şu anki hava çizilir
        if WxStamp.isStamped(L) {
            L.items = L.items.map { it in
                guard it.kind == 5, it.type == Weather.typeIcon, it.tag != "havasaat", it.tag != "havakisa" else { return it }
                let n = Item(4, [it.imgs[min(WxStamp.nowSlot, it.imgs.count - 1)]], it.x, it.y)
                n.tag = it.tag
                return n
            }
        }
        // güvenlik: saat 15'ten fazla öğede (ibreler hariç) siyah ekranda kalıyor. Fazlaysa önce
        // "Hava güncellendi" yazısını, sonra bağlantı simgesini çıkar
        // arka plana gömülen sabit resimler sayılmaz
        func cnt() -> Int { let b = Renderer.bakeSet(L); return L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count }
        // önce parçalı canlı yazıları tek öğeye indir, sonra semti sabit yap; yine sığmıyorsa canlı cevapsızdan vazgeç (eski yöntemle gelir)
        if cnt() > 15 { sink(&L) }
        if cnt() > 15 { LiveText.mergeMissed(&L) }
        if cnt() > 15 { WxStamp.mergeShort(&L) }
        if cnt() > 15, L.items.contains(where: { $0.tag == "cevapsiz" }) {
            let full = L.items
            if !LiveSky.has(L), let i = L.items.firstIndex(where: { $0.type == LiveText.typeCity && $0.kind == 6 }) {
                let k = L.items[i]
                let n = Item(4, [k.imgs[max(0, min(9, k.sample))]], k.x, k.y)
                n.tag = k.tag
                L.items[i] = n
            }
            if cnt() > 15 {
                L.items = full.filter { $0.tag != "cevapsiz" }
            }
        }
        for (g, n) in FaceExtras.removable where cnt() > 15 && L.items.contains(where: { $0.tag == g }) { L.items.removeAll { $0.tag == g }; dropped.append(n) }
        if cnt() > 15, L.items.contains(where: { $0.kind == 5 && $0.type == typeLink }) { L.items.removeAll { $0.kind == 5 && $0.type == typeLink }; dropped.append("Bağlantı simgesi") }
        if cnt() > 15, L.items.contains(where: { $0.tag == "havasaat" }) { L.items.removeAll { $0.tag == "havasaat" }; dropped.append("Hava güncellendi") }
        if cnt() > 15, L.items.contains(where: { $0.tag == "havakisa" }) { L.items.removeAll { $0.tag == "havakisa" }; dropped.append("Hava saati") }
        if !HideTimer.embed(&L, s) { dropped.append("Yüklemesiz sayaç") } else if HideTimer.wanted(s.template) { HideTimer.districts(L) }
        if HideTimer.wanted(s.template) { dropped += HideTimer.cut }
        FaceAlert.embed(&L, s)   // pil uyarısı kadranın içinde gizli bekler (yer varsa)
        lastDropped = dropped
        // ekranın kendisinden büyük öğe itmekle sığmaz (saat kadranı bırakıp hazır kadranına dönüyor): önce küçült
        lastShrunk = fitScreen(L)
        // güvenlik: ekran dışına taşan öğe saatte siyah ekrana yol açar, içeri it
        // önce gruplar bütün olarak (parçaları birbirinden ayrılmasın), sonra tek kalan öğeler
        func push(_ r: CGRect) -> (Int, Int) {
            let dx = r.minX < 0 ? -Int(floor(r.minX)) : (r.maxX > CGFloat(W) ? W - Int(ceil(r.maxX)) : 0)
            let dy = r.minY < 0 ? -Int(floor(r.minY)) : (r.maxY > CGFloat(H) ? H - Int(ceil(r.maxY)) : 0)
            return (dx, dy)
        }
        var done = Set<ObjectIdentifier>()
        for g in groups(L) {
            let d = push(g.rect)
            for it in g.items { done.insert(ObjectIdentifier(it)); it.x += d.0; it.y += d.1 }
        }
        for it in L.items where it.kind != 8 && !done.contains(ObjectIdentifier(it)) {
            let d = push(box(it)); it.x += d.0; it.y += d.1
        }
        BakedParts.drop(&L, s, moved)
        return L
    }

    /// Son çizimde ekrandan büyük olduğu için küçültülen öğeler (denetim için)
    static var lastShrunk: [String] = []

    /// Ekrandan geniş ya da yüksek öğeleri oranını bozmadan ekrana sığdırır
    private static func fitScreen(_ L: Layout) -> [String] {
        var out: [String] = []
        var cache: [ObjectIdentifier: [Bitmap]] = [:]   // aynı rakamları paylaşan öğeler paylaşmayı sürdürsün
        // kayan bulut şeridi bilerek ekranın soluna taşar (onlar basamağı görünmesin): küçültülmez
        for it in L.items where it.kind != 8 && it.tag != "bulut" {
            let b = box(it)
            let k = min(Double(W) / Double(max(1, b.width)), Double(H) / Double(max(1, b.height)))
            guard k < 1 else { continue }
            func small(_ m: Bitmap) -> Bitmap { m.scaled(max(1, Int(Double(m.w) * k)), max(1, Int(Double(m.h) * k))) }
            out.append("\(itemName(it)) \(Int(b.width))x\(Int(b.height))")
            let key = ObjectIdentifier(it.imgs[0])
            if let c = cache[key] { it.imgs = c } else {
                let old = it.imgs   // eski resimler anahtar olarak yaşasın
                it.imgs = old.map(small)
                cache[key] = it.imgs
                keepAlive.append(contentsOf: old)
            }
            if let mn = it.minus { it.minus = small(mn) }
            if it.kind == 6 { it.dw = max(1, Int(Double(it.dw) * k)); it.dh = max(1, Int(Double(it.dh) * k)) }
            it.y = Int(b.midY - b.height * CGFloat(k) / 2)
            it.x = it.align == Align.right ? W : (it.align == Align.center ? W / 2 : Int(b.midX - b.width * CGFloat(k) / 2))
        }
        keepAlive = []
        return out
    }
    private static var keepAlive: [Bitmap] = []

    struct Group { let key: String; let name: String; var rect: CGRect; var items: [Item] }

    /// Öğenin ekrandaki kutusu (ibreler hariç)
    static func box(_ it: Item) -> CGRect {
        switch it.kind {
        case 6:
            let n: Int = [DataType.steps: 5, DataType.kcal: 4, DataType.heart: 3, DataType.battery: 3, Weather.typeTemp: 2, LiveText.typeCity: 1][it.type] ?? 2
            let w = (it.tag == PicFace.wearTag ? 1 : n) * it.dw
            let x = it.align == Align.right ? it.x - w : (it.align == Align.center ? it.x - w / 2 : it.x)
            return CGRect(x: x, y: it.y, width: w, height: it.dh)
        default:
            return CGRect(x: it.x, y: it.y, width: it.imgs[0].w, height: it.imgs[0].h)
        }
    }

    /// Kullanıcının sürüklediği kadar kaydır (ekranın dışına taşmadan)
    private static func shift(_ gs: [Group], _ s: Design, _ went: inout Set<ObjectIdentifier>) {
        for g in gs {
            let o = s.offset(g.key)
            guard o.0 != 0 || o.1 != 0 else { continue }
            let r = g.rect
            let dx = max(-Int(r.minX), min(W - Int(r.maxX), o.0)), dy = max(-Int(r.minY), min(H - Int(r.maxY), o.1))
            for it in g.items where went.insert(ObjectIdentifier(it)).inserted { it.x += dx; it.y += dy }
        }
    }

    /// Cevapsız ya da alt yazı satırı başka bir öğenin (cevapsızda kadrandaki çizimin de) üstüne geliyorsa
    /// en yakın boş yere taşınır. Elle sürüklenmiş olsa da üst üste binmez.
    private static func unstack(_ L: Layout, _ tag: String) {
        let mine = L.items.filter { $0.tag == tag }, live = tag == "cevapsiz"
        guard !mine.isEmpty else { return }
        var r = CGRect.null
        for it in mine {
            var b = box(it)
            if live { b = CGRect(x: b.midX, y: b.minY, width: b.width / 2, height: b.height) }   // sol yarısı hep boş resim
            r = r.union(b)
        }
        let bmp = L.bg.copy()
        var boxes: [CGRect] = []
        for it in L.items where it.tag != tag && it.kind != 8 {
            let b = box(it)
            if it.kind == 4 || it.kind == 5 { bmp.draw(it.imgs[it.kind == 5 ? max(0, min(it.imgs.count - 1, it.sample)) : 0], CGFloat(it.x), CGFloat(it.y)) }
            if (it.kind == 6 && it.tag != LiveSky.tag && it.tag != AIFace.dualTag) || ((it.tag != nil || it.kind == 5) && b.width * b.height < 20000) { boxes.append(b.insetBy(dx: -2, dy: -2)) }
        }
        // keskin geçişler (yazı, çizgi, simge): 3 piksellik ızgara
        let px = bmp.pixels(), st = 3, gw = W / st, gh = H / st, sw = gw + 1
        var lum = [Int](repeating: 0, count: gw * gh), edge = [Int](repeating: 0, count: sw * (gh + 1))
        for y in 0..<gh { for x in 0..<gw {
            let v = px[y * st * W + x * st]
            let cr = Int((v >> 16) & 0xff), cg = Int((v >> 8) & 0xff), cb = Int(v & 0xff)
            lum[y * gw + x] = (cr * 30 + cg * 59 + cb * 11) / 100
        } }
        for y in 0..<gh { for x in 0..<gw {
            let i = y * gw + x, l = lum[i]
            let dx = x + 1 < gw ? abs(lum[i + 1] - l) : 0, dy = y + 1 < gh ? abs(lum[i + gw] - l) : 0
            let k = (y + 1) * sw + x + 1
            edge[k] = (max(dx, dy) > 28 ? 1 : 0) + edge[k - 1] + edge[k - sw] - edge[k - sw - 1]
        } }
        func busy(_ q: CGRect) -> Double {
            let x0 = max(0, Int(q.minX) / st), y0 = max(0, Int(q.minY) / st), x1 = min(gw, Int(q.maxX) / st + 1), y1 = min(gh, Int(q.maxY) / st + 1)
            guard x1 > x0, y1 > y0 else { return 1 }
            return Double(edge[y1 * sw + x1] - edge[y0 * sw + x1] - edge[y1 * sw + x0] + edge[y0 * sw + x0]) / Double((x1 - x0) * (y1 - y0))
        }
        guard boxes.contains(where: { $0.intersects(r) }) || ((live || tag == "telsimge") && busy(r) > 0.035) else { return }
        if L.items.contains(where: { $0.kind == 8 }) { boxes.append(CGRect(x: W / 2 - 24, y: H / 2 - 24, width: 48, height: 48)) }
        let w = Int(r.width), h = Int(r.height)
        var best: (Double, Int, Int)? = nil
        var y = 12
        while y + h <= H - 12 {
            // yuvarlak köşelere girmesin; canlı yazının solunda boş basamak için de yer kalsın
            let e = min(y, H - y - h), side = e < 80 ? 12 + (80 - e) * 3 / 4 : 10
            var x = live ? max(side, w) : side
            while x + w <= W - side {
                let q = CGRect(x: x, y: y, width: w, height: h)
                // yana kaymak, aşağı yukarı kaymaktan biraz daha pahalı: yazı olabildiğince ortada kalsın
                var c = Double(abs(q.midY - r.midY)) + 1.5 * Double(abs(q.midX - r.midX)) + busy(q) * 3000
                for b in boxes { let i = b.intersection(q); if !i.isNull { c += 600 + Double(i.width * i.height) } }
                if best == nil || c < best!.0 { best = (c, x, y) }
                x += 4
            }
            y += 4
        }
        guard let p = best else { return }
        let dx = p.1 - Int(r.minX), dy = p.2 - Int(r.minY)
        for it in mine { it.x += dx; it.y += dy }
    }

    /// Sürüklenebilir öğe grupları: saat, tarih, adım, nabız, pil, kalori, hava, bağlantı
    /// Kadranda bir yazının sığacağı en boş yer (ortalanmış): arka plan çizimleri ve öğelerle çakışmayan,
    /// istenen yüksekliğe en yakın satır. Canlı öğelerle (sayı, liste) çakışmadığı için arka plana gömülür, öğe sayısına girmez.
    static func freeSpot(_ L: Layout, _ w: Int, _ h: Int, prefY: Int) -> (Int, Int) {
        let b = L.bg.copy()
        for it in L.items where it.kind == 4 || it.kind == 5 {
            b.draw(it.imgs[it.kind == 5 ? max(0, min(it.imgs.count - 1, it.sample)) : 0], CGFloat(it.x), CGFloat(it.y))
        }
        let px = b.pixels()
        let live = L.items.filter { $0.kind == 5 || $0.kind == 6 }.map { box($0).insetBy(dx: -6, dy: -6) }
        let x0 = max(0, W / 2 - w / 2)
        var best: (Double, Int)? = nil
        var y = 22
        while y + h < H - 22 {
            let r = CGRect(x: x0 - 6, y: y - 4, width: w + 12, height: h + 8)
            if !live.contains(where: { $0.intersects(r) }) {
                var busy = 0, n = 0
                var yy = max(0, Int(r.minY))
                while yy < min(H, Int(r.maxY)) {
                    var xx = max(0, Int(r.minX))
                    while xx < min(W, Int(r.maxX)) {
                        let v = px[yy * W + xx]
                        let a = (v >> 24) & 0xff, m = max((v >> 16) & 0xff, (v >> 8) & 0xff, v & 0xff)
                        if a > 80 && m > 70 { busy += 1 }
                        n += 1; xx += 3
                    }
                    yy += 3
                }
                let score = Double(busy) / Double(max(1, n)) * 4000 + Double(abs(y - prefY))
                if best == nil || score < best!.0 { best = (score, y) }
            }
            y += 4
        }
        return (x0, best?.1 ?? prefY)
    }

    /// Önümüzdeki 12 saatte ilk yağış: ("15:00 yağmur", true) ya da ("Yağış beklenmiyor", false)
    static func rainText() -> (String, Bool) {
        let ud = UserDefaults.standard
        guard let codes = ud.array(forKey: "hCodes") as? [Int], !codes.isEmpty else { return ("Yağış bilgisi yok", false) }
        let cal = Calendar.current
        var base = cal.date(bySettingHour: ud.integer(forKey: "hStart"), minute: 0, second: 0, of: Date())!
        if base > Date().addingTimeInterval(3600) { base = cal.date(byAdding: .day, value: -1, to: base)! }
        for (i, w) in codes.enumerated() {
            let snow = (71...77).contains(w) || w == 85 || w == 86
            let rain = (51...67).contains(w) || (80...82).contains(w) || (95...99).contains(w)
            guard snow || rain else { continue }
            let when = base.addingTimeInterval(Double(i) * 3600)
            guard when.addingTimeInterval(3600) > Date() else { continue }
            let f = DateFormatter(); f.dateFormat = "HH:mm"
            let now = when <= Date()
            return ((now ? "Şu an " : f.string(from: when) + " ") + (snow ? "kar" : (95...99).contains(w) ? "sağanak" : "yağmur"), true)
        }
        return ("12 saat yağış yok", false)
    }

    /// Semt adını kendi tasarımında zaten yazan kadranlar
    /// Tasarımı birebir gösterilen kadranlar: ayarlardaki ek öğeler (konum, pil satırı, ikinci saat, hava saati, bağlantı…) eklenmez
    static func bare(_ t: Int) -> Bool { [97, 98, 99].contains(t) || Gallery.pureFaces.contains(Gallery.name(t) ?? "") }

    static func hasOwnCity(_ t: Int) -> Bool {
        let n = Gallery.name(t) ?? ""
        return n.hasPrefix("Harita") || ["Hava şeridi", "Etkinlik paneli", "İnfograf ajanda", "Hava paneli", "Modüler sade", "Mavi halka hava", "Halka sayaçları", "Turuncu pusula", "Meşhur yer", "Meşhur yer büyük", "Modüler kutular", "Hava odaklı", "Hava ve 3 halka"].contains(n) || Gallery.extra24Names.contains(n) || Gallery.extra35Names.contains(n) || Gallery.extra36Names.contains(n) || Gallery.extra37Names.contains(n) || Gallery.extra38Names.contains(n) || ["Kompakt modüler", "Modüler ikili yeni", "Saat odası", "Ufuk", "Modüler büyük saat", "Hava modüler", "Sade modüler", "Sabah kahvesi", "Hava dev simge", "Sıcak tonlu modüler", "Saat ve hava kartları", "Sakin gece", "Hava ve halkalar", "İnfograf gün özeti", "Çelik bilgi", "Gerçek hava", "Hareketli hava", "Modüler sade hava", "Gökyüzü hava", "Gökyüzü hava sabit", "Gökyüzü hava 2", "Gökyüzü hava 2 sabit", "Modüler tahmin", "Hava ekranı"].contains(n)
    }

    static func groups(_ L: Layout) -> [Group] {
        let map: [Int: (String, String)] = [
            DataType.hour: ("saat", "Saat"), DataType.minute: ("saat", "Saat"),
            DataType.weekday: ("tarih", "Tarih"), DataType.day: ("tarih", "Tarih"), DataType.month: ("tarih", "Tarih"),
            DataType.steps: ("adim", "Adım"), Templates.gaugeSteps: ("halka", "Halkalar"),
            DataType.heart: ("nabiz", "Nabız"), Templates.gaugeHeart: ("halka", "Halkalar"),
            DataType.battery: ("pil", "Pil"), Templates.gaugeBattery: ("halka", "Halkalar"),
            DataType.kcal: ("kalori", "Kalori"),
            Weather.typeTemp: ("hava", "Hava"), Weather.typeIcon: ("hava", "Hava"), Weather.typeUnit: ("hava", "Hava"),
            typeLink: ("baglanti", "Bağlantı")]
        let percents = L.items.filter { $0.kind == 6 && $0.type == DataType.battery && $0.tag == nil }.map { box($0) }
        var gs: [String: Group] = [:]
        var order: [String] = []
        for it in L.items where (it.kind == 5 || it.kind == 6) && it.tag == nil {
            guard var m = map[it.type] else { continue }
            if it.batIcon { m = ("pil", "Pil") }   // küçük pil simgesi: pil grubunda
            if it.type == Templates.gaugeBattery, it.imgs[0].w <= 44, it.imgs[0].h <= 24 {   // sayının yanındaki pil simgesi sayıyla birlikte taşınır
                let q = box(it)
                if percents.contains(where: { q.midY > $0.minY && q.midY < $0.maxY && q.insetBy(dx: -48, dy: 0).intersects($0) }) { m = ("pil", "Pil") }
            }
            let b = box(it)
            if gs[m.0] == nil { gs[m.0] = Group(key: m.0, name: m.1, rect: b, items: [it]); order.append(m.0) }
            else { gs[m.0]!.items.append(it); gs[m.0]!.rect = gs[m.0]!.rect.union(b) }
        }
        let tagNames = ["sayac": "Sayaç", "not": "Not", "doviz": "Döviz ve altın", "harcama": "Market ve fatura", "namaz": "Namaz vakti", "vardiya": "Vardiya", "havasaat": "Hava saati", "havakisa": "Hava saati (kısa)", "ektarih": "Tarih", "ekadim": "Adım", "eknabiz": "Nabız", "ekhava": "Hava", "ekyazi": "Hava yazısı", "konum": "Konum", "sabit_konum": "Konum", "cevapsiz": "Cevapsız", "telsimge": "Telefon simgesi", "telpil": "Telefon pili", "yagmur": "Yağmur saati", "halka": "Halkalar", "dijital": "Dijital saat", "pil": "Pil", "kart": "Adım kartı", "sabit_hava": "Hava", "sabit_halka": "Halkalar", "sabit_pil": "Pil halkası"]
        for it in L.items {
            guard let tg = it.tag, tg != FaceAlert.tag else { continue }
            if gs[tg] != nil { gs[tg]!.items.append(it); gs[tg]!.rect = gs[tg]!.rect.union(box(it)); continue }
            gs[tg] = Group(key: tg, name: tagNames[tg] ?? (tg.hasPrefix("L") ? "Katman" : tg), rect: box(it), items: [it]); order.append(tg)
        }
        // sabit parçalar (simge, %, iki nokta) en yakın gruba, aynı satırdaysa
        for it in L.items where it.kind == 4 && it.tag == nil {
            let b = box(it)
            if b.width > 140 || b.height > 140 { continue }
            var best: String?, bd = CGFloat.greatestFiniteMagnitude
            for k in order {
                let r = gs[k]!.rect
                guard b.midY >= r.minY - 8 && b.midY <= r.maxY + 8 else { continue }
                let d = b.maxX < r.minX ? r.minX - b.maxX : (b.minX > r.maxX ? b.minX - r.maxX : 0)
                if k == "saat" && d == 0 { best = k; break }   // iki nokta: hep saatle birlikte
                if d < 40 && d < bd { bd = d; best = k }
            }
            if let k = best { gs[k]!.items.append(it); gs[k]!.rect = gs[k]!.rect.union(b) }
        }
        return order.map { gs[$0]! }
    }

    private static func baseLayout(_ s: Design, photo: UIImage?) -> Layout {
        switch s.template {
        case 1: return Templates.modular(s, photo: photo)
        case 2: return Templates.giant(s, photo: photo)
        case 3: return Templates.rings(s, photo: photo)
        case 4: return Templates.minimal(s)
        case 5: return Analog.classic(s, photo: photo)
        case 6: return Analog.sport(s, photo: photo)
        case 7: return Analog.hybrid(s, photo: photo)
        case 8: return Templates.gradient(s)
        case 9: return Weather.layout(s, photo: photo)
        case 10: return Weather.sky(s, photo: photo)
        case 11: return Weather.superWx(s, photo: photo)
        case 12: return Weather.dial(s, photo: photo)
        case 13: return Weather.cloudsFace(s, photo: photo)
        case 14, 15, 16, 17: return Themes.layout(s, s.template - 14)
        case 100...999: return Gallery.layout(s, s.template - 100)
        case 99: return Weather.probe(s)
        case 97: return Weather.linkProbe(s)
        case 98: return Themes.aodTest(s)
        default: break
        }
        var L = Layout(bg: background(s, photo: photo))
        let acc = ui(s)
        let c = colors[min(s.color, colors.count - 1)]
        let light = UIColor(red: min(255, 150 + c[0] / 3) / 255, green: min(255, 150 + c[1] / 3) / 255, blue: min(255, 150 + c[2] / 3) / 255, alpha: 1)

        // saat rakamları
        var f = font(s.font, 100)
        var ts = 100 * CGFloat(s.size) * 0.92 / max(1, glyphHeight(f, "0"))
        for _ in 0..<6 {
            f = font(s.font, ts)
            var mw: CGFloat = 0
            for i in 0..<10 { mw = max(mw, advance(f, String(i))) }
            let dw = ceil(mw) + 4, cw = ceil(advance(f, ":")) + 10
            if 4 * dw + cw <= CGFloat(W - 16) { break }
            ts *= CGFloat(W - 16) / (4 * dw + cw)
        }
        f = font(s.font, ts)
        var top: UIColor = .white, bottom: UIColor = .white
        if s.fill == 0 { bottom = light } else if s.fill == 2 { top = acc; bottom = acc }
        let hd = digitSet(f, top, bottom)
        let md = s.fill == 3 ? digitSet(f, acc, acc) : hd
        let dw = hd.w, dh = hd.h
        let cw = Int(ceil(advance(f, ":"))) + 10
        let colon = Bitmap(cw, dh)
        let zh = glyphHeight(f, "0")
        drawText(colon, ":", f, (CGFloat(cw) - advance(f, ":")) / 2, (CGFloat(dh) + zh) / 2 - CGFloat(dh) * 0.04, .white)
        tint(colon, top, bottom)

        let info = s.steps || s.heart || s.battery
        let dateH = 44, infoH = 76, gap = 14
        var cy = 0, dateY = 0, infoY = 0
        switch s.position {
        case 0: cy = 40; dateY = cy + dh + gap; infoY = H - infoH - 34
        case 1: cy = (H - dh) / 2; dateY = cy - dateH - gap; infoY = cy + dh + gap + 6
        default: cy = H - dh - 44; dateY = cy - dateH - gap; infoY = 40
        }
        let x0 = (W - (4 * dw + cw)) / 2
        let cal = Calendar(identifier: .gregorian)
        let now = Date()
        let hour = cal.component(.hour, from: now), minute = cal.component(.minute, from: now)
        L.items.append(Item(6, hd.imgs, x0, cy, type: DataType.hour, dw: dw, dh: dh, sample: hour, pad2: true))
        L.items.append(Item(4, [colon], x0 + 2 * dw, cy))
        L.items.append(Item(6, md.imgs, x0 + 2 * dw + cw, cy, type: DataType.minute, dw: dw, dh: dh, sample: minute, pad2: true))

        let small = s.font == 3 ? 2 : s.font   // ince yazı küçükte okunmasın diye yarı kalın
        if s.date {
            let wf = font(small, 30)
            let dayW = wordSet(wf, days, acc)
            let monW = wordSet(wf, months, .white)
            let dd = digitSet(font(small, 34), .white, .white)
            let cx = W / 2
            let y = dateY + (dateH - dd.h) / 2, wy = dateY + (dateH - dayW.h) / 2
            let dow = (cal.component(.weekday, from: now) + 5) % 7   // Pazartesi = 0
            L.items.append(Item(5, dayW.imgs, cx - dd.w - 10 - dayW.w, wy, type: DataType.weekday, sample: dow))
            L.items.append(Item(6, dd.imgs, cx, y, type: DataType.day, align: Align.center, dw: dd.w, dh: dd.h, sample: cal.component(.day, from: now)))
            L.items.append(Item(5, monW.imgs, cx + dd.w + 10, wy, type: DataType.month, sample: cal.component(.month, from: now) - 1))
        }
        if info {
            var which: [Int] = []
            if s.steps { which.append(0) }
            if s.heart { which.append(1) }
            if s.battery { which.append(2) }
            let n = which.count, col = (W - 40) / n
            let nf = font(small, 30)
            let nd = digitSet(nf, .white, .white)
            let pct = textImage(font(small, 26), "%", .white)
            for (i, t) in which.enumerated() {
                let cx = 20 + col * i + col / 2
                L.items.append(Item(4, [icon(t, 30, acc)], cx - 15, infoY))
                let ny = infoY + 38
                switch t {
                case 0: L.items.append(Item(6, nd.imgs, cx, ny, type: DataType.steps, align: Align.center, dw: nd.w, dh: nd.h, sample: 6240))
                case 1: L.items.append(Item(6, nd.imgs, cx, ny, type: DataType.heart, align: Align.center, dw: nd.w, dh: nd.h, sample: 72))
                default:
                    let right = cx + pct.w / 2 - 2
                    L.items.append(Item(6, nd.imgs, right, ny, type: DataType.battery, align: Align.right, dw: nd.w, dh: nd.h, sample: 85))
                    L.items.append(Item(4, [pct], right + 2, ny + nd.h - pct.h - 4))
                }
            }
        }
        return L
    }

    static func compose(_ L: Layout) -> Bitmap {
        let b = L.bg.copy()
        for it in L.items {
            switch it.kind {
            case 8:
                b.ctx.saveGState()
                b.ctx.translateBy(x: CGFloat(it.x), y: CGFloat(it.y))
                b.ctx.rotate(by: CGFloat(it.sample) * .pi / 180)
                b.draw(it.imgs[0], CGFloat(-it.px), CGFloat(-it.py))
                b.ctx.restoreGState()
            case 4: b.draw(it.imgs[0], CGFloat(it.x), CGFloat(it.y))
            case 5: b.draw(it.imgs[max(0, min(it.imgs.count - 1, it.sample))], CGFloat(it.x), CGFloat(it.y))
            default:
                let v = it.pad2 || it.type == DataType.day ? String(format: "%02d", it.sample) : String(abs(it.sample))
                let mw = (it.sample < 0 && it.minus != nil) ? it.minus!.w : 0
                let w = v.count * it.dw + mw
                var x = it.align == Align.center ? it.x - w / 2 : (it.align == Align.right ? it.x - w : it.x)
                if mw > 0 { b.draw(it.minus!, CGFloat(x), CGFloat(it.y)); x += mw }
                for (i, ch) in v.enumerated() {
                    let d = Int(String(ch)) ?? 0
                    b.draw(it.imgs[d], CGFloat(x + i * it.dw), CGFloat(it.y))
                }
            }
        }
        return b
    }

    /// Saat yaklaşık 350 KB'ı geçen kadranlarda siyah ekranda kalıyor. Dosya bu sınırı aşarsa büyük
    /// listeleri (halkalar, büyük göstergeler) merkezlerinden hafifçe küçültüp yeniden dener.
    /// Öğenin ekrandaki yaklaşık alanı (sabit resimlerin arka plana gömülüp gömülemeyeceğine bakmak için)
    static func itemRect(_ it: Item) -> CGRect {
        switch it.kind {
        case 8:
            let r = CGFloat(max(it.imgs[0].w, it.imgs[0].h))
            return CGRect(x: CGFloat(it.x) - r, y: CGFloat(it.y) - r, width: r * 2, height: r * 2)
        case 6:
            let w = CGFloat(max(1, it.dw) * 6), h = CGFloat(max(1, it.dh))
            let x0: CGFloat = it.align == Align.right ? CGFloat(it.x) - w : (it.align == Align.center ? CGFloat(it.x) - w / 2 : CGFloat(it.x))
            return CGRect(x: x0, y: CGFloat(it.y) - h, width: w, height: h * 3)
        default:
            return CGRect(x: it.x, y: it.y, width: it.imgs[0].w, height: it.imgs[0].h)
        }
    }

    /// Sabit resimler (yazılar, "Hava güncellendi", ° gibi) saatte hiç değişmez: altlarında canlı bir öğe
    /// yoksa arka plana gömülür. Böylece ne öğe sayısına (15) ne resim sayısına (120) eklenir.
    static func bakeSet(_ L: Layout) -> Set<ObjectIdentifier> {
        var out = Set<ObjectIdentifier>()
        var above: [CGRect] = []
        var handRects = Set<Int>()
        var tags: [String?] = []
        for it in L.items {
            let r = itemRect(it)
            if it.kind == 4 && !above.contains(where: { $0.intersects(r) }) { out.insert(ObjectIdentifier(it)); continue }
            // konum yazısı ibrelerin altında kalabilir: ibreler engel sayılmaz, arka plana gömülür (öğe sayısına girmez)
            if it.kind == 4, it.tag == "konum", !above.enumerated().contains(where: { i, a in !handRects.contains(i) && a.intersects(r) }) { out.insert(ObjectIdentifier(it)); continue }
            // sonradan eklenen saatin iki noktası, pilin % işareti ve derecenin ° işareti yalnız kendi rakamlarının geniş kutusuna değer: zemine çizilir, öğe yemez
            if it.kind == 4, let g = it.tag, ["dijital", "pil", "ekhava"].contains(g), !above.enumerated().contains(where: { i, a in !handRects.contains(i) && tags[i] != g && a.intersects(r) }) { out.insert(ObjectIdentifier(it)); continue }
            if it.kind == 8 { handRects.insert(above.count) }
            above.append(r); tags.append(it.tag)
        }
        return out
    }

    /// Satırda yan yana duran, en çok t kadar farklı renkleri ortalarında birleştirir. Keskin kenarlar (yazı, çizgi) bozulmaz,
    /// yumuşak geçişte fark saatin kendi renk adımından küçüktür; aynı renkli uzun parçalar çok iyi sıkışır.
    /// holdRuns gibi, ama tam siyah hep siyah kalır ve renkler saatin 16 bitlik renklerine oturur: koyu gökyüzünde yatay çizgi çıkmaz
    static func holdDark(_ f: FaceImage, _ t: Int) -> FaceImage {
        var a = f.argb
        for y in 0..<f.h {
            let row = y * f.w, lim = y % 4 < 2 ? t : t * 2 / 3
            var s = 0
            while s < f.w {
                if a[row + s] & 0xffffff == 0 { s += 1; continue }
                var lo = [255, 255, 255], hi = [0, 0, 0], e = s
                while e < f.w {
                    let v = a[row + e]
                    if v & 0xffffff == 0 { break }
                    let c = [Int((v >> 16) & 0xff), Int((v >> 8) & 0xff), Int(v & 0xff)]
                    let l = [min(lo[0], c[0]), min(lo[1], c[1]), min(lo[2], c[2])], h = [max(hi[0], c[0]), max(hi[1], c[1]), max(hi[2], c[2])]
                    if max(h[0] - l[0], max(h[1] - l[1], h[2] - l[2])) > lim { break }
                    lo = l; hi = h; e += 1
                }
                let r = UInt32((lo[0] + hi[0]) / 2) & 0xf8, g = UInt32((lo[1] + hi[1]) / 2) & 0xfc, b = UInt32((lo[2] + hi[2]) / 2) & 0xf8
                for x in s..<e { a[row + x] = (a[row + x] & 0xff000000) | (r << 16) | (g << 8) | b }
                s = max(e, s + 1)
            }
        }
        var o = FaceImage(w: f.w, h: f.h, argb: a, alpha: f.alpha)
        o.dither = 0
        return o
    }
    static func blackened(_ f: FaceImage, _ under: UInt32) -> FaceImage {
        let a = f.argb.map { p -> UInt32 in max((p >> 16) & 0xff, max((p >> 8) & 0xff, p & 0xff)) < under ? p & 0xff000000 : p }
        var o = FaceImage(w: f.w, h: f.h, argb: a, alpha: f.alpha)
        o.dither = 0
        return o
    }
    static func holdRuns(_ f: FaceImage, _ t: Int) -> FaceImage {
        var a = f.argb
        for y in 0..<f.h {
            let row = y * f.w
            // satırlar sırayla iki yönden ve farklı adımla işlenir: sınırlar alt alta gelip dikey çizgi yapmaz
            let back = y % 2 == 1
            func at(_ x: Int) -> Int { row + (back ? f.w - 1 - x : x) }
            var lim = y % 4 < 2 ? t : t / 2
            var start = 0
            var lo = (256, 256, 256), hi = (-1, -1, -1)
            func close(_ end: Int) {
                guard end > start else { return }
                let r = UInt32((lo.0 + hi.0) / 2), g = UInt32((lo.1 + hi.1) / 2), b = UInt32((lo.2 + hi.2) / 2)
                let v = (r << 16) | (g << 8) | b
                for x in start..<end { let i = at(x); a[i] = (a[i] & 0xFF000000) | v }
            }
            for x in 0..<f.w {
                let p = f.argb[at(x)]
                let c = (Int((p >> 16) & 0xff), Int((p >> 8) & 0xff), Int(p & 0xff))
                let l = (min(lo.0, c.0), min(lo.1, c.1), min(lo.2, c.2))
                let h = (max(hi.0, c.0), max(hi.1, c.1), max(hi.2, c.2))
                if h.0 - l.0 <= lim && h.1 - l.1 <= lim && h.2 - l.2 <= lim { lo = l; hi = h; continue }
                close(x)
                start = x; lo = c; hi = c; lim = t
            }
            close(f.w)
        }
        var o = FaceImage(w: f.w, h: f.h, argb: a, alpha: f.alpha)
        o.dither = 0
        return o
    }

    /// Arka planın renklerini biraz azaltır: dosya küçülür, gözle fark edilmez
    static func posterize(_ f: FaceImage) -> FaceImage {
        let a = f.argb.map { p -> UInt32 in
            let hi = p & 0xF0F0F0F0
            return (p & 0xFF000000) | (hi & 0x00F0F0F0) | ((hi >> 4) & 0x000F0F0F)
        }
        var o = FaceImage(w: f.w, h: f.h, argb: a, alpha: f.alpha)
        o.dither = 0
        return o
    }

    /// Öğe resimlerinde (rakam gölgesi, parıltı) alfa ve renkleri 16 kademeye indirir: yumuşak gölgeler
    /// aynı değerli komşular oluşturur, RLE çok küçülür; gözle fark edilmez.
    static func quantItem(_ f: FaceImage) -> FaceImage {
        let a = f.argb.map { p -> UInt32 in
            let hi = p & 0xF0F0F0F0
            return hi | ((hi >> 4) & 0x0F0F0F0F)
        }
        var o = FaceImage(w: f.w, h: f.h, argb: a, alpha: f.alpha)
        o.dither = 0
        return o
    }

    static let sizeLimit = 355_000
    static var lastSqueeze = ""   // son kadranda uygulanan küçültme (günlükte yazar)
    static let hardLimit = 370_000
    static let imageLimit = 110   // saat ~120 resimde siyah ekranda kalıyor; güvenli pay
    static var lastShrink = 1.0
    /// Son kadranda fotoğrafın kaç adım sadeleştirildiği (0: hiç)
    static var lastPhotoReduced = 0
    /// Son kadranda arka plan resminin (fotoğrafın) tuttuğu bayt
    static var lastBgBytes = 0
    /// Son kadranda en çok yer tutan parçalar ("Saat rakamları 80 KB, …")
    static var lastBreakdown = ""

    static func buildFile(_ s: Design, photo: UIImage?, kind: Int = 1) -> Data {
        HideTimer.slim = 0
        var L = layout(s, photo: photo)
        var data = build(L, s, kind: kind)
        // yer darsa önce önceden konan semt adlarını azalt (her biri birkaç KB): arka plan güzel kalsın
        if data.count > sizeLimit, let c = LiveText.building, c.count > 5 {
            LiveText.building = Array(c.prefix(5))
            L = layout(s, photo: photo)
            data = build(L, s, kind: kind)
        }
        // büyükse önce arka planın renklerini azalt (halkalar küçülmesin); ancak hâlâ çok büyükse küçült
        var poster = false
        // önce yalnız nokta karıştırmayı (dither) kapat: dosya küçülür, renk geçişi yumuşak kalır; yetmezse renkleri azalt
        // sonra yan yana çok yakın renkleri birleştir (holdRuns): geçiş yumuşak kalır, dosya yarıya iner. Basamaklı görünen renk azaltma en son çare.
        var soft = 0
        for t in [1, 5, 6, 8, 10, 13] where data.count > sizeLimit { soft = t; data = build(L, s, kind: kind, soft: t) }
        // basamaklı görünen renk azaltma yalnız dosya saate hiç sığmayacaksa (sizeLimit değil hardLimit)
        // yüklemesiz sayaçlı kadranda renk azaltılmaz (koyu yerler çizgileniyordu): önce kartlar küçülür ve arka plan sadeleşir, adlar ve uyarılar en son azalır
        // Gece dağı'nda resim sayısı sınırı aşılınca kadranın kendi yazıları (hava saati) değil, uyarılar azalsın
        let ring = Gallery.name(s.template) == "Gece dağı"
        var linkGone = false
        // önce görünmeyen farklar (gösterge kareleri) ve bağlantı simgesi: uyarılar ve arabanın oku boş yere azalmasın
        func thin(_ soft: Int) {
            guard ring, HideTimer.wanted(s.template), FaceBuilder.lastImageCount > imageLimit else { return }
            for it in L.items where it.kind == 5 && [Templates.gaugeSteps, Templates.gaugeBattery, Templates.gaugeHeart].contains(it.type) && it.imgs.count == 11 {
                let src = it.imgs
                it.imgs = (0...10).map { src[min(10, ($0 + 1) / 2 * 2)] }
            }
            data = build(L, s, kind: kind, soft: soft)
            guard FaceBuilder.lastImageCount > imageLimit, L.items.contains(where: { $0.kind == 5 && $0.type == typeLink }) else { return }
            L.items.removeAll { $0.kind == 5 && $0.type == typeLink }; linkGone = true
            data = build(L, s, kind: kind, soft: soft)
        }
        thin(soft)
        // resim sayısı için 5'ten öteye gidilmez: 6'da arabanın oku çıkıyor
        for k in 1...8 where (data.count > hardLimit || ring && k < 6 && FaceBuilder.lastImageCount > imageLimit) && HideTimer.wanted(s.template) {
            HideTimer.slim = k; linkGone = false
            L = layout(s, photo: photo)
            data = build(L, s, kind: kind, soft: 13)
            thin(13)
        }
        if data.count > hardLimit { poster = true; data = build(L, s, kind: kind, poster: true) }
        lastSqueeze = poster ? "renk azaltıldı" : HideTimer.slim > 2 ? "sayaç adları/uyarılar azaltıldı \(HideTimer.slim)" : HideTimer.slim > 0 ? "uyarı kartları küçültüldü" : soft > 0 ? "yumuşak küçültme \(soft)" : ""
        var total = 1.0
        var tries = 0
        while data.count > hardLimit && tries < 6 {
            tries += 1
            let f = 0.85
            var shrunk = false
            var cache: [ObjectIdentifier: [Bitmap]] = [:]
            for it in L.items where it.kind == 5 && it.imgs[0].w * it.imgs[0].h >= 3600 && it.imgs[0].w >= 40 && !(it.tag ?? "").hasPrefix("sabit") {
                let w0 = it.imgs[0].w, h0 = it.imgs[0].h
                let nw = max(8, Int(Double(w0) * f)), nh = max(8, Int(Double(h0) * f))
                let key = ObjectIdentifier(it.imgs[0])
                let imgs = cache[key] ?? it.imgs.map { $0.scaled(nw, nh) }
                cache[key] = imgs
                it.x += (w0 - nw) / 2; it.y += (h0 - nh) / 2
                it.imgs = imgs
                shrunk = true
            }
            if !shrunk { break }
            total *= f
            data = build(L, s, kind: kind, poster: poster, soft: soft)
        }
        lastShrink = total
        // saat ~120'den fazla resimli kadranda siyah ekranda kalıyor: güvenli sınırın (imageLimit) altına inene kadar
        // sırayla küçült: önce görünmez farklar (gösterge kareleri), sonra önemsizden önemliye öğeler
        var removed: [String] = linkGone ? ["Bağlantı simgesi"] : []
        var L2 = L
        // 1) göstergeler (halka, çubuk, pil simgesi): 11 kare yerine 6 farklı kare, aradakiler tekrar (tekrarlar bir kez yazılır)
        if FaceBuilder.lastImageCount > imageLimit {
            let gauges: Set<Int> = [Templates.gaugeSteps, Templates.gaugeBattery, Templates.gaugeHeart]
            var changed = false
            for it in L2.items where it.kind == 5 && gauges.contains(it.type) && it.imgs.count == 11 {
                let src = it.imgs
                it.imgs = (0...10).map { src[min(10, ($0 + 1) / 2 * 2)] }
                changed = true
            }
            if changed { data = build(L2, s, kind: kind, poster: poster, soft: soft) }
        }
        // 2) hâlâ fazlaysa öğeleri önemsizden başlayarak çıkar
        let order: [(String, (Item) -> Bool)] = [
            ("Bağlantı simgesi", { $0.kind == 5 && $0.type == typeLink }),
            ("Dijital saat", { $0.tag == "dijital" }),
            ("Hava güncellendi", { $0.tag == "havasaat" }),
            ("Cevapsız yazısı", { $0.tag == "cevapsiz" }),   // gün adı ve kalori gibi kadranın kendi öğeleri kalsın
            ("Kalori", { $0.type == DataType.kcal }),
            ("Hava durumu yazısı", { $0.kind == 5 && $0.type == Weather.typeIcon && $0.imgs[0].w > $0.imgs[0].h * 2 }),
            ("Gün adı", { $0.kind == 5 && $0.type == DataType.weekday }),
            ("Ay adı", { $0.kind == 5 && $0.type == DataType.month }),
            ("Adım", { $0.type == DataType.steps }),
            ("Hava simgesi", { $0.kind == 5 && $0.type == Weather.typeIcon }),
        ]
        for (name, match) in order where FaceBuilder.lastImageCount > imageLimit {
            guard L2.items.contains(where: match) else { continue }
            L2.items.removeAll(where: match)
            removed.append(name)
            data = build(L2, s, kind: kind, poster: poster, soft: soft)
        }
        // fotoğraflı arka plan hâlâ büyükse (saat ~370 KB üstünü reddediyor) fotoğrafı adım adım yumuşat.
        // Renkler 4 bitte kalır (doğal görünür); 3 ve 2 bit sarı-pembe bozukluk yapıyordu.
        var reducedStep = 0
        // Daha fazlası fotoğrafı tanınmaz yapıyor (bloklu yeşil-turuncu leke); sığmazsa gönderim açık bir uyarıyla durur.
        // önce öğelerin gölgelerini sadeleştir (görünmez), sonra gerekirse fotoğrafı hafifçe yumuşat
        let steps: [(Int, Int, Int)?] = [nil, (2, 1, 4), (3, 1, 4), (4, 2, 4), (6, 2, 4), (8, 2, 4)]
        for r in steps where data.count > hardLimit {
            if r != nil { reducedStep += 1 }
            data = build(L2, s, kind: kind, poster: poster, soft: soft, reduce: r, qItems: true)
        }
        lastPhotoReduced = reducedStep
        // kadrana sonradan eklenenler dosyayı saatin sınırından büyük yaptıysa sondan çıkarılır
        for (g, n) in FaceExtras.removable where data.count > hardLimit && L2.items.contains(where: { $0.tag == g }) {
            L2.items.removeAll { $0.tag == g }
            removed.append(n)
            data = build(L2, s, kind: kind, poster: poster, soft: soft, reduce: reducedStep > 0 ? steps[min(reducedStep, steps.count - 1)] : nil, qItems: true)
        }
        lastDropped += removed
        // telefon uzaktayken çıkan kırmızı kutu: sığmazsa kadran kutusuz gider
        if LostCard.on {
            let r = reducedStep > 0 ? steps[min(reducedStep, steps.count - 1)] : nil
            var ok = false
            if let M = LostCard.add(L2) {
                let d = build(M, s, kind: kind, poster: poster, soft: soft, reduce: r, qItems: reducedStep > 0)
                ok = d.count <= hardLimit && FaceBuilder.lastImageCount <= imageLimit
                if ok { data = d } else { data = build(L2, s, kind: kind, poster: poster, soft: soft, reduce: r, qItems: reducedStep > 0 || data.count > hardLimit) }
            }
            LostCard.fits = ok
        }
        return data
    }

    static func build(_ L: Layout, _ s: Design, kind: Int, poster: Bool = false, soft: Int = 0, reduce: (Int, Int, Int)? = nil, qItems: Bool = false) -> Data {
        let fb = FaceBuilder()
        fb.faceNumber = 901
        fb.kind = kind
        // önizleme (saatin kadran listesindeki küçük resim) fotoğrafı da taşır: büyük kadranda yumuşatılıp renkleri azaltılır
        let pvB = compose(L).scaled(FaceBuilder.PW, FaceBuilder.PH)
        var pv = (qItems ? pvB.reduced(blurX: 3, blurY: 2, bits: 4) : pvB).faceImage(alpha: false)
        pv.dither = 0
        if soft > 0 || poster { pv = holdRuns(pv, 12) }   // saatin kadran listesindeki küçük resim
        if LiveSky.has(L) { pv = holdRuns(pv, 24) }   // yer gökyüzüne kalsın
        fb.setPreview(pv)
        var sizes: [String: Int] = ["Önizleme": FaceBuilder.encode(pv).count]
        let baked = bakeSet(L), liveSky = LiveSky.has(L)
        // yazılar arka plana sonradan gömülür, böylece küçültmede bulanıklaşmaz
        let bgB = reduce.map { L.bg.reduced(blurX: $0.0, blurY: $0.1, bits: $0.2) } ?? L.bg.copy()
        for it in L.items where baked.contains(ObjectIdentifier(it)) { bgB.draw(it.imgs[0], CGFloat(it.x), CGFloat(it.y)) }
        var bgImg = bgB.faceImage(alpha: false)
        if ["Harita", "Galata gecesi", "Fiorino", "Meşhur yer", "Meşhur yer büyük"].contains(Gallery.name(s.template) ?? "") { bgImg.dither = 0 }
        if soft > 0 { bgImg.dither = 0 }
        // Gece dağı'nın koyu yerleri saatte yatay çizgi oluyordu (29.12.2026): siyaha yakın her nokta tam siyah, renk karıştırma yok
        if Gallery.name(s.template) == "Gece dağı" { bgImg = blackened(bgImg, 12) }
        if soft > 1 && !poster && reduce == nil { bgImg = holdRuns(bgImg, soft) }
        if poster && reduce == nil { bgImg = posterize(bgImg) }
        if reduce != nil { bgImg.dither = 0 }
        lastBgBytes = FaceBuilder.encode(bgImg).count
        let bgId = fb.addImage(bgImg)
        fb.addStatic(bgId, 0, 0)
        // anahtar bütün resimlerdir: yalnız ilk resme bakınca, ilk resmi ortak olan öğeler (gizli uyarının boş parçaları) aynı sanılıyordu
        var done: [[ObjectIdentifier]: [Int]] = [:]
        for it in L.items where !baked.contains(ObjectIdentifier(it)) {
            let key = it.imgs.map { ObjectIdentifier($0) }
            var ids = done[key]
            if ids == nil {
                ids = it.imgs.map { bm -> Int in
                    // Gökyüzü hava 4 parçaları hazır renklerle gelir, dokunulmaz. Saydamlıklı biçim şart: saat 16 bitlik canlı resmi göstermedi
                    let skyTile = it.tag == LiveSky.tag || it.tag == AIFace.dualTag || (it.tag == HideTimer.tag && it.dh > 200)
                    var im = bm.faceImage(alpha: true)
                    if (qItems || liveSky) && it.kind != 8 && !skyTile { im = quantItem(im) }
                    if it.kind == 8 { im.raw = true; im.dither = 0 }
                    if skyTile { im.dither = 0 }
                    // dağın örtüsü dosyanın yarısı: yalnız dağ resmi sadeleşir. Halkalı resimler düz renktir, dokunulunca çizgi çıkıyordu (29.12.2026)
                    if it.tag == HideTimer.tag, it.dh > 200 { if bm === it.imgs[0], soft > 1 || HideTimer.slim > 0 { im = holdDark(im, HideTimer.slim > 5 ? 60 : HideTimer.slim > 2 ? 45 : HideTimer.slim > 1 ? 38 : HideTimer.slim > 0 ? 30 : min(18, soft + 5)) }; HideTimer.seen?(bm === it.imgs[0], it.x, im) }
                    sizes[itemName(it), default: 0] += FaceBuilder.encode(im).count
                    return fb.addImage(im)
                }
                done[key] = ids
            }
            switch it.kind {
            case 8: fb.addHand(ids![0], it.x, it.y, it.px, it.py, it.imgs[0].h, it.type)
            case 4: fb.addStatic(ids![0], it.x, it.y)
            case 5: fb.addList(ids!, it.x, it.y, it.type)
            default:
                let minusId = it.minus.map { fb.addImage($0.faceImage(alpha: true)) } ?? 0
                fb.addNumber(ids!, it.x, it.align == Align.center ? it.y + it.dh / 2 : it.y, it.type, it.dw, it.dh, it.align, minusId: minusId)
            }
        }
        sizes["Fotoğraf/arka plan"] = lastBgBytes
        lastBreakdown = sizes.sorted { $0.value > $1.value }.prefix(5).map { "\($0.key) \($0.value / 1024) KB" }.joined(separator: ", ")
        return fb.build()
    }

    /// Boyut dökümünde öğenin adı
    static func itemName(_ it: Item) -> String {
        if let t = it.tag { return t }
        switch it.kind {
        case 8: return "İbre"
        case 4: return "Sabit resim"
        default: break
        }
        switch it.type {
        case DataType.hour, DataType.minute: return "Saat rakamları"
        case DataType.day: return "Gün"
        case DataType.month: return "Ay"
        case DataType.weekday: return "Gün adı"
        case DataType.steps: return "Adım"
        case DataType.heart: return "Nabız"
        case DataType.battery: return "Pil"
        case DataType.kcal: return "Kalori"
        case Weather.typeIcon: return "Hava simgesi"
        default: return "Öğe \(it.kind)/\(it.type)"
        }
    }
}

/// Her seferinde aynı deseni veren basit rastgele sayı üreteci
struct SeededRandom {
    var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    mutating func next(_ bound: Int) -> Int {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Int((state >> 33) % UInt64(max(1, bound)))
    }
}
