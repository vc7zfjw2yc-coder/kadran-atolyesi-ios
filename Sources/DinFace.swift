import UIKit

/// Turuncu saniye: Ali'nin gönderdiği resmin aynısı. Siyah zemin, ince DIN yazılı saat, koyu gri ibreler, turuncu saniye.
/// Resimdeki etkinlik satırının yerinde semt, derecenin altında havanın güncellendiği saat vardır.
/// Yönetici: Ali Kıyak
enum DinFace {
    static let name = "Turuncu saniye"
    /// Aynı kadran, derecenin solunda hava simgesi (canlı: Pamuk hava'daki kanal, yükleme gerekmez)
    static let sky = "Turuncu saniye hava"
    static let orange = UIColor(red: 0.94, green: 0.47, blue: 0.14, alpha: 1)

    /// Büyük harf yüksekliği `cap` piksel olan yazı tipi
    private static func font(_ n: String, _ cap: CGFloat, _ weight: UIFont.Weight = .light) -> UIFont {
        let f = UIFont(name: n, size: 100) ?? UIFont.systemFont(ofSize: 100, weight: weight)
        return FaceLook.fit(f.withSize(cap * 100 / f.capHeight))
    }
    /// On rakam, eşit genişlikte; yazı çizgisi üstten cap + 4 aşağıda
    private static func digits(_ f: UIFont, _ cap: CGFloat, cell: Int? = nil, _ col: UIColor) -> (imgs: [Bitmap], w: Int, h: Int) {
        let w = cell ?? Int(ceil((0..<10).map { Renderer.advance(f, String($0)) }.max() ?? 10))
        let h = Int(ceil(cap)) + 8
        return ((0..<10).map { (i: Int) -> Bitmap in
            let b = Bitmap(w, h), t = String(i)
            Renderer.drawText(b, t, f, (CGFloat(w) - Renderer.advance(f, t)) / 2, ceil(cap) + 4, col)
            return b
        }, w, h)
    }
    /// Sola dayalı sözcükler; yazı çizgisi üstten cap + 9 aşağıda (İ ve Ş için pay var)
    private static func words(_ f: UIFont, _ cap: CGFloat, _ list: [String], _ col: UIColor) -> (imgs: [Bitmap], w: Int, h: Int) {
        let w = Int(ceil(list.map { Renderer.advance(f, $0) }.max() ?? 10)) + 4, h = Int(ceil(cap)) + 18
        return (list.map { (t: String) -> Bitmap in
            let b = Bitmap(w, h)
            Renderer.drawText(b, t, f, 1, ceil(cap) + 9, col)
            return b
        }, w, h)
    }

