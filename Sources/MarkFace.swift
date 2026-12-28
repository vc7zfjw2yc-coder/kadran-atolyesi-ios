import SwiftUI

/// Ali'nin gönderdiği siyah, kırmızı çizgili ibreli kadran (28.12.2026). Yazısını Ali seçer; arkadaki desen yazının ilk harfidir.
/// Kr ve QCY halleri aşağıda. Design: Ali Kıyak
enum MarkFace {
    static let name = "Yazılı analog"
    static let first = "toprak", limit = 24
    /// Kr ve QCY'nin yazısı ayrı saklanır
    static func key(_ f: KrFace) -> String { f == .qMark ? "qcyMark" : "krMark" }
    static func text(_ f: KrFace) -> String { UserDefaults.standard.string(forKey: key(f)) ?? first }
    static func clean(_ t: String) -> String { String(t.replacingOccurrences(of: "\n", with: " ").prefix(limit)) }

    private static let ink = Draw.rgb(242, 240, 240), red = Draw.rgb(226, 58, 40)
    private static func font(_ z: CGFloat) -> UIFont { FaceLook.fit(UIFont(name: "KadranGenis-SemiBold", size: z) ?? UIFont.systemFont(ofSize: z, weight: .semibold)) }

    // MARK: zemin
    /// Üstten aşağı kararan gri; k: 1 KS Pro ölçüsü
    static func shade(_ b: Bitmap) {
        b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: b.w, height: b.h))
        guard let d = b.ctx.data else { return }
        let p = d.bindMemory(to: UInt32.self, capacity: b.w * b.h), W = Double(b.w), H = Double(b.h), top = 60 * H / 502
        for y in 0..<b.h {
            let fy = Double(y), down = max(0, 1 - fy / (H * 0.78)), up = min(1, fy / top + 0.35)
            for x in 0..<b.w {
                let side = min(1, 1.15 - abs(Double(x) / W - 0.5) * 1.1)
                let v = UInt32(max(0, min(255, (25 * down * up * side).rounded())))
                p[y * b.w + x] = 0xFF000000 | v << 16 | v << 8 | v
            }
        }
    }
    /// Halka içinde yazının ilk harfi, eğik dizilir
    static func pattern(_ b: Bitmap, _ t: String, _ k: CGFloat, alpha: CGFloat) {
        let side = Int(46 * k), tile = Bitmap(side, side), m = CGFloat(side) / 2, col = UIColor(white: 0, alpha: alpha), f = font(27 * k)
        tile.ctx.setStrokeColor(col.cgColor); tile.ctx.setLineWidth(3.4 * k)
        let r = 17.3 * k
        tile.ctx.strokeEllipse(in: CGRect(x: m - r, y: m - r, width: 2 * r, height: 2 * r))
        if let ch = t.first(where: { $0.isLetter || $0.isNumber }) {
            let g = String(ch)
            Renderer.drawText(tile, g, f, m - Renderer.advance(f, g) / 2, m + (ch.isLowercase ? f.xHeight * 0.62 : f.capHeight / 2), col)
        }
        let c = b.ctx, step = 52 * k
        c.saveGState()
        c.translateBy(x: CGFloat(b.w) / 2, y: CGFloat(b.h) / 2); c.rotate(by: -38 * .pi / 180)
        for j in -9...9 { for i in -9...9 {
            let shift: CGFloat = j % 2 == 0 ? 0 : step / 2
            b.draw(tile, CGFloat(i) * step + shift - m, CGFloat(j) * step * 0.86 - m)
        } }
        c.restoreGState()
    }
    /// Yazı ortalı; sığmazsa küçülür
    static func word(_ b: Bitmap, _ raw: String, _ size: CGFloat, _ x: CGFloat, _ base: CGFloat, maxW: CGFloat) {
        let t = raw.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        var z = size
        while z > 8, Renderer.advance(font(z), t) > maxW { z -= 0.5 }
        let f = font(z)
        Renderer.drawText(b, t, f, x - Renderer.advance(f, t) / 2, base, UIColor(white: 0.96, alpha: 1))
    }

    // MARK: ibreler
    struct Hand { let b: Bitmap, px: Int, py: Int }
    /// Yukarı bakan beyaz ibre, ucunda kırmızı çizgi. from: çizginin başladığı yer
    static func white(_ len: CGFloat, from: CGFloat, _ k: CGFloat) -> Hand {
        let half = Int(ceil(11 * k)) + 1, up = Int(ceil(len + 6.5 * k)) + 1, b = Bitmap(2 * half, up + half), c = b.ctx, x = CGFloat(half), y = CGFloat(up)
        c.setLineCap(.round)
        func line(_ a: CGFloat, _ e: CGFloat, _ w: CGFloat, _ col: UIColor) { c.setStrokeColor(col.cgColor); c.setLineWidth(w); c.move(to: CGPoint(x: x, y: y - a)); c.addLine(to: CGPoint(x: x, y: y - e)); c.strokePath() }
        line(0, len, 13 * k, ink); line(from, len, 6.4 * k, red)
        Draw.dot(c, x, y, 11 * k, 11 * k, ink)
        return Hand(b: b, px: half, py: up)
    }
    static func second(_ k: CGFloat) -> Hand {
        let half = Int(ceil(5 * k)) + 1, up = Int(ceil(182 * k)) + 1, down = Int(ceil(41 * k)) + 1, b = Bitmap(2 * half, up + down), c = b.ctx, x = CGFloat(half), y = CGFloat(up)
        c.setStrokeColor(red.cgColor)
        c.setLineCap(.butt); c.setLineWidth(max(2, 2 * k)); c.move(to: CGPoint(x: x, y: y - 182 * k)); c.addLine(to: CGPoint(x: x, y: y + 22 * k)); c.strokePath()
        c.setLineCap(.round); c.setLineWidth(8 * k); c.move(to: CGPoint(x: x, y: y + 22 * k)); c.addLine(to: CGPoint(x: x, y: y + 37 * k)); c.strokePath()
        Draw.dot(c, x, y, 5 * k, 5 * k, red)
        return Hand(b: b, px: half, py: up)
    }
    static func now() -> (h: Int, m: Int, s: Int) {
        let c = Calendar(identifier: .gregorian), d = Date(), m = c.component(.minute, from: d)
        return ((c.component(.hour, from: d) % 12) * 30 + m / 2, m * 6, c.component(.second, from: d) * 6)
    }

    // MARK: KS Pro
    static func layout(_ s: Design) -> Renderer.Layout {
        let t = s.markText ?? first, own = FaceLook.ground(), bg = own ?? Bitmap(Renderer.W, Renderer.H)
        if own == nil { shade(bg) }
        if s.look.bg != FaceLook.photo { pattern(bg, t, 1, alpha: own == nil ? 0.55 : 0.2) }
        word(bg, t, 21, 203, 136, maxW: 250)
        var L = Renderer.Layout(bg: bg)
        let a = now(), set: [(Hand, Int, Int)] = [(white(118, from: 85, 1), DataType.handHour, a.h), (white(154, from: 83, 1), DataType.handMinute, a.m), (second(1), DataType.handSecond, a.s)]
        for (h, type, angle) in set {
            let it = Renderer.Item(8, [h.b], 203, 249, type: type, sample: angle)
            it.px = h.px; it.py = h.py
            L.items.append(it)
        }
        return L
    }
}

