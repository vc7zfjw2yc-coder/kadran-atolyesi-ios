import UIKit

/// Kadranda boş yer arama ve okunaklılık: eklenen simge ve yazılar başka öğenin üstüne binmesin, zemin renginde kaybolmasın.
/// Yönetici: Ali Kıyak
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
        if L.items.contains(where: { $0.kind == 8 }) { boxes.append(CGRect(x: Renderer.W / 2 - 55, y: Renderer.H / 2 - 55, width: 110, height: 110)) }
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
    /// Boş ve içinde kadran rakamı gibi küçük bir çizim de yok (bütüne bakınca az görünen tek rakam burada yakalanır)
    func clear(_ r: CGRect) -> Bool {
        free(r) && !stride(from: r.minX, to: max(r.minX + 1, r.maxX - 8), by: 9).contains { busy(CGRect(x: $0, y: r.minY, width: 15, height: r.height)) > 0.1 }
    }
    /// Canlı bir öğenin üstüne geliyor mu
    func hits(_ r: CGRect) -> Bool { boxes.contains { $0.insetBy(dx: 2, dy: 3).intersects(r) } }
    /// İstenen yere en yakın gerçekten boş yer; yoksa nil
    func find(_ w: Int, _ h: Int, near: CGPoint) -> (x: Int, y: Int)? {
        // önce yakında tertemiz bir yer; yoksa eski ölçüyle en yakın boş yer
        if let p = scan(w, h, near, clear), hypot(CGFloat(p.x) + CGFloat(w) / 2 - near.x, CGFloat(p.y) + CGFloat(h) / 2 - near.y) < 170 { return p }
        return scan(w, h, near, free)
    }
    private func scan(_ w: Int, _ h: Int, _ near: CGPoint, _ ok: (CGRect) -> Bool) -> (x: Int, y: Int)? {
        var best: (Double, Int, Int)? = nil
        var y = 12
        while y + h <= Renderer.H - 12 {
            let e = min(y, Renderer.H - y - h), side = e < 80 ? 12 + (80 - e) * 3 / 4 : 10
            var x = side
            while x + w <= Renderer.W - side {
                let q = CGRect(x: x, y: y, width: w, height: h), d = Double(hypot(q.midX - near.x, q.midY - near.y))
                if best == nil || d < best!.0, ok(q.insetBy(dx: -3, dy: -2)) { best = (d, x, y) }
                x += 4
            }
            y += 4
        }
        return best.map { ($0.1, $0.2) }
    }
}

