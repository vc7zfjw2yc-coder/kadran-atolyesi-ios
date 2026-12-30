import UIKit

/// Yüklemesiz sayacın küçük hâli: kadranın en boş yerinde "12:41 Çay" şeridi. Kapalıyken yerinde kadranın kendi resmi görünür. Yönetici: Ali Kıyak
enum HideStrip {
    static var room: Int { HideTimer.way ? 10 : 11 }
    /// Şerit büyük (1,5 kat) ya da eski boyunda: büyük sığmazsa küçüğü konur
    struct Size { let k: CGFloat, W: Int, H: Int, w: Int, h: Int, m: Int, s: Int }
    static let big = Size(k: 1.5, W: 308, H: 93, w: 38, h: 66, m: 14, s: 100), small = Size(k: 1, W: 205, H: 62, w: 25, h: 44, m: 9, s: 67)
    /// Parmakla seçilen yer (kadran başına, sol üst köşe). Canlı bir öğeye denk gelirse en yakın boş yere oturur
    static func place(_ t: Int) -> (x: Int, y: Int)? {
        guard let a = (UserDefaults.standard.dictionary(forKey: "stripPos") as? [String: [Int]])?[String(t)], a.count == 2 else { return nil }
        return (a[0], a[1])
    }
    static func setPlace(_ t: Int, _ p: (x: Int, y: Int)?) {
        var d = UserDefaults.standard.dictionary(forKey: "stripPos") as? [String: [Int]] ?? [:]
        d[String(t)] = p.map { [$0.x, $0.y] }
        UserDefaults.standard.set(d, forKey: "stripPos")
    }

    private static func count(_ L: Renderer.Layout) -> Int { let b = Renderer.bakeSet(L); return L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count }
    private static func images(_ L: Renderer.Layout) -> Int { Set(L.items.flatMap { $0.imgs.map { ObjectIdentifier($0) } }).count + 2 }

