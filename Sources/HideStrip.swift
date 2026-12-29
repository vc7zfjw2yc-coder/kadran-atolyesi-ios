import UIKit

/// Yüklemesiz sayacın küçük hâli: kadranın en boş yerinde "12:41 Çay" şeridi. Kapalıyken yerinde kadranın kendi resmi görünür. Design: Ali Kıyak
enum HideStrip {
    /// Şeridin ölçüleri. Saat 205'ten geniş canlı resmi açamaz: büyük şeridin örtüsü iki parçadır (bir öğe fazla)
    struct Size { let W: Int, H: Int, w: Int, h: Int, pad: Int, gap: Int, font: CGFloat, base: CGFloat, name: CGFloat, dot: CGFloat, tiles: Int
        var room: Int { 12 - tiles }
        var s1: Int { pad + 2 * w + gap }
    }
    static let small = Size(W: 205, H: 62, w: 30, h: 44, pad: 8, gap: 12, font: 48, base: 39, name: 19, dot: 2.4, tiles: 1)
    static let large = Size(W: 290, H: 86, w: 43, h: 64, pad: 10, gap: 14, font: 69, base: 56, name: 26, dot: 3.4, tiles: 2)
    /// Yer varsa büyük yazılsın
    static var big: Bool { get { UserDefaults.standard.object(forKey: "hideBig") as? Bool ?? true } set { UserDefaults.standard.set(newValue, forKey: "hideBig") } }
    private static let ground = Draw.rgb(16, 16, 16)

    private static func count(_ L: Renderer.Layout) -> Int { let b = Renderer.bakeSet(L); return L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count }
    private static func images(_ L: Renderer.Layout) -> Int { Set(L.items.flatMap { $0.imgs.map { ObjectIdentifier($0) } }).count + 2 }

    static func embed(_ L0: inout Renderer.Layout, _ s: Design) -> Bool {
        HideTimer.cut = []; HideTimer.extra = 0
        func fail(_ n: Int) -> Bool { HideTimer.extra = n; HideTimer.cut = []; return false }
        guard !L0.items.contains(where: { $0.type == LiveText.typeMissed && $0.kind == 6 }), !LiveSky.has(L0) else { return fail(1) }
        // önce büyük: sığmıyorsa bağlantı simgesi, o da yetmezse hava saati kalkar
        if big {
            var L = L0, gone: [String] = []
            for step in 0..<3 {
                if step == 1 {
                    guard L.items.contains(where: { $0.kind == 5 && $0.type == Renderer.typeLink }) else { continue }
                    L.items.removeAll { $0.kind == 5 && $0.type == Renderer.typeLink }; gone.append("Bağlantı simgesi")
                }
                if step == 2 {
                    guard L.items.contains(where: { $0.tag == "havakisa" && $0.kind == 4 }) else { continue }
                    L.items.removeAll { $0.tag == "havakisa" }; gone.append("Hava saati")
                }
                if put(&L, large) { HideTimer.cut = gone; L0 = L; return true }
            }
        }
        var L = L0
        let room = small.room
        if count(L) > room { WxStamp.mergeShort(&L) }
        for (g, n) in FaceExtras.removable where count(L) > room && L.items.contains(where: { $0.tag == g }) { L.items.removeAll { $0.tag == g }; HideTimer.cut.append(n) }
        if count(L) > room, L.items.contains(where: { $0.kind == 5 && $0.type == Renderer.typeLink }) { L.items.removeAll { $0.kind == 5 && $0.type == Renderer.typeLink }; HideTimer.cut.append("Bağlantı simgesi") }
        // yazısı ya da oku zemine çizili olan kadranda saat silinirse yarım kalır: orada sayaç yüklemeli açılsın
        for (g, n) in [("havasaat", "Hava güncellendi"), ("havakisa", "Hava saati")] where count(L) > room && L.items.contains(where: { $0.tag == g && $0.kind == 4 }) { L.items.removeAll { $0.tag == g }; HideTimer.cut.append(n) }
        guard put(&L, small) else { return fail(max(1, count(L) - room)) }
        L0 = L
        return true
    }

