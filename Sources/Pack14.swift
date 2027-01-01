import SwiftUI
import UIKit

/// On dördüncü paket, uzay kadranları (1.1.2027): Yörünge, Takımyıldız, Büyük saat, Dönen rakam. Yönetici: Ali Kıyak
/// Dünya, Ay ve Güneş fotoğrafları NASA'nındır (kamu malı)
extension PackFace {
    static let space = [orbit, stars, bigHour, turning]
    private static let amber = Draw.rgb(255, 157, 46), pale = Draw.rgb(160, 169, 186)

    /// Yıldızlı zemin; keep: yazıların yeri, orada yıldız olmaz. Kullanıcı zemin seçtiyse o çizilir
    static func sky(_ keep: [CGRect]) -> Bitmap {
        if let g = FaceLook.ground() { return g }
        let b = Bitmap(Renderer.W, Renderer.H), c = b.ctx
        c.setFillColor(UIColor.black.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
        var seed: UInt64 = 2027
        func rnd() -> CGFloat {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat((seed >> 33) % 10000) / 10000
        }
        for _ in 0..<120 {
            let p = CGPoint(x: rnd() * 410, y: rnd() * 502), r: CGFloat = 0.6 + rnd() * 0.8, a: CGFloat = 0.3 + rnd() * 0.6
            if keep.contains(where: { $0.contains(p) }) { continue }
            Draw.dot(c, p.x, p.y, r, r, UIColor(white: 1, alpha: a))
        }
        return b
    }
    static func spin(_ L: inout Renderer.Layout, _ b: Bitmap, _ px: Int, _ py: Int, _ cx: Int, _ cy: Int, _ type: Int) {
        let t = Templates.now(), sec = Calendar(identifier: .gregorian).component(.second, from: Date())
        let deg: Int = type == DataType.handHour ? (t.h % 12) * 30 + t.m / 2 : type == DataType.handMinute ? t.m * 6 : sec * 6
        let it = Renderer.Item(8, [b], cx, cy, type: type, sample: deg)
        it.px = px; it.py = py
        L.items.append(it)
    }
    /// Ortalı saat
    static func time(_ L: inout Renderer.Layout, _ z: CGFloat, _ w: UIFont.Weight, _ base: Int, _ col: UIColor = .white) {
        let f = sys(z, w), d = Draw.Digits(f, col), t = Templates.now(), gap = Int(z * 0.27), x0 = 205 - (4 * d.w + gap) / 2
        L.items.append(d.item(x0, base, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(d.item(x0 + 2 * d.w + gap, base, DataType.minute, Align.left, t.m, pad2: true))
        let x: CGFloat = CGFloat(x0 + 2 * d.w) + CGFloat(gap) / 2, r: CGFloat = z * 0.055
        for q in [0.18, 0.72] as [CGFloat] { Draw.dot(L.bg.ctx, x, CGFloat(base) - f.capHeight * q, r, r, col) }
    }
    /// "01 Oca Cum" ya da "01 Ocak Cuma", ortalı ve canlı
    static func day(_ L: inout Renderer.Layout, _ z: CGFloat, _ base: Int, _ long: Bool, _ col: UIColor = Draw.rgb(160, 169, 186), _ w: UIFont.Weight = .regular, first: Bool = false) {
        let pale = col
        let f = sys(z, w), d = Draw.Digits(f, pale), t = Templates.now(), sp = Int(ceil(Renderer.advance(f, " "))) + 1
        let months: [String] = Gallery.monthsTitle.map { long ? $0 : String($0.prefix(3)) }
        let days: [String] = Gallery.trDaysFull.map { long ? $0 : ["Çarşamba": "Çar", "Perşembe": "Per", "Pazartesi": "Pzt", "Cumartesi": "Cmt"][$0] ?? String($0.prefix(3)) }
        let mo = Draw.words(months, f, pale, align: -1), wd = Draw.words(days, f, pale, align: -1)
        let mw = Int(ceil(Renderer.advance(f, months[t.month]))), ww = Int(ceil(Renderer.advance(f, days[t.dow])))
        let all: Int = 2 * d.w + sp + mw + sp + ww
        let left: Int = 205 - all / 2, x: Int = first ? left + ww + sp : left, mx: Int = x + 2 * d.w + sp
        // gün adı önde: sağa dayalı, sayıya bitişik
        let front = first ? Draw.words(days, f, pale, align: 1) : wd
        L.items.append(d.item(x, base, DataType.day, Align.left, t.day, pad2: true))
        L.items.append(Renderer.Item(5, mo.imgs, mx - 2, base - mo.up, type: DataType.month, sample: t.month))
        L.items.append(Renderer.Item(5, front.imgs, first ? x - sp - front.w + 2 : mx + mw + sp - 2, base - front.up, type: DataType.weekday, sample: t.dow))
    }
    static func ring(_ b: Bitmap, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ a: CGFloat) {
        b.ctx.setStrokeColor(UIColor(white: 1, alpha: a).cgColor); b.ctx.setLineWidth(1.3)
        b.ctx.strokePart(UIBezierPath(ovalIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r)))
    }
    /// Merkezden r uzakta duran resim: dönünce yörüngede gezer
    private static func far(_ n: String, _ r: Int, _ size: Int? = nil) -> (Bitmap, Int, Int) {
        let im = PicFace.pic(n), w = size ?? im.w, h = w * im.h / im.w, b = Bitmap(w, r + h / 2 + 1)
        b.draw(im.cgImage, CGRect(x: 0, y: 0, width: w, height: h))
        return (b, w / 2, r + h / 2)
    }

    // MARK: Yörünge: Ay saniyeyle döner, Güneş akrep, mavi yıldız yelkovan, ortada Dünya
    static func orbitFace() -> Renderer.Layout {
        let cx = 205, cy = 232, bg = sky([CGRect(x: 56, y: 430, width: 300, height: 50)])
        for (q, a) in [(66, 0.24), (118, 0.24), (172, 0.32)] as [(CGFloat, CGFloat)] { ring(bg, CGFloat(cx), CGFloat(cy), q, a) }
        let e = PicFace.pic("uz_dunya")
        bg.draw(e.cgImage, CGRect(x: cx - e.w / 2, y: cy - e.h / 2, width: e.w, height: e.h))
        var L = Renderer.Layout(bg: bg)
        time(&L, 32, .medium, 464)
        // solda gün, sağda derece
        let f = sys(19, .regular), d = Draw.Digits(f, pale), t = Templates.now(), sp = Int(ceil(Renderer.advance(f, " "))) + 1
        let days: [String] = Gallery.trDaysFull.map { ["Çarşamba": "Çar", "Perşembe": "Per", "Pazartesi": "Pzt", "Cumartesi": "Cmt"][$0] ?? String($0.prefix(3)) }
        let wd = Draw.words(days, f, pale, align: 1)
        L.items.append(Renderer.Item(5, wd.imgs, 104 - wd.w + 2, 462 - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(d.item(104 + sp, 462, DataType.day, Align.left, t.day, pad2: true))
        let now = UserDefaults.standard.object(forKey: "cTemp") as? Int ?? 21, r: Int = 296 + Glass.cells(now) * d.w
        let it = d.item(r, 462, Weather.typeTemp, Align.right, now); it.tag = "sabit_hava"
        L.items.append(it)
        Renderer.drawText(bg, "°", f, CGFloat(r), 462, pale)
        let m = far("uz_ay", 66), s = far("uz_gunes", 118, 58)
        let star = Bitmap(18, 184); Draw.dot(star.ctx, 9, 9, 8, 8, Draw.rgb(190, 215, 255))
        spin(&L, star, 9, 181, cx, cy, DataType.handMinute)
        spin(&L, s.0, s.1, s.2, cx, cy, DataType.handHour)
        spin(&L, m.0, m.1, m.2, cx, cy, DataType.handSecond)
        return L
    }

    // MARK: Takımyıldız: yıldızlar akrep ve yelkovan, turuncu nokta saniye
    static func starsFace() -> Renderer.Layout {
        let cx = 205, cy = 250, bg = sky([CGRect(x: 110, y: 24, width: 190, height: 40)])
        var L = Renderer.Layout(bg: bg)
        day(&L, 24, 52, false)
        func stick(_ len: Int, _ star: CGFloat) -> (Bitmap, Int, Int) {
            let w = Int(star * 2) + 4, h = len + Int(star) + 14, b = Bitmap(w, h), x = CGFloat(w) / 2, py = Int(star) + 2 + len
            b.ctx.setFillColor(UIColor(white: 1, alpha: 0.78).cgColor)
            b.ctx.fillBox(CGRect(x: x - 1.25, y: star, width: 2.5, height: CGFloat(len)))
            Draw.dot(b.ctx, x, star + 2, star, star, white)
            Draw.dot(b.ctx, x, CGFloat(py), 10, 10, white)
            return (b, w / 2, py)
        }
        let m = stick(152, 9.5), h = stick(95, 13)
        spin(&L, m.0, m.1, m.2, cx, cy, DataType.handMinute)
        spin(&L, h.0, h.1, h.2, cx, cy, DataType.handHour)
        let s = Bitmap(16, 190); Draw.dot(s.ctx, 8, 8, 6, 6, amber)
        spin(&L, s, 8, 184, cx, cy, DataType.handSecond)
        return L
    }

    // MARK: Büyük saat: turuncu dakika, büyük saat
    static func bigHourFace() -> Renderer.Layout {
        let bg = sky([CGRect(x: 80, y: 60, width: 250, height: 330)])
        var L = Renderer.Layout(bg: bg)
        let t = Templates.now(), mf = Draw.Digits(sys(54, .medium), amber), hf = Draw.Digits(sys(200, .light), white)
        L.items.append(mf.item(205 - mf.w, 112, DataType.minute, Align.left, t.m, pad2: true))
        L.items.append(hf.item(205 - hf.w, 300, DataType.hour, Align.left, t.h, pad2: true))
        bg.ctx.setFillColor(UIColor(white: 1, alpha: 0.3).cgColor); bg.ctx.fillBox(CGRect(x: 110, y: 330, width: 190, height: 2))
        day(&L, 28, 374, true)
        // çevrede saniyeyle dönen kuyruklu yıldız: baş yukarıda, kuyruk solunda
        ring(bg, 205, 251, 186, 0.16)
        let far = 186, px = 58, py = far + 9, b = Bitmap(px + 9, py + 1)
        for k in stride(from: 15, through: 0, by: -1) {
            let u: CGFloat = -CGFloat(k) * 1.15 * CGFloat.pi / 180, q: CGFloat = 1 - CGFloat(k) / 16, rad: CGFloat = 7.5 * q + 0.6
            let x: CGFloat = CGFloat(px) + CGFloat(far) * sin(u), y: CGFloat = CGFloat(py) - CGFloat(far) * cos(u)
            Draw.dot(b.ctx, x, y, rad, rad, amber.withAlphaComponent(k == 0 ? 1 : q * 0.55))
        }
        spin(&L, b, px, py, 205, 251, DataType.handSecond)
        return L
    }

    // MARK: Dönen rakam: halka her saniye döner, çizginin altındaki rakam saniyedir
    static func turningFace() -> Renderer.Layout {
        let cx: CGFloat = 205, cy: CGFloat = 236, side = 272
        let bg = sky([CGRect(x: 40, y: 60, width: 330, height: 420)])
        var L = Renderer.Layout(bg: bg)
        time(&L, 46, .medium, 252)
        day(&L, 22, 462, false)
        // halka: saat yönünde döndüğü için rakamlar ters sırada dizilir
        let b = Bitmap(side, side), c = b.ctx, o = CGFloat(side) / 2, f = sys(36, .semibold)
        for k in 0..<12 {
            let a: CGFloat = -CGFloat(k) * CGFloat.pi / 6
            c.saveGState(); c.translateBy(x: o, y: o); c.rotate(by: a)
            let s = String(format: "%02d", k * 5)
            Renderer.drawText(b, s, f, -Renderer.advance(f, s) / 2, -o + 6 + f.capHeight, white)
            c.restoreGState()
            let u: CGFloat = a + CGFloat.pi / 12, r: CGFloat = o - 20
            Draw.dot(c, o + r * sin(u), o - r * cos(u), 3.6, 3.6, UIColor(white: 1, alpha: 0.6))
        }
        spin(&L, b, side / 2, side / 2, Int(cx), Int(cy), DataType.handSecond)
        // sabit çizgi
        box(bg, CGRect(x: cx - 2, y: 50, width: 4, height: 38), 2, amber)
        return L
    }
}

extension FaceCheck {
    static func pack14(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        for n in PackFace.space { one(n, "a", nil, Look1()) }
        for g in GalleryGroup.allCases where g == .move || g == .other { lines.append("GRUP|\(g.rawValue)|" + g.subs.description + GalleryGroup.faces(g, g.subs.first ?? "", favs: []).map { $0.name }.joined(separator: ",")) }
    }
}
