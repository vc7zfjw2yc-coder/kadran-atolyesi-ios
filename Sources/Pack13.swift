import PhotosUI
import SwiftUI
import UIKit

// On üçüncü paket (01.01.2027): gerçek fotoğraflı araç kadranları. Yönetici: Ali Kıyak

/// Araç kadranlarının ayarları ve fotoğrafları
enum CarScene {
    private static var ud: UserDefaults { .standard }
    private static func i(_ n: String) -> Int { PackFace.cars.firstIndex(of: n) ?? 0 }
    /// Kartlı görünüm (Araç panosu gibi yuvarlak simgeli) ya da sade
    static func cards(_ n: String) -> Bool { ud.bool(forKey: "aracKart\(i(n))") }
    static func setCards(_ n: String, _ v: Bool) { ud.set(v, forKey: "aracKart\(i(n))") }
    /// 0 kendiliğinden, 1 hep gündüz, 2 hep gece
    static func when(_ n: String) -> Int { ud.integer(forKey: "aracVakit\(i(n))") }
    static func setWhen(_ n: String, _ v: Int) { ud.set(v, forKey: "aracVakit\(i(n))") }
    static func car(_ n: String) -> Bool { ud.object(forKey: "aracVar\(i(n))") as? Bool ?? true }
    static func setCar(_ n: String, _ v: Bool) { ud.set(v, forKey: "aracVar\(i(n))") }
    static func twoTime(_ n: String) -> Bool { n == PackFace.tomb || n == PackFace.fort }
    static func scenic(_ n: String) -> Bool { n != PackFace.gauge && n != PackFace.wheel }
    static func night(_ n: String) -> Bool { let w = when(n); return w == 0 ? !WeatherFetcher.dayNow : w == 2 }
    static func url(_ n: String) -> URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("arac-zemin-\(i(n)).jpg") }
    static func own(_ n: String) -> UIImage? { scenic(n) ? UIImage(contentsOfFile: url(n).path) : nil }
    static var rev: Int { get { ud.integer(forKey: "aracZeminRev") } set { ud.set(newValue, forKey: "aracZeminRev") } }
    static func save(_ im: UIImage, _ n: String) { if let j = im.downsized(maxSide: 1100).jpegData(compressionQuality: 0.9) { try? j.write(to: url(n)); rev += 1 } }
    static func remove(_ n: String) { try? FileManager.default.removeItem(at: url(n)); rev += 1 }
    static func key(_ n: String) -> String { "\(rev)\(cards(n))\(car(n))" + (twoTime(n) ? "\(night(n))" : "") }
    static func changed() { for n in PackFace.cars { PackFace.changed(n) } }

    static func file(_ n: String) -> String {
        switch n {
        case PackFace.gauge: return "arac_gosterge"
        case PackFace.road: return "arac_yol"
        case PackFace.garage: return "arac_garaj"
        case PackFace.pump: return "arac_benzin"
        case PackFace.tomb: return night(n) ? "arac_anitg" : "arac_anit"
        case PackFace.fort: return night(n) ? "arac_kaleg" : "arac_kale"
        default: return "arac_direksiyon"
        }
    }
    /// Arabanın genişliği, ortası, tekerlek hizası; ışığı (renk başına)
    struct Spot { var w: CGFloat, x: CGFloat, base: CGFloat, r: CGFloat, g: CGFloat, b: CGFloat }
    static func spot(_ n: String) -> Spot? {
        let k = cards(n)
        switch n {
        case PackFace.road: return Spot(w: k ? 225 : 250, x: 227, base: k ? 386 : 400, r: 0.747, g: 0.753, b: 0.8)
        case PackFace.garage: return Spot(w: k ? 300 : 345, x: 205, base: k ? 384 : 372, r: 0.97, g: 0.97, b: 0.97)
        case PackFace.pump: return Spot(w: k ? 234 : 260, x: 210, base: k ? 386 : 425, r: 0.772, g: 0.781, b: 0.82)
        case PackFace.tomb:
            return night(n) ? Spot(w: k ? 175 : 215, x: 217, base: k ? 386 : 434, r: 0.653, g: 0.656, b: 0.74) : Spot(w: k ? 175 : 215, x: 217, base: k ? 386 : 434, r: 0.98, g: 0.961, b: 0.922)
        case PackFace.fort:
            return night(n) ? Spot(w: k ? 175 : 215, x: 217, base: k ? 386 : 434, r: 0.607, g: 0.627, b: 0.72) : Spot(w: k ? 175 : 215, x: 217, base: k ? 386 : 434, r: 0.97, g: 0.97, b: 0.97)
        default: return nil
        }
    }
}