    static func embed(_ L0: inout Renderer.Layout, _ s: Design) -> Bool {
        // Ali küçük boyu istedi (29.12.2026). Büyük boya dönmek için önce embed(&L0, s, big) denenir
        return embed(&L0, s, small)
    }
    private static func embed(_ L0: inout Renderer.Layout, _ s: Design, _ z: Size) -> Bool {
        let sc = z.k, W = z.W, H = z.H, w = z.w, h = z.h
        var L = L0
        HideTimer.cut = []; HideTimer.extra = 0
        func fail(_ n: Int) -> Bool { HideTimer.extra = n; HideTimer.cut = []; return false }
        // "Cevapsız arama" yazısı şeridin dakika rakamlarıyla aynı kanalı kullanır. Cevapsız uyarısı açıksa sayı uyarı olarak çıkar, yazı kaldırılır
        if HideTimer.alerts.contains(.cevapsiz), L.items.contains(where: { $0.tag == "cevapsiz" }) { L.items.removeAll { $0.tag == "cevapsiz" }; HideTimer.cut.append("Cevapsız yazısı (uyarı olarak çıkar)") }
        guard !L.items.contains(where: { $0.type == LiveText.typeMissed && $0.kind == 6 }), !LiveSky.has(L) else { return fail(1) }
        // dosya çok büyükse sayaç kadrandan çıkmasın: önce sonradan eklenen yazı ve simgeler çıkar
        if HideTimer.slim > 4 {
            for (g, n) in FaceExtras.removable where L.items.contains(where: { $0.tag == g }) { L.items.removeAll { $0.tag == g }; HideTimer.cut.append(n) }
            if L.items.contains(where: { $0.kind == 5 && $0.type == Renderer.typeLink }) { L.items.removeAll { $0.kind == 5 && $0.type == Renderer.typeLink }; HideTimer.cut.append("Bağlantı simgesi") }
        }
        if count(L) > room { WxStamp.mergeShort(&L) }
        for (g, n) in FaceExtras.removable where count(L) > room && L.items.contains(where: { $0.tag == g }) { L.items.removeAll { $0.tag == g }; HideTimer.cut.append(n) }
        if count(L) > room, L.items.contains(where: { $0.kind == 5 && $0.type == Renderer.typeLink }) { L.items.removeAll { $0.kind == 5 && $0.type == Renderer.typeLink }; HideTimer.cut.append("Bağlantı simgesi") }
        // yazısı ya da oku zemine çizili olan kadranda saat silinirse yarım kalır: orada sayaç yüklemeli açılsın
        for (g, n) in [("havasaat", "Hava güncellendi"), ("havakisa", "Hava saati")] where !HideTimer.way && count(L) > room && L.items.contains(where: { $0.tag == g && $0.kind == 4 }) { L.items.removeAll { $0.tag == g }; HideTimer.cut.append(n) }
        guard count(L) <= room else { return fail(count(L) - room) }
        // resim sınırı (110): rakamlar 16, kapalı hâl ve Bitti 2, her uyarı ve ad bir resim. Yer darsa son adlar yazılmaz, onlarda "Sayaç" çıkar
        for (g, n) in FaceExtras.removable where 110 - images(L) - 18 - (HideTimer.way ? 6 : 0) - HideTimer.alerts.count < 1 && L.items.contains(where: { $0.tag == g }) { L.items.removeAll { $0.tag == g }; HideTimer.cut.append(n) }
        let spare = 110 - images(L) - 18 - (HideTimer.way ? 6 : 0) - HideTimer.alerts.count
        if spare < 1, !HideTimer.alerts.isEmpty, HideTimer.slim < 7 {
            // resim sınırı doldu: uyarılar azalır, sayaç kalır
            let was = HideTimer.slim
            HideTimer.slim = max(4, was + 1)
            let ok = embed(&L0, s, z)
            HideTimer.slim = ok ? HideTimer.slim : was
            return ok
        }
        guard spare >= 1 else { return fail(1) }
        let still = Renderer.bakeSet(L), old = L.bg.copy()
        for it in L.items where still.contains(ObjectIdentifier(it)) { old.draw(it.imgs[0], CGFloat(it.x), CGFloat(it.y)) }
        guard let at = spot(old, L.items.filter { !still.contains(ObjectIdentifier($0)) }, place(s.template), z) else { return fail(1) }

        let x = at.x, y = at.y, top = y + (H - h) / 2, m1 = x + z.m, s1 = x + z.s
        let down = old.copy(), c = down.ctx, box = CGRect(x: x, y: y, width: W, height: H), shut = Gallery.crop(old, box)
        let look = StripLook.theme(shut, Renderer.compose(L)), ground = look.panel
        func panel(_ c: CGContext, _ r: CGRect) { c.setFillColor(ground.cgColor); c.addPath(UIBezierPath(roundedRect: r, cornerRadius: 20 * sc).cgPath); c.fillPath() }
        panel(c, box)
        for q in [26, 39] as [CGFloat] { Draw.dot(c, CGFloat(x) + 63 * sc, CGFloat(y) + q * sc, 2.1 * sc, 2.1 * sc, look.digit) }
        let f = UIFont.systemFont(ofSize: 40 * sc, weight: .light), t = Templates.now(), sec = Calendar(identifier: .gregorian).component(.second, from: Date())
        func glyph(_ v: Int, _ wide: Int? = nil) -> Bitmap {
            let b = Bitmap(wide ?? w, h), u = "\(v)"
            b.ctx.setFillColor(ground.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
            Renderer.drawText(b, u, f, (CGFloat(w) - Renderer.advance(f, u)) / 2, 36 * sc, look.digit)
            return b
        }
        let ten: [Bitmap] = (0..<10).map { (i: Int) -> Bitmap in glyph(i) }, units: [Bitmap] = Array(ten.reversed())
        let low: [Bitmap] = (0..<6).map { (i: Int) -> Bitmap in glyph(5 - i, 2 * w) }, tens = low + [Bitmap](repeating: low[5], count: 4)
        var a: [Renderer.Item] = []
        a.append(Renderer.Item(6, units, s1, top, type: 14, align: Align.left, dw: w, dh: h, sample: sec, pad2: true))
        a.append(Renderer.Item(6, tens, s1, top, type: 14, align: Align.left, dw: 2 * w, dh: h, sample: sec, pad2: true))
        a.append(Renderer.Item(6, ten, m1 + 2 * w, top, type: LiveText.typeMissed, align: Align.right, dw: w, dh: h, sample: WayFinder.sample ?? 12))
        // arabanın oku: sayının birler hanesi; onlar hanesi hep örtülüdür
        let ac = Int(40 * sc), ax = Int(160 * sc), ay = (H - Int(40 * sc)) / 2
        if HideTimer.way { a.insert(Renderer.Item(6, HideTimer.arrows(ac, look.digit), x + ax - ac, y + ay, type: LiveText.typeMissed, align: Align.left, dw: ac, dh: ac, sample: WayFinder.sample ?? 32), at: 0) }
        // örtü: kapalıyken kadranın kendisi; açıkken saniyenin taşan hanesini kapatır, adı yazar
        let list = Array(HideTimer.names().prefix(spare))
        var all = [Bitmap](repeating: shut, count: 10)
        for (k, n) in list.enumerated() {
            let b = Bitmap(W, H)
            b.ctx.setFillColor(ground.cgColor); b.ctx.fill(CGRect(x: z.s + 2 * w, y: 4, width: 2 * w, height: H - 8))
            // alttaki ok sayacın dakikasıyla da değişir: sayaçta görünmesin
            if HideTimer.way { b.ctx.fill(CGRect(x: ax - ac, y: ay, width: 2 * ac, height: ac)) }
            var q = 19 * sc
            while q > 11, Renderer.advance(UIFont.systemFont(ofSize: q, weight: .semibold), n.0) > 70 * sc { q -= 0.5 }
            Draw.text(b, n.0, UIFont.systemFont(ofSize: q, weight: .semibold), 160 * sc, CGFloat(H) / 2 + q * 0.36, look.name(n.1))
            all[HideTimer.over - 1 - k] = b
        }
        let end = Bitmap(W, H)
        panel(end.ctx, CGRect(x: 0, y: 0, width: W, height: H))
        Gallery.symAny(end, ["checkmark"], 26 * sc, look.name(Draw.rgb(255, 150, 50)), cx: 62 * sc, cy: CGFloat(H) / 2)
        Draw.text(end, "Bitti", UIFont.systemFont(ofSize: 30 * sc, weight: .semibold), 122 * sc, CGFloat(H) / 2 + 11 * sc, look.digit)
        all[HideTimer.over] = end
        // uyarılar
        for (k, al) in HideTimer.alerts.enumerated() {
            let b = Bitmap(W, H), t = look.on(al.tint), l = al.lines
            panel(b.ctx, CGRect(x: 0, y: 0, width: W, height: H))
            func line(_ u: String, _ size: CGFloat, _ lx: CGFloat, _ ly: CGFloat, _ room: CGFloat, _ col: UIColor) {
                var q = size * sc
                while q > 11, Renderer.advance(UIFont.systemFont(ofSize: q, weight: .semibold), u) > room * sc { q -= 0.5 }
                Renderer.drawText(b, u, UIFont.systemFont(ofSize: q, weight: .semibold), lx * sc, ly * sc, col)
            }
            if al == .yon {
                // "300 metre içinde →": yüzler hanesi ve ok canlı
                b.ctx.clear(CGRect(x: z.m, y: (H - h) / 2, width: w, height: h))
                for q in 1...2 { b.draw(ten[0], CGFloat(z.m + q * w), CGFloat((H - h) / 2)) }
                b.ctx.clear(CGRect(x: ax, y: ay, width: ac, height: ac))
                line("metre", 16, 91, 28, 64, look.digit); line(l.1, 16, 91, 49, 64, look.digit)
            } else if al.number {
                // sayı dakika rakamlarının yerinde görünür: orası açık bırakılır
                b.ctx.clear(CGRect(x: z.m, y: (H - h) / 2, width: 2 * w, height: h))
                if al.clock {
                    for q in [26, 39] as [CGFloat] { Draw.dot(b.ctx, 63 * sc, q * sc, 2.1 * sc, 2.1 * sc, look.digit) }
                    for q in 0..<2 { b.draw(ten[0], CGFloat(z.s + q * w), CGFloat((H - h) / 2)) }
                    line(l.0, 15, 122, 28, 76, look.digit); line(l.1, 14, 122, 47, 76, t)
                } else {
                    line(l.0, 18, 67, 28, 92, look.digit); line(l.1, 18, 67, 49, al == .pil ? 130 : 92, t)
                    Gallery.symAny(b, al.symbols, (al == .pil ? 17 : 24) * sc, t, cx: 181 * sc, cy: al == .pil ? 21 * sc : CGFloat(H) / 2)
                }
            } else {
                Gallery.symAny(b, al.symbols, 26 * sc, t, cx: 31 * sc, cy: CGFloat(H) / 2)
                line(l.0, 22, 60, 29, 136, look.digit); line(l.1, 17, 60, 50, 136, t)
            }
            all[HideTimer.cityMax + k] = b
        }
        a.append(Renderer.Item(6, all, x, y, type: LiveText.typeCity, align: Align.left, dw: W, dh: H, sample: HideTimer.show ?? LiveText.index(LiveText.cities)))
        for it in a { it.tag = HideTimer.tag }
        L.bg = down
        L.items = a + L.items.filter { !still.contains(ObjectIdentifier($0)) }
        L0 = L
        return true
    }

    /// Canlı öğelere değmeyen, çizimi en sade yer. Yuvarlak köşelere girmez
    private static func spot(_ b: Bitmap, _ live: [Renderer.Item], _ want: (x: Int, y: Int)?, _ z: Size) -> (x: Int, y: Int)? {
        let W = z.W, H = z.H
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
            for x in stride(from: side, through: FW - W - side, by: 4) where sum(busy, x, y) == 0 {
                if let w = want {   // seçilen yere en yakın boş yer
                    let d = (x - w.x) * (x - w.x) + (y - w.y) * (y - w.y)
                    if best == nil || d < best!.0 { best = (d, x, y) }
                    continue
                }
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
        let keepA = StripAlert.enabled; StripAlert.enabled = StripAlert.listed
        defer { StripAlert.enabled = keepA }
        var ok = 0, no = 0, sheet: [UIImage] = [], names: [String] = [], page = 0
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
                // bütün uyarılar açıkken; ok varsa kartı "300 m içinde, sağ" ile çizilir
                HideTimer.slim = 0
                let slots = LiveText.state(Renderer.layout(d, photo: nil)).slots, arrow = slots.firstIndex(of: "yon")
                HideTimer.show = arrow.map { HideTimer.cityMax + $0 } ?? HideTimer.over - 2; WayFinder.sample = arrow == nil ? nil : 32
                let L = Renderer.layout(d, photo: nil)
                HideTimer.show = nil; WayFinder.sample = nil
                let b = Renderer.bakeSet(L), n = L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count
                let has = LiveText.state(L).timer
                if has { ok += 1 } else { no += 1 }
                var size = 0, imgs = 0, left = has
                var final: [String] = []
                if has { size = Renderer.buildFile(d, photo: nil).count; imgs = FaceBuilder.lastImageCount; left = !Renderer.lastDropped.contains("Yüklemesiz sayaç"); final = LiveText.state(Renderer.layout(d, photo: nil)).slots }
                lines.append("OKLU|\(t.template)|\(FaceNumber.of(t.template) ?? 0)|\(t.name)|sayaç=\(left)|ok=\(final.contains("yon"))|\(final.count)|bayt=\(size)|resim=\(imgs)|\(Renderer.lastSqueeze)")
                HideTimer.slim = 0
                lines.append("ŞERİT|\(t.template)|\(t.name)|\(has ? "var" : "yok")|öğe=\(n)|fazla=\(HideTimer.extra)|çıkan=\(HideTimer.cut.joined(separator: ","))|bayt=\(size)|resim=\(imgs)|\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped.joined(separator: ","))|\(left)")
                if has { sheet.append(UIImage(cgImage: Renderer.compose(L).cgImage)); names.append(t.name); if sheet.count == 40 { flush() } }
            }
        }
        flush()
        lines.append("ŞERİT|toplam|sığan=\(ok)|sığmayan=\(no)")
        if let t = Gallery.all.first(where: { $0.name == MarkFace.name })?.template {
            StripAlert.enabled = [.pil, .cevapsiz, .yagmur, .telefon]
            for k in 2...9 {
                var d = Design(); d.template = t
                HideTimer.show = k
                let L = Renderer.layout(d, photo: nil)
                HideTimer.show = nil
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-uyari-\(k).png")) }
            }
            // paket: uyarı doğru yere mi gidiyor; yer: seçilen yere mi oturuyor
            var st = LiveText.State(); st.timer = true; st.slots = HideTimer.alerts.map { $0.key }
            for a in StripAlert.allCases {
                ud.set(a.rawValue, forKey: "stripTest"); ud.set(Date().addingTimeInterval(60), forKey: "stripTestTo")
                lines.append("ŞERİT|uyarı|\(a.rawValue)|\(LiveText.patch([0x1d, 5, 1, 7, 7, 7, 7], st))")
            }
            ud.removeObject(forKey: "stripTest"); MissedCalls.count = 0; ud.set([Int](repeating: 3, count: 12), forKey: "hCodes"); ud.set([Int](repeating: 10, count: 12), forKey: "hPop")
            lines.append("ŞERİT|uyarı|boş|\(StripAlert.cevapsiz.value() as Any)|\(StripAlert.rain() as Any)")
            // yağış: beklenen saat ve %80 üstü; saat gelince kalkar; altı uyarı açıkken tek resim
            let day = Calendar.current.startOfDay(for: Date())
            ud.set(8, forKey: "hStart"); ud.set([3, 3, 3, 61, 73, 3, 3, 3, 3, 3, 3, 3], forKey: "hCodes")
            for (p, hm) in [(70, 485), (90, 485), (55, 485), (70, 425), (70, 605), (90, 300)] {
                ud.set([5, 10, 20, p, p, 10, 5, 0, 0, 0, 0, 0], forKey: "hPop")
                let at = day.addingTimeInterval(Double(hm) * 60)
                lines.append("ŞERİT|yağış|%\(p)|\(hm / 60):\(hm % 60)|\(StripAlert.rain(at).map { "\($0.hour):00 %\($0.chance)" } ?? "yok")|\(StripAlert.current(st.slots, at).map { "\($0.0),\($0.1)" } ?? "yok")")
            }
            StripAlert.enabled = StripAlert.listed
            lines.append("ŞERİT|altısı|\(HideTimer.alerts.map { $0.key })|\(HideTimer.names().map { $0.0 })")
            StripAlert.enabled = [.pil, .cevapsiz, .yagmur]
            lines.append("ŞERİT|adlar|\(HideTimer.names().map { $0.0 })")
        }
        for (i, n) in ["Hava ekranı", "Krem analog", "Orman", "Bayrak kırmızısı", "Turuncu saniye", "Yazılı analog"].enumerated() {
            guard let t = Gallery.all.first(where: { $0.name == n })?.template else { continue }
            for (j, set) in [(0, (-1, -1)), (1, (1, 2))] {
                StripLook.ink = set.0; StripLook.panel = set.1
                if j == 1 { HideStrip.setPlace(t, (100, 420)) }
                var d = Design(); d.template = t
                HideTimer.show = HideTimer.over - 2
                let L = Renderer.layout(d, photo: nil)
                HideTimer.show = nil
                let it = L.items.first { $0.tag == HideTimer.tag && $0.type == LiveText.typeCity }
                lines.append("ŞERİT|yer|\(n)|\(j)|\(it?.x ?? -1),\(it?.y ?? -1)")
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-renk-\(i)-\(j).png")) }
                HideStrip.setPlace(t, nil)
            }
        }
        StripLook.ink = -1; StripLook.panel = -1
        HideTimer.on = false
    }
}
