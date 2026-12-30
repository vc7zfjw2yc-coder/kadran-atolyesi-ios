import UIKit

/// Zemine çizili küçük parçalar (saatin iki noktası, derece işareti, %, yenileme oku, pil çerçevesi) yanındaki canlı öğeyle birlikte
/// taşınsın ve silinsin. Kadran çizilirken her küçük çizimin önceki ve sonraki pikselleri saklanır; öğe sürüklenmişse parça zeminden
/// çıkarılıp yeni yerine konur. Kadranların kodu değişmez. Yönetici: Ali Kıyak
enum BakedParts {
    final class Part {
        let x: Int, y: Int, w: Int, h: Int
        let before: [UInt32], after: [UInt32]
        weak var ctx: CGContext?
        init(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ b: [UInt32], _ a: [UInt32], _ c: CGContext) { self.x = x; self.y = y; self.w = w; self.h = h; before = b; after = a; ctx = c }
        var rect: CGRect { CGRect(x: x, y: y, width: w, height: h) }
    }
    final class Recorder { var list: [Part] = [], area = 0 }
    /// Yerinden oynayan bir öğe ve parçaları
    struct Moved { let key: String, item: Renderer.Item, x: Int, y: Int, parts: [(img: Bitmap, x: Int, y: Int)] }

    private static let key = "kadran.parca"
    private static let maxW = 230, maxH = 220, most = 30_000
    /// f çizilirken küçük parçaları kaydeder
    static func record<T>(_ on: Bool, _ f: () -> T) -> (T, [Part]) {
        guard on else { return (f(), []) }
        let d = Thread.current.threadDictionary, r = Recorder()
        d[key] = r
        defer { d.removeObject(forKey: key) }
        let v = f()
        return (v, r.list)
    }
    /// Bir çizimi yapar; kayıt açıksa ve çizim kadran zeminindeyse öncesini ve sonrasını saklar
    static func watch(_ c: CGContext, _ r: CGRect, _ draw: () -> Void) {
        guard c.width == Renderer.W, c.height == Renderer.H, let rec = Thread.current.threadDictionary[key] as? Recorder else { draw(); return }
        let m = c.ctm, x0 = max(0, Int(floor(r.minX)) - 1), y0 = max(0, Int(floor(r.minY)) - 1), x1 = min(c.width, Int(ceil(r.maxX)) + 1), y1 = min(c.height, Int(ceil(r.maxY)) + 1)
        guard x1 > x0, y1 > y0, x1 - x0 <= maxW, y1 - y0 <= maxH, (x1 - x0) * (y1 - y0) <= most, rec.area < 3_000_000, r.width > 2.5, r.height > 2.5,   // ince çizgiler (geçişli zemin satırları) parça değildir
             
              m.a == 1, m.d == -1, m.b == 0, m.c == 0, m.tx == 0, Int(m.ty) == c.height else { draw(); return }
        rec.area += (x1 - x0) * (y1 - y0)
        let b = grab(c, x0, y0, x1 - x0, y1 - y0)
        draw()
        // iç içe çizimde (yazı kendi içinde simge çizerse) yalnız dıştaki kalsın diye sonuncular zaten aynı alanı tutar
        rec.list.append(Part(x0, y0, x1 - x0, y1 - y0, b, grab(c, x0, y0, x1 - x0, y1 - y0), c))
    }
    private static func grab(_ c: CGContext, _ x: Int, _ y: Int, _ w: Int, _ h: Int) -> [UInt32] {
        guard let d = c.data else { return [UInt32](repeating: 0, count: w * h) }
        let p = d.bindMemory(to: UInt32.self, capacity: c.width * c.height)
        var o: [UInt32] = []; o.reserveCapacity(w * h)
        for j in y..<y + h { for i in x..<x + w { o.append(p[j * c.width + i]) } }
        return o
    }
    private static func diff(_ a: UInt32, _ b: UInt32) -> Int {
        func one(_ s: UInt32) -> Int { abs(Int((a >> s) & 0xff) - Int((b >> s) & 0xff)) }
        return max(one(16), max(one(8), one(0)))
    }