extension PackFace {
    static let cars = [gauge, road, garage, pump, tomb, fort, wheel]

    // MARK: araba ve zemin
    /// Arabanın rengini sahnenin ışığına çevirir
    private static func toned(_ im: CGImage, _ w: Int, _ h: Int, _ s: CarScene.Spot) -> CGImage? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB), let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        c.interpolationQuality = .high
        c.draw(im, in: CGRect(x: 0, y: 0, width: w, height: h))
        guard let d = c.data else { return nil }
        let p = d.bindMemory(to: UInt8.self, capacity: w * h * 4)
        for i in 0..<(w * h) {
            p[i * 4] = UInt8(CGFloat(p[i * 4]) * s.r)
            p[i * 4 + 1] = UInt8(CGFloat(p[i * 4 + 1]) * s.g)
            p[i * 4 + 2] = UInt8(CGFloat(p[i * 4 + 2]) * s.b)
        }
        return c.makeImage()
    }
    private static func shadow(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ a: CGFloat) {
        guard let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [UIColor(white: 0, alpha: a).cgColor, UIColor(white: 0, alpha: a * 0.72).cgColor, UIColor(white: 0, alpha: 0).cgColor] as CFArray, locations: [0, 0.55, 1]) else { return }
        c.saveGState(); c.translateBy(x: x, y: y); c.scaleBy(x: 1, y: ry / rx)
        c.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: rx, options: [])
        c.restoreGState()
    }
    private static func putCar(_ b: Bitmap, _ s: CarScene.Spot) {
        guard let im = CarPanel.picture?.cgImage else { return }
        // kendi resmi yüksekse sahneye sığsın
        let iw = CGFloat(im.width), ih = CGFloat(im.height)
        let k: CGFloat = min(s.w / iw, s.w * 0.72 / ih)
        let w: CGFloat = (iw * k).rounded(), h: CGFloat = (ih * k).rounded()
        let x: CGFloat = (s.x - w / 2).rounded(), y: CGFloat = (s.base - h).rounded()
        shadow(b.ctx, x + w * 0.515, s.base - h * 0.085, w * 0.56, h * 0.18, 0.7)
        shadow(b.ctx, x + w * 0.33, s.base - h * 0.06, w * 0.27, h * 0.09, 0.85)
        shadow(b.ctx, x + w * 0.73, s.base - h * 0.14, w * 0.25, h * 0.08, 0.75)
        if let t = toned(im, Int(w), Int(h), s) { b.draw(t, CGRect(x: x, y: y, width: w, height: h)) }
    }
    private static func scene(_ n: String) -> Bitmap {
        let b = Bitmap(Renderer.W, Renderer.H), all = CGRect(x: 0, y: 0, width: 410, height: 502)
        b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fillBox(all)
        if let im = CarScene.own(n)?.cgImage {
            fill(b, im, all, UIBezierPath(rect: all))
            Renderer.linear(b.ctx, [UIColor(white: 0, alpha: 0.45), UIColor(white: 0, alpha: 0.28), UIColor(white: 0, alpha: 0), UIColor(white: 0, alpha: 0.05), UIColor(white: 0, alpha: 0.55), UIColor(white: 0, alpha: 0.72)], [0, 0.3, 0.44, 0.78, 0.88, 1], .zero, CGPoint(x: 0, y: 502))
        } else if let u = Bundle.main.url(forResource: CarScene.file(n), withExtension: "jpg"), let im = UIImage(contentsOfFile: u.path)?.cgImage { b.draw(im, all) }
        if CarScene.car(n), let s = CarScene.spot(n) { putCar(b, s) }
        return b
    }

    // MARK: bilgiler
    private static let carSoft = Draw.rgb(197, 202, 209)
    private static func info() -> (s: CarCardState, far: Bool, km: String, fuel: String, percent: Int?) {
        var s = CarBoard.state
        let d = CarCost.now
        s.left = d?.left ?? 0; s.km = d?.km ?? -1; s.tl = d?.tl ?? 0; s.fills = d?.fills ?? 0; s.day = 0
        let far = s.left > 0 || s.km < 0
        let km = s.left > 0 ? "\(s.left)" : s.km >= 0 ? CarCardState.num(s.km) : "—"
        let fuel = s.liters.map { "\($0) L" } ?? (s.km < 0 ? "—" : "\(s.fills) dolum")
        return (s, far, km, fuel, CarCare.percent)
    }
    /// "80 km": sayı büyük, birim küçük; x'e ortalı
    private static func unit(_ b: Bitmap, _ v: String, _ u: String, _ z: CGFloat, _ x: CGFloat, _ y: CGFloat, _ col: UIColor, _ uc: UIColor? = nil) {
        let f = sys(z, .bold), g = sys(z * 0.56, .semibold)
        let a: CGFloat = Renderer.advance(f, v), gap: CGFloat = z * 0.16
        var w: CGFloat = a
        if !u.isEmpty { w += gap + Renderer.advance(g, u) }
        let x0: CGFloat = x - w / 2
        Renderer.drawText(b, v, f, x0, y, col)
        if !u.isEmpty { Renderer.drawText(b, u, g, x0 + a + gap, y, uc ?? col) }
    }
    private static func fuelUnit(_ b: Bitmap, _ t: String, _ z: CGFloat, _ x: CGFloat, _ y: CGFloat, _ col: UIColor) {
        let p = t.components(separatedBy: " ")
        unit(b, p[0], p.count > 1 ? p[1] : "", z, x, y, col)
    }
    /// Alttaki üç bilgi: muayene, sigorta, bakım
    private static func rowLine(_ b: Bitmap, _ s: CarCardState, _ y: CGFloat, _ soft: UIColor = carSoft) {
        let l = s.spots(now)
        for i in 0..<3 {
            let x: CGFloat = [88, 205, 322][i]
            mid(b, l[i].title, sys(15.5, .medium), x, y, soft)
            let v = fit(l[i].text, 19, .bold, 112, least: 14)
            mid(b, v.1, v.0, x, y + 22, l[i].near ? Draw.rgb(255, 90, 80) : white)
        }
    }
    private static func dateAt(_ L: inout Renderer.Layout, _ z: CGFloat, _ x: CGFloat, _ base: Int) {
        let f = sys(z, .medium); _ = dateLeft(&L, f, Int(x - dateWidth(f) / 2), base, Draw.rgb(238, 241, 246))
    }
    private static func fuelBar(_ b: Bitmap, _ r: CGRect, _ p: Int?, _ col: UIColor) {
        box(b, r, r.height / 2, UIColor(white: 1, alpha: 0.2))
        guard let p = p, p > 0 else { return }
        let part: CGFloat = CGFloat(min(100, p)) / 100
        let w: CGFloat = max(r.height, r.width * part)
        box(b, CGRect(x: r.minX, y: r.minY, width: w, height: r.height), r.height / 2, col)
    }
    private static let plate = UIColor(red: 0.043, green: 0.05, blue: 0.067, alpha: 0.64)
    /// Kalan yol ve yakıt kartı
    private static func topCard(_ b: Bitmap, _ q: (s: CarCardState, far: Bool, km: String, fuel: String, percent: Int?), _ y: CGFloat, _ tint: UIColor, _ bar: UIColor) {
        box(b, CGRect(x: 34, y: y, width: 342, height: 58), 20, plate)
        let f = sys(12.5, .semibold), soft = Draw.rgb(180, 186, 195)
        Renderer.drawText(b, q.far ? "KALAN YOL" : "GİDİLEN YOL", f, 54, y + 20, soft)
        let v = sys(27, .bold); Renderer.drawText(b, q.km, v, 54, y + 47, white)
        Renderer.drawText(b, "KM", sys(15, .semibold), 54 + Renderer.advance(v, q.km) + 6, y + 47, tint)
        Renderer.drawText(b, q.percent.map { "YAKIT %\($0)" } ?? "YAKIT", f, 206, y + 20, soft)
        if q.percent != nil { fuelBar(b, CGRect(x: 206, y: y + 30, width: 150, height: 14), q.percent, bar) }
        else { Renderer.drawText(b, q.fuel, sys(20, .bold), 206, y + 46, white) }
    }
    /// Dört yuvarlak: Araç panosundaki gibi
    private static func lowCard(_ b: Bitmap, _ s: CarCardState) {
        box(b, CGRect(x: 34, y: 392, width: 342, height: 86), 26, plate)
        let l = s.spots(now), c = b.ctx
        for i in 0..<4 {
            let x: CGFloat = [78, 163, 248, 332][i], p = l[i], lit = p.near || p.calm
            let col: UIColor = p.near ? Draw.rgb(255, 80, 75) : p.calm ? Draw.rgb(51, 209, 122) : Draw.rgb(138, 144, 153)
            Draw.dot(c, x, 416, 17, 17, col.withAlphaComponent(0.28))
            if lit { c.setStrokeColor(col.cgColor); c.setLineWidth(2); c.strokePart(UIBezierPath(ovalIn: CGRect(x: x - 16, y: 400, width: 32, height: 32))) }
            Gallery.symAny(b, [p.icon, "wrench.fill"], 17, white, cx: x, cy: 416)
            mid(b, p.title, sys(13, .medium), x, 449, Draw.rgb(180, 186, 195))
            let v = fit(p.text, 15.5, .bold, 80, least: 11)
            mid(b, v.1, v.0, x, 468, lit ? col : white)
        }
    }

    // MARK: kadranlar
    static func sceneFace(_ n: String) -> Renderer.Layout {
        let bg = scene(n), q = info(), card = CarScene.cards(n), c = bg.ctx
        var L = Renderer.Layout(bg: bg)
        let red = Draw.rgb(255, 90, 69), low = q.s.left > 0 && q.s.left <= 30
        switch n {
        case gauge:
            // gerçek göstergenin ibresi: depo yüzdesine göre
            if let p = q.percent {
                let part = CGFloat(min(100, max(0, p))) / 100
                let deg: CGFloat = 44.8 - 89.4 * part
                let a: CGFloat = deg * CGFloat.pi / 180
                let ca: CGFloat = cos(a), sa: CGFloat = sin(a), hx: CGFloat = 107.5, hy: CGFloat = 262.9
                func at(_ r: CGFloat, _ o: CGFloat) -> CGPoint {
                    let x: CGFloat = hx + r * ca - o * sa
                    let y: CGFloat = hy + r * sa + o * ca
                    return CGPoint(x: x, y: y)
                }
                let needle = UIBezierPath(); needle.move(to: at(43.7, -4)); needle.addLine(to: at(164, -2.2)); needle.addLine(to: at(164, 2.2)); needle.addLine(to: at(43.7, 4)); needle.close()
                c.saveGState(); c.setShadow(offset: .zero, blur: 9, color: Draw.rgb(255, 40, 24).cgColor)
                c.setFillColor(Draw.rgb(255, 38, 22).cgColor); c.fillPart(needle); c.restoreGState()
            }
            time(&L, sys(card ? 62 : 66, .semibold), 205, 82, white)
            let y: CGFloat = card ? 212 : 218, k = fit(q.km, 52, .bold, 100, least: 30)
            mid(bg, k.1, k.0, 338, y, white)
            mid(bg, q.far ? "KM KALDI" : "KM GİTTİ", sys(17, .semibold), 338, y + 25, red)
            if card {
                if let p = q.percent { mid(bg, "%\(p)", sys(32, .semibold), 338, 290, white); mid(bg, "dolu", sys(16, .medium), 338, 312, Draw.rgb(170, 178, 188)) }
                lowCard(bg, q.s)
            } else {
                let f = fit(q.fuel, 34, .semibold, 104, least: 18); mid(bg, f.1, f.0, 338, 300, white)
                if let p = q.percent { mid(bg, "%\(p) dolu", sys(17, .medium), 338, 324, Draw.rgb(170, 178, 188)) }
                let t = q.s.km < 0 ? "Bu ay —" : "Bu ay \(CarCardState.num(q.s.km)) km · \(CarCost.money(q.s.tl))"
                let g = fit(t, 18, .medium, 300); mid(bg, g.1, g.0, 205, 414, Draw.rgb(207, 213, 220))
                rowLine(bg, q.s, 448, Draw.rgb(143, 152, 163))
            }
        case wheel:
            time(&L, sys(66, .semibold), 140, 92, white); dateAt(&L, 19, 140, 120)
            let ice = Draw.rgb(88, 199, 230), pale = Draw.rgb(223, 242, 255), blue = Draw.rgb(127, 180, 216)
            if card { topCard(bg, q, 322, ice, ice); lowCard(bg, q.s) }
            else {
                mid(bg, q.far ? "KALAN YOL" : "GİDİLEN YOL", sys(15, .semibold), 118, 372, blue)
                unit(bg, q.km, "km", 40, 118, 410, low ? red : pale, Draw.rgb(156, 198, 226))
                let r = CGRect(x: 208, y: 352, width: 160, height: 66)
                box(bg, r, 9, Draw.rgb(6, 20, 28)); c.setStrokeColor(Draw.rgb(31, 74, 95).cgColor); c.setLineWidth(2); c.strokePart(UIBezierPath(roundedRect: r.insetBy(dx: 1, dy: 1), cornerRadius: 8))
                mid(bg, q.percent.map { "YAKIT %\($0)" } ?? "YAKIT", sys(15, .semibold), 288, 375, ice); mid(bg, q.fuel, sys(27, .bold), 288, 406, Draw.rgb(165, 236, 255))
                box(bg, CGRect(x: 40, y: 428, width: 330, height: 1), 0.5, Draw.rgb(42, 74, 92))
                rowLine(bg, q.s, 450, Draw.rgb(127, 166, 189))
            }
        default:
            if card {
                time(&L, sys(60, .semibold), 205, 76, white); dateAt(&L, 18, 205, 101)
                topCard(bg, q, 114, Draw.rgb(74, 174, 255), CarBar.warn && (q.percent ?? 100) <= 20 ? red : CarBar.tone); lowCard(bg, q.s)
                break
            }
            if n == road {
                time(&L, sys(62, .bold), 130, 84, white); dateAt(&L, 19, 130, 112)
                sign(bg, CGRect(x: 46, y: 132, width: 116, height: 70), [Draw.rgb(15, 138, 77), Draw.rgb(8, 97, 52)], q.far ? "KALAN" : "GİDİLEN", q.km + " km")
                sign(bg, CGRect(x: 170, y: 132, width: 96, height: 70), [Draw.rgb(28, 105, 207), Draw.rgb(14, 69, 148)], "YAKIT", q.fuel)
                rowLine(bg, q.s, 440)
            } else if n == garage {
                time(&L, sys(78, .medium), 205, 90, white); dateAt(&L, 20, 205, 118)
                let f = sys(44, .bold); Renderer.drawText(bg, q.km, f, 52, 412, low ? red : white)
                Renderer.drawText(bg, "km", sys(21, .medium), 52 + Renderer.advance(f, q.km) + 6, 412, Draw.rgb(201, 208, 216))
                let g = fit(q.fuel, 40, .bold, 150, least: 24); right(bg, g.1, g.0, 358, 412, white)
                fuelBar(bg, CGRect(x: 52, y: 422, width: 306, height: 9), q.percent, CarBar.hex == CarBar.first ? white : CarBar.tone)
                rowLine(bg, q.s, 450)
            } else if n == pump {
                time(&L, sys(74, .semibold), 205, 92, white); dateAt(&L, 20, 205, 120)
                let r = CGRect(x: 82, y: 136, width: 246, height: 66)
                box(bg, r, 10, Draw.rgb(7, 9, 11)); c.setStrokeColor(Draw.rgb(59, 66, 75).cgColor); c.setLineWidth(2.5); c.strokePart(UIBezierPath(roundedRect: r.insetBy(dx: 1, dy: 1), cornerRadius: 9))
                let g = Draw.rgb(154, 163, 173)
                mid(bg, q.far ? "KALAN YOL" : "GİDİLEN", sys(13, .semibold), 144, 158, g); mid(bg, "YAKIT", sys(13, .semibold), 266, 158, g)
                func led(_ t: String, _ x: CGFloat, _ col: UIColor) {
                    var z: CGFloat = 29
                    while z > 14, Renderer.advance(UIFont.monospacedSystemFont(ofSize: z, weight: .bold), t) > 112 { z -= 1 }
                    let f = UIFont.monospacedSystemFont(ofSize: z, weight: .bold)
                    c.saveGState(); c.setShadow(offset: .zero, blur: 6, color: col.withAlphaComponent(0.7).cgColor); mid(bg, t, f, x, 190, col); c.restoreGState()
                }
                led(q.km + " km", 144, Draw.rgb(255, 74, 51)); led(q.fuel, 266, Draw.rgb(255, 176, 32))
                rowLine(bg, q.s, 445)
            } else {
                time(&L, sys(72, .semibold), 205, 88, white); dateAt(&L, 19, 205, 116)
                let col: UIColor = CarScene.night(n) ? Draw.rgb(255, 205, 130) : white
                unit(bg, q.km, "km", 31, 102, 158, low ? red : col); fuelUnit(bg, q.fuel, 31, 306, 158, col)
                rowLine(bg, q.s, 449)
            }
        }
        L.wxTimeY = 240
        return L
    }
    /// Yol tabelası
    private static func sign(_ b: Bitmap, _ r: CGRect, _ cols: [UIColor], _ t: String, _ v: String) {
        box(b, r.offsetBy(dx: 2, dy: 3), 9, UIColor(white: 0, alpha: 0.5))
        shade(b, UIBezierPath(roundedRect: r, cornerRadius: 9), cols, [0, 1], CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.minX + 20, y: r.maxY))
        b.ctx.setStrokeColor(Draw.rgb(242, 245, 242).cgColor); b.ctx.setLineWidth(2.5); b.ctx.strokePart(UIBezierPath(roundedRect: r.insetBy(dx: 5, dy: 5), cornerRadius: 6))
        mid(b, t, sys(14, .semibold), r.midX, r.minY + 25, Draw.rgb(242, 245, 242))
        let f = fit(v, 30, .bold, r.width - 20, least: 14); mid(b, f.1, f.0, r.midX, r.minY + 57, white)
    }
}

