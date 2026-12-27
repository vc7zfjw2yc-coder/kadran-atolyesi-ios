import SwiftUI
import PhotosUI

/// Ali'nin gönderdiği iki resim: gün batımı (saat dağın arkasında) ve uzun rakamlar (altta üç fotoğraf).
/// Yazı stili ve uzun rakamların yüksekliği uygulamadan seçilir; rakamlar yalnız dikeyde uzar, çizgi kalınlığı değişmez.
/// Design: Ali Kıyak
enum TallFace {
    static let sunset = "Gün batımı köyü", tall = "Uzun rakam"
    static let list = [sunset, tall]
    static let styles = ["İnce", "Normal", "Kalın", "Dolgun", "Zarif", "Klasik"]
    private static let files = ["Anton-Regular", "BarlowSemiCondensed-Light", "CrimsonText-Bold"]
    static func style(_ s: Design) -> Int { min(max(0, s.tallStyle ?? 1), styles.count - 1) }
    /// 0: en kısa, 1: en uzun
    static func height(_ s: Design) -> Double { min(1, max(0, s.tallH ?? 1)) }

    // MARK: fotoğraflar
    static func photoURL(_ i: Int) -> URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("uzun-\(i).jpg") }
    static func photo(_ i: Int) -> UIImage? { UIImage(contentsOfFile: photoURL(i).path) }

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
        let bg = Bitmap(Renderer.W, Renderer.H), c = bg.ctx
        c.setFillColor(UIColor.black.cgColor); c.fill(CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
        for i in 0..<3 {
            let r = CGRect(x: 33 + i * 120, y: 366, width: 104, height: 104)
            c.saveGState(); c.addEllipse(in: r); c.clip()
            if let im = photo(i)?.cgImage {
                let k = max(r.width / CGFloat(im.width), r.height / CGFloat(im.height)), w = CGFloat(im.width) * k, h = CGFloat(im.height) * k
                bg.draw(im, CGRect(x: r.midX - w / 2, y: r.midY - h / 2, width: w, height: h))
            } else {
                c.setFillColor(Draw.rgb(32, 33, 37).cgColor); c.fill(r)
                c.setFillColor(Draw.rgb(96, 99, 107).cgColor)
                c.fill(CGRect(x: r.midX - 15, y: r.midY - 2, width: 30, height: 4)); c.fill(CGRect(x: r.midX - 2, y: r.midY - 15, width: 4, height: 30))
            }
            c.restoreGState()
        }
        var L = Renderer.Layout(bg: bg)
        // PAZ 27 ARA
        let f = UltraFace.font(.medium, 21), t = Templates.now(), sp = 9, wd = Draw.words(Renderer.days, f, .white, align: 1), dd = Draw.Digits(f, .white), mo = Draw.words(Renderer.months, f, .white, align: -1)
        let dw = Int(Renderer.advance(f, Renderer.days[t.dow])), mw = Int(Renderer.advance(f, Renderer.months[t.month])), num = (t.day > 9 ? 2 : 1) * dd.w
        let x = 205 - (dw + sp + num + sp + mw) / 2 + dw + sp
        L.items.append(Renderer.Item(5, wd.imgs, x - sp + 2 - wd.w, 62 - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(dd.item(x, 62, DataType.day, Align.left, t.day))
        L.items.append(Renderer.Item(5, mo.imgs, x + num + sp - 2, 62 - mo.up, type: DataType.month, sample: t.month))
        let h = Int(120 + 130 * height(s)), d = digits(style(s), h: h, w: 66, gap: 18, colon: 30, strokes: [9, 17, 24], maxW: 340)
        time(&L, d, 84 + (250 - h) / 2, h) { _ in .white }
        return L
    }
}

/// "Yazı tipi ve renk" sayfasında bu iki kadranın kendi ayarları
struct TallRows: View {
    @ObservedObject var m: Model
    let acc: Color
    @State private var picks: [PhotosPickerItem?] = [nil, nil, nil]
    private var name: String { Gallery.name(m.d.template) ?? "" }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Yazı stili").font(.system(size: 15, weight: .semibold))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(TallFace.styles.indices, id: \.self) { i in
                    let on = TallFace.style(m.d) == i
                    Button { m.d.tallStyle = i } label: {
                        Text(TallFace.styles[i]).font(.system(size: 15, weight: .medium)).frame(maxWidth: .infinity).frame(height: 42)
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
                Text("Fotoğraflar").font(.system(size: 15, weight: .semibold)).padding(.top, 6)
                HStack(spacing: 14) { ForEach(0..<3, id: \.self) { i in slot(i) } }.frame(maxWidth: .infinity)
                Text("Yuvarlağa dokunup fotoğraf seç. Boş bırakırsan gri kalır. Sonra \"Saate gönder\"e bas.").font(.footnote).foregroundColor(.gray)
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
