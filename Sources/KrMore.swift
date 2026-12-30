import UIKit

/// KS Pro kadranlarından Kr'ye ve QCY'ye uyarlanan yedi kadran (Ali'nin onayladığı önizleme, 26.12.2026):
/// İnfograf modüler, Birlik ışıkları, Çay bardağı, Pamuk hava, Güneş yolu, Canlı kartlar, Krem hava.
/// Bir öğe türü dosyada bir kez bulunur; bu yüzden hava yazısı ile hava resmi aynı öğede birlikte çizilir.
/// Yönetici: Ali Kıyak
extension KrFace.Maker {
    private var q: Bool { face.model == .qcy }
    private var ud: UserDefaults { UserDefaults.standard }
    private func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> UIColor { UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: a) }
    private var gray: UIColor { rgb(152, 152, 158) }

    /// iPhone'un yuvarlak hatlı yazısı
    private func rounded(_ w: UIFont.Weight, _ cap: CGFloat) -> UIFont {
        let u = UIFont.systemFont(ofSize: 100, weight: w)
        let f = u.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: 100) } ?? u
        return f.withSize(cap * 100 / f.capHeight)
    }
    /// align: -1 sola, 0 ortaya, 1 sağa. maxW'ye sığana kadar küçülür
    private func put(_ t: String, _ f0: UIFont, _ x: CGFloat, _ base: CGFloat, _ c: UIColor = .white, _ align: Int = -1, maxW: CGFloat = 999) {
        let w0 = Renderer.advance(f0, t), f = w0 > maxW ? f0.withSize(f0.pointSize * maxW / w0) : f0, w = min(w0, maxW)
        Renderer.drawText(bg, t, f, align < 0 ? x : align == 0 ? x - w / 2 : x - w, base, c)
    }
    private func dot(_ b: Bitmap, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ c: UIColor) {
        b.ctx.setFillColor(c.cgColor); b.ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
    }
    /// Derece olarak yay: 0 üst, saat yönünde
    private func arc(_ b: Bitmap, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ a: CGFloat, _ e: CGFloat, _ w: CGFloat, _ c: UIColor, round: Bool = true) {
        let k = b.ctx
        k.setStrokeColor(c.cgColor); k.setLineWidth(w); k.setLineCap(round ? .round : .butt); k.beginPath()
        k.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: (a - 90) * .pi / 180, endAngle: (e - 90) * .pi / 180, clockwise: false)
        k.strokePath(); k.setLineCap(.butt)
    }

    /// Saatin yeri: rakamlar canlı, iki nokta zeminde
    private struct Clock { let set: [Bitmap], x: Int, gap: Int, base: Int, cap: Int }
    /// align 0: x ortası, 1: x sağ kenarı. thick: noktaların yarıçapının yazı boyuna oranı
    private func clock(_ f: UIFont, _ cap: Int, _ x: Int, _ base: Int, align: Int, thick: CGFloat, _ c: UIColor = .white) -> Clock {
        let set = digits(f, CGFloat(cap), c), w = set[0].w, gap = max(4, Int(CGFloat(cap) * 0.34)), all = 4 * w + gap
        let x0 = align == 0 ? x - all / 2 : x - all, r = max(1.2, CGFloat(cap) * thick)
        for k in [0.2, 0.66] as [CGFloat] { dot(bg, CGFloat(x0 + 2 * w) + CGFloat(gap) / 2, CGFloat(base) - CGFloat(cap) * k, r, c) }
        return Clock(set: set, x: x0, gap: gap, base: base, cap: cap)
    }
    private func live(_ k: Clock, _ hh: String, _ mm: String, under: UIColor = .black) {
        number(KrDial.T.hour, k.set, k.x, k.base, cap: k.cap, max: 2, value: hh, under: under)
        number(KrDial.T.minute, k.set, k.x + 2 * k.set[0].w + k.gap, k.base, cap: k.cap, max: 2, value: mm, under: under)
    }
    /// Derece; rakamlar x'ten başlayan hücrelerde sağa dayanır. Derece işaretinin bittiği yeri döner
    @discardableResult
    private func degrees(_ f: UIFont, _ cap: Int, _ x: Int, _ base: Int, _ value: String, _ c: UIColor = .white, under: UIColor = .black) -> Int {
        let td = digits(f, CGFloat(cap), c), w = Int(ceil(Renderer.advance(f, "°"))) + 1, dx = x + tempCells * td[0].w
        number(KrDial.T.temp, td, x, base, cap: cap, max: tempCells, value: value, right: true, under: under)
        let deg = ["°", "°"].map { (t: String) -> Bitmap in let b = Bitmap(w, cap + 6); Renderer.drawText(b, t, f, 0, CGFloat(cap) + 3, c); return b }
        add(KrDial.T.tempUnit, deg, dx, base - cap - 3, under: under, shown: [(0, dx)])
        return dx + w
    }
    /// Derecenin toplam eni, işareti sağ kenara koymak için
    private func degreesW(_ f: UIFont) -> Int {
        tempCells * Int(ceil((0..<10).map { Renderer.advance(f, String($0)) }.max() ?? 8)) + Int(ceil(Renderer.advance(f, "°"))) + 1
    }
    /// CMT 26 ARA. mid: gün rakamlarının ortası (align 0) ya da satırın sağ kenarı (align 1)
    private func date(_ f: UIFont, _ cap: Int, _ mid: Int, _ base: Int, _ c: UIColor, align: Int, dd: String, wd: Int, mo: Int) {
        let dn = digits(f, CGFloat(cap), c), wn = words(weekdays(true), f, CGFloat(cap), align: 1, c), mn = words(months(true), f, CGFloat(cap), align: align == 0 ? -1 : 1, c)
        let mx = align == 0 ? mid + dn[0].w + 3 : mid - mn[0].w, x = align == 0 ? mid - dn[0].w : mx - 3 - 2 * dn[0].w, wx = x - 3 - wn[0].w
        add(KrDial.T.weekday, wn, wx, base - cap - 8, under: .black, shown: [(wd, wx)])
        number(KrDial.T.day, dn, x, base, cap: cap, max: 2, value: dd, under: .black)
        add(KrDial.T.monthName, mn, mx, base - cap - 8, under: .black, shown: [(mo, mx)])
    }
    /// Zemini siyah hazır resimler: siyah yerleri saydam kalır
    private func addClear(_ type: Int, _ frames: [Bitmap], _ x: Int, _ y: Int, show: Int) {
        items.append(KrDial.Entry(type: type, w: frames[0].w, h: frames[0].h, x: x, y: y, frames: frames.map { KrDial.raw($0, under: nil) }))
        shot.draw(frames[show], CGFloat(x), CGFloat(y))
    }
    private func scaled(_ b: Bitmap, _ w: Int, _ h: Int) -> Bitmap {
        let o = Bitmap(w, h); o.draw(b.cgImage, CGRect(x: 0, y: 0, width: w, height: h)); return o
    }
    private func hand(_ type: Int, _ b: Bitmap, _ pivot: Int, _ cx: Int, _ cy: Int, _ deg: CGFloat, under: UIColor) {
        items.append(KrDial.Entry(type: type, w: b.w, h: b.h, x: cx, y: cy, frames: [KrDial.raw(b, under: under)], pivot: pivot))
        let k = shot.ctx
        k.saveGState(); k.translateBy(x: CGFloat(cx), y: CGFloat(cy)); k.rotate(by: deg * .pi / 180)
        shot.draw(b, -CGFloat(b.w) / 2, -CGFloat(pivot)); k.restoreGState()
    }
    private func angles(_ cal: Calendar, _ now: Date) -> (CGFloat, CGFloat, CGFloat) {
        let h = cal.component(.hour, from: now), m = cal.component(.minute, from: now), s = cal.component(.second, from: now)
        return (CGFloat(h % 12 * 30) + CGFloat(m) / 2, CGFloat(m * 6), CGFloat(s * 6))
    }
    /// Küçük pil: 5 kademe
    private func smallBattery(_ c: UIColor) -> [Bitmap] {
        (0..<5).map { (i: Int) -> Bitmap in
            let b = Bitmap(22, 11), k = b.ctx
            k.setStrokeColor(c.cgColor); k.setLineWidth(1.3)
            k.addPath(UIBezierPath(roundedRect: CGRect(x: 1, y: 1, width: 17, height: 9), cornerRadius: 2.5).cgPath); k.strokePath()
            k.setFillColor(c.cgColor); k.fill(CGRect(x: 19, y: 4, width: 1.5, height: 3)); k.fill(CGRect(x: 3, y: 3, width: 13 * CGFloat(i + 1) / 5, height: 5))
            return b
        }
    }
    /// Pil halkası: 5 kademe
    private func batteryRing(_ r: CGFloat, _ w: CGFloat, _ c: UIColor) -> [Bitmap] {
        let n = Int(ceil(2 * r + w)) + 2, m = CGFloat(n) / 2
        return (0..<5).map { (i: Int) -> Bitmap in let b = Bitmap(n, n); arc(b, m, m, r, 0, 72 * CGFloat(i + 1) - (i == 4 ? 0.1 : 0), w, c); return b }
    }

    func more(_ hh: String, _ mm: String, _ dd: String, _ wd: Int, _ mo: Int, _ temp: String, _ cal: Calendar, _ now: Date) {
        switch face {
        case .graf, .qGraf: info(hh, mm, dd, wd, temp)
        case .unity, .qUnity: unity(cal, now)
        case .tea, .qTea: tea(hh, mm, dd, wd, mo, temp)
        case .pamuk, .qPamuk: pamuk(hh, mm, dd, wd, mo, temp)
        case .sun, .qSun: sun(hh, mm, now)
        case .cards, .qCards: cards(hh, mm, wd, temp)
        default: cream(hh, mm, dd, wd, temp, cal, now)
        }
    }

    // MARK: İnfograf modüler

    private func info(_ hh: String, _ mm: String, _ dd: String, _ wd: Int, _ temp: String) {
        let e = Gallery.wxExtra(), c = bg.ctx, k: CGFloat = q ? 1 : 1.15, blue = rgb(100, 190, 255), dim = UIColor(white: 1, alpha: 0.88)
        // dünya KS Pro'daki boyunda çizilip küçültülür: yer noktası da orantılı küçülür
        let big = Bitmap(156, 156), z: CGFloat = q ? 33 / 66 : 38 / 66, gx: CGFloat = q ? 45 : 89, gy: CGFloat = q ? 69 : 109
        Gallery.globe(big, 78, 78, 66)
        bg.draw(big.cgImage, CGRect(x: gx - 78 * z, y: gy - 78 * z, width: 156 * z, height: 156 * z))
        let ck = q ? clock(sys(.medium, 33), 33, 228, 84, align: 1, thick: 0.075) : clock(sys(.medium, 42), 42, 322, 126, align: 1, thick: 0.075)
        // hava satırı: yer oku, canlı derece, en yüksek ve en düşük
        let wy = q ? 132 : 174, mid = CGFloat(W) / 2, tf = sys(.semibold, 11.5 * k), tcap = Int((11.5 * k).rounded())
        let tx = Int(mid - 6 * k) - degreesW(tf)
        Gallery.sym(bg, "location.fill", 10 * k, blue, cx: CGFloat(tx) - 9 * k, cy: CGFloat(wy) - 5.5 * k)
        put(e.hasLoHi ? "Y:\(e.hi)° D:\(e.lo)°" : "Y:-- D:--", sys(.medium, 10 * k), mid + 4 * k, CGFloat(wy))
        // beş sütun: ilki şimdi (canlı simge), sonra dört gün
        let top: CGFloat = q ? 142 : 186, h: CGFloat = q ? 60 : 74, x0: CGFloat = q ? 12 : 40, cw: CGFloat = q ? 43.2 : 56, ic = q ? 21 : 25
        c.setFillColor(UIColor(white: 1, alpha: 0.35).cgColor)
        for i in 0...5 { c.fill(CGRect(x: x0 + cw * CGFloat(i) - 0.5, y: top, width: 1, height: h)) }
        let names = ["PZT", "SAL", "ÇAR", "PER", "CUM", "CMT", "PAZ"], nf = sys(.semibold, 7.2 * k), iy = top + 29 * k - CGFloat(ic) / 2
        put("ŞİMDİ", nf, x0 + cw / 2, top + h - 3 * k, dim, 0, maxW: cw - 3)
        for (i, f) in e.fc.prefix(4).enumerated() where f.count >= 4 {
            let x = x0 + cw * (CGFloat(i) + 1.5)
            put("\(f[1])°", sys(.medium, 8.5 * k), x, top + 13 * k, .white, 0)
            bg.draw(Weather.icon(Weather.iconFor(f[0], true), ic), (x - CGFloat(ic) / 2).rounded(), iy.rounded())
            put(names[f[3] % 7], nf, x, top + h - 3 * k, dim, 0)
        }
        // altta adım, pil, nem
        let cy: CGFloat = q ? 241 : 300, r: CGFloat = q ? 27 : 28, xs: [CGFloat] = q ? [44, 120, 196] : [106, 180, 254], lw = 5 * k, green = rgb(60, 220, 110)
        arc(bg, xs[0], cy, r, 0, 359.9, lw, rgb(255, 40, 90))
        put("adım", sys(.medium, 5.6 * k), xs[0], cy + 14 * k, rgb(255, 120, 150), 0)
        arc(bg, xs[1], cy, r, 0, 359.9, lw, rgb(60, 220, 110, 0.25))
        for (i, col) in [rgb(80, 220, 120), rgb(200, 220, 60), rgb(255, 200, 40), rgb(255, 150, 40)].enumerated() {
            arc(bg, xs[2], cy, r, -135 + CGFloat(i) * 67.5, -135 + CGFloat(i + 1) * 67.5, lw, col, round: false)
        }
        if e.hum >= 0 {
            let a = (-135 + 270 * CGFloat(min(100, e.hum)) / 100) * .pi / 180
            dot(bg, xs[2] + r * sin(a), cy - r * cos(a), 4 * k, .white)
            put("\(e.hum)", sys(.medium, 11 * k), xs[2], cy + 4 * k, .white, 0)
        }
        put("NEM", sys(.semibold, 6 * k), xs[2], cy + 20 * k, rgb(120, 220, 140), 0)
        shot = bg.copy()

        live(ck, hh, mm)
        let dc = q ? 11 : 12, df = sys(.semibold, CGFloat(dc)), wn = words(weekdays(true), df, CGFloat(dc), align: 1, rgb(255, 69, 58)), dx = q ? 178 : 184, db = q ? 28 : 42
        add(KrDial.T.weekday, wn, dx - 5 - wn[0].w, db - dc - 8, under: .black, shown: [(wd, dx - 5 - wn[0].w)])
        number(KrDial.T.day, digits(df, CGFloat(dc)), dx, db, cap: dc, max: 2, value: dd, under: .black)
        degrees(tf, tcap, tx, wy, temp, blue)
        let (icons, now) = skyIcons(ic), ix = Int((x0 + cw / 2 - CGFloat(ic) / 2).rounded())
        add(KrDial.T.weather, icons, ix, Int(iy.rounded()), under: .black, shown: [(now, ix)])
        let sc = q ? 8 : 9, sn = digits(sys(.semibold, CGFloat(sc)), CGFloat(sc))
        number(KrDial.T.steps, sn, Int(xs[0]) - 5 * sn[0].w / 2, Int(cy + 3 * k), cap: sc, max: 5, value: "6248", centered: true, under: .black)
        let ring = batteryRing(r, lw, green), rx = Int(xs[1]) - ring[0].w / 2
        add(KrDial.T.battery, ring, rx, Int(cy) - ring[0].h / 2, under: rgb(15, 55, 28), shown: [(3, rx)])
        let bc = q ? 11 : 13, bn = digits(sys(.semibold, CGFloat(bc)), CGFloat(bc))
        number(KrDial.T.batteryNum, bn, Int(xs[1]) - 3 * bn[0].w / 2, Int(cy + 5 * k), cap: bc, max: 3, value: "83", centered: true, under: .black)
    }

    // MARK: Birlik ışıkları

    private func unity(_ cal: Calendar, _ now: Date) {
        let u = CGFloat(W) / 410, cx = W / 2, cy = H / 2, k: CGFloat = q ? 1 : 1.08, by = q ? 262 : 318
        let src = Gallery.unityLights(Design()).bg
        bg.draw(src.cgImage, CGRect(x: 0, y: CGFloat(cy) - 251 * u, width: 410 * u, height: 502 * u))
        let nf = sys(.semibold, 8.5), nd = digits(nf, 9), pw = Renderer.advance(nf, "% ")
        put("%", nf, CGFloat(cx - 4), CGFloat(by))
        shot = bg.copy()
        let (ah, am, asec) = angles(cal, now), under = rgb(50, 42, 30)
        func blade(_ type: Int, _ len: Int, _ col: UIColor, _ deg: CGFloat) {
            let (b, p) = Gallery.glowBlade(len, col), s = u * k, w = Int((CGFloat(b.w) * s / 2).rounded()) * 2
            hand(type, scaled(b, w, Int((CGFloat(b.h) * s).rounded())), Int((CGFloat(p) * s).rounded()), cx, cy, deg, under: under)
        }
        blade(KrDial.T.hourHand, 96, rgb(120, 255, 130), ah)
        blade(KrDial.T.minuteHand, 160, rgb(255, 120, 140), am)
        let len = Int((165 * u * k).rounded()), tail = Int((22 * u).rounded()), p = len + 1, sb = Bitmap(14, p + tail), yellow = rgb(240, 230, 40)
        sb.ctx.setFillColor(yellow.cgColor); sb.ctx.fill(CGRect(x: 6, y: 1, width: 2, height: CGFloat(len + tail)))
        dot(sb, 7, CGFloat(p), 7 * max(u, 0.7), yellow); dot(sb, 7, CGFloat(p), 3 * max(u, 0.7), rgb(12, 12, 12))
        hand(KrDial.T.secondHand, sb, p, cx, cy, asec, under: under)
        let bat = smallBattery(rgb(140, 110, 255))
        add(KrDial.T.battery, bat, cx - 28, by - 10, under: .black, shown: [(4, cx - 28)])
        number(KrDial.T.batteryNum, nd, cx - 4 + Int(pw) - nd[0].w / 3, by, cap: 9, max: 3, value: "83", centered: true, under: .black)
    }

    // MARK: Çay bardağı

    private func tea(_ hh: String, _ mm: String, _ dd: String, _ wd: Int, _ mo: Int, _ temp: String) {
        let k: CGFloat = q ? 0.57 : 0.68, cx = W / 2, gy = q ? 68 : 92, c: CGFloat = q ? 1 : 1.15, or = rgb(255, 154, 92)
        let gw = Int((150 * k).rounded()), gh = Int((284 * k).rounded()), gx = cx - gw / 2
        bg.draw(PicFace.pic("cy_bg").cgImage, CGRect(x: CGFloat(gx) - 130 * k, y: CGFloat(gy) - 128 * k, width: 410 * k, height: 502 * k))
        let ck = q ? clock(rounded(.bold, 40), 40, cx, 60, align: 0, thick: 0.1) : clock(rounded(.bold, 44), 44, cx, 80, align: 0, thick: 0.1)
        let lx = q ? 38 : 76, rx = q ? 203 : 286, ny = q ? 160 : 196, small = sys(.medium, 7.5 * c), pc = Int((14 * c).rounded()), pf = rounded(.bold, CGFloat(pc))
        let pn = digits(pf, CGFloat(pc), or), pw = Int(ceil(Renderer.advance(pf, "%"))), px = lx - (pw + 2 * pn[0].w) / 2
        put("%", pf, CGFloat(px), CGFloat(ny), or)
        put("pil", small, CGFloat(lx), CGFloat(ny) + 15 * c, gray, 0)
        put(KrFace.city, small, CGFloat(rx), CGFloat(ny) + 15 * c, gray, 0, maxW: q ? 68 : 90)
        shot = bg.copy()
        live(ck, hh, mm)
        addClear(KrDial.T.battery, [1, 3, 5, 7, 10].map { scaled(PicFace.pic("cy_\($0)"), gw, gh) }, gx, gy, show: 3)
        // rakamlar 3 hücrede ortalanır: iki hanede yüzde işaretine yaslansın
        number(KrDial.T.batteryNum, pn, px + pw - pn[0].w / 2 + 1, ny, cap: pc, max: 3, value: "71", centered: true, under: .black)
        let tc = Int((16 * c).rounded()), tf = rounded(.semibold, CGFloat(tc)), one = Int(ceil((0..<10).map { Renderer.advance(tf, String($0)) }.max() ?? 10))
        let tw = degreesW(tf) - (tempCells - min(tempCells, temp.count)) * one
        degrees(tf, tc, rx + tw / 2 - degreesW(tf) + 2, ny, temp)
        let dc = q ? 8 : 9
        date(sys(.medium, CGFloat(dc)), dc, cx, q ? 265 : 326, gray, align: 0, dd: dd, wd: wd, mo: mo)
    }

    // MARK: Pamuk hava

    private func pamuk(_ hh: String, _ mm: String, _ dd: String, _ wd: Int, _ mo: Int, _ temp: String) {
        let c: CGFloat = q ? 1 : 1.15, X = q ? 226 : 326, y = q ? 150 : 176, pale = rgb(255, 217, 227), pink = rgb(255, 180, 198), green = rgb(95, 211, 122)
        let pw = q ? 150 : 182, ph = q ? 182 : 221, px = q ? 2 : 52, py = q ? 91 : 98   // yağmur damlası ve şimşek tarihe değmesin
        let ck = q ? clock(rounded(.bold, 44), 44, 120, 64, align: 0, thick: 0.1) : clock(rounded(.bold, 48), 48, 180, 88, align: 0, thick: 0.1)
        let small = sys(.medium, 7.8 * c), dx = q ? 0 : 4, cx = q ? 0 : 14
        put(KrFace.city, small, CGFloat(X - cx), CGFloat(y) + 67 * c, gray, 1, maxW: q ? 76 : 84)
        shot = bg.copy()
        live(ck, hh, mm)
        // Pamuk'un kılığı ve havanın adı tek öğede: ikisi de gönderilen hava durumuyla değişir
        let day = WeatherFetcher.dayNow, pics = [1, day ? 0 : 5, day ? 1 : 5, 1, 2, 4, 3, 2, 2, 3, 1, 1, 1, 1, 1, 1]
        let art = (0...5).map { scaled(PicFace.pic("pm_\($0)"), pw, ph) }, all = X - px, wf = sys(.semibold, 8.8 * c), wy = CGFloat(y) + 19 * c - CGFloat(py)
        let names = ["Kapalı", "Açık", "Parçalı", "Kapalı", "Sağanak", "Fırtına", "Sulu kar", "Yağmurlu", "Yağmurlu", "Karlı", "Tozlu", "Sisli", "Rüzgârlı", "Kapalı", "Kapalı", "Kapalı"]
        let frames = zip(pics, names).map { (p: Int, n: String) -> Bitmap in
            let b = Bitmap(all, ph)
            b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: all, height: ph))
            b.draw(art[p], 0, 0)
            Renderer.drawText(b, n, wf, CGFloat(all) - Renderer.advance(wf, n), wy, pink)
            return b
        }
        let place = bg.copy()
        addClear(KrDial.T.weather, frames, px, py, show: kindNow)
        // önizlemede opak çizilen resim semtin üstünü örter; saatte siyah yerler saydamdır
        let cr = CGRect(x: X - 74, y: y + Int(55 * c), width: 74, height: Int(18 * c))
        shot.draw(Gallery.crop(place, cr), cr.minX, cr.minY)
        let tc = Int((25 * c).rounded()), tf = rounded(.semibold, CGFloat(tc))
        degrees(tf, tc, X - degreesW(tf) + 2, y, temp, pale)
        let dc = q ? 8 : 9
        date(sys(.medium, CGFloat(dc) - 0.2), dc, X - dx, y + Int(52 * c), gray, align: 1, dd: dd, wd: wd, mo: mo)
        let bx = q ? X - 38 : X - 66, by = y + Int((80 * c).rounded()), bat = smallBattery(green), bn = digits(sys(.semibold, 7.6), 8, green)
        add(KrDial.T.battery, bat, bx, by - 1, under: .black, shown: [(3, bx)])
        number(KrDial.T.batteryNum, bn, bx + 23 - bn[0].w / 3, by + 8, cap: 8, max: 3, value: "71", centered: true, under: .black)
    }

    // MARK: Güneş yolu

    private func sun(_ hh: String, _ mm: String, _ now: Date) {
        let c = bg.ctx, rise = Gallery.hm("xRise") ?? 7, set = Gallery.hm("xSet") ?? 17, noon = (rise + set) / 2, t = Double(FaceSame.sunNow) / 60
        let hy: CGFloat = q ? 163 : 212, amp: CGFloat = q ? 50 : 66, x0: CGFloat = q ? 18 : 26, x1 = CGFloat(W) - x0, base = cos(2 * .pi * (rise - noon) / 24)
        func pt(_ v: Double) -> CGPoint {
            CGPoint(x: x0 + (x1 - x0) * CGFloat((v - noon + 12) / 24), y: hy - amp * CGFloat((cos(2 * .pi * (v - noon) / 24) - base) / (1 - base) * 0.75))
        }
        let s = pt(((t - noon + 12).truncatingRemainder(dividingBy: 24) + 24).truncatingRemainder(dividingBy: 24) + noon - 12), up = s.y < hy
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [rgb(90, 160, 255, up ? 0.55 : 0.12).cgColor, rgb(90, 160, 255, 0).cgColor] as CFArray, locations: [0, 1]) {
            c.drawRadialGradient(g, startCenter: s, startRadius: 0, endCenter: s, endRadius: (q ? 85 : 115) * (up ? 1 : 0.6), options: [])
        }
        let e: CGFloat = q ? 15 : 8
        c.setStrokeColor(rgb(70, 70, 74).cgColor); c.setLineWidth(1)
        c.move(to: CGPoint(x: e, y: hy + 0.5)); c.addLine(to: CGPoint(x: CGFloat(W) - e, y: hy + 0.5)); c.strokePath()
        c.setStrokeColor(rgb(150, 150, 155).cgColor); c.setLineWidth(1.3); c.beginPath()
        for i in 0...200 { let p = pt(noon - 12 + 24 * Double(i) / 200); if i == 0 { c.move(to: p) } else { c.addLine(to: p) } }
        c.strokePath()
        dot(bg, s.x, s.y, q ? 5.5 : 7, up ? .white : rgb(150, 170, 200))
        let blue = rgb(64, 156, 255), next = t > rise && t < set ? ("BATIŞ", set) : ("DOĞUŞ", rise), mins = Int((next.1 * 60).rounded())
        let label = String(format: "%@ %d:%02d", next.0, mins / 60, mins % 60), f = sys(.medium, q ? 9.5 : 11), lw = Renderer.advance(f, label)
        if q {
            put(label, f, 204, 252, blue, 1); Gallery.symAny(bg, ["timer", "stopwatch"], 11.5, blue, cx: 215, cy: 247)
        } else {
            put(label, f, 172, 306, blue, 0); Gallery.symAny(bg, ["timer", "stopwatch"], 13.5, blue, cx: 172 + lw / 2 + 14, cy: 300.5)
        }
        let ck = q ? clock(sys(.light, 30), 30, 220, 76, align: 1, thick: 0.045) : clock(sys(.light, 38), 38, 180, 104, align: 0, thick: 0.045)
        shot = bg.copy()
        live(ck, hh, mm)
    }

    // MARK: Canlı kartlar

    private func cards(_ hh: String, _ mm: String, _ wd: Int, _ temp: String) {
        let c: CGFloat = q ? 1 : 1.15, card = rgb(34, 34, 36), x: CGFloat = q ? 14 : 40, w: CGFloat = q ? 212 : 280
        let y1: CGFloat = q ? 98 : 122, y2: CGFloat = q ? 196 : 226, h: CGFloat = q ? 60 : 70, l = x + 13 * c, r = x + w - 13 * c
        let hf = sys(.medium, 9 * c), sf = sys(.medium, 9.3 * c), rf = sys(.regular, 9.3 * c), bf = sys(.regular, 11.5 * c), e = Gallery.wxExtra()
        for (t, y) in [("Hava", y1), ("Bugün", y2)] {
            bg.ctx.setFillColor(card.cgColor); bg.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: 14 * c).cgPath); bg.ctx.fillPath()
            put(t, hf, l, y - 6 * c)
        }
        let list = wxNames, words20 = words(list, sf, 9.3 * c, align: 1, gray)
        put(KrFace.city, sys(.semibold, 11.5 * c), l, y1 + 22 * c, .white, -1, maxW: r - l - Renderer.advance(sf, list[kindNow]) - 8)
        if e.hasLoHi { put("D:\(e.lo)°  Y:\(e.hi)°", sf, r, y1 + 49 * c, gray, 1) }
        let sc = Int((11.5 * c).rounded()), sn = digits(bf, CGFloat(sc)), sw = sn[0].w, nc = Int((9.3 * c).rounded()), nd = digits(rf, CGFloat(nc), gray), nw = nd[0].w
        // adım 5, nabız ve pil 3 hücrede ortalanır; alışılmış hane sayısında yazıya yaslansın
        put("adım", bf, l + CGFloat(sw) * 4.5 + 4, y2 + 24 * c)
        put("Nabız ", rf, l, y2 + 47 * c, gray)
        let hx = Int(l + Renderer.advance(rf, "Nabız ")) - nw / 2, px = Int(r) - nw * 5 / 2
        put("Pil %", rf, CGFloat(px + nw / 2) - 1, y2 + 47 * c, gray, 1)
        let ck = q ? clock(sys(.medium, 12), 12, 212, 47, align: 1, thick: 0.085) : clock(sys(.medium, 14), 14, 180, 46, align: 0, thick: 0.085)
        shot = bg.copy()
        live(ck, hh, mm)
        let dc = q ? 17 : 19, f = sys(.regular, CGFloat(dc)), mon = Gallery.trDaysFull, sunFirst = [mon[6]] + mon[0..<6]
        let dw = Int(ceil(mon.map { Renderer.advance(f, $0) }.max() ?? 90)) + 2, col = rgb(128, 128, 132)
        let names = (sunFirst + sunFirst).map { (t: String) -> Bitmap in
            let b = Bitmap(dw, dc + 15); Renderer.drawText(b, t, f, q ? 1 : (CGFloat(dw) - Renderer.advance(f, t)) / 2, CGFloat(dc) + 8, col); return b
        }
        let dx = q ? 25 : 180 - dw / 2
        add(KrDial.T.weekday, names, dx, (q ? 68 : 80) - dc - 8, under: .black, shown: [(wd, dx)])
        let wx = Int(r) - words20[0].w + 1
        add(KrDial.T.weather, words20, wx, Int(y1 + 22 * c) - Int(ceil(9.3 * c)) - 8, under: card, shown: [(kindNow, wx)])
        let tc = Int((15 * c).rounded()), tf = sys(.semibold, CGFloat(tc)), cell = Int(ceil((0..<10).map { Renderer.advance(tf, String($0)) }.max() ?? 10))
        // tek hanede boş kalan hücre kartın sol boşluğuna taşar
        degrees(tf, tc, Int(l) - (temp.count == 1 ? min(cell, Int(l - x) - 2) : 0), Int(y1 + 50 * c), temp, rgb(236, 228, 212), under: card)
        number(KrDial.T.steps, sn, Int(l) - sw / 2, Int(y2 + 24 * c), cap: sc, max: 5, value: "6248", centered: true, under: card)
        number(KrDial.T.heart, nd, hx, Int(y2 + 47 * c), cap: nc, max: 3, value: "72", centered: true, under: card)
        number(KrDial.T.batteryNum, nd, px, Int(y2 + 47 * c), cap: nc, max: 3, value: "83", centered: true, under: card)
    }

    // MARK: Krem hava

    private func cream(_ hh: String, _ mm: String, _ dd: String, _ wd: Int, _ temp: String, _ cal: Calendar, _ now: Date) {
        let k = bg.ctx, paper = rgb(226, 221, 211), ink = rgb(22, 21, 19), grey = rgb(92, 89, 82), soft = rgb(196, 191, 180), mid = rgb(70, 67, 61), disc = rgb(205, 201, 189), plate = rgb(188, 185, 172)
        let c: CGFloat = q ? 1 : 1.13, dx = q ? 51 : 90, dy = q ? 47 : 86, rx = q ? 51 : 90, ry = q ? 114 : 160, X = q ? 163 : 222, Y = q ? 84 : 112, D: CGFloat = q ? 68 : 80
        let bx = q ? 16 : 54, ys: [CGFloat] = q ? [170, 190, 214, 237] : [213, 237, 263, 287], e = Gallery.wxExtra()
        k.setFillColor(paper.cgColor); k.fill(CGRect(x: 0, y: 0, width: W, height: H))
        dot(bg, CGFloat(dx), CGFloat(dy), 27 * c, disc)
        arc(bg, CGFloat(rx), CGFloat(ry), 25 * c, 0, 359.9, 5 * c, soft)
        dot(bg, CGFloat(X), CGFloat(Y), D, plate)
        for i in 0..<60 {
            let big = i % 5 == 0, a = CGFloat(i) * .pi / 30, r1 = D * (big ? 0.975 : 0.983), r2 = D * (big ? 0.82 : 0.917)
            k.setStrokeColor((big ? ink : rgb(112, 109, 99)).cgColor); k.setLineWidth(D * (big ? 0.038 : 0.018))
            k.move(to: CGPoint(x: CGFloat(X) + r1 * sin(a), y: CGFloat(Y) - r1 * cos(a))); k.addLine(to: CGPoint(x: CGFloat(X) + r2 * sin(a), y: CGFloat(Y) - r2 * cos(a))); k.strokePath()
        }
        put(KrFace.city, sys(.medium, 8.5 * c), CGFloat(bx), ys[0], grey, -1, maxW: q ? 90 : 100)
        if e.hasLoHi { put("Düşük: \(e.lo)°, Yüksek: \(e.hi)°", sys(.medium, 11.5 * c), CGFloat(bx), ys[2], ink, -1, maxW: q ? 206 : 250) }
        put("Gün batımı: " + ((ud.stringArray(forKey: "xSet") ?? []).first ?? "--:--"), sys(.regular, 11 * c), CGFloat(bx), ys[3], grey, -1, maxW: q ? 206 : 230)
        let hc = q ? 17 : 20, ck = clock(sys(.semibold, CGFloat(hc)), hc, W / 2, q ? 266 : 328, align: 0, thick: 0.085, ink)
        shot = bg.copy()

        live(ck, hh, mm, under: paper)
        let wc = Int((8 * c).rounded()), wf = sys(.semibold, CGFloat(wc)), ww = Int(44 * c)
        let wn = weekdays(true).map { (t: String) -> Bitmap in
            let b = Bitmap(ww, wc + 8); Renderer.drawText(b, t, wf, (CGFloat(ww) - Renderer.advance(wf, t)) / 2, CGFloat(wc) + 4, rgb(120, 117, 108)); return b
        }
        add(KrDial.T.weekday, wn, dx - ww / 2, dy - Int(7 * c) - wc - 4, under: disc, shown: [(wd, dx - ww / 2)])
        let nc = Int((16.5 * c).rounded()), nd = digits(sys(.semibold, CGFloat(nc)), CGFloat(nc), ink)
        number(KrDial.T.day, nd, dx - nd[0].w, dy + Int(15 * c), cap: nc, max: 2, value: dd, under: disc)
        let ring = batteryRing(25 * c, 5 * c, mid), gx = rx - ring[0].w / 2
        add(KrDial.T.battery, ring, gx, ry - ring[0].h / 2, under: soft, shown: [(3, gx)])
        let bc = Int((11 * c).rounded()), bn = digits(sys(.semibold, CGFloat(bc)), CGFloat(bc), ink)
        number(KrDial.T.batteryNum, bn, rx - 3 * bn[0].w / 2, ry + Int(5 * c), cap: bc, max: 3, value: "71", centered: true, under: paper)

        // hava: simge ve ad tek öğede, derece aralarındaki boşlukta
        let base = Int(ys[1]), tc = Int((13.5 * c).rounded()), tf = sys(.semibold, CGFloat(tc)), tx = bx + Int(24 * c), wx = tx + degreesW(tf) + Int(5 * c)
        let right = q ? 230 : 316, w = right - bx, h = Int(26 * c), top = base - Int(19 * c), list = wxNames
        let frames = list.enumerated().map { (i: Int, n: String) -> Bitmap in
            let b = Bitmap(w, h), room = CGFloat(right - wx - 2), a = Renderer.advance(tf, n)
            Gallery.symAny(b, [CreamFace.symbols[skyIds[i]], "cloud.fill"], 13.5 * c, ink, cx: 11 * c, cy: CGFloat(base - top) - 6 * c)
            Renderer.drawText(b, n, a > room ? tf.withSize(tf.pointSize * room / a) : tf, CGFloat(wx - bx), CGFloat(base - top), ink)
            return b
        }
        add(KrDial.T.weather, frames, bx, top, under: paper, shown: [(kindNow, bx)])
        degrees(tf, tc, tx, base, temp, ink, under: paper)

        let (ah, am, asec) = angles(cal, now)
        func stick(_ type: Int, _ len: CGFloat, _ width: CGFloat, _ deg: CGFloat) {
            let b = Bitmap(14, Int(len) + 6), p = Int(len) + 3, l = b.ctx
            l.setLineCap(.round)
            for (col, lw, from) in [(UIColor.white, width + 2.6, 0.18 * D), (ink, width, 0)] as [(UIColor, CGFloat, CGFloat)] {
                l.setStrokeColor(col.cgColor); l.setLineWidth(lw)
                l.move(to: CGPoint(x: 7, y: CGFloat(p) - from)); l.addLine(to: CGPoint(x: 7, y: 4)); l.strokePath()
            }
            hand(type, b, p, X, Y, deg, under: plate)
        }
        stick(KrDial.T.hourHand, 0.52 * D, 0.062 * D, ah)
        stick(KrDial.T.minuteHand, 0.8 * D, 0.05 * D, am)
        let sl = Int(0.86 * D), tail = Int(0.14 * D), sb = Bitmap(10, sl + tail + 2)
        sb.ctx.setFillColor(grey.cgColor); sb.ctx.fill(CGRect(x: 4.2, y: 1, width: 1.6, height: CGFloat(sl + tail)))
        dot(sb, 5, CGFloat(sl + 1), 0.05 * D, ink)
        hand(KrDial.T.secondHand, sb, sl + 1, X, Y, asec, under: plate)
    }
}
