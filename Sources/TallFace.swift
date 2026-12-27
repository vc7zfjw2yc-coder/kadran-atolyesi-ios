import SwiftUI
import PhotosUI

/// Ali'nin gönderdiği iki resim: gün batımı (saat dağın arkasında) ve uzun rakamlar (altta üç fotoğraf).
/// Yazı stili ve uzun rakamların yüksekliği uygulamadan seçilir; rakamlar yalnız dikeyde uzar, çizgi kalınlığı değişmez.
/// Design: Ali Kıyak
enum TallFace {
    static let sunset = "Gün batımı köyü", tall = "Uzun rakam"
    static let list = [sunset, tall]
    static let styles = ["İnce", "Normal", "Kalın", "Dolgun", "Zarif", "Klasik", "iPhone", "iPhone ince", "iPhone yuvarlak"]
    /// Seçim sırası: iPhone yazıları önce
    static let order = [6, 7, 8, 0, 1, 2, 3, 4, 5]
    private static let files = ["Anton-Regular", "BarlowSemiCondensed-Light", "CrimsonText-Bold"]
    static func style(_ s: Design) -> Int { min(max(0, s.tallStyle ?? 1), styles.count - 1) }
    /// 0: en kısa, 1: en uzun
    static func height(_ s: Design) -> Double { min(1, max(0, s.tallH ?? 1)) }