    /// Şeridi yerleştirir; yer, öğe ya da resim sınırı elvermezse hiçbir şey değişmez
    private static func put(_ L: inout Renderer.Layout, _ z: Size) -> Bool {
        // resim sınırı (110): sayaç en çok 23 resim ekler, ikinci parça 6 daha
        guard count(L) <= z.room, images(L) + 17 + 6 * z.tiles <= 110 else { return false }
        let still = Renderer.bakeSet(L), old = L.bg.copy()
        for it in L.items where still.contains(ObjectIdentifier(it)) { old.draw(it.imgs[0], CGFloat(it.x), CGFloat(it.y)) }
        guard let at = spot(old, L.items.filter { !still.contains(ObjectIdentifier($0)) }, z.W, z.H) else { return false }

        let W = z.W, H = z.H, w = z.w, h = z.h, x = at.x, y = at.y, top = y + (H - h) / 2, m1 = x + z.pad, s1 = x + z.s1, mid = CGFloat(H) / 2
        let down = old.copy(), c = down.ctx, box = CGRect(x: x, y: y, width: W, height: H)
        func panel(_ c: CGContext, _ r: CGRect) { c.setFillColor(ground.cgColor); c.addPath(UIBezierPath(roundedRect: r, cornerRadius: mid * 0.65).cgPath); c.fillPath() }
        panel(c, box)
        for q in [-0.17, 0.17] as [CGFloat] { Draw.dot(c, CGFloat(s1) - CGFloat(z.gap) / 2, CGFloat(top) + CGFloat(h) * (0.56 + q), z.dot, z.dot, .white) }
        let f = UIFont.systemFont(ofSize: z.font, weight: .light), t = Calendar(identifier: .gregorian).component(.second, from: Date())
        func glyph(_ v: Int, _ wide: Int) -> Bitmap {
            let b = Bitmap(wide, h), u = "\(v)"
            b.ctx.setFillColor(ground.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
            Renderer.drawText(b, u, f, (CGFloat(w) - Renderer.advance(f, u)) / 2, z.base, .white)
            return b
        }
        let ten: [Bitmap] = (0..<10).map { (i: Int) -> Bitmap in glyph(i, w) }, units: [Bitmap] = Array(ten.reversed())
        let tens: [Bitmap] = (0..<10).map { (i: Int) -> Bitmap in glyph(max(0, 5 - i), 2 * w) }
        var a: [Renderer.Item] = []
        a.append(Renderer.Item(6, units, s1, top, type: 14, align: Align.left, dw: w, dh: h, sample: t, pad2: true))
        a.append(Renderer.Item(6, tens, s1, top, type: 14, align: Align.left, dw: 2 * w, dh: h, sample: t, pad2: true))
        a.append(Renderer.Item(6, ten, m1 + 2 * w, top, type: LiveText.typeMissed, align: Align.right, dw: w, dh: h, sample: 12))
        // örtü: kapalıyken kadranın kendisi; açıkken saniyenin taşan hanesini kapatır, adı yazar
        let list = HideTimer.names(), shut = Gallery.crop(old, box), free = CGFloat(2 * w - 4), over = z.s1 + 2 * w
        var all = [Bitmap](repeating: shut, count: 10)
        for (k, n) in list.enumerated() {
            let b = Bitmap(W, H)
            b.ctx.setFillColor(ground.cgColor); b.ctx.fill(CGRect(x: over, y: 4, width: min(2 * w, W - over), height: H - 8))
            var q = z.name
            while q > 11, Renderer.advance(UIFont.systemFont(ofSize: q, weight: .semibold), n.0) > free { q -= 0.5 }
            Draw.text(b, n.0, UIFont.systemFont(ofSize: q, weight: .semibold), CGFloat(over + w), mid + q * 0.36, n.1)
            all[HideTimer.over - 1 - k] = b
        }
        let end = Bitmap(W, H), e = mid / 31
        panel(end.ctx, CGRect(x: 0, y: 0, width: W, height: H))
        Gallery.symAny(end, ["checkmark"], 26 * e, Draw.rgb(255, 150, 50), cx: CGFloat(W) / 2 - 41 * e, cy: mid)
        Draw.text(end, "Bitti", UIFont.systemFont(ofSize: 30 * e, weight: .semibold), CGFloat(W) / 2 + 20 * e, mid + 11 * e, .white)
        all[HideTimer.over] = end
        let part = W / z.tiles, now = HideTimer.show ?? LiveText.index(LiveText.cities)
        for i in 0..<z.tiles {
            let r = CGRect(x: i * part, y: 0, width: part, height: H)
            var made: [ObjectIdentifier: Bitmap] = [:]
            let imgs: [Bitmap] = z.tiles == 1 ? all : all.map { (b: Bitmap) -> Bitmap in
                if let m = made[ObjectIdentifier(b)] { return m }
                let m = Gallery.crop(b, r); made[ObjectIdentifier(b)] = m
                return m
            }
            a.append(Renderer.Item(6, imgs, x + i * part, y, type: LiveText.typeCity, align: Align.left, dw: part, dh: H, sample: now))
        }
        for it in a { it.tag = HideTimer.tag }
        L.bg = down
        L.items = a + L.items.filter { !still.contains(ObjectIdentifier($0)) }
        return true
    }

    /// Canlı öğelere değmeyen, çizimi en sade yer. Yuvarlak köşelere girmez
    private static func spot(_ b: Bitmap, _ live: [Renderer.Item], _ W: Int, _ H: Int) -> (x: Int, y: Int)? {
        let st = 3, FW = Renderer.W, FH = Renderer.H, gw = FW / st, gh = FH / st, sw = gw + 1
        var busy = [Int](repeating: 0, count: sw * (gh + 1)), edge = busy
        var hit = [Bool](repeating: false, count: gw * gh)
        for it in live {
            if it.kind == 6 || it.kind == 4 {
                let r = Renderer.box(it).insetBy(dx: -4, dy: -4)
                for gy in max(0, Int(r.minY) / st)..<max(1, min(gh, Int(r.maxY) / st + 1)) where gy < gh { for gx in max(0, Int(r.minX) / st)..<max(1, min(gw, Int(r.maxX) / st + 1)) where gx < gw { hit[gy * gw + gx] = true } }
            } else if it.kind == 5 {
                // halka gibi büyük resimlerin içi boş olabilir: yalnız çizili yerler sayılır
                for im in it.imgs {
                    let p = im.pixels()
                    var yy = 0
                    while yy < im.h { var xx = 0
                        while xx < im.w {
                            if p[yy * im.w + xx] >> 24 > 30 { let gx = (it.x + xx) / st, gy = (it.y + yy) / st; if gx >= 0, gy >= 0, gx < gw, gy < gh { hit[gy * gw + gx] = true } }
                            xx += 2 }
                        yy += 2 }
                }
            }
        }
        let px = b.pixels()
        func lum(_ gx: Int, _ gy: Int) -> Int { let v = px[gy * st * FW + gx * st]; return (Int((v >> 16) & 0xff) * 30 + Int((v >> 8) & 0xff) * 59 + Int(v & 0xff) * 11) / 100 }
        let light = (0..<(gw * gh)).map { lum($0 % gw, $0 / gw) }
        for gy in 0..<gh { for gx in 0..<gw {
            let i = gy * gw + gx, k = (gy + 1) * sw + gx + 1
            let d = max(gx + 1 < gw ? abs(light[i + 1] - light[i]) : 0, gy + 1 < gh ? abs(light[i + gw] - light[i]) : 0)
            busy[k] = (hit[i] ? 1 : 0) + busy[k - 1] + busy[k - sw] - busy[k - sw - 1]
            edge[k] = (d > 28 ? 1 : 0) + edge[k - 1] + edge[k - sw] - edge[k - sw - 1]
        } }
        func sum(_ t: [Int], _ x: Int, _ y: Int) -> Int {
            let x0 = x / st, y0 = y / st, x1 = min(gw, (x + W) / st + 1), y1 = min(gh, (y + H) / st + 1)
            return t[y1 * sw + x1] - t[y0 * sw + x1] - t[y1 * sw + x0] + t[y0 * sw + x0]
        }
        let analog = live.contains { $0.kind == 8 }
        var best: (Int, Int, Int)?
        for y in stride(from: 10, through: FH - H - 10, by: 4) {
            // ekranın köşe yarıçapı 92
            let near = min(y, FH - y - H), u = Double(max(0, 92 - near)), side = 6 + Int(92 - (92 * 92 - u * u).squareRoot())
            for x in stride(from: side, through: max(side - 1, FW - W - side), by: 4) where sum(busy, x, y) == 0 {
                var c = sum(edge, x, y) * 3 + abs(x + W / 2 - FW / 2) / 3
                // ibrelerin en çok geçtiği yer göbeğin çevresi
                if analog { let d = hypot(Double(x + W / 2 - FW / 2), Double(y + H / 2 - FH / 2)); c += Int(max(0, 170 - d)) }
                if best == nil || c < best!.0 { best = (c, x, y) }
            }
        }
        return best.map { ($0.1, $0.2) }
    }
}

extension FaceCheck {
    /// (-serit) bütün kadranlarda yüklemesiz sayaç: sığıyor mu, nereye konuyor
    static func strips(_ lines: inout [String], _ dir: URL) {
        let ud = UserDefaults.standard
        if ud.object(forKey: "xAt") == nil { ud.set(Date(), forKey: "xAt") }
        if ud.string(forKey: "xCity") == nil { ud.set("Mamak", forKey: "xCity") }
        Timers.list = [MyTimer(name: "Çay", minutes: 12, icon: 0, color: 0), MyTimer(name: "Fırın", minutes: 40, icon: 1, color: 1)]
        HideTimer.on = true
        var ok = 0, no = 0, wide = 0, sheet: [UIImage] = [], names: [String] = [], page = 0
        func flush() {
            guard !sheet.isEmpty else { return }
            let r = UIGraphicsImageRenderer(size: CGSize(width: 8 * 214, height: 5 * 290), format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }())
            let im = r.image { c in
                UIColor.darkGray.setFill(); c.fill(CGRect(x: 0, y: 0, width: 8 * 214, height: 5 * 290))
                for (i, p) in sheet.enumerated() {
                    let x = CGFloat(i % 8) * 214 + 4, y = CGFloat(i / 8) * 290 + 4
                    p.draw(in: CGRect(x: x, y: y, width: 205, height: 251))
                    (names[i] as NSString).draw(at: CGPoint(x: x, y: y + 255), withAttributes: [.font: UIFont.systemFont(ofSize: 15), .foregroundColor: UIColor.white])
                }
            }
            try? im.jpegData(compressionQuality: 0.8)?.write(to: dir.appendingPathComponent(String(format: "zz-serit-%02d.jpg", page)))
            page += 1; sheet = []; names = []
        }
        for t in Gallery.all where !HideTimer.apart(t.template) {
            autoreleasepool {
                var d = Design(); d.template = t.template
                HideTimer.show = HideTimer.over - 4
                let L = Renderer.layout(d, photo: nil)
                HideTimer.show = nil
                let b = Renderer.bakeSet(L), n = L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count
                let has = LiveText.state(L).timer
                let bigOne = L.items.contains { $0.tag == HideTimer.tag && $0.dh > HideStrip.small.H }
                if has { ok += 1; if bigOne { wide += 1 } } else { no += 1 }
                var size = 0, imgs = 0, left = has
                if has { size = Renderer.buildFile(d, photo: nil).count; imgs = FaceBuilder.lastImageCount; left = !Renderer.lastDropped.contains("Yüklemesiz sayaç") }
                lines.append("ŞERİT|\(t.template)|\(t.name)|\(has ? "var" : "yok")|öğe=\(n)|fazla=\(HideTimer.extra)|çıkan=\(HideTimer.cut.joined(separator: ","))|bayt=\(size)|resim=\(imgs)|\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped.joined(separator: ","))|\(left)|\(bigOne ? "büyük" : "küçük")")
                if has { sheet.append(UIImage(cgImage: Renderer.compose(L).cgImage)); names.append(t.name); if sheet.count == 40 { flush() } }
            }
        }
        flush()
        lines.append("ŞERİT|toplam|sığan=\(ok)|büyük=\(wide)|sığmayan=\(no)")
        // Yazılı analog: dijital saat, pil, bağlantı ve hava saati açıkken
        if let t = Gallery.all.first(where: { $0.name == MarkFace.name })?.template {
            for (n, k) in [("kapali", nil), ("cay", 5), ("bitti", 9)] as [(String, Int?)] {
                var d = Design(); d.template = t
                for e in ["digi", "battery", "link", "wxshort", "loc"] { d.setExtra(e, true) }
                HideTimer.show = k
                let L = Renderer.layout(d, photo: nil), b = Renderer.bakeSet(L)
                HideTimer.show = nil
                if k == nil { lines.append("ŞERİT|ali|öğe=\(L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count)|çıkan=\(HideTimer.cut)|bayt=\(Renderer.buildFile(d, photo: nil).count)|resim=\(FaceBuilder.lastImageCount)|\(Renderer.lastSqueeze)") }
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-ali-\(n).png")) }
            }
        }
        HideTimer.on = false
    }
}
