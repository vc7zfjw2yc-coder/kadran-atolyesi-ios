import UIKit
import CoreText

/// Renkli şerit: beş dikey renk şeridi, dört şeritte birer dev rakam. İki renk: Gün batımı ve Canlı. Ali'nin onayladığı önizlemenin ölçüleri.
/// Canlı 11 öğe: saat, dakika, gün adı, gün, ay, derece, hava simgesi, pil, nabız, adım, kalori. Zemine çizili tek bilgi ayın şekli (8 kademe).
/// Yönetici: Ali Kıyak
enum StripeFace {
    static let sunset = "Renkli şerit gün batımı", vivid = "Renkli şerit canlı"
    static let list = [sunset, vivid]

    private static let edges: [CGFloat] = [0, 88, 168, 249, 329, 410]
    private static func colors(_ n: String) -> [[CGFloat]] {
        n == sunset ? [[29, 26, 63], [107, 63, 160], [214, 69, 127], [255, 138, 76], [255, 209, 102]]
                    : [[18, 58, 90], [34, 166, 184], [53, 168, 120], [242, 221, 74], [242, 140, 40]]
    }
    private static let dark = Draw.rgb(21, 21, 26)

    /// Büyük harf yüksekliği `cap` piksel olan dar yazı
    private static func font(_ cap: CGFloat) -> UIFont {
        let f = UIFont(name: "KadranSerit-Regular", size: 100) ?? UIFont.systemFont(ofSize: 100, weight: .bold)
        return FaceLook.fit(f.withSize(cap * 100 / f.capHeight))
    }

    /// Dev rakamlar: hepsi 168 piksel yüksek, 80 piksellik kutuda ortalı
    static let cell = 80, tall = 168, pad = 8
    private static func giant(_ col: UIColor) -> [Bitmap] {
        let f = CTFontCreateWithName("KadranSerit-Regular" as CFString, 200, nil)
        return (0..<10).map { (i: Int) -> Bitmap in
            let b = Bitmap(cell, tall + 2 * pad)
            var ch = Array(String(i).utf16), g = [CGGlyph](repeating: 0, count: 1)
            guard CTFontGetGlyphsForCharacters(f, &ch, &g, 1), let p = CTFontCreatePathForGlyph(f, g[0], nil) else { return b }
            let r = p.boundingBoxOfPath, ky = CGFloat(tall) / r.height, w = min(r.width * ky, i == 1 ? 46 : 72), kx = w / r.width
            // yazı yolu yukarı doğru, çizim aşağı doğru: y ters çevrilir
            var m = CGAffineTransform(a: kx, b: 0, c: 0, d: -ky, tx: (CGFloat(cell) - w) / 2 - r.minX * kx, ty: CGFloat(pad) + r.maxY * ky)
            guard let q = p.copy(using: &m) else { return b }
            b.ctx.setFillColor(col.cgColor); b.ctx.addPath(q); b.ctx.fillPath()
            return b
        }
    }

    /// Ayın sekiz hali: şekil birkaç günde bir değişir, kadran boşuna yüklenmez
    static func moonStep(_ d: Date = Gallery.moonDay) -> Int { Int((Gallery.moonPhase(d) * 8).rounded()) % 8 }
    /// Kadran yüklendiğinden beri ayın şekli değişti mi
    static func moonOld(_ last: Date) -> Bool {
        moonStep(Calendar.current.startOfDay(for: last).addingTimeInterval(12 * 3600)) != moonStep()
    }
    private static func moon(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ col: UIColor) {
        let step = moonStep()
        c.setStrokeColor(col.withAlphaComponent(0.45).cgColor); c.setLineWidth(1.6)
        c.strokeEllipse(in: CGRect(x: x - r + 0.8, y: y - r + 0.8, width: 2 * r - 1.6, height: 2 * r - 1.6))
        guard step > 0 else { return }
        let k = CGFloat(cos(2 * Double.pi * Double(step) / 8)), waxing = step <= 4, p = UIBezierPath(), n = 48
        func edge(_ i: Int, _ outer: Bool) -> CGPoint {
            let a = CGFloat(i) / CGFloat(n) * .pi, half = r * sin(a), yy = y - r * cos(a)
            let xx = outer ? half : half * k
            return CGPoint(x: x + (waxing ? xx : -xx), y: yy)
        }
        p.move(to: edge(0, true))
        for i in 1...n { p.addLine(to: edge(i, true)) }
        for i in stride(from: n, through: 0, by: -1) { p.addLine(to: edge(i, false)) }
        p.close()
        Draw.fill(c, p, col)
    }