/// Araç kadranlarının ayarları
struct CarScenePage: View {
    let face: String
    @State private var cards: Bool
    @State private var when: Int
    @State private var car: Bool
    @State private var rev = 0
    @State private var pick: PhotosPickerItem?
    @State private var busy = false
    init(_ n: String) { face = n; _cards = State(initialValue: CarScene.cards(n)); _when = State(initialValue: CarScene.when(n)); _car = State(initialValue: CarScene.car(n)) }
    private func done() { rev += 1; PackFace.changed(face) }
    var body: some View {
        Form {
            Section {
                Picker("Görünüm", selection: Binding(get: { cards }, set: { cards = $0; CarScene.setCards(face, $0); done() })) { Text("Sade").tag(false); Text("Kartlı").tag(true) }
                if CarScene.twoTime(face), CarScene.own(face) == nil {
                    Picker("Resim", selection: Binding(get: { when }, set: { when = $0; CarScene.setWhen(face, $0); done() })) { Text("Kendiliğinden").tag(0); Text("Hep gündüz").tag(1); Text("Hep gece").tag(2) }
                }
            } footer: { if CarScene.twoTime(face), when == 0 { Text("Güneş batınca gece, doğunca gündüz resmi gelir. Her geçişte kadran bir kez yüklenir.") } }
            if CarScene.scenic(face) { photo }
            Section { NavigationLink("Araba resmi, bakım ve çubuk rengi") { CarPanelPage().navigationTitle("Araba").navigationBarTitleDisplayMode(.inline) } }
            footer: { Text("Bu ayarlar bütün araba kadranlarında aynıdır. Sürerken yüklenmez, park edince yeni km ile bir kez yüklenir.\n\nFotoğraflar: Tony Webster, PattayaPatrol, Enoch Leung (CC BY, CC BY-SA), Andykatib, Patrick Tomasso (CC0).") }
        }
        .onChange(of: pick) { p in
            guard let p = p else { return }
            busy = true
            Task {
                if let d = try? await p.loadTransferable(type: Data.self), let im = UIImage(data: d) { CarScene.save(im, face) }
                await MainActor.run { pick = nil; busy = false; done() }
            }
        }
    }
    @ViewBuilder private var photo: some View {
        Section {
            PhotosPicker(selection: $pick, matching: .images) { Label(busy ? "Hazırlanıyor…" : "Arka planı galeriden seç", systemImage: "photo.on.rectangle") }.tint(ContentView.violet).disabled(busy)
            if rev >= 0, CarScene.own(face) != nil { Button("İlk resme dön") { CarScene.remove(face); done() }.tint(ContentView.violet) }
            Toggle("Araba görünsün", isOn: Binding(get: { car }, set: { car = $0; CarScene.setCar(face, $0); done() })).tint(ContentView.violet)
        } header: { Text("Arka plan") }
    }
}

