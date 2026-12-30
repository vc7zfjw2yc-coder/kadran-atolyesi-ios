import UIKit

/// Ali'nin gönderdiği üç fotoğraf (28.12.2026): Hava çemberi, Aslan, Sade siyah. Kr'deki yuvarlak halleri KrTrio.swift'te. Yönetici: Ali Kıyak
enum TrioFace {
    static let ring = "Hava çemberi", lion = "Aslan", plain = "Sade siyah"
    static let list = [ring, lion, plain]
    static func build(_ n: String, _ s: Design) -> Renderer.Layout { n == ring ? ringFace() : n == lion ? lionFace() : plainFace() }

    private static var ud: UserDefaults { .standard }
    private static let white = UIColor.white

    // MARK: ortak parçalar
    private static func mid(_ b: Bitmap, _ t: String, _ f: UIFont, _ x: CGFloat, _ base: CGFloat, _ c: UIColor = .white) { Renderer.drawText(b, t, f, x - Renderer.advance(f, t) / 2, base, c) }
    /// Saat: rakamlar canlı, iki nokta çizili. x: ortası
    private static func clock(_ L: inout Renderer.Layout, _ f: UIFont, _ x: Int, _ base: Int, gap: Int, dot: CGFloat, _ hc: UIColor, _ mc: UIColor) -> (left: Int, right: Int) {
        let t = Templates.now(), h = Draw.Digits(f, hc), m = hc == mc ? h : Draw.Digits(f, mc), all = 4 * h.w + gap, x0 = x - all / 2, cap = CGFloat(h.up - 4)
        L.items.append(h.item(x0, base, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(m.item(x0 + 2 * h.w + gap, base, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.2, 0.72] as [CGFloat] { Draw.dot(L.bg.ctx, CGFloat(x0 + 2 * h.w) + CGFloat(gap) / 2, CGFloat(base) - cap * q, dot, dot, hc) }
        return (x0, x0 + all)
    }
    /// "Mamak 4°": ikisi de canlı. align 0: x ortası, -1: x sol kenarı
    private static func place(_ L: inout Renderer.Layout, _ make: @escaping (CGFloat) -> UIFont, _ size: CGFloat, _ d: Draw.Digits, _ df: UIFont, _ x: Int, _ base: Int, maxW: CGFloat, align: Int) {
        let list = LiveText.cities, one = ud.string(forKey: "xCity") ?? "", names = LiveText.on && !list.isEmpty ? list : [one]
        let now = ud.object(forKey: "cTemp") as? Int ?? 21, dg = Int(ceil(Renderer.advance(df, "°"))), num = String(now).count * d.w, sp = Int(Renderer.advance(df, " "))
        var z = size
        while z > 12, (names.map { Renderer.advance(make(z), $0) }.max() ?? 0) > maxW - CGFloat(num + dg + sp) { z -= 0.5 }
        let f = make(z), shown = names.contains(one) ? one : names[LiveText.index(names)], cw = Int(ceil(Renderer.advance(f, shown)))
        let x0 = align == 0 ? x - (cw + sp + num + dg) / 2 : x
        if LiveText.on, !list.isEmpty {
            let w = Draw.words(list, f, white, align: -1)
            L.items.append(Renderer.Item(6, (0..<10).map { w.imgs[$0 < list.count ? $0 : 0] }, x0 - 2, base - w.up, type: LiveText.typeCity, align: Align.left, dw: w.w, dh: w.h, sample: LiveText.index(list)))
        } else { Renderer.drawText(L.bg, one, f, CGFloat(x0), CGFloat(base), white) }
        let tx = x0 + cw + sp + num
        let tp = d.item(tx, base, Weather.typeTemp, Align.right, now)
        tp.tag = "sabit_hava"; L.items.append(tp)
        Renderer.drawText(L.bg, "°", df, CGFloat(tx), CGFloat(base), white)
    }
    /// Havanın güncellendiği saat. align 0: x ortası, -1: sol kenarı, 1: sağ kenarı
    private static func stamp(_ L: inout Renderer.Layout, _ f: UIFont, _ x: Int, _ base: Int, align: Int) {
        guard let at = ud.object(forKey: "xAt") as? Date else { return }
        let ws = AIFace.stamp(f, white), ic = Int(f.pointSize * 0.8), all = ic + 5 + ws.w, x0 = align == 0 ? x - all / 2 : align < 0 ? x : x - all, cy = base - Int(f.capHeight / 2)
        Gallery.symAny(L.bg, ["arrow.clockwise"], CGFloat(ic), white, cx: CGFloat(x0) + CGFloat(ic) / 2, cy: CGFloat(cy))
        for p in ws.parts {
            let it = Renderer.Item(5, p.imgs, x0 + ic + 5 + p.dx, cy - ws.h / 2, type: Weather.typeIcon, sample: WxStamp.slotAt(at, WxStamp.layoutStart))
            it.tag = "havakisa"; L.items.append(it)
        }
    }
    private static func link(_ L: inout Renderer.Layout, _ x: Int, _ y: Int) {
        let ic = Renderer.linkIcons()
        L.items.append(Renderer.Item(5, ic, x - ic[0].w / 2, y - ic[0].h / 2, type: Renderer.typeLink, sample: 1))
    }

    // MARK: 1 · Hava çemberi
    static func hours() -> (hour: Int, codes: [Int], days: [Int]) {
        let codes = ud.array(forKey: "hCodes") as? [Int] ?? [], days = ud.array(forKey: "hDay") as? [Int] ?? [], start = ud.integer(forKey: "hStart"), h = Calendar.current.component(.hour, from: Date())
        let off = (h - start + 24) % 24
        if off > 11 || codes.isEmpty { return (h, [], []) }   // tahmin eski ya da yok: yalnız saatler
        return ((start + off) % 24, Array(codes.dropFirst(off)), Array(days.dropFirst(off)))
    }
    static func skyPicture() -> String {
        let c = ud.object(forKey: "cCode") as? Int ?? 2, day = WeatherFetcher.dayNow
        switch c {
        case 0: return day ? "wx2_acik_gunduz" : "wx2_acik_gece"
        case 1, 2: return day ? "wx2_parcali_gunduz" : "wx2_parcali_gece"
        case 3: return day ? "wx2_bulutlu" : "wx2_bulutlu_gece"
        case 45, 48: return "wx2_sisli"
        case 71...77, 85, 86: return "wx2_karli"
        case 95...99: return "wx2_firtina"
        default: return "wx2_yagmurlu"
        }
    }
    /// Bulanık gökyüzü, üstünde mavi perde: yazılar okunur
    static func sky(_ W: Int, _ H: Int) -> Bitmap {
        let b = Bitmap(W, H), day = WeatherFetcher.dayNow
        b.ctx.setFillColor(Draw.rgb(60, 95, 140).cgColor); b.ctx.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        if let u = Bundle.main.url(forResource: skyPicture(), withExtension: "jpg"), let im = UIImage(contentsOfFile: u.path)?.cgImage {
            let s = Bitmap(W / 7, H / 7), k = max(CGFloat(s.w) / CGFloat(im.width), CGFloat(s.h) / CGFloat(im.height)), w = CGFloat(im.width) * k, h = CGFloat(im.height) * k
            s.draw(im, CGRect(x: (CGFloat(s.w) - w) / 2, y: (CGFloat(s.h) - h) / 2, width: w, height: h))
            b.draw(s.cgImage, CGRect(x: 0, y: 0, width: W, height: H))
        }
        b.ctx.setFillColor((day ? Draw.rgb(62, 104, 158) : Draw.rgb(18, 32, 62)).withAlphaComponent(0.5).cgColor); b.ctx.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        return b
    }
    /// 12 saatlik çember: dışta hava, içte saat numaraları; şimdiki saat açık renkli
    static func dial(_ b: Bitmap, _ x: CGFloat, _ y: CGFloat, _ r1: CGFloat, _ r2: CGFloat, _ r3: CGFloat, icon: CGFloat, _ num: UIFont, plain: Bool) {
        let c = b.ctx, day = WeatherFetcher.dayNow, d = hours(), rm = (r1 + r2) / 2, rn = (r2 + r3) / 2
        func disc(_ r: CGFloat, _ col: UIColor) { Draw.dot(c, x, y, r, r, col) }
        disc(r1, plain ? UIColor(white: 1, alpha: 0.14) : (day ? Draw.rgb(48, 98, 160) : Draw.rgb(32, 52, 92)).withAlphaComponent(0.74))
        let a0 = CGFloat(d.hour % 12) * .pi / 6 - .pi / 2
        c.setStrokeColor((day ? Draw.rgb(118, 176, 238) : Draw.rgb(92, 124, 188)).cgColor); c.setLineWidth(r1 - r2); c.setLineCap(.round)
        c.addArc(center: CGPoint(x: x, y: y), radius: rm, startAngle: a0 - 0.42, endAngle: a0 + 0.06, clockwise: false); c.strokePath(); c.setLineCap(.butt)
        disc(r2, plain ? UIColor(white: 0, alpha: 0.42) : (day ? Draw.rgb(32, 70, 116) : Draw.rgb(18, 32, 62)).withAlphaComponent(0.94))
        disc(r3, plain ? UIColor(white: 0, alpha: 0.3) : day ? Draw.rgb(88, 128, 176) : Draw.rgb(44, 66, 110))
        for n in 0..<12 {
            let h = (d.hour + n) % 24, a = CGFloat(h % 12) * .pi / 6 - .pi / 2, nx = x + cos(a) * rn, ny = y + sin(a) * rn
            if n < d.codes.count {
                let k = RainModular.icon(d.codes[n], n < d.days.count ? d.days[n] == 1 : (h >= 7 && h < 18))
                RainModular.symbol(b, k.0, [white, k.1 ? Draw.rgb(190, 215, 255) : white], icon, x + cos(a) * rm, y + sin(a) * rm)
            }
            if n == 0 { Draw.dot(c, nx, ny, num.pointSize * 0.8, num.pointSize * 0.8, white) }
            mid(b, "\(h)", num, nx, ny + num.capHeight / 2, n == 0 ? Draw.rgb(40, 80, 130) : white)
        }
    }
    private static func ringFace() -> Renderer.Layout {
        let own = FaceLook.ground(), bg = own ?? sky(Renderer.W, Renderer.H)
        var L = Renderer.Layout(bg: bg)
        dial(bg, 205, 292, 194, 137, 97, icon: 27, FaceLook.sys(ofSize: 19, weight: .semibold), plain: own != nil)
        for x in [58, 352] as [CGFloat] { Draw.dot(bg.ctx, x, 58, 36, 36, own != nil ? UIColor(white: 0, alpha: 0.35) : Draw.rgb(26, 50, 84).withAlphaComponent(0.68)) }
        link(&L, 58, 58)
        let nf = FaceLook.sys(ofSize: 24, weight: .medium), nd = Draw.Digits(nf, white)
        L.items.append(nd.item(352, 62, DataType.battery, Align.center, 82))
        mid(bg, "%", FaceLook.sys(ofSize: 14, weight: .medium), 352, 80)
        _ = clock(&L, FaceLook.sys(ofSize: 35, weight: .medium), 205, 58, gap: 11, dot: 2.6, white, white)
        Draw.city(&L, { FaceLook.sys(ofSize: $0, weight: .medium) }, 20, 205, 84, white, maxW: 196)
        // ortada derece
        let now = ud.object(forKey: "cTemp") as? Int ?? 21, tf = FaceLook.sys(ofSize: String(now).count > 2 ? 60 : 72, weight: .medium), td = Draw.Digits(tf, white), dg = Int(Renderer.advance(tf, "°")), tx = 205 + String(now).count * td.w / 2 + 3
        let tp = td.item(tx, 302, Weather.typeTemp, Align.right, now)
        tp.tag = "sabit_hava"; L.items.append(tp)
        Renderer.drawText(bg, "°", tf, CGFloat(tx) - CGFloat(dg) * 0.12, 302, white)
        if let lo = ud.object(forKey: "dLo") as? Int, let hi = ud.object(forKey: "dHi") as? Int { mid(bg, "↑\(hi)°  ↓\(lo)°", FaceLook.sys(ofSize: 22, weight: .medium), 205, 333) }
        stamp(&L, FaceLook.sys(ofSize: 18, weight: .medium), 205, 360, align: 0)
        return L
    }

    // MARK: 2 · Aslan
    static func barlow(_ z: CGFloat) -> UIFont { FaceLook.fit(UIFont(name: "BarlowSemiCondensed-Light", size: z) ?? UIFont.systemFont(ofSize: z, weight: .light)) }
    /// art: aslanın yerine çizilecek resim (Siyahta kendi resmim)
    static func lionFace(_ art: ((Bitmap) -> Void)? = nil) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, bg = Bitmap(W, H), c = bg.ctx, t = Templates.now()
        c.setFillColor(UIColor.black.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        if let art = art { art(bg) }
        else if FaceLook.now?.look.bg != FaceLook.photo, let u = Bundle.main.url(forResource: "aslan_bg", withExtension: "png"), let im = UIImage(contentsOfFile: u.path)?.cgImage { bg.draw(im, CGRect(x: 0, y: 0, width: W, height: H)) }
        var L = Renderer.Layout(bg: bg)
        let f = barlow(27), d = Draw.Digits(f, white)
        place(&L, barlow, 27, d, f, 205, 46, maxW: 260, align: 0)
        let ck = clock(&L, barlow(112), 201, 136, gap: 30, dot: 6, white, Draw.rgb(168, 182, 245))
        // PZT 28 ARA
        let mn = Draw.words(Renderer.months, f, white, align: 1), wn = Draw.words(Renderer.days, f, white, align: 1), sp = Int(Renderer.advance(f, " ")), n = t.day > 9 ? 2 : 1, mw = Int(ceil(Renderer.advance(f, Renderer.months[t.month])))
        L.items.append(Renderer.Item(5, mn.imgs, ck.right - mn.w + 2, 172 - mn.up, type: DataType.month, sample: t.month))
        let dx = ck.right - mw - sp - n * d.w
        L.items.append(d.item(dx, 172, DataType.day, Align.left, t.day))
        L.items.append(Renderer.Item(5, wn.imgs, dx - sp - wn.w + 2, 172 - wn.up, type: DataType.weekday, sample: t.dow))
        // nabız, adım, kalori
        let sf = barlow(18), nf = barlow(30), nd = Draw.Digits(nf, white)
        let info: [(names: [String], y: Int, type: Int, v: Int, unit: String)] = [(["heart.fill"], 214, DataType.heart, 72, "BPM"), (["shoe.fill", "figure.walk"], 303, DataType.steps, 6240, "ADIM"), (["flame.fill"], 394, DataType.kcal, 214, "KCAL")]
        for (names, y, type, v, unit) in info {
            Gallery.symAny(bg, names, 22, white, cx: 54, cy: CGFloat(y))
            L.items.append(nd.item(54, y + 40, type, Align.center, v))
            mid(bg, unit, sf, 54, CGFloat(y + 61))
        }
        link(&L, 54, 168)
        // pil ve havanın güncellendiği saat
        Gallery.symAny(bg, ["bolt.fill"], 19, white, cx: 176, cy: 474)
        L.items.append(d.item(188, 483, DataType.battery, Align.left, 82))
        Renderer.drawText(bg, "%", f, CGFloat(189 + 2 * d.w), 483, white)
        stamp(&L, barlow(24), 372, 483, align: 1)
        return L
    }

    // MARK: 3 · Sade siyah
    static func bold(_ z: CGFloat) -> UIFont { FaceLook.fit(UIFont(name: "Barlow-Bold", size: z) ?? UIFont.systemFont(ofSize: z, weight: .bold)) }
    static func shade(_ W: Int, _ H: Int) -> Bitmap {
        let b = Bitmap(W, H)
        b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        Renderer.linear(b.ctx, [Draw.rgb(52, 52, 54), Draw.rgb(18, 18, 19), .black], [0, 0.42, 0.75], .zero, CGPoint(x: CGFloat(W) * 0.62, y: CGFloat(H)))
        return b
    }
    /// Zil dairesi ve nabız çemberi
    static func badges(_ b: Bitmap, bell: CGPoint?, _ br: CGFloat, pulse p: CGPoint?, _ pr: CGFloat) {
        let c = b.ctx
        if let q = bell { Draw.dot(c, q.x, q.y, br, br, UIColor(white: 1, alpha: 0.18)); Gallery.symAny(b, ["bell.fill"], br * 0.8, white, cx: q.x, cy: q.y) }
        guard let p = p else { return }
        let r = pr - 3.5
        c.setLineWidth(7); c.setLineCap(.butt)
        let arcs: [(CGFloat, CGFloat, UIColor)] = [(0, 360, UIColor(white: 1, alpha: 0.17)), (100, 170, Draw.rgb(46, 92, 58)), (170, 205, Draw.rgb(110, 225, 80)), (205, 232, Draw.rgb(240, 160, 60)), (232, 280, Draw.rgb(226, 58, 58))]
        for (a, e, col) in arcs {
            c.setStrokeColor(col.cgColor); c.addArc(center: p, radius: r, startAngle: a * .pi / 180, endAngle: e * .pi / 180, clockwise: false); c.strokePath()
        }
        Gallery.symAny(b, ["waveform.path.ecg"], pr * 0.62, white, cx: p.x, cy: p.y - pr * 0.24)
    }
    private static func plainFace() -> Renderer.Layout {
        let bg = FaceLook.ground() ?? shade(Renderer.W, Renderer.H), c = bg.ctx, t = Templates.now()
        var L = Renderer.Layout(bg: bg)
        let sys: (CGFloat) -> UIFont = { FaceLook.sys(ofSize: $0, weight: .medium) }, f = sys(24), d = Draw.Digits(f, white)
        place(&L, sys, 24, d, f, 40, 96, maxW: 200, align: -1)
        stamp(&L, sys(22), 41, 130, align: -1)
        link(&L, 284, 88)
        // pil simgesi
        let k: CGFloat = 1.35, x: CGFloat = 320, y: CGFloat = 79
        c.setStrokeColor(white.cgColor); c.setLineWidth(2.7)
        c.strokePart(UIBezierPath(roundedRect: CGRect(x: x, y: y, width: 30 * k, height: 15 * k), cornerRadius: 4.5 * k))
        Draw.fill(c, UIBezierPath(roundedRect: CGRect(x: x + 32.6 * k, y: y + 4.5 * k, width: 2.6 * k, height: 6 * k), cornerRadius: 1.6), white)
        L.items.append(Renderer.Item(5, (0...10).map { (i: Int) -> Bitmap in
            let q = Bitmap(33, 12)
            if i > 0 { Draw.fill(q.ctx, UIBezierPath(roundedRect: CGRect(x: 0.5, y: 0.5, width: max(4, 3.1 * CGFloat(i)), height: 11), cornerRadius: 2.6), white) }
            return q
        }, 324, 83, type: Templates.gaugeBattery, sample: 8))
        // gün
        let bf = bold(28), bd = Draw.Digits(bf, white), wn = Draw.words(Renderer.days, bf, white, align: 1), n = t.day > 9 ? 2 : 1
        L.items.append(bd.item(368 - n * bd.w, 134, DataType.day, Align.left, t.day))
        L.items.append(Renderer.Item(5, wn.imgs, 368 - n * bd.w - Int(Renderer.advance(bf, " ")) - wn.w + 2, 134 - wn.up, type: DataType.weekday, sample: t.dow))
        _ = clock(&L, bold(138), 205, 292, gap: 40, dot: 11, white, white)
        badges(bg, bell: CGPoint(x: 80, y: 382), 42, pulse: CGPoint(x: 194, y: 392), 54)
        L.items.append(bd.item(194, 422, DataType.heart, Align.center, 72))
        let pf = bold(38), pd = Draw.Digits(pf, white)
        L.items.append(pd.item(284, 406, DataType.battery, Align.left, 82))
        Renderer.drawText(bg, "%", pf, CGFloat(287 + 2 * pd.w), 406, white)
        return L
    }
}