    // MARK: fotoğraflar
    static func photoURL(_ i: Int) -> URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("uzun-\(i).jpg") }
    static func photo(_ i: Int) -> UIImage? { UIImage(contentsOfFile: photoURL(i).path) }

    // MARK: arka plan (Uzun rakam)
    static let photoBg = 99
    static var bgURL: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("uzun-zemin.jpg") }
    static var bgPhoto: UIImage? { testBg ?? UIImage(contentsOfFile: bgURL.path) }
    static var testBg: UIImage? = nil   // denetim için
    struct Pal { let name: String; let top: UInt32; let low: UInt32 }
    static let pals: [Pal] = [
        Pal(name: "Siyah", top: 0x000000, low: 0x000000), Pal(name: "Lacivert", top: 0x1D3C78, low: 0x070F24),
        Pal(name: "Mor", top: 0x6B3FC4, low: 0x1B0F3A), Pal(name: "Bordo", top: 0x8E1F3C, low: 0x26060F),
        Pal(name: "Yeşil", top: 0x1F6B52, low: 0x07201A), Pal(name: "Gün batımı", top: 0xF0703F, low: 0x6A2A6E),
        Pal(name: "Pembe", top: 0xE56A9B, low: 0x7C2A62), Pal(name: "Gök mavisi", top: 0x3C8FE0, low: 0x123E85),
        Pal(name: "Gri", top: 0x565C68, low: 0x1B1D22), Pal(name: "Beyaz", top: 0xFFFFFF, low: 0xE4E6EB),
    ]
    static func color(_ v: UInt32) -> UIColor { UIColor(red: CGFloat((v >> 16) & 0xff) / 255, green: CGFloat((v >> 8) & 0xff) / 255, blue: CGFloat(v & 0xff) / 255, alpha: 1) }
    /// Zemini çizer; açık zeminde yazı koyu olur
    private static func ground(_ s: Design) -> (Bitmap, UIColor) {
        let W = Renderer.W, H = Renderer.H, b = Bitmap(W, H), c = b.ctx, pick = s.tallBg ?? 0
        if pick == photoBg, let im = bgPhoto?.cgImage, im.width > 0, im.height > 0 {
            let k = max(CGFloat(W) / CGFloat(im.width), CGFloat(H) / CGFloat(im.height)), w = CGFloat(im.width) * k, h = CGFloat(im.height) * k
            b.draw(im, CGRect(x: (CGFloat(W) - w) / 2, y: (CGFloat(H) - h) / 2, width: w, height: h))
            c.setFillColor(UIColor(white: 0, alpha: CGFloat(min(0.8, max(0, s.tallDim ?? 0.25)))).cgColor)
            c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        } else {
            let p = pals[pals.indices.contains(pick) ? pick : 0]
            c.setFillColor(color(p.low).cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
            if p.top != p.low { Renderer.linear(c, [color(p.top), color(p.low)], [0, 1], .zero, CGPoint(x: 0, y: H)) }
        }
        let px = b.pixels()
        var sum = 0, n = 0
        for y in stride(from: 50, to: 340, by: 6) { for x in stride(from: 30, to: W - 30, by: 6) {
            let v = px[y * W + x]
            sum += (Int((v >> 16) & 0xff) * 30 + Int((v >> 8) & 0xff) * 59 + Int(v & 0xff) * 11) / 100; n += 1
        } }
        return (b, sum / max(1, n) > 185 ? UIColor(white: 0.07, alpha: 1) : .white)
    }

    // MARK: iPhone rakamları
    /// Eğrileri küçük doğru parçalarına böler
    private static func contours(_ path: CGPath) -> [[CGPoint]] {
        var all: [[CGPoint]] = [], one: [CGPoint] = []
        func line(_ to: CGPoint) {
            guard let s = one.last else { return }
            for i in 1...24 { let t = CGFloat(i) / 24; one.append(CGPoint(x: s.x + (to.x - s.x) * t, y: s.y + (to.y - s.y) * t)) }
        }
        func curve(_ a: CGPoint, _ c: CGPoint, _ to: CGPoint) {
            guard let s = one.last else { return }
            for i in 1...32 {
                let t = CGFloat(i) / 32, m = 1 - t
                let q0 = m * m * m, q1 = 3 * m * m * t, q2 = 3 * m * t * t, q3 = t * t * t
                let x = q0 * s.x + q1 * a.x + q2 * c.x + q3 * to.x
                let y = q0 * s.y + q1 * a.y + q2 * c.y + q3 * to.y
                one.append(CGPoint(x: x, y: y))
            }
        }
        path.applyWithBlock { e in
            let p = e.pointee.points
            switch e.pointee.type {
            case .moveToPoint:
                if one.count > 2 { all.append(one) }
                one = [p[0]]
            case .addLineToPoint: line(p[0])
            case .addQuadCurveToPoint:
                let s = one.last ?? p[0], c = p[0], t = p[1]
                let a = CGPoint(x: s.x + (c.x - s.x) * 2 / 3, y: s.y + (c.y - s.y) * 2 / 3)
                let b = CGPoint(x: t.x + (c.x - t.x) * 2 / 3, y: t.y + (c.y - t.y) * 2 / 3)
                curve(a, b, t)
            case .addCurveToPoint: curve(p[0], p[1], p[2])
            case .closeSubpath:
                if let f = one.first { line(f) }
                if one.count > 2 { all.append(one) }
                one = []
            @unknown default: break
            }
        }
        if one.count > 2 { all.append(one) }
        return all
    }
    /// iPhone'un kendi yazısı (San Francisco). Rakam uzarken yatay çizgiler ve köşeler doğal kalır, yalnız aradaki dik yerler uzar.
    private static func apple(_ st: Int, h: Int, w: CGFloat, maxW: CGFloat) -> Tens {
        var f = UIFont.systemFont(ofSize: 200, weight: st == 7 ? .light : .semibold)
        if st == 8, let d = f.fontDescriptor.withDesign(.rounded) { f = UIFont(descriptor: d, size: 200) }
        let ct = f as CTFont
        func glyph(_ t: String) -> CGPath {
            var u = Array(t.utf16), g = [CGGlyph](repeating: 0, count: u.count)
            CTFontGetGlyphsForCharacters(ct, &u, &g, u.count)
            return CTFontCreatePathForGlyph(ct, g[0], nil) ?? CGMutablePath()
        }
        let paths = (0..<10).map { glyph(String($0)) }, boxes = paths.map { $0.boundingBoxOfPath }
        let lo = boxes.map { $0.minY }.min() ?? 0, hi = boxes.map { $0.maxY }.max() ?? 1, full = hi - lo
        let aw = (0..<10).map { Renderer.advance(f, String($0)) }.max() ?? 1
        let k = min(maxW / (4 * aw + aw * 0.42), (w + 12) / aw), cell = Int(ceil(aw * k)), H = CGFloat(h)
        let th: CGFloat = st == 7 ? 18 : 25
        // ortadaki yatay çizginin yeri (alttan oran)
        let mid: [Int: CGFloat] = [3: 0.54, 4: 0.24, 5: 0.56, 6: 0.55, 8: 0.54, 9: 0.45]
        let flat = paths.map { contours($0) }
        let imgs = (0..<10).map { n -> Bitmap in
            var keep: [(CGFloat, CGFloat)] = [(lo - 1, lo + ([1, 4, 7].contains(n) ? 0 : th))]
            if let m = mid[n] { keep.append((lo + full * m - th * 0.55, lo + full * m + th * 0.55)) }
            keep.append((hi - (n == 4 ? 0 : th), hi + 1))
            // yuvarlak yazıda açık uçlar (2, 3, 5, 6, 9) sivrilmesin: ucun yuvarlağı da doğal kalır
            if st == 8, n != 4 {
                for c in flat[n] where c.count > 8 {
                    let ys = c.map { $0.y }, m = ys.count
                    for i in 0..<m {
                        // 5 birim öteye bak: yan yana noktalar çok sık, fark görünmüyordu
                        func far(_ step: Int) -> CGFloat {
                            var k = i, run: CGFloat = 0
                            for _ in 0..<m { let q = (k + step + m) % m; run += hypot(c[q].x - c[k].x, c[q].y - c[k].y); k = q; if run >= 5 { break } }
                            return ys[k]
                        }
                        let y = ys[i], up = far(-1), dn = far(1)
                        guard y > lo + th * 1.4, y < hi - th * 1.4 else { continue }
                        if let q = mid[n], abs(y - lo - full * q) < th * 1.2 { continue }
                        let lowTip = y < up - 0.2 && y < dn - 0.2, highTip = y > up + 0.2 && y > dn + 0.2
                        if lowTip { keep.append((y - 1, y + th * 0.75)) } else if highTip { keep.append((y - th * 0.75, y + 1)) }
                    }
                }
                keep.sort { $0.0 < $1.0 }
                var one: [(CGFloat, CGFloat)] = []
                for q in keep { if let l = one.last, q.0 <= l.1 + 2 { one[one.count - 1].1 = max(l.1, q.1) } else { one.append(q) } }
                keep = one
            }
            func weight(_ v: CGFloat) -> CGFloat {
                for i in 1..<keep.count where v > keep[i - 1].1 && v < keep[i].0 {
                    let q = (v - keep[i - 1].1) / (keep[i].0 - keep[i - 1].1), e = min(1, min(q, 1 - q) / 0.42)
                    return e * e * (3 - 2 * e)
                }
                return 0
            }
            let N = 400, dy = full / CGFloat(N) * k
            let ws = (0...N).map { weight(lo + full * CGFloat($0) / CGFloat(N)) }
            var area: CGFloat = 0
            for i in 0..<N { area += (ws[i] + ws[i + 1]) / 2 * dy }
            let g = max(-0.9, (H - full * k) / max(1, area))
            var out: [CGFloat] = [0]
            for i in 0..<N { out.append(out[i] + dy * (1 + g * (ws[i] + ws[i + 1]) / 2)) }
            let b = Bitmap(cell, h), dx = (CGFloat(cell) - Renderer.advance(f, String(n)) * k) / 2
            func map(_ p: CGPoint) -> CGPoint {
                let q = max(0, min(CGFloat(N), (p.y - lo) / full * CGFloat(N))), i = min(N - 1, Int(q))
                return CGPoint(x: dx + p.x * k, y: H - (out[i] + (out[i + 1] - out[i]) * (q - CGFloat(i))))
            }
            let r = CGMutablePath()
            for c in flat[n] { r.addLines(between: c.map { map($0) }); r.closeSubpath() }
            b.ctx.setFillColor(UIColor.white.cgColor); b.ctx.addPath(r); b.ctx.fillPath()
            return b
        }
        return Tens(imgs: imgs, cell: cell, colon: Int(ceil(aw * k * 0.42)), dot: (st == 7 ? 7 : 11) * k / 0.55)
    }

    // MARK: rakamlar
    /// Kendi rakamımız: w, h dış ölçü, s çizgi kalınlığı
    private static func own(_ n: Int, _ w: CGFloat, _ h: CGFloat, _ s: CGFloat) -> CGPath {
        let p = CGMutablePath(), a = s / 2, l = a, r = w - a, t = a, b = h - a, R = (r - l) / 2, m = h * 0.47, pi = CGFloat.pi
        func M(_ x: CGFloat, _ y: CGFloat) { p.move(to: CGPoint(x: x, y: y)) }
        func T(_ x: CGFloat, _ y: CGFloat) { p.addLine(to: CGPoint(x: x, y: y)) }
        func V(_ y: CGFloat) { T(p.currentPoint.x, y) }
        func H(_ x: CGFloat) { T(x, p.currentPoint.y) }
        func arc(_ y: CGFloat, _ from: CGFloat, _ to: CGFloat, _ back: Bool) { p.addArc(center: CGPoint(x: l + R, y: y), radius: R, startAngle: from, endAngle: to, clockwise: back) }
        func overLR(_ y: CGFloat) { arc(y, pi, 2 * pi, false) }     // soldan sağa, üstten
        func overRL(_ y: CGFloat) { arc(y, 0, -pi, true) }
        func underRL(_ y: CGFloat) { arc(y, 0, pi, false) }         // sağdan sola, alttan
        func underLR(_ y: CGFloat) { arc(y, pi, 0, true) }
        func Q(_ cx: CGFloat, _ cy: CGFloat, _ x: CGFloat, _ y: CGFloat) { p.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: cx, y: cy)) }
        func C(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat, _ x: CGFloat, _ y: CGFloat) { p.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: a, y: b), control2: CGPoint(x: c, y: d)) }
        switch n {
        case 0: M(l, t + R); overLR(t + R); V(b - R); underRL(b - R); p.closeSubpath()
        case 1: M(l + w * 0.06, t + h * 0.1 + a / 2); T(w * 0.66, t); V(h)
        case 2: M(l, t + h * 0.27); V(t + R); overLR(t + R); V(max(t + R, t + h * 0.24)); C(r, t + h * 0.42, l + w * 0.04, h * 0.72, l, b); H(w)
        case 3: M(l, t + h * 0.2 + a); V(t + R); overLR(t + R); V(max(t + R, m - R * 0.9)); Q(r, m, l + w * 0.36, m); Q(r, m, r, min(b - R, m + R * 0.9)); V(b - R); underRL(b - R); V(b - h * 0.2 - a)
        case 4: M(r - w * 0.16, h); V(t); H(r - w * 0.2); T(l, h * 0.72); H(w)
        case 5:
            M(w, t); H(l + w * 0.04); V(h * 0.42); Q(l + R * 0.7, h * 0.36, l + R, h * 0.36)
            p.addArc(center: CGPoint(x: l + R, y: h * 0.36 + R), radius: R, startAngle: -pi / 2, endAngle: 0, clockwise: false)
            V(max(h * 0.36 + R, b - R)); underRL(max(h * 0.36 + R, b - R)); V(b - h * 0.18 - a)
        case 6: M(r, t + h * 0.2 + a); V(t + R); overRL(t + R); V(b - R); underLR(b - R); V(min(b - R, h * 0.42 + R)); overRL(min(b - R, h * 0.42 + R))
        case 7: M(0, t); H(r); C(r - w * 0.05, h * 0.3, w * 0.42, h * 0.6, w * 0.36, h)
        case 8:
            M(l, t + R); overLR(t + R); V(max(t + R, m - R)); underRL(max(t + R, m - R)); p.closeSubpath()
            M(l, m + R); overLR(m + R); V(max(m + R, b - R)); underRL(max(m + R, b - R)); p.closeSubpath()
        default: M(l, b - h * 0.2 - a); V(b - R); underLR(b - R); V(t + R); overRL(t + R); V(max(t + R, h * 0.58 - R)); underLR(max(t + R, h * 0.58 - R))
        }
        return p
    }
    struct Tens { var imgs: [Bitmap]; var cell: Int; var colon: Int; var dot: CGFloat }
    /// On rakam: aynı genişlikte hücreler. w, gap, strokes yalnız kendi rakamımız için; yazı tiplerinde maxW'ye sığdırılır
    static func digits(_ st: Int, h: Int, w: CGFloat, gap: CGFloat, colon: CGFloat, strokes: [CGFloat], maxW: CGFloat) -> Tens {
        if st < 3 {
            let s = strokes[st], cell = Int(w + gap)
            return Tens(imgs: (0..<10).map { n -> Bitmap in
                let b = Bitmap(cell, h), c = b.ctx
                c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(s); c.setLineJoin(.round); c.setLineCap(.butt)
                c.translateBy(x: gap / 2, y: 0)
                c.addPath(own(n, w, CGFloat(h), s)); c.strokePath()
                return b
            }, cell: cell, colon: Int(colon), dot: s * 0.62)
        }
        if st >= 6 { return apple(st, h: h, w: w, maxW: maxW) }
        let f = UIFont(name: files[st - 3], size: 200) ?? UIFont.systemFont(ofSize: 200, weight: .bold), ct = f as CTFont
        func glyph(_ t: String) -> CGPath {
            var u = Array(t.utf16), g = [CGGlyph](repeating: 0, count: u.count)
            CTFontGetGlyphsForCharacters(ct, &u, &g, u.count)
            return CTFontCreatePathForGlyph(ct, g[0], nil) ?? CGMutablePath()
        }
        let paths = (0..<10).map { glyph(String($0)) }, boxes = paths.map { $0.boundingBox }
        let lo = boxes.map { $0.minY }.min() ?? 0, hi = boxes.map { $0.maxY }.max() ?? 1
        let aw = (0..<10).map { Renderer.advance(f, String($0)) }.max() ?? 1, cw = Renderer.advance(f, ":")
        let kx = min(maxW / (4 * aw + cw), (w + 8) / aw), ky = CGFloat(h) / (hi - lo), cell = Int(ceil(aw * kx))
        return Tens(imgs: paths.enumerated().map { n, p -> Bitmap in
            let b = Bitmap(cell, h), a = Renderer.advance(f, String(n))
            // yazı tipi yukarı doğru, resim aşağı doğru
            var m = CGAffineTransform(a: kx, b: 0, c: 0, d: -ky, tx: (CGFloat(cell) - a * kx) / 2, ty: hi * ky)
            if let q = p.copy(using: &m) { b.ctx.setFillColor(UIColor.white.cgColor); b.ctx.addPath(q); b.ctx.fillPath() }
            return b
        }, cell: cell, colon: Int(ceil(max(24, cw * kx))), dot: [15, 7, 11][st - 3])
    }
    /// Saat, üstü y'de, ortalı
    private static func time(_ L: inout Renderer.Layout, _ d: Tens, _ y: Int, _ h: Int, _ dot: (CGFloat) -> UIColor) {
        let t = Templates.now(), x = 205 - (4 * d.cell + d.colon) / 2
        L.items.append(Renderer.Item(6, d.imgs, x, y, type: DataType.hour, align: Align.left, dw: d.cell, dh: h, sample: t.h, pad2: true))
        L.items.append(Renderer.Item(6, d.imgs, x + 2 * d.cell + d.colon, y, type: DataType.minute, align: Align.left, dw: d.cell, dh: h, sample: t.m, pad2: true))
        for k in [0.29, 0.71] as [CGFloat] { Draw.dot(L.bg.ctx, CGFloat(x + 2 * d.cell) + CGFloat(d.colon) / 2, CGFloat(y) + CGFloat(h) * k, d.dot, d.dot, dot(k)) }
    }

    static func build(_ n: String, _ s: Design) -> Renderer.Layout { n == sunset ? sunsetFace(s) : tallFace(s) }

    private static func sunsetFace(_ s: Design) -> Renderer.Layout {
        var L = Renderer.Layout(bg: PicFace.pic("gb_bg").copy())
        let h = 140, top = Draw.rgb(255, 176, 154), mid = Draw.rgb(255, 178, 112), low = Draw.rgb(255, 210, 87)
        let d = digits(style(s), h: h, w: 57, gap: 10, colon: 36, strokes: [11, 21, 26], maxW: 300)
        for b in d.imgs { Renderer.tint(b, top, low) }
        time(&L, d, 54, h) { $0 < 0.5 ? mid : low }
        // dağ, rakamların önünde
        let hill = Renderer.Item(4, [PicFace.pic("gb_dag")], 40, 112)
        hill.tag = "sabit_dag"
        L.items.append(hill)
        return L
    }

    private static func tallFace(_ s: Design) -> Renderer.Layout {
        let (bg, ink) = ground(s), c = bg.ctx, plain = (s.tallBg ?? 0) == 0
        for i in 0..<3 {
            let r = CGRect(x: 33 + i * 120, y: 366, width: 104, height: 104)
            c.saveGState(); c.addEllipse(in: r); c.clip()
            if let im = photo(i)?.cgImage {
                let k = max(r.width / CGFloat(im.width), r.height / CGFloat(im.height)), w = CGFloat(im.width) * k, h = CGFloat(im.height) * k
                bg.draw(im, CGRect(x: r.midX - w / 2, y: r.midY - h / 2, width: w, height: h))
            } else {
                c.setFillColor(plain ? Draw.rgb(32, 33, 37).cgColor : ink.withAlphaComponent(0.16).cgColor); c.fill(r)
                c.setFillColor(plain ? Draw.rgb(96, 99, 107).cgColor : ink.withAlphaComponent(0.55).cgColor)
                c.fill(CGRect(x: r.midX - 15, y: r.midY - 2, width: 30, height: 4)); c.fill(CGRect(x: r.midX - 2, y: r.midY - 15, width: 4, height: 30))
            }
            c.restoreGState()
        }
        var L = Renderer.Layout(bg: bg)
        // PAZ 27 ARA
        let f = UltraFace.font(.medium, 21), t = Templates.now(), sp = 9, wd = Draw.words(Renderer.days, f, ink, align: 1), dd = Draw.Digits(f, ink), mo = Draw.words(Renderer.months, f, ink, align: -1)
        let dw = Int(Renderer.advance(f, Renderer.days[t.dow])), mw = Int(Renderer.advance(f, Renderer.months[t.month])), num = (t.day > 9 ? 2 : 1) * dd.w
        let x = 205 - (dw + sp + num + sp + mw) / 2 + dw + sp
        L.items.append(Renderer.Item(5, wd.imgs, x - sp + 2 - wd.w, 62 - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(dd.item(x, 62, DataType.day, Align.left, t.day))
        L.items.append(Renderer.Item(5, mo.imgs, x + num + sp - 2, 62 - mo.up, type: DataType.month, sample: t.month))
        let h = Int(120 + 130 * height(s)), d = digits(style(s), h: h, w: 66, gap: 18, colon: 30, strokes: [9, 17, 24], maxW: 340)
        for b in d.imgs where ink != .white { Renderer.tint(b, ink, ink) }
        time(&L, d, 84 + (250 - h) / 2, h) { _ in ink }
        return L
    }
}

/// "Yazı tipi ve renk" sayfasında bu iki kadranın kendi ayarları
struct TallRows: View {
    @ObservedObject var m: Model
    let acc: Color
    @State private var picks: [PhotosPickerItem?] = [nil, nil, nil]
    @State private var bgPick: PhotosPickerItem? = nil
    private var name: String { Gallery.name(m.d.template) ?? "" }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Yazı stili").font(.system(size: 15, weight: .semibold))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(TallFace.order, id: \.self) { i in
                    let on = TallFace.style(m.d) == i
                    Button { m.d.tallStyle = i } label: {
                        Text(TallFace.styles[i]).font(.system(size: 15, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 4).frame(maxWidth: .infinity).frame(height: 42)
                            .background(RoundedRectangle(cornerRadius: 13).fill(on ? acc : Color.tone(0.16))).foregroundColor(on ? .white : .uiInk)
                    }.buttonStyle(.plain)
                }
            }
            if name == TallFace.tall {
                Text("Saatin yüksekliği").font(.system(size: 15, weight: .semibold)).padding(.top, 6)
                HStack(spacing: 12) {
                    Text("Kısa").font(.footnote).foregroundColor(.gray)
                    Slider(value: Binding(get: { TallFace.height(m.d) }, set: { m.d.tallH = $0 }), in: 0...1, step: 0.05).tint(acc)
                    Text("Uzun").font(.footnote).foregroundColor(.gray)
                }
                grounds
                Text("Fotoğraflar").font(.system(size: 15, weight: .semibold)).padding(.top, 6)
                HStack(spacing: 14) { ForEach(0..<3, id: \.self) { i in slot(i) } }.frame(maxWidth: .infinity)
                Text("Yuvarlağa dokunup fotoğraf seç. Boş bırakırsan gri kalır. Sonra \"Saate gönder\"e bas.").font(.footnote).foregroundColor(.gray)
            }
        }
    }
    @ViewBuilder private var grounds: some View {
        Text("Arka plan").font(.system(size: 15, weight: .semibold)).padding(.top, 6)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 12) {
            ForEach(TallFace.pals.indices, id: \.self) { i in
                let p = TallFace.pals[i]
                ground(p.name, (m.d.tallBg ?? 0) == i) {
                    Circle().fill(LinearGradient(colors: [Color(uiColor: TallFace.color(p.top)), Color(uiColor: TallFace.color(p.low))], startPoint: .top, endPoint: .bottom)).overlay(Circle().stroke(Color.gray.opacity(0.4), lineWidth: 1))
                } tap: { m.d.tallBg = i == 0 ? nil : i }
            }
            if let im = TallFace.bgPhoto {
                ground("Fotoğrafım", m.d.tallBg == TallFace.photoBg) { Image(uiImage: im).resizable().scaledToFill() } tap: { m.d.tallBg = TallFace.photoBg }
            }
        }
        PhotosPicker(selection: Binding(get: { bgPick }, set: { v in bgPick = v; loadBg(v) }), matching: .images) {
            Label(TallFace.bgPhoto == nil ? "Arka plana kendi fotoğrafını koy" : "Arka plan fotoğrafını değiştir", systemImage: "photo").font(.system(size: 15, weight: .medium))
        }.tint(acc)
        if m.d.tallBg == TallFace.photoBg {
            HStack(spacing: 12) {
                Text("Açık").font(.footnote).foregroundColor(.gray)
                Slider(value: Binding(get: { m.d.tallDim ?? 0.25 }, set: { m.d.tallDim = $0 }), in: 0...0.8, step: 0.05).tint(acc)
                Text("Koyu").font(.footnote).foregroundColor(.gray)
            }
        }
    }
    private func ground<V: View>(_ name: String, _ on: Bool, @ViewBuilder _ v: () -> V, tap: @escaping () -> Void) -> some View {
        let pic = v()
        return Button(action: tap) {
            VStack(spacing: 4) {
                pic.frame(width: 42, height: 42).clipShape(Circle()).padding(3).overlay(Circle().stroke(on ? acc : Color.clear, lineWidth: 3))
                Text(name).font(.system(size: 11, weight: on ? .semibold : .regular)).lineLimit(1).minimumScaleFactor(0.7).foregroundColor(on ? acc : .uiInk)
            }.frame(maxWidth: .infinity).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    private func loadBg(_ item: PhotosPickerItem?) {
        guard let item = item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self), let im = UIImage(data: data), let jpg = im.downsized(maxSide: 1200).jpegData(compressionQuality: 0.9) {
                try? jpg.write(to: TallFace.bgURL)
                await MainActor.run { m.d.tallBg = TallFace.photoBg; m.d.tallRev = (m.d.tallRev ?? 0) + 1 }
            }
        }
    }
    private func slot(_ i: Int) -> some View {
        VStack(spacing: 6) {
            PhotosPicker(selection: Binding(get: { picks[i] }, set: { v in picks[i] = v; load(i, v) }), matching: .images) {
                ZStack {
                    Circle().fill(Color.tone(0.2))
                    if let im = TallFace.photo(i) { Image(uiImage: im).resizable().scaledToFill().frame(width: 86, height: 86).clipShape(Circle()) } else { Image(systemName: "plus").font(.system(size: 24, weight: .medium)).foregroundColor(.gray) }
                }.frame(width: 86, height: 86)
            }
            if TallFace.photo(i) != nil {
                Button("Kaldır") { try? FileManager.default.removeItem(at: TallFace.photoURL(i)); picks[i] = nil; m.d.tallRev = (m.d.tallRev ?? 0) + 1 }.font(.footnote)
            }
        }
    }
    private func load(_ i: Int, _ item: PhotosPickerItem?) {
        guard let item = item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self), let im = UIImage(data: data), let jpg = im.downsized(maxSide: 500).jpegData(compressionQuality: 0.9) {
                try? jpg.write(to: TallFace.photoURL(i))
                await MainActor.run { m.d.tallRev = (m.d.tallRev ?? 0) + 1 }
            }
        }
    }
}

