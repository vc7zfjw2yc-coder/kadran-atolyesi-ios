import UIKit

/// Kadranda boş yer arama ve okunaklılık: eklenen simge ve yazılar başka öğenin üstüne binmesin, zemin renginde kaybolmasın.
/// Design: Ali Kıyak
struct SpotMap {
    private let st = 3, gw: Int, gh: Int, sw: Int
    private var edge: [Int]
    private var boxes: [CGRect] = []

    /// reserve: cevapsız yazısının satırı da dolu sayılsın
    init(_ L: Renderer.Layout, _ s: Design, reserve: Bool = true, skip: Set<ObjectIdentifier> = []) {
        gw = Renderer.W / st; gh = Renderer.H / st; sw = gw + 1
        let b = L.bg.copy()
        for g in Renderer.groups(L) {
            let o = s.offset(g.key)
            for it in g.items where it.kind != 8 && !skip.contains(ObjectIdentifier(it)) { Self.add(it, o, b, &boxes) }
        }
        let grouped = Set(Renderer.groups(L).flatMap { $0.items.map { ObjectIdentifier($0) } })
        for it in L.items where it.kind != 8 && !skip.contains(ObjectIdentifier(it)) && !grouped.contains(ObjectIdentifier(it)) { Self.add(it, (0, 0), b, &boxes) }
        if reserve, s.showMissed { boxes.append(CGRect(x: Renderer.W / 2 - 100, y: (L.wxTimeY ?? (Renderer.H - 122)) - 2, width: 200, height: 28)) }
        if L.items.contains(where: { $0.kind == 8 }) { boxes.append(CGRect(x: Renderer.W / 2 - 28, y: Renderer.H / 2 - 28, width: 56, height: 56)) }
        let px = b.pixels()
        var lum = [Int](repeating: 0, count: gw * gh)
        for y in 0..<gh { for x in 0..<gw {
            let v = px[y * st * Renderer.W + x * st]
            lum[y * gw + x] = (Int((v >> 16) & 0xff) * 30 + Int((v >> 8) & 0xff) * 59 + Int(v & 0xff) * 11) / 100
        } }
        edge = [Int](repeating: 0, count: sw * (gh + 1))
        for y in 0..<gh { for x in 0..<gw {
            let i = y * gw + x, l = lum[i]
            let dx = x + 1 < gw ? abs(lum[i + 1] - l) : 0, dy = y + 1 < gh ? abs(lum[i + gw] - l) : 0
            let k = (y + 1) * sw + x + 1
            edge[k] = (max(dx, dy) > 28 ? 1 : 0) + edge[k - 1] + edge[k - sw] - edge[k - sw - 1]
        } }
    }
    private static func add(_ it: Renderer.Item, _ o: (Int, Int), _ b: Bitmap, _ boxes: inout [CGRect]) {
        let r = Renderer.box(it).offsetBy(dx: CGFloat(o.0), dy: CGFloat(o.1))
        if it.kind == 4 || it.kind == 5 { b.draw(it.imgs[it.kind == 5 ? max(0, min(it.imgs.count - 1, it.sample)) : 0], CGFloat(it.x + o.0), CGFloat(it.y + o.1)) }
        if it.kind == 6 || (it.kind == 5 && r.width * r.height < 20000) { boxes.append(r) }
    }
    private func busy(_ q: CGRect) -> Double {
        let x0 = max(0, Int(q.minX) / st), y0 = max(0, Int(q.minY) / st), x1 = min(gw, Int(q.maxX) / st + 1), y1 = min(gh, Int(q.maxY) / st + 1)
        guard x1 > x0, y1 > y0 else { return 1 }
        return Double(edge[y1 * sw + x1] - edge[y0 * sw + x1] - edge[y1 * sw + x0] + edge[y0 * sw + x0]) / Double((x1 - x0) * (y1 - y0))
    }
    func free(_ r: CGRect) -> Bool { !boxes.contains { $0.insetBy(dx: 2, dy: 2).intersects(r) } && busy(r) < 0.03 }
    /// İstenen yere en yakın gerçekten boş yer; yoksa nil
    func find(_ w: Int, _ h: Int, near: CGPoint) -> (x: Int, y: Int)? {
        var best: (Double, Int, Int)? = nil
        var y = 12
        while y + h <= Renderer.H - 12 {
            let e = min(y, Renderer.H - y - h), side = e < 80 ? 12 + (80 - e) * 3 / 4 : 10
            var x = side
            while x + w <= Renderer.W - side {
                let q = CGRect(x: x, y: y, width: w, height: h), d = Double(hypot(q.midX - near.x, q.midY - near.y))
                if best == nil || d < best!.0, free(q.insetBy(dx: -3, dy: -2)) { best = (d, x, y) }
                x += 4
            }
            y += 4
        }
        return best.map { ($0.1, $0.2) }
    }
}

extension Renderer {
    /// Zeminle neredeyse aynı renkte kalan tarih ve cevapsız yazısını koyu ya da beyaz yapar
    static func fixContrast(_ L: Layout, _ s: Design) {
        let px = L.bg.pixels()
        func lin(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        func lum(_ r: Double, _ g: Double, _ b: Double) -> Double { 0.2126 * lin(r / 255) + 0.7152 * lin(g / 255) + 0.0722 * lin(b / 255) }
        for it in L.items where (it.kind == 5 || it.kind == 6) && ([DataType.day, DataType.month, DataType.weekday].contains(it.type) || it.tag == "cevapsiz") {
            let r = box(it).intersection(CGRect(x: 0, y: 0, width: W, height: H)).integral
            guard !r.isNull, r.width > 2, r.height > 2 else { continue }
            var a = [0.0, 0.0, 0.0], n = 0.0
            for y in stride(from: Int(r.minY), to: Int(r.maxY), by: 3) { for x in stride(from: Int(r.minX), to: Int(r.maxX), by: 3) where y < H && x < W {
                let v = px[y * W + x]; a[0] += Double((v >> 16) & 0xff); a[1] += Double((v >> 8) & 0xff); a[2] += Double(v & 0xff); n += 1
            } }
            guard n > 0 else { continue }
            let back = lum(a[0] / n, a[1] / n, a[2] / n)
            // yazının kendi rengi: en dolu pikseller
            var c = [0.0, 0.0, 0.0], m = 0.0
            for v in (it.imgs.last ?? it.imgs[0]).pixels() where (v >> 24) & 0xff > 200 { c[0] += Double((v >> 16) & 0xff); c[1] += Double((v >> 8) & 0xff); c[2] += Double(v & 0xff); m += 1 }
            guard m > 4 else { continue }
            let text = lum(c[0] / m, c[1] / m, c[2] / m), ratio = (max(back, text) + 0.05) / (min(back, text) + 0.05)
            guard ratio < 1.7 else { continue }
            let col: UIColor = back > 0.18 ? UIColor(white: 0.08, alpha: 1) : .white
            it.imgs = it.imgs.map { $0.tinted(col) }
        }
    }
    /// Üç basamaklı derecede (-12°) sayı biraz küçülür: ° son rakama, eksi de simgeye binmesin
    static var coldScale: CGFloat { Glass.cellsNow > 2 ? 0.74 : 1 }
    static func cold(_ d: (imgs: [Bitmap], w: Int, h: Int)) -> (imgs: [Bitmap], w: Int, h: Int) {
        guard coldScale < 1 else { return d }
        let w = max(1, Int(CGFloat(d.w) * coldScale)), h = max(1, Int(CGFloat(d.h) * coldScale))
        return (d.imgs.map { $0.scaled(w, h) }, w, h)
    }
}