extension FaceCheck {
    static func pack13(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        let z = Calendar.current.date(from: DateComponents(year: 2020, month: 1, day: 1))!, today = Calendar.current.dateComponents([.day], from: z, to: Date()).day!
        do {   // widget yazısı
            var s = CarCardState.sample; s.name = "00ABC000 Fiorinom"; s.pic = 321; s.port = 65535; s.km = 12_345; s.tl = 104_857; s.careKm = 3260
            let t = CarCardState(packed: s.packed) ?? CarCardState(), old = CarCardState(packed: "1|2|3|4|5|6|7|8|9||1|10|Fiorino") ?? CarCardState()
            lines.append("WIDGET|\(s.packed.utf8.count) bayt|\(t.packed == s.packed)|\(t.pic) \(t.port) \(t.name)|eski \(old.name) \(old.pic)")
            // resim kapıdan gerçekten geçiyor mu
            let f = UIGraphicsImageRendererFormat.default(); f.scale = 1; f.opaque = false
            let png = UIGraphicsImageRenderer(size: CGSize(width: 77, height: 33), format: f).pngData { c in UIColor.red.setFill(); c.fill(CGRect(x: 0, y: 0, width: 40, height: 33)) }
            let door = FaceDoor(), ready = DispatchSemaphore(value: 0), over = DispatchSemaphore(value: 0)
            s.pic = Int.random(in: 1000...9_000_000)
            door.open(UInt32(s.pic), [png]) { p in s.port = Int(p); ready.signal() }
            _ = ready.wait(timeout: .now() + 5)
            let ask = s
            Task.detached { await CarLook.pull(ask); over.signal() }
            _ = over.wait(timeout: .now() + 8); door.close()
            lines.append("RESIM|kapı \(s.port > 0)|geldi \(CarLook.photo(s)?.size.width ?? 0)|ilk resim \(CarLook.photo(CarCardState())?.size.width ?? 0)")
        }
        do {   // çöp kutusu
            let ud = UserDefaults.standard; for k in ["silinmeAni", "bitenKadran", "copGun"] { ud.removeObject(forKey: k) }
            let now = Date(), was = FaceHide.list; FaceHide.list = [286, 287, 288]; FaceHide.erase()
            func n(_ d: Double) -> String { FaceHide.sweep(now.addingTimeInterval(d * 86400)); return "\(FaceHide.trash.count)" }
            lines.append("COP|\(n(0))|\(FaceHide.nextDays(now) ?? -1) gün|6. gün \(n(6))|7. gün \(n(7.1))")
            FaceHide.list = [289, 290]; FaceHide.erase(); FaceHide.days = 0; let a = n(400); FaceHide.days = 7
            lines.append("COP2|hiç \(a)|geri \({ () -> String in FaceHide.bringBack(); return "\(FaceHide.trash.count)-\(FaceHide.list.count)" }())")
            FaceHide.list = [291, 292, 293]; FaceHide.erase(); FaceHide.restore([292])
            lines.append("COP3|tek geri|kalan \(FaceHide.trash)|gizli \(FaceHide.list)|ayrı \(FaceNumber.hidden(292))"); FaceHide.bringBack(); FaceHide.list = was
        }
        CarPanel.clear(); CarCare.on = true; CarBar.hex = CarBar.first; CarBar.warn = false
        for n in PackFace.cars { CarScene.remove(n); CarScene.setCards(n, false); CarScene.setCar(n, true); CarScene.setWhen(n, 1) }
        func set(_ left: Int, _ km: Int, _ l: Int, _ p: Int, _ care: Int) {
            CarCost.data = .init(tl: 2450, other: 600, km: km, kurus: 211, left: left, fills: 3, day: today)
            var v = UInt64(94) << 57
            v |= UInt64(p + 1) << 44
            v |= UInt64(l + 1) << 36
            v |= UInt64(500_000 + care) << 16
            v |= UInt64(today + 300)
            CarCare.saved = v
        }
        CarDays.days = [today + 219, today + 223, today + 6]; set(80, 180, 10, 31, 8260)
        do {   // hava: çoğunlukla güneşli her yerde güneş
            let t: [String] = ["5°C ve Çoğunlukla Güneşli", "5°C ve Parçalı Bulutlu", "5°C ve Güneşli", "5°C ve Çok Bulutlu"]
            let codes: String = t.map { "\(AppleShift.code($0) ?? -1)" }.joined(separator: ",")
            let j: [String: Any] = ["current": ["weather_code": 1, "temperature_2m": 4.4], "hourly": ["weather_code": [1, 2, 3]], "daily": ["weather_code": [3, 1]]]
            let p = AppleShift.plain(j)
            let c = (p["current"] as? [String: Any])?["weather_code"] as? Int ?? -1, h = (p["hourly"] as? [String: Any])?["weather_code"] as? [Int] ?? [], d = (p["daily"] as? [String: Any])?["weather_code"] as? [Int] ?? []
            lines.append("HAVA|\(codes)|\(c)|\(h)|\(d)|\(WeatherFetcher.name(0, day: true))|\(WeatherFetcher.name(0, day: false))|\(WeatherFetcher.toWatch(0, day: true))")
        }
        do {   // plaka
            let was = CarPanel.name, ud = UserDefaults.standard
            ud.removeObject(forKey: "aracPlaka")
            var r: [String] = []
            for n in ["06ABC123 Fiorino", "06 ABC 123 Fiorino", "06 ab 1234", "Fiorino", "34 yıl", "Fiat 500", "06ABC123Fiorino"] { CarPanel.name = n; r.append(n + "=" + CarPanel.plate) }
            lines.append("PLAKA|" + r.joined(separator: "|") + "|elle=" + CarPanel.tidy("06i12345"))
            CarPanel.name = "06ABC123 Fiorino"; one(PackFace.panel, "h-plaka", nil, Look1())
            CarPanel.plate = "34 WWW 8888"; one(PackFace.panel, "i-uzunplaka", nil, Look1())
            CarPanel.plate = ""; one(PackFace.panel, "j-ad", nil, Look1())
            lines.append("PLAKA2|boş=\(CarPanel.plate.isEmpty)")
            ud.removeObject(forKey: "aracPlaka"); CarPanel.name = was
        }
        do { let ud = UserDefaults.standard, was = ud.object(forKey: "cCode"); ud.set(0, forKey: "cCode"); one(CityFace.tomb, "k-hava", nil, Look1()); ud.set(was, forKey: "cCode") }
        if !lines.isEmpty { return }
        for n in PackFace.cars { one(n, "a-sade", nil, Look1()); CarScene.setCards(n, true); one(n, "b-kart", nil, Look1()); CarScene.setCards(n, false) }
        for n in [PackFace.tomb, PackFace.fort] { CarScene.setWhen(n, 2); one(n, "c-gece", nil, Look1()); CarScene.setCards(n, true); one(n, "d-gecekart", nil, Look1()); CarScene.setCards(n, false) }
        // uzun rakamlar ve yaklaşan günler
        CarDays.days = [today - 2, today + 9, today + 365]; set(1240, 12_345, 45, 100, 420)
        for n in PackFace.cars { one(n, "e-uzun", nil, Look1()); CarScene.setCards(n, true); one(n, "f-uzunkart", nil, Look1()); CarScene.setCards(n, false) }
        CarCost.data = nil; CarCare.saved = 0; CarCare.hand = 0; CarDays.days = [0, 0, 0]
        for n in PackFace.cars { one(n, "g-bos", nil, Look1()) }
        set(80, 180, 10, 31, 8260); CarDays.days = [today + 219, today + 223, today + 6]
    }
}