/// Denetim (-tarz): iPhone yazıları ve arka planlar
extension FaceCheck {
    static func tall(_ lines: inout [String], _ dir: URL) {
        func go(_ name: String, _ key: String, _ set: (inout Design) -> Void) {
            guard let t = Gallery.all.first(where: { $0.name == name })?.template else { lines.append("TARZ|\(name)|YOK"); return }
            var d = Design(); d.template = t; set(&d)
            let L = Renderer.layout(d, photo: nil), size = Renderer.buildFile(d, photo: nil).count
            lines.append("TARZ|\(name)|\(key)|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped.joined(separator: ","))")
            if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-tarz-\(key).png")) }
        }
        for s in [6, 7, 8] {
            go(TallFace.tall, "u\(s)") { $0.tallStyle = s }
            go(TallFace.sunset, "g\(s)") { $0.tallStyle = s }
        }
        for (i, n) in ["Boş tuval", "Klasik", "Mermer", "Dev rakam"].enumerated() { go(n, "f\(i)") { $0.font = 9 } }
        go(TallFace.tall, "kisa") { $0.tallStyle = 6; $0.tallH = 0.2 }
        for i in 1..<TallFace.pals.count { go(TallFace.tall, "z\(i)") { $0.tallStyle = 6; $0.tallBg = i } }
        TallFace.testBg = UIImage(cgImage: PicFace.pic("gb_bg").cgImage)
        go(TallFace.tall, "foto") { $0.tallStyle = 6; $0.tallBg = TallFace.photoBg }
        TallFace.testBg = nil
        // on rakam yan yana
        for s in [6, 7, 8] {
            let t = TallFace.digits(s, h: 250, w: 66, gap: 18, colon: 30, strokes: [9, 17, 24], maxW: 340), b = Bitmap(10 * t.cell, 250)
            b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: b.w, height: b.h))
            for (i, im) in t.imgs.enumerated() { b.draw(im, CGFloat(i * t.cell), 0) }
            if let png = UIImage(cgImage: b.cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-tarz-r\(s).png")) }
        }
    }
}
