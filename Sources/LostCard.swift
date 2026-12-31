import UIKit

/// Telefon uzaktayken kadranda büyük kırmızı kutu: bağlantı durumunu saat kendisi bilir, resim yüklemesiz değişir. Yönetici: Ali Kıyak
enum LostCard {
    private static var ud: UserDefaults { .standard }
    static var on: Bool { get { ud.bool(forKey: "kopukKart") } set { ud.set(newValue, forKey: "kopukKart"); ud.removeObject(forKey: "kopukKartOldu"); ud.set(true, forKey: "facePending"); Model.shared.render() } }
    /// Son yüklenen kadrana sığdı mı; nil: henüz yüklenmedi
    static var fits: Bool? { get { ud.object(forKey: "kopukKartOldu") as? Bool } set { ud.set(newValue, forKey: "kopukKartOldu") } }
    static let w = 350, h = 180, tag = "kopukkart"

    static func card() -> Bitmap {
        let b = Bitmap(w, h), c = b.ctx, red = Draw.rgb(217, 45, 38)
        c.setFillColor(red.cgColor); c.fillPart(UIBezierPath(roundedRect: CGRect(x: 1, y: 1, width: w - 2, height: h - 2), cornerRadius: 36))
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(7); c.setLineCap(.round)
        c.strokePart(UIBezierPath(roundedRect: CGRect(x: 32, y: 42, width: 52, height: 96), cornerRadius: 11))
        func slash(_ col: UIColor, _ z: CGFloat) { c.setStrokeColor(col.cgColor); c.setLineWidth(z); c.move(to: CGPoint(x: 28, y: 140)); c.addLine(to: CGPoint(x: 88, y: 40)); c.strokePath() }
        slash(red, 21); slash(.white, 7)
        let f = FaceLook.sys(ofSize: 42, weight: .bold)
        Renderer.drawText(b, "Telefonun", f, 110, 82, .white)
        Renderer.drawText(b, "uzakta", f, 110, 130, .white)
        return b
    }
    /// Saatin rakamlarını en az kapatan yükseklik
    static func spot(_ L: Renderer.Layout) -> CGPoint {
        let digits = L.items.filter { ($0.type == DataType.hour || $0.type == DataType.minute) && $0.kind != 8 }.map { Renderer.box($0) }
        func cover(_ y: Int) -> CGFloat { digits.reduce(0) { let r = $1.intersection(CGRect(x: 30, y: y, width: w, height: h)); return $0 + (r.isNull ? 0 : r.width * r.height) } }
        var best = (y: 246, a: cover(246))
        for y in [286, 200, 161, 100, 40] where best.a > 0 { let a = cover(y); if a < best.a { best = (y, a) } }
        return CGPoint(x: 30, y: best.y)
    }
    /// Kutunun eklendiği çizim; yer yoksa nil. Öğe sınırı doluysa bağlantı simgesiyle tek öğe olur
    static func add(_ L: Renderer.Layout) -> Renderer.Layout? {
        let baked = Renderer.bakeSet(L), live = L.items.filter { $0.kind != 8 && !baked.contains(ObjectIdentifier($0)) }.count
        let p = spot(L), one = card()
        var M = L
        if live < 15 {
            M.items.append(Renderer.Item(5, [one, Bitmap(w, h)], Int(p.x), Int(p.y), type: Renderer.typeLink, sample: 1))
        } else if live == 15, let i = L.items.lastIndex(where: { $0.kind == 5 && $0.type == Renderer.typeLink && $0.imgs.count == 2 }) {
            let k = L.items[i], r = Renderer.box(k).union(CGRect(x: p.x, y: p.y, width: CGFloat(w), height: CGFloat(h))).integral
            let a = Bitmap(Int(r.width), Int(r.height)), b = Bitmap(Int(r.width), Int(r.height))
            a.draw(k.imgs[0], CGFloat(k.x) - r.minX, CGFloat(k.y) - r.minY); a.draw(one, p.x - r.minX, p.y - r.minY)
            b.draw(k.imgs[1], CGFloat(k.x) - r.minX, CGFloat(k.y) - r.minY)
            M.items.remove(at: i)
            M.items.append(Renderer.Item(5, [a, b], Int(r.minX), Int(r.minY), type: Renderer.typeLink, sample: 1))
        } else { return nil }
        M.items[M.items.count - 1].tag = tag
        return M
    }
}