    static func layout(_ name: String) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, ud = UserDefaults.standard, bg = Bitmap(W, H), c = bg.ctx, t = Templates.now(), cols = colors(name)
        let ink: [UIColor] = [.white, .white, .white, dark, dark]
        // şeritler: aşağı doğru hafif koyulaşır; her şerit sağındakine gölge düşürür
        for y in 0..<H {
            let k = 1 - 0.16 * CGFloat(y) / CGFloat(H)
            for i in 0..<5 {
                c.setFillColor(Draw.rgb(cols[i][0] * k, cols[i][1] * k, cols[i][2] * k).cgColor)
                c.fillBox(CGRect(x: edges[i], y: CGFloat(y), width: edges[i + 1] - edges[i], height: 1))
            }
        }
        for e in edges[1...4] {
            for x in 0..<20 {
                let a = 0.59 * 0.5 * erfc((Double(x) - 1.5) / (7 * 2.0.squareRoot()))
                c.setFillColor(UIColor(white: 0, alpha: CGFloat(a)).cgColor); c.fillBox(CGRect(x: e + CGFloat(x), y: 0, width: 1, height: CGFloat(H)))
            }
            c.setFillColor(UIColor(white: 1, alpha: 0.27).cgColor); c.fillBox(CGRect(x: e - 1, y: 0, width: 1, height: CGFloat(H)))
        }
        var L = Renderer.Layout(bg: bg)
        let mid = (0..<5).map { (edges[$0] + edges[$0 + 1]) / 2 }

        // saat: her rakam kendi şeridinde
        let top = 251 - tall / 2 - pad
        for (type, x, col, v) in [(DataType.hour, 88, UIColor.white, t.h), (DataType.minute, 249, dark, t.m)] {
            L.items.append(Renderer.Item(6, giant(col), x, top, type: type, align: Align.left, dw: cell, dh: tall + 2 * pad, sample: v, pad2: true))
        }

        // tarih: PAZ / 27 / ARA
        let df = font(23), days = Draw.words(Renderer.days, df, .white, align: 0), mons = Draw.words(Renderer.months, df, .white, align: 0), dc = Int(mid[0]) + 2
        L.items.append(Renderer.Item(5, days.imgs, dc - days.w / 2, 216 - days.up, type: DataType.weekday, sample: t.dow))
        L.items.append(Draw.Digits(font(40), .white).item(dc, 271, DataType.day, Align.center, t.day))
        L.items.append(Renderer.Item(5, mons.imgs, dc - mons.w / 2, 308 - mons.up, type: DataType.month, sample: t.month))