extension KrFace.Maker {
    /// Aynı kadranın yuvarlak Kr ve küçük QCY hali
    func markDial() {
        let t = MarkFace.text(face), qcy = face == .qMark, k: CGFloat = qcy ? 0.57 : 0.88, cx = W / 2, cy = H / 2
        MarkFace.shade(bg); MarkFace.pattern(bg, t, k, alpha: 0.55)
        MarkFace.word(bg, t, qcy ? 14 : 18.5, CGFloat(cx), qcy ? 73 : 82, maxW: qcy ? 160 : 190)
        shot = bg.copy()
        let a = MarkFace.now()
        let set: [(MarkFace.Hand, Int, Int)] = [(MarkFace.white(118 * k, from: 85 * k, k), KrDial.T.hourHand, a.h), (MarkFace.white(154 * k, from: 83 * k, k), KrDial.T.minuteHand, a.m), (MarkFace.second(k), KrDial.T.secondHand, a.s)]
        for (h, type, angle) in set {
            items.append(KrDial.Entry(type: type, w: h.b.w, h: h.b.h, x: cx, y: cy, frames: [KrDial.raw(h.b, under: .black)], pivot: h.py))
            let c = shot.ctx
            c.saveGState(); c.translateBy(x: CGFloat(cx), y: CGFloat(cy)); c.rotate(by: CGFloat(angle) * .pi / 180)
            shot.draw(h.b, -CGFloat(h.px), -CGFloat(h.py)); c.restoreGState()
        }
    }
}

/// Kadranın yazı kutusu
struct MarkField: View {
    @Binding var text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Kadrandaki yazı").font(.system(size: 15, weight: .semibold))
            TextField("Boş bırakırsan yazı çıkmaz", text: Binding(get: { text }, set: { text = MarkFace.clean($0) }))
                .autocorrectionDisabled().textInputAutocapitalization(.never).font(.system(size: 17))
                .padding(.horizontal, 14).frame(height: 46).background(RoundedRectangle(cornerRadius: 13).fill(Color.gray.opacity(0.16)))
            Text("Arkadaki desen yazının ilk harfidir.").font(.footnote).foregroundColor(.gray)
        }
    }
}
struct KrMarkCard: View {
    let changed: () -> Void
    @AppStorage private var text: String
    init(_ f: KrFace, changed: @escaping () -> Void) { self.changed = changed; _text = AppStorage(wrappedValue: MarkFace.first, MarkFace.key(f)) }
    var body: some View {
        MarkField(text: Binding(get: { text }, set: { text = $0; changed() })).padding(14).background(RoundedRectangle(cornerRadius: 14).fill(Color.gray.opacity(0.13)))
    }
}

extension FaceCheck {
    /// Denetim: kadranın kendi hali, başka yazılar ve zeminler
    static func mark(_ lines: inout [String], _ dir: URL) {
        guard let t = Gallery.all.first(where: { $0.name == MarkFace.name })?.template else { return }
        let set: [(String?, Int?, Int?)] = [(nil, nil, nil), ("Ali Kıyak", 2, 3), ("", nil, nil), ("Toprak 28 Aralık 2026 ğş", nil, nil)]
        for (n, v) in set.enumerated() {
            var d = Design(); d.template = t; d.markText = v.0; d.look.font = v.1; d.look.bg = v.2
            let L = Renderer.layout(d, photo: nil)
            lines.append("YAZILI|\(n)|\(t)|yazı tipi=\(UIFont(name: "KadranGenis-SemiBold", size: 20) != nil)|öğe=\(L.items.count)|bayt=\(Renderer.buildFile(d, photo: nil).count)")
            if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-yazili-\(n).png")) }
        }
    }
}