    static func layout(_ s: Design, sky: Bool = false) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H
        let bg = Bitmap(W, H), c = bg.ctx, white = UIColor.white, ud = UserDefaults.standard
        c.setFillColor(UIColor.black.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        let cx = 205, cy = 263, X = CGFloat(cx), Y = CGFloat(cy)

        // saat çizgileri
        c.setStrokeColor(UIColor(white: 0.15, alpha: 1).cgColor); c.setLineWidth(2)
        for i in 0..<12 {
            let a = CGFloat(i) * .pi / 6
            c.move(to: CGPoint(x: X + 121 * sin(a), y: Y - 121 * cos(a)))
            c.addLine(to: CGPoint(x: X + 147 * sin(a), y: Y - 147 * cos(a))); c.strokePath()
        }

        var L = Renderer.Layout(bg: bg)
        let t = Templates.now()

        // saat: iki nokta kare
        let big = digits(font("BarlowSemiCondensed-Light", 57), 57, cell: 42, white), x0 = 57, base = 132
        c.setFillColor(white.cgColor)
        for y in [base - 7, base - 32] { c.fillBox(CGRect(x: x0 + 2 * big.w + 4, y: y, width: 7, height: 7)) }
        L.items.append(Renderer.Item(6, big.imgs, x0, base - 61, type: DataType.hour, dw: big.w, dh: big.h, sample: t.h, pad2: true))
        L.items.append(Renderer.Item(6, big.imgs, x0 + 2 * big.w + 15, base - 61, type: DataType.minute, dw: big.w, dh: big.h, sample: t.m, pad2: true))

        // derece, sağa dayalı
        let small = font("Gidole-Regular", 23), nd = digits(small, 23, white), deg = Int(ceil(Renderer.advance(small, "°")))
        Renderer.drawText(bg, "°", small, CGFloat(364 - deg), 97, white)
        let now = ud.object(forKey: "cTemp") as? Int ?? 21
        let tp = Renderer.Item(6, nd.imgs, 364 - deg, 97 - 27, type: Weather.typeTemp, align: Align.right, dw: nd.w, dh: nd.h, sample: now)
        tp.tag = "sabit_hava"
        L.items.append(tp)
        if sky {
            let it = Renderer.Item(6, (0..<10).map { PicFace.pic("hi_\($0)") }, 283 - 35, 85 - 24, type: LiveText.typeMissed, align: Align.left, dw: 50, dh: 50, sample: PicFace.wearNow)
            it.tag = PicFace.wearTag
            L.items.append(it)
        }

        // havanın güncellendiği saat
        let uf = font("Gidole-Regular", 13), gray = UIColor(white: 0.68, alpha: 1), uy = 117
        if let at = ud.object(forKey: "xAt") as? Date {
            let ws = WxStamp.timeParts(uf, gray, split: true)
            let ux = 364 - ws.w
            Gallery.symAny(bg, ["arrow.clockwise"], 13, gray, cx: CGFloat(ux - 9), cy: CGFloat(uy))
            for p in ws.parts {
                let it = Renderer.Item(5, p.imgs, ux + p.dx, uy - ws.h / 2, type: Weather.typeIcon, sample: WxStamp.slotAt(at, WxStamp.layoutStart))
                it.tag = "havakisa"
                L.items.append(it)
            }
        }

        // tarih: CUM ARA 25
        let dw = words(font("Barlow-Bold", 23, .bold), 23, Renderer.days, white), mw = words(small, 23, Renderer.months, white)
        let od = digits(small, 23, orange), dy = 179
        let mx = 58 + dw.w + 14, nx = mx + mw.w + 12
        L.items.append(Renderer.Item(5, dw.imgs, 58, dy - 32, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(5, mw.imgs, mx, dy - 32, type: DataType.month, sample: t.month))
        L.items.append(Renderer.Item(6, od.imgs, nx, dy - 27, type: DataType.day, align: Align.left, dw: od.w, dh: od.h, sample: t.day))

        // semt (resimde etkinlik satırı)
        let by = 428, list = LiveText.cities
        func fit(_ names: [String]) -> UIFont {
            var cap: CGFloat = 18.5
            while cap > 11, (names.map { Renderer.advance(font("Gidole-Regular", cap), $0) }.max() ?? 0) > 296 { cap -= 0.5 }
            return font("Gidole-Regular", cap)
        }
        if LiveText.on, !list.isEmpty {
            let w = words(fit(list), 19, list, white)
            let it = Renderer.Item(6, (0..<10).map { w.imgs[$0 < list.count ? $0 : 0] }, 56, by - 28, type: LiveText.typeCity, align: Align.left, dw: w.w, dh: w.h, sample: LiveText.index(list))
            it.tag = "sabit_konum"
            L.items.append(it)
        } else {
            let city = ud.string(forKey: "xCity") ?? ""
            Renderer.drawText(bg, city, fit([city]), 57, CGFloat(by), white)
        }

        // ibreler (akrep, yelkovan koyu gri; saniye turuncu) ve göbek
        let cal = Calendar(identifier: .gregorian), sec = cal.component(.second, from: Date())
        func hand(_ len: Int, _ w: CGFloat, _ col: UIColor, _ type: Int, _ angle: Int) {
            let b = Bitmap(8, len + 2)
            b.ctx.setFillColor(col.cgColor); b.ctx.fillBox(CGRect(x: 4 - w / 2, y: 1, width: w, height: CGFloat(len)))
            let it = Renderer.Item(8, [b], cx, cy, type: type, sample: angle)
            it.px = 4; it.py = len + 1
            L.items.append(it)
        }
        let dark = UIColor(white: 0.165, alpha: 1)
        hand(72, 5, dark, DataType.handHour, (t.h % 12) * 30 + t.m / 2)
        hand(103, 4, dark, DataType.handMinute, t.m * 6)
        hand(118, 2.6, orange, DataType.handSecond, sec * 6)
        let hub = Bitmap(26, 26), h = hub.ctx
        h.setFillColor(UIColor(red: 0.18, green: 0.16, blue: 0.15, alpha: 1).cgColor); h.fillDot(in: CGRect(x: 1, y: 1, width: 24, height: 24))
        h.setFillColor(orange.cgColor); h.fillDot(in: CGRect(x: 5, y: 5, width: 16, height: 16))
        L.items.append(Renderer.Item(4, [hub], cx - 13, cy - 13))
        return L
    }
}

/// Kadran denetimi: Turuncu saniye üç havada, ayrıca eklenen şeklin yalnız kendi kadranında görünmesi
extension FaceCheck {
    static func din(_ lines: inout [String], _ dir: URL) {
        let ud = UserDefaults.standard
        guard let t = Gallery.all.first(where: { $0.name == DinFace.name })?.template else { lines.append("CAM|\(DinFace.name)|YOK"); return }
        lines.append("CAM|yazı tipleri|" + ["BarlowSemiCondensed-Light", "Gidole-Regular", "Barlow-Bold"].map { "\($0)=\(UIFont(name: $0, size: 20) != nil)" }.joined(separator: " "))
        func draw(_ d: Design, _ file: String) {
            let L = Renderer.layout(d, photo: nil), b = Renderer.bakeSet(L)
            let live = L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count, size = Renderer.buildFile(d, photo: nil).count
            lines.append("CAM|\(Gallery.name(d.template) ?? "")|\(file)|öğe=\(live)|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|düşen=\(Renderer.lastDropped.joined(separator: ","))|\(Renderer.lastBreakdown)")
            if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent(file + ".png")) }
        }
        for (i, c) in [11, 6, -12].enumerated() {
            ud.set(c, forKey: "cTemp")
            var d = Design(); d.template = t; d.showMissed = true; d.showWxTime = false
            draw(d, "zz-din-\(i)")
        }
        for (i, n) in ["Modüler tahmin", "Hava merkezi", "Süper Hava"].enumerated() {   // önizlemede gerçek derece (-12)
            guard let x = Gallery.all.first(where: { $0.name == n })?.template else { continue }
            var d = Design(); d.template = x
            draw(d, "zz-derece-\(i)")
        }
        guard let u = Gallery.all.first(where: { $0.name == "Birlik ışıkları" })?.template else { return }
        for (i, owner) in [Int?.none, u, t].enumerated() {
            var d = Design(); d.template = u
            var cv = CanvasSpec(), box = Layer(id: 1, kind: 3)
            box.owner = owner; cv.layers = [box]; d.cv = cv
            draw(d, "zz-sekil-\(i)")   // 0: eski (görünmez), 1: kendi kadranı (görünür), 2: başka kadran (görünmez)
        }
    }
}