        // bilgiler
        let f = font(21), light = Draw.Digits(f, .white), black = Draw.Digits(f, dark)
        func sym(_ n: [String], _ size: CGFloat, _ i: Int, _ y: CGFloat) { Gallery.symAny(bg, n, size, ink[i], cx: mid[i], cy: y) }
        // hava: simge ve derece canlı
        let icons = CreamFace.symbols.map { (n: String) -> Bitmap in
            let b = Bitmap(48, 40)
            Gallery.symAny(b, [n, "cloud.fill"], 28, .white, cx: 24, cy: 20)
            return b
        }
        let ic = Renderer.Item(5, icons, Int(mid[1]) - 24, 72 - 20, type: Weather.typeIcon, sample: WxStamp.nowSlot)
        ic.tag = "sabit_hava"
        L.items.append(ic)
        let now = ud.object(forKey: "cTemp") as? Int ?? 21, cells = Glass.cells(now), deg = Renderer.advance(f, "°")
        let right = Int(mid[1] + (CGFloat(cells * light.w) + (cells > 2 ? deg : 0)) / 2 - (cells > 2 ? deg : 0))
        let tp = light.item(right, 121, Weather.typeTemp, Align.right, now)
        tp.tag = "sabit_hava"
        L.items.append(tp)
        Renderer.drawText(bg, "°", f, CGFloat(right), 121, .white)
        // pil: "%80"
        sym(["bolt.fill"], 28, 2, 50)
        let pw = Renderer.advance(f, "%"), px = mid[2] - (pw + CGFloat(2 * light.w)) / 2
        Renderer.drawText(bg, "%", f, px, 99, .white)
        L.items.append(light.item(Int(px + pw), 99, DataType.battery, Align.left, 80))
        // ay
        moon(c, mid[3], 86, 18, dark)
        // altta nabız, adım, kalori
        sym(["heart.fill"], 28, 1, 392)
        L.items.append(light.item(Int(mid[1]), 441, DataType.heart, Align.center, 79))
        sym(["shoeprints.fill", "figure.walk"], 28, 2, 412)
        L.items.append(light.item(Int(mid[2]), 461, DataType.steps, Align.center, 7645))
        sym(["flame.fill"], 28, 3, 392)
        L.items.append(black.item(Int(mid[3]), 441, DataType.kcal, Align.center, 328))
        return L
    }
}

extension FaceCheck {
    /// (-serit): iki kadranın resmi, öğe sayısı ve dosya boyu; en geniş değerlerle de
    static func stripes(_ lines: inout [String], _ dir: URL) {
        let ud = UserDefaults.standard
        LiveText.building = ["Mamak, Misket", "Mamak", "Çankaya, Kızılay", "Çankaya"]
        defer { LiveText.building = nil }
        lines.append("SERIT|yazı tipi|\(UIFont(name: "KadranSerit-Regular", size: 20) != nil)|toplam=\(Gallery.all.count)")
        for (n, name) in StripeFace.list.enumerated() {
            guard let t = Gallery.all.first(where: { $0.name == name })?.template else { lines.append("SERIT|\(name)|YOK"); continue }
            for (i, v) in [(8, 3), (-12, 73), (24, 0)].enumerated() {
                ud.set(v.0, forKey: "cTemp"); ud.set(v.1, forKey: "cCode")
                var d = Design(); d.template = t; d.showWxTime = false; d.wxShort = true; d.showLoc = true; d.showMissed = true
                let L = Renderer.layout(d, photo: nil), b = Renderer.bakeSet(L), live = L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count
                let v: [Int: [Int]] = [DataType.hour: [19, 0, 23], DataType.minute: [49, 26, 58], DataType.battery: [80, 100, 7], DataType.heart: [79, 128, 0],
                                       DataType.steps: [7645, 24680, 12], DataType.kcal: [328, 1840, 5]]
                for it in L.items { if let a = v[it.type], it.kind == 6 { it.sample = a[i] } }
                let size = Renderer.buildFile(d, photo: nil).count
                lines.append("SERIT|\(name)|\(i)|no=\(FaceNumber.of(t) ?? 0)|şablon=\(t)|bölüm=\(GalleryGroup.place(Gallery.all.first { $0.template == t }!).sub)|öğe=\(live)|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|küçültme=\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped.joined(separator: ","))|" + L.items.map { "\($0.type):\($0.tag ?? "-")" }.joined(separator: " "))
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-serit-\(n)-\(i).png")) }
            }
        }
        reloads(&lines, only: Set(StripeFace.list))
    }
}
