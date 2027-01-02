import SwiftUI

/// Önizlemede parmakla tutulan öğe. Eskiden grubun tamamını saran kutuya bakılırdı: gün adı üstte, tarih altta olunca kutu bütün ortayı
/// kaplıyor, güncelleme saatini tutunca tarih geliyordu (2.1.2027). Artık ekranda gerçekten görünen parçalara bakılır, en yakındaki gelir
struct Grab {
    let key: String, name: String, rect: CGRect

    static func list(_ L: Renderer.Layout) -> [Grab] {
        Renderer.groups(L).filter { $0.key != HideTimer.tag }.flatMap { g in g.items.compactMap { it in seen(it).map { Grab(key: g.key, name: nice(g.key, g.name), rect: $0) } } }
    }
    private static func nice(_ k: String, _ n: String) -> String {
        if k == "havakisa" { return "Güncelleme saati" }
        return n.hasPrefix("sabit") ? "Parça" : n
    }
    /// Öğenin ekranda görünen kısmı; boş resimse nil
    private static func seen(_ it: Renderer.Item) -> CGRect? {
        guard it.kind != 8, !it.imgs.isEmpty else { return nil }
        if it.kind == 6, it.type != LiveText.typeCity, it.imgs.count >= 10 {
            let b = Renderer.box(it), n = max(it.pad2 ? 2 : 1, String(it.sample).count), w = CGFloat(n * it.dw)
            let x = it.align == Align.right ? b.maxX - w : it.align == Align.center ? b.midX - w / 2 : b.minX
            return CGRect(x: x, y: b.minY, width: w, height: b.height)
        }
        let im = it.imgs[it.kind == 4 ? 0 : max(0, min(it.imgs.count - 1, it.sample))], px = im.pixels()
        var x0 = im.w, x1 = -1, y0 = im.h, y1 = -1
        for y in stride(from: 0, to: im.h, by: 2) {
            for x in stride(from: 0, to: im.w, by: 2) where (px[y * im.w + x] >> 24) & 0xff > 40 { x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) }
        }
        guard x1 >= x0, y1 >= y0 else { return nil }
        return CGRect(x: it.x + x0, y: it.y + y0, width: x1 - x0 + 2, height: y1 - y0 + 2)
    }
    static func far(_ r: CGRect, _ p: CGPoint) -> CGFloat { hypot(max(r.minX - p.x, 0, p.x - r.maxX), max(r.minY - p.y, 0, p.y - r.maxY)) }
    /// Parmağın altındaki; iç içeyse küçük olan, altında yoksa 60 piksel içindeki en yakını
    static func at(_ p: CGPoint, _ l: [Grab]) -> Grab? {
        l.filter { far($0.rect, p) < 60 }.min { a, b in
            let x = far(a.rect, p), y = far(b.rect, p)
            return abs(x - y) > 0.5 ? x < y : a.rect.width * a.rect.height < b.rect.width * b.rect.height
        }
    }
    static func whole(_ k: String, _ l: [Grab]) -> CGRect { l.filter { $0.key == k }.reduce(CGRect.null) { $0.union($1.rect) } }
}

extension Model {
    /// Öğe bırakıldı. Güncelleme saatinin ilk yeri boş yere göre kendiliğinden seçilir, sürüklenince o seçim değişip yazı başka yere atlıyordu: bırakılan yere düzeltilir
    func drop(_ key: String, _ by: (Int, Int)) {
        let was = Grab.whole(key, grabs), o = d.offset(key)
        d.setOffset(key, (o.0 + by.0, o.1 + by.1))
        guard key == "havakisa", !was.isNull else { return }
        let s = d, ph = photo
        let want = CGPoint(x: min(CGFloat(Renderer.W) - was.width, max(0, was.minX + CGFloat(by.0))), y: min(CGFloat(Renderer.H) - was.height, max(0, was.minY + CGFloat(by.1))))
        DispatchQueue.global(qos: .userInitiated).async {
            let now = Grab.whole(key, Grab.list(Renderer.layout(s, photo: ph)))
            guard !now.isNull else { return }
            let dx = Int((want.x - now.minX).rounded()), dy = Int((want.y - now.minY).rounded())
            guard abs(dx) > 3 || abs(dy) > 3 else { return }
            DispatchQueue.main.async {
                guard self.d.template == s.template, self.d.offset(key) == s.offset(key) else { return }
                let p = s.offset(key)
                // (0, 0) "hiç sürüklenmedi" demek, yazı yine kendi yerini seçerdi
                let q = (p.0 + dx, p.1 + dy)
                self.d.setOffset(key, q == (0, 0) ? (1, 0) : q)
            }
        }
    }
}

/// Sürüklerken tutulan parçaların çevresinde çerçeve
struct GrabFrame: View {
    let parts: [CGRect], k: CGFloat, by: CGSize
    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            ForEach(parts.indices, id: \.self) { i in
                RoundedRectangle(cornerRadius: 6).stroke(Color.white, lineWidth: 2).shadow(color: .black, radius: 2)
                    .frame(width: parts[i].width * k + 6, height: parts[i].height * k + 6)
                    .offset(x: parts[i].minX * k - 3 + by.width, y: parts[i].minY * k - 3 + by.height)
            }
        }
        .allowsHitTesting(false)
    }
}

extension FaceCheck {
    /// Her kadranda güncelleme saati, tarih ve saat tutulabiliyor mu; bırakılan yere gidiyor mu
    static func grabCheck(_ lines: inout [String], _ names: [String]) {
        let ud = UserDefaults.standard
        ud.set(Date(), forKey: "xAt"); ud.set("Mamak", forKey: "xCity"); ud.set(3, forKey: "cTemp")
        for n in names {
            guard let t = Gallery.all.first(where: { $0.name == n })?.template else { lines.append("TUT|\(n)|yok"); continue }
            var d = Design(); d.template = t; d.wxShort = true; d.setExtra("wxshort", true)
            let L = Renderer.layout(d, photo: nil), g = Grab.list(L), old = Renderer.groups(L)
            var bad: [String] = [], before = 0
            for x in g {
                let p = CGPoint(x: x.rect.midX, y: x.rect.midY)
                if Grab.at(p, g)?.key != x.key { bad.append(x.name) }
                if old.first(where: { $0.rect.insetBy(dx: -12, dy: -12).contains(p) })?.key != x.key { before += 1 }
            }
            let a = Grab.whole("havakisa", g)
            var s = "yok"
            if !a.isNull {
                var e = d; e.setOffset("havakisa", (0, a.minY > 300 ? -40 : 40))
                let b = Grab.whole("havakisa", Grab.list(Renderer.layout(e, photo: nil)))
                s = "\(Int(a.minX)),\(Int(a.minY)) > \(Int(b.minX)),\(Int(b.minY))"
            }
            lines.append("TUT|\(n)|parça \(g.count)|yanlış \(bad.joined(separator: ","))|eskiden yanlış \(before)|güncelleme \(s)")
        }
    }
}