extension Renderer {
    /// Zeminle neredeyse aynı renkte kalan tarih ve cevapsız yazısını koyu ya da beyaz yapar; aynı yazının parçaları aynı renk olur
    static func fixContrast(_ L: Layout, _ s: Design) {
        let px = L.bg.pixels()
        func lin(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        func lum(_ c: [Double]) -> Double { 0.2126 * lin(c[0] / 255) + 0.7152 * lin(c[1] / 255) + 0.0722 * lin(c[2] / 255) }
        func ratio(_ a: Double, _ b: Double) -> Double { (max(a, b) + 0.05) / (min(a, b) + 0.05) }
        func back(_ q: CGRect) -> Double? {
            let r = q.intersection(CGRect(x: 0, y: 0, width: W, height: H)).integral
            guard !r.isNull, r.width > 2, r.height > 2 else { return nil }
            var a = [0.0, 0.0, 0.0], n = 0.0
            for y in stride(from: Int(r.minY), to: min(H, Int(r.maxY)), by: 3) { for x in stride(from: Int(r.minX), to: min(W, Int(r.maxX)), by: 3) {
                let v = px[y * W + x]; a[0] += Double((v >> 16) & 0xff); a[1] += Double((v >> 8) & 0xff); a[2] += Double(v & 0xff); n += 1
            } }
            return n > 0 ? lum(a.map { $0 / n }) : nil
        }
        /// Yazının kendi rengi: dolu pikseller
        func own(_ it: Item) -> Double? {
            var c = [0.0, 0.0, 0.0], m = 0.0
            for v in (it.imgs.last ?? it.imgs[0]).pixels() where (v >> 24) & 0xff > 200 { c[0] += Double((v >> 16) & 0xff); c[1] += Double((v >> 8) & 0xff); c[2] += Double(v & 0xff); m += 1 }
            return m > 4 ? lum(c.map { $0 / m }) : nil
        }
        func paint(_ list: [Item], _ b: Double) {
            let dark = ratio(b, 0.007) >= ratio(b, 1), col = dark ? UIColor(white: 0.08, alpha: 1) : UIColor.white
            for it in list { it.imgs = it.imgs.map { $0.tinted(col) } }
        }
        for it in L.items where (it.kind == 5 || it.kind == 6) && [DataType.day, DataType.month, DataType.weekday].contains(it.type) {
            if let b = back(box(it)), let t = own(it), ratio(b, t) < 1.7 { paint([it], b) }
        }
        // cevapsız: sol yarısı hep boş basamak, yazı sağda
        let miss = L.items.filter { $0.tag == "cevapsiz" && $0.kind == 6 }
        var u = CGRect.null
        for it in miss { let q = box(it); u = u.union(CGRect(x: q.midX, y: q.minY, width: q.width / 2, height: q.height)) }
        // yazının altı yarı koyu yarı açık olabilir: her parçada en az okunan yere göre seç
        if let f = miss.first, let t = own(f), !u.isNull {
            var parts: [Double] = []
            for i in 0..<4 { for j in 0..<2 {
                if let b = back(CGRect(x: u.minX + u.width * CGFloat(i) / 4, y: u.minY + u.height * CGFloat(j) / 2, width: u.width / 4, height: u.height / 2)) { parts.append(b) }
            } }
            func worst(_ v: Double) -> Double { parts.map { ratio($0, v) }.min() ?? 21 }
            let now = worst(t), dark = worst(0.007), white = worst(1)
            if now < 1.7, max(dark, white) > now {
                let col = dark >= white ? UIColor(white: 0.08, alpha: 1) : UIColor.white
                for it in miss { it.imgs = it.imgs.map { $0.tinted(col) } }
            }
        }
    }
    /// -12° gibi üç basamaklı derece sağa dayalıysa eksi simgenin altında kalıyor, sayı artı okunuyordu: çakışıyorsa küçülür
    static func fitCold(_ L: Layout) {
        guard Glass.cellsNow > 2 else { return }
        for it in L.items where it.kind == 6 && it.type == Weather.typeTemp && it.align == Align.right {
            let r = CGRect(x: it.x - 3 * it.dw, y: it.y, width: 3 * it.dw, height: it.dh).insetBy(dx: 3, dy: 4)
            let hit = r.minX < 4 || L.items.contains { o in
                guard o !== it, o.kind != 8, o.type != Weather.typeTemp else { return false }
                let b = box(o); return b.width * b.height < 20000 && b.intersects(r)
            }
            guard hit else { continue }
            let w = max(1, Int(CGFloat(it.dw) * coldScale)), h = max(1, Int(CGFloat(it.dh) * coldScale))
            it.imgs = it.imgs.map { $0.scaled(w, h) }
            if let m = it.minus { it.minus = m.scaled(w, h) }
            it.y += (it.dh - h) / 2; it.dw = w; it.dh = h
        }
    }
    /// Öğe sınırı aşıldıysa: altındaki halkayla gerçekte çakışmayan küçük simgeler halkanın altına iner, zemine gömülür
    static func sink(_ L: inout Layout) {
        let baked = bakeSet(L)
        let move = L.items.filter { it in
            guard it.kind == 4, !baked.contains(ObjectIdentifier(it)), let me = L.items.firstIndex(where: { $0 === it }) else { return false }
            let a = it.imgs[0], p = a.pixels()
            for o in L.items[..<me] where o.kind != 4 {
                let b = box(o), r = b.intersection(box(it))
                guard !r.isNull, r.width >= 1 else { continue }
                guard o.kind == 5, let top = o.imgs.last else { return false }
                let q = top.pixels()
                for y in Int(r.minY)..<Int(r.maxY) { for x in Int(r.minX)..<Int(r.maxX) {
                    let i = (y - it.y) * a.w + x - it.x, j = (y - o.y) * top.w + x - o.x
                    if i >= 0, i < p.count, j >= 0, j < q.count, (p[i] >> 24) & 0xff > 20, (q[j] >> 24) & 0xff > 20 { return false }
                } }
            }
            return true
        }
        guard !move.isEmpty else { return }
        L.items = move + L.items.filter { it in !move.contains { $0 === it } }
    }
    /// Üç basamaklı derecede (-12°) sayı biraz küçülür: ° son rakama, eksi de simgeye binmesin
    static var coldScale: CGFloat { Glass.cellsNow > 2 ? 0.66 : 1 }
    static func cold(_ d: (imgs: [Bitmap], w: Int, h: Int)) -> (imgs: [Bitmap], w: Int, h: Int) {
        guard coldScale < 1 else { return d }
        let w = max(1, Int(CGFloat(d.w) * coldScale)), h = max(1, Int(CGFloat(d.h) * coldScale))
        return (d.imgs.map { $0.scaled(w, h) }, w, h)
    }
}