    /// Sürüklenen ya da silinen öğelerin parçalarını zeminden çıkarır
    static func lift(_ L: inout Renderer.Layout, _ s: Design, _ list: [Part]) -> [Moved] {
        let gs = Renderer.groups(L), hid = s.hidden
        guard !list.isEmpty, L.bg.w == Renderer.W, L.bg.h == Renderer.H, gs.contains(where: { s.offset($0.key) != (0, 0) || hid.contains($0.key) }) else { return [] }
        struct Piece { let p: Part, box: CGRect, top: Int }
        var pieces: [Piece] = []
        guard let bd = L.bg.ctx.data else { return [] }
        let now = bd.bindMemory(to: UInt32.self, capacity: L.bg.w * L.bg.h)
        for p in list {
            var x0 = Int.max, y0 = Int.max, x1 = -1, y1 = -1, top = 0, n = 0, same = 0
            for j in 0..<p.h { for i in 0..<p.w {
                let k = j * p.w + i, d = diff(p.before[k], p.after[k])
                guard d > 6 else { continue }
                n += 1; top = max(top, d)
                if diff(now[(p.y + j) * L.bg.w + p.x + i], p.after[k]) <= 6 { same += 1 }
                x0 = min(x0, i); x1 = max(x1, i); y0 = min(y0, j); y1 = max(y1, j)
            } }
            // üstüne sonradan başka şey çizilmişse dokunma
            guard n >= 4, top > 24, same * 100 >= n * 92 else { continue }
            pieces.append(Piece(p: p, box: CGRect(x: p.x + x0, y: p.y + y0, width: x1 - x0 + 1, height: y1 - y0 + 1), top: top))
        }
        // her parça en yakın canlı öğenin grubuna
        var mine: [String: [Piece]] = [:]
        for q in pieces {
            var best: (key: String, d: CGFloat)? = nil
            var near = true
            for g in gs where near { for it in g.items where it.kind == 5 || it.kind == 6 {
                let r = Renderer.box(it), b = q.box
                guard r.width * r.height < 40_000 else { continue }
                // kart, daire, simge kutusu: değerin zemini, yerinde kalır (pil çerçevesi gibi küçükler gider)
                if b.width * b.height > 2400, b.contains(CGPoint(x: r.midX, y: r.midY)) { near = false; break }
                let gx = max(0, max(r.minX - b.maxX, b.minX - r.maxX)), gy = max(0, max(r.minY - b.maxY, b.minY - r.maxY))
                let over = min(r.maxY, b.maxY) - max(r.minY, b.minY), low = min(r.height, b.height)
                let row = over >= low * 0.5 && gx <= max(14, low * 0.6)
                let label = gy <= 10 && abs(b.midX - r.midX) <= max(8, r.width * 0.25) && b.height <= r.height * 1.3 && b.width <= r.width * 2
                guard row || label else { continue }
                let d = gx + gy + (row ? 0 : 4)
                if best == nil || d < best!.d { best = (g.key, d) }
            } }
            if near, let k = best?.key { mine[k, default: []].append(q) }
        }
        var out: [Moved] = [], bg = L.bg, copied = false
        for g in gs {
            guard let list = mine[g.key], list.count <= 24, let it = g.items.first(where: { $0.kind == 5 || $0.kind == 6 }) else { continue }
            let gone = hid.contains(g.key)
            guard gone || s.offset(g.key) != (0, 0) else { continue }
            if !copied { bg = L.bg.copy(); copied = true }   // zemin paylaşılıyor olabilir
            guard let d = bg.ctx.data else { continue }
            let px = d.bindMemory(to: UInt32.self, capacity: bg.w * bg.h)
            var made: [(img: Bitmap, x: Int, y: Int)] = []
            for q in list.reversed() {
                let p = q.p, img = Bitmap(p.w, p.h)
                guard let id = img.ctx.data else { continue }
                let o = id.bindMemory(to: UInt32.self, capacity: p.w * p.h)
                for j in 0..<p.h { for i in 0..<p.w {
                    let k = j * p.w + i, v = diff(p.before[k], p.after[k])
                    guard v > 2 else { continue }
                    px[(p.y + j) * bg.w + p.x + i] = p.before[k]
                    // kenarlar yarı saydam: rengi zeminden ayır (önceden çarpılmış yazılır)
                    let a = min(255, v * 255 / q.top)
                    func ch(_ sh: UInt32) -> UInt32 {
                        let bf = Int((p.before[k] >> sh) & 0xff), af = Int((p.after[k] >> sh) & 0xff)
                        return UInt32(max(0, min(a, af - bf * (255 - a) / 255)))
                    }
                    o[k] = UInt32(a) << 24 | ch(16) << 16 | ch(8) << 8 | ch(0)
                } }
                made.append((img, p.x, p.y))
            }
            if !gone { out.append(Moved(key: g.key, item: it, x: it.x, y: it.y, parts: made.reversed())) }
        }
        L.bg = bg
        return out
    }
    /// Parçaları öğelerinin yeni yerine çizer
    static func drop(_ L: inout Renderer.Layout, _ s: Design, _ list: [Moved]) {
        guard !list.isEmpty else { return }
        L.bg = L.bg.copy()
        for m in list {
            let there = L.items.contains { $0 === m.item }, o = s.offset(m.key), plain = abs(s.size(m.key) - 1) < 0.01 || Renderer.bare(s.template)
            let dx = there && plain ? m.item.x - m.x : o.0, dy = there && plain ? m.item.y - m.y : o.1
            // yeni yer başka bir canlı resmin (Pamuk, çay bardağı) altında kalıyorsa parçalar tek öğe olur; yer yoksa zemine çizilir
            var hidden: [(img: Bitmap, x: Int, y: Int)] = [], area = CGRect.null
            for p in m.parts {
                let r = CGRect(x: p.x + dx, y: p.y + dy, width: p.img.w, height: p.img.h)
                let under = L.items.contains { ($0.kind == 5 || $0.kind == 4) && $0 !== m.item && $0.imgs[0].w * $0.imgs[0].h >= 3000 && Renderer.itemRect($0).intersects(r) }
                if under { hidden.append(p); area = area.union(r) } else { L.bg.draw(p.img, CGFloat(p.x + dx), CGFloat(p.y + dy)) }
            }
            guard !hidden.isEmpty else { continue }
            area = area.intersection(CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
            let b = Renderer.bakeSet(L), n = L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count
            if n < 15, !area.isNull, area.width >= 1, area.height >= 1 {
                let all = Bitmap(Int(area.width), Int(area.height))
                for p in hidden { all.draw(p.img, CGFloat(p.x + dx) - area.minX, CGFloat(p.y + dy) - area.minY) }
                let it = Renderer.Item(4, [all], Int(area.minX), Int(area.minY)); it.tag = m.item.tag; L.items.append(it)
            } else { for p in hidden { L.bg.draw(p.img, CGFloat(p.x + dx), CGFloat(p.y + dy)) } }
        }
    }
}

extension CGContext {
    /// fillEllipse; küçükse kaydedilir
    func fillDot(in r: CGRect) { BakedParts.watch(self, r) { fillEllipse(in: r) } }
    func fillBox(_ r: CGRect) { BakedParts.watch(self, r) { fill(r) } }
    /// Yolun çizgisi (pil çerçevesi gibi)
    func strokePart(_ p: UIBezierPath) { BakedParts.watch(self, p.bounds.insetBy(dx: -3, dy: -3)) { addPath(p.cgPath); strokePath() } }
    func fillPart(_ p: UIBezierPath) { BakedParts.watch(self, p.bounds) { addPath(p.cgPath); fillPath() } }
}

extension FaceCheck {
    /// Denetim: her kadranda saat ve hava öğeleri sürüklenir; yan yana (kendi hali, sürüklenmiş)
    static func drag(_ lines: inout [String], _ dir: URL) {
        let ud = UserDefaults.standard
        ud.set(3, forKey: "cCode"); ud.set(4, forKey: "cTemp"); ud.set("Mamak", forKey: "xCity"); ud.set(Date(), forKey: "xAt")
        LiveText.building = ["Mamak", "Çankaya", "Mamak, Misket"]
        var sheet = Bitmap(10 * 164, 6 * 202), at = 0, page = 0
        func flush() {
            if at == 0 { return }
            if let jpg = UIImage(cgImage: sheet.cgImage).jpegData(compressionQuality: 0.85) { try? jpg.write(to: dir.appendingPathComponent(String(format: "zz-ek-surukle-%02d.jpg", page))) }
            try? lines.joined(separator: "\n").write(to: dir.appendingPathComponent("rapor.txt"), atomically: true, encoding: .utf8)
            sheet = Bitmap(10 * 164, 6 * 202); at = 0; page += 1
        }
        for t in Gallery.all.filter({ $0.template >= 100 && FaceNumber.of($0.template) != nil }).sorted(by: { $0.template > $1.template }).prefix(CommandLine.arguments.contains("-hizli") ? 30 : 999) {
            autoreleasepool {
                var d = Design(); d.template = t.template
                let A = Renderer.layout(d, photo: nil)
                sheet.draw(Renderer.compose(A).cgImage, CGRect(x: at % 10 * 164, y: at / 10 * 202, width: 161, height: 198)); at += 1
                let keys = Renderer.groups(A).map { $0.key }
                for g in Renderer.groups(A) { d.setOffset(g.key, (0, g.rect.midY > 251 ? -70 : 70)) }
                let B = Renderer.layout(d, photo: nil)
                sheet.draw(Renderer.compose(B).cgImage, CGRect(x: at % 10 * 164, y: at / 10 * 202, width: 161, height: 198)); at += 1
                lines.append("SURUKLE|\(page)-\(at / 2)|\(FaceNumber.of(t.template) ?? 0)|\(t.name)|\(keys.joined(separator: ","))")
                if at == 60 { flush() }
            }
        }
        flush()
    }
}
