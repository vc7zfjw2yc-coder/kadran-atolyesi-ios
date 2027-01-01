import PhotosUI
import SwiftUI
import Vision

// Onuncu paket (01.01.2027): Profil kartı, Nabız günü, Stres günü, Sosyal profil, Mavi profil. Yönetici: Ali Kıyak

/// Profil kartı ve Sosyal profil kadranlarının resimleri ve yazıları
enum Profil {
    private static var ud: UserDefaults { .standard }
    /// 0 profil resmi, 1 kartın üst resmi, 2-4 alttaki üç fotoğraf, 5 mavi profilin kapağı, 6 masaüstü, 7 telefon, 8 kilit ekranı
    static func url(_ i: Int) -> URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("profil-\(i).jpg") }
    static func image(_ i: Int) -> UIImage? { UIImage(contentsOfFile: url(i).path) }
    static var rev: Int { get { ud.integer(forKey: "profilRev") } set { ud.set(newValue, forKey: "profilRev") } }
    static var name: String { get { let s = (ud.string(forKey: "profilAd") ?? "").trimmingCharacters(in: .whitespaces); return s.isEmpty ? "Ali Kıyak" : s } set { ud.set(newValue, forKey: "profilAd") } }
    static var user: String { get { let s = (ud.string(forKey: "profilKul") ?? "").trimmingCharacters(in: .whitespaces); return s.isEmpty ? "ali.kiyak" : s } set { ud.set(newValue, forKey: "profilKul") } }
    /// Sosyal profil: 0 koyu, 1 açık, 2 renkli saat
    static var style: Int { get { ud.integer(forKey: "profilTarz") } set { ud.set(newValue, forKey: "profilTarz") } }
    /// Mavi profil: 0 koyu, 1 açık
    static var blueStyle: Int { get { ud.integer(forKey: "profilMavi") } set { ud.set(newValue, forKey: "profilMavi") } }
    static var letters: String { name.split(separator: " ").prefix(2).compactMap { $0.first.map(String.init) }.joined().uppercased(with: Locale(identifier: "tr_TR")) }
    static var place: String {
        let c = (ud.string(forKey: "xCity") ?? "").components(separatedBy: ",").first?.trimmingCharacters(in: .whitespaces) ?? ""
        return c.isEmpty ? "Hava" : c
    }
    static var temp: Int { ud.object(forKey: "cTemp") as? Int ?? 21 }
    static var key: String { "\(rev)-\(style)\(blueStyle)-\(name)-\(user)-\(place)-\(Glass.cells(temp))" }

    static func save(_ im: UIImage, _ i: Int) {
        var p = im.downsized(maxSide: 1400)
        if i == 0 { p = square(p) }
        if let j = p.downsized(maxSide: i == 0 ? 400 : i == 1 || i > 4 ? 900 : 500).jpegData(compressionQuality: 0.9) { try? j.write(to: url(i)); rev += 1 }
    }
    static func remove(_ i: Int) { try? FileManager.default.removeItem(at: url(i)); rev += 1 }
    static func changed() { for n in [PackFace.card, PackFace.social, PackFace.blue] + PackFace.twelve { PackFace.changed(n) } }
    /// Fotoğrafta yüz varsa ortasına yüz gelir, yoksa fotoğrafın ortası
    static func square(_ im: UIImage) -> UIImage {
        guard let cg = im.cgImage else { return im }
        let W = CGFloat(cg.width), H = CGFloat(cg.height)
        var r = CGRect(x: (W - min(W, H)) / 2, y: (H - min(W, H)) * 0.4, width: min(W, H), height: min(W, H))
        let q = VNDetectFaceRectanglesRequest()
        try? VNImageRequestHandler(cgImage: cg).perform([q])
        if let f = q.results?.max(by: { $0.boundingBox.width < $1.boundingBox.width })?.boundingBox {
            let s = min(min(W, H), max(f.width * W, f.height * H) * 2.1), cx = f.midX * W, cy = (1 - f.midY) * H
            r = CGRect(x: min(max(0, cx - s / 2), W - s), y: min(max(0, cy - s * 0.52), H - s), width: s, height: s)
        }
        return cg.cropping(to: r.integral).map { UIImage(cgImage: $0) } ?? im
    }
}

/// Nabız ve stresin bugünkü ölçümleri
enum DayGraph {
    static func today(_ pulse: Bool, _ now: Date = PackFace.now) -> [(t: Date, v: Int)] {
        let c = Calendar.current
        return (pulse ? HealthLog.heart.map { ($0.t, $0.bpm) } : HealthLog.body.map { ($0.t, $0.stress) }).filter { $0.1 > 0 && c.isDate($0.0, inSameDayAs: now) && $0.0 <= now }.map { (t: $0.0, v: $0.1) }
    }
    /// Günün dilimleri; ölçüm olmayan dilim nil. Sık ölçümde 36, seyrekte 24 çubuk
    static func bins(_ a: [(t: Date, v: Int)]) -> [Int?] {
        let gaps = zip(a.dropFirst(), a).map { $0.0.t.timeIntervalSince($0.1.t) }.sorted(), n = gaps.count > 3 && gaps[gaps.count / 2] <= 2400 ? 36 : 24
        var s = [[Int]](repeating: [], count: n)
        for x in a { let k = Int(x.t.timeIntervalSince(Calendar.current.startOfDay(for: x.t)) / 86400 * Double(n)); s[min(n - 1, max(0, k))].append(x.v) }
        return s.map { $0.max() }
    }
    static func word(_ v: Int) -> String { v < 30 ? "rahat" : v < 60 ? "normal" : v < 80 ? "yorgun" : "yoğun" }
    /// Grafik dört saatte bir yenilenir
    static func key(_ pulse: Bool) -> String { today(pulse).last.map { "\(Calendar.current.component(.hour, from: $0.t) / 4)" } ?? "-" }
    private static var asked = Date.distantPast
    /// Kadran saatteyken ölçümler saatte bir okunur
    static func tick() {
        guard PackFace.on(PackFace.pulse) || PackFace.on(PackFace.stress), Calendar.current.component(.hour, from: Date()) >= 6 else { return }
        let m = Model.shared, now = Date()
        guard !m.busy, !m.up.busy, let id = m.deviceId, now.timeIntervalSince(UserDefaults.standard.object(forKey: "hAt") as? Date ?? .distantPast) > 3600, now.timeIntervalSince(asked) > 1200 else { return }
        asked = now
        m.up.upload(id: id, file: nil, faceId: 0, health: true) { _, _ in }
    }
}

extension PackFace {
    static let ten = [card, pulse, stress, social, blue]

    /// Resmi alana doldurur, taşan yer kesilir
    static func fill(_ b: Bitmap, _ im: CGImage, _ r: CGRect, _ clip: UIBezierPath, _ up: CGFloat = 0.4) {
        // 2 piksel taşar: küçültülmüş resmin yarım kalan kenarı ince beyaz çizgi bırakıyordu
        let k = max((r.width + 4) / CGFloat(im.width), (r.height + 4) / CGFloat(im.height)), w = CGFloat(im.width) * k, h = CGFloat(im.height) * k
        b.ctx.saveGState(); b.ctx.addPath(clip.cgPath); b.ctx.clip()
        b.draw(im, CGRect(x: r.minX + (r.width - w) / 2, y: r.minY + (r.height - h) * up, width: w, height: h))
        b.ctx.restoreGState()
    }
    static func shade(_ b: Bitmap, _ p: UIBezierPath, _ cols: [UIColor], _ at: [CGFloat], _ a: CGPoint, _ z: CGPoint) {
        b.ctx.saveGState(); b.ctx.addPath(p.cgPath); b.ctx.clip(); Renderer.linear(b.ctx, cols, at, a, z); b.ctx.restoreGState()
    }
    static func avatar(_ b: Bitmap, _ p: CGPoint, _ r: CGFloat, _ ground: UIColor, _ ink: UIColor) {
        Draw.dot(b.ctx, p.x, p.y, r, r, ground)
        let box = CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)
        if let im = Profil.image(0)?.cgImage { fill(b, im, box, UIBezierPath(ovalIn: box), 0.5) }
        else { let f = sys(r * 0.84, .heavy); mid(b, Profil.letters, f, p.x, p.y + f.capHeight / 2, ink) }
    }
    /// "Perşembe 31 Aralık", soldan; bittiği yer döner
    static func dateLeft(_ L: inout Renderer.Layout, _ f: UIFont, _ x: Int, _ base: Int, _ col: UIColor) -> Int {
        let d = Draw.Digits(f, col), t = Templates.now(), sp = Int(ceil(Renderer.advance(f, " "))), days = Gallery.trDaysFull, mon = Gallery.monthsTitle
        let wd = Draw.words(days, f, col, align: -1), mo = Draw.words(mon, f, col, align: -1), a = Int(ceil(Renderer.advance(f, days[t.dow]))), n = 2 * d.w
        L.items.append(Renderer.Item(5, wd.imgs, x - 2, base - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(d.item(x + a + sp, base, DataType.day, Align.left, t.day))
        L.items.append(Renderer.Item(5, mo.imgs, x + a + sp + n + sp - 2, base - mo.up, type: DataType.month, sample: t.month))
        return x + a + sp + n + sp + Int(ceil(Renderer.advance(f, mon[t.month])))
    }
    static func dateWidth(_ f: UIFont) -> CGFloat {
        let t = Templates.now()
        return Renderer.advance(f, Gallery.trDaysFull[t.dow] + " " + Gallery.monthsTitle[t.month] + " ") + CGFloat(2 * Draw.Digits(f, white).w)
    }
    /// "Mamak 4°", derece canlı
    static func weather(_ L: inout Renderer.Layout, _ f: UIFont, _ x: CGFloat, _ base: Int, _ col: UIColor, _ lead: String) {
        let t = lead + Profil.place + " ", d = Draw.Digits(f, col), now = Profil.temp, r = Int(x + Renderer.advance(f, t)) + Glass.cells(now) * d.w
        Renderer.drawText(L.bg, t, f, x, CGFloat(base), col)
        let it = d.item(r, base, Weather.typeTemp, Align.right, now); it.tag = "sabit_hava"; L.items.append(it)
        Renderer.drawText(L.bg, "°", f, CGFloat(r), CGFloat(base), col)
    }
    /// "23:41", ortası x
    static func time(_ L: inout Renderer.Layout, _ f: UIFont, _ x: CGFloat, _ base: Int, _ col: UIColor) {
        let d = Draw.Digits(f, col), t = Templates.now(), cw = Renderer.advance(f, ":"), x0 = Int(x - (CGFloat(4 * d.w) + cw) / 2)
        L.items.append(d.item(x0, base, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(d.item(x0 + 2 * d.w + Int(cw), base, DataType.minute, Align.left, t.m, pad2: true))
        Renderer.drawText(L.bg, ":", f, CGFloat(x0 + 2 * d.w), CGFloat(base) - f.pointSize * 0.05, col)
    }

    // MARK: 454 · Profil kartı
    static func cardFace() -> Renderer.Layout {
        let W = CGFloat(Renderer.W), bg = Bitmap(Renderer.W, Renderer.H), c = bg.ctx, paper = Draw.rgb(236, 236, 238), ink = Draw.rgb(11, 11, 12), soft = Draw.rgb(92, 92, 98), red = Draw.rgb(229, 42, 40), black = UIColor.black
        c.setFillColor(black.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: W, height: 502))
        let top = CGRect(x: 0, y: 0, width: W, height: 233)
        if let im = Profil.image(1)?.cgImage { fill(bg, im, top, UIBezierPath(rect: top)) }
        else {
            for (x, y) in [(300, -70), (205, 30), (110, 130)] as [(CGFloat, CGFloat)] {
                shade(bg, UIBezierPath(rect: CGRect(x: 0, y: y, width: x, height: 130)), [Draw.rgb(200, 32, 31), black], [0, 1], CGPoint(x: 0, y: y), CGPoint(x: 0, y: y + 130))
                let p = UIBezierPath(); p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x + 150, y: 262)); p.addLine(to: CGPoint(x: x - 10, y: 262)); p.addLine(to: CGPoint(x: x - 10, y: y)); p.close()
                shade(bg, p, [Draw.rgb(212, 37, 35), black, black], [0, 0.75, 1], CGPoint(x: x + 150, y: y), CGPoint(x: x - 10, y: y + (262 - y) * 0.55))
            }
        }
        c.setFillColor(paper.cgColor); c.fillBox(CGRect(x: 0, y: 232, width: W, height: 270))
        Draw.dot(c, 82, 232, 54, 54, paper)
        avatar(bg, CGPoint(x: 82, y: 232), 46, black, Draw.rgb(240, 51, 48))
        box(bg, CGRect(x: 222, y: 252, width: 164, height: 64), 32, black)
        var L = Renderer.Layout(bg: bg)
        time(&L, sys(37, .bold), 304, 297, white)
        let n = fit(Profil.name, 35, .bold, 300, least: 20)
        Renderer.drawText(bg, n.1, n.0, 30, 352, ink)
        let bx = 30 + Renderer.advance(n.0, n.1) + 24
        Draw.dot(c, bx, 340, 14, 14, red)
        c.setStrokeColor(white.cgColor); c.setLineWidth(3); c.setLineCap(.round); c.setLineJoin(.round)
        c.move(to: CGPoint(x: bx - 6, y: 340)); c.addLine(to: CGPoint(x: bx - 2, y: 345)); c.addLine(to: CGPoint(x: bx + 6, y: 336)); c.strokePath()
        _ = dateLeft(&L, sys(22, .regular), 30, 386, soft)
        let bf = sys(24, .bold), rf = sys(24, .regular), d = Draw.Digits(bf, ink)
        L.items.append(d.item(30, 426, DataType.steps, Align.left, 6240))
        var x = 30 + CGFloat(5 * d.w) + 1
        Renderer.drawText(bg, "Adım", rf, x, 426, soft); x += Renderer.advance(rf, "Adım") + 16 + CGFloat(3 * d.w)
        L.items.append(d.item(Int(x), 426, DataType.heart, Align.right, 72))
        Renderer.drawText(bg, "Nabız", rf, x + 6, 426, soft)
        let pin = UIBezierPath(); pin.move(to: CGPoint(x: 41, y: 470)); pin.addCurve(to: CGPoint(x: 32, y: 455), controlPoint1: CGPoint(x: 38, y: 465), controlPoint2: CGPoint(x: 32, y: 460))
        pin.addArc(withCenter: CGPoint(x: 41, y: 455), radius: 9, startAngle: .pi, endAngle: 0, clockwise: true); pin.addCurve(to: CGPoint(x: 41, y: 470), controlPoint1: CGPoint(x: 50, y: 460), controlPoint2: CGPoint(x: 44, y: 465)); pin.close()
        c.setFillColor(red.cgColor); c.fillPart(pin); Draw.dot(c, 41, 455, 3.4, 3.4, paper)
        weather(&L, rf, 58, 466, ink, "")
        return L
    }

    // MARK: 455-456 · Nabız günü, Stres günü
    static func graphFace(_ pulse: Bool) -> Renderer.Layout {
        let bg = ground(pulse ? [UIColor.black, UIColor.black] : [Draw.rgb(13, 23, 48), Draw.rgb(13, 23, 48)], [0, 1]), col = pulse ? Draw.rgb(255, 45, 63) : Draw.rgb(53, 224, 208), soft = UIColor(white: 1, alpha: 0.72)
        var L = Renderer.Layout(bg: bg)
        let hf = sys(32, .semibold), a = DayGraph.today(pulse), hi = a.map(\.v).max(), lo = a.map(\.v).min()
        Renderer.drawText(bg, pulse ? "Nabız" : "Stres", hf, 36, 62, white)
        time(&L, hf, 374 - (4 * CGFloat(Draw.Digits(hf, white).w) + Renderer.advance(hf, ":")) / 2, 62, white)
        box(bg, CGRect(x: 20, y: 84, width: 370, height: 190), 26, pulse ? UIColor(white: 1, alpha: 0.115) : UIColor(red: 0.55, green: 0.65, blue: 0.9, alpha: 0.2))
        let c = bg.ctx, x0: CGFloat = 36, w: CGFloat = 296, my: CGFloat = 160, sf = sys(21, .regular)
        c.setLineWidth(1.5); c.setStrokeColor(UIColor(white: 1, alpha: 0.2).cgColor); c.setLineDash(phase: 0, lengths: [4, 5])
        for k in 0...4 { let x = x0 + w * CGFloat(k) / 4; c.move(to: CGPoint(x: x, y: 98)); c.addLine(to: CGPoint(x: x, y: 222)); c.strokePath() }
        c.setLineDash(phase: 0, lengths: [])
        let b = DayGraph.bins(a), step = w / CGFloat(b.count), bw = step * 0.52
        for (i, v) in b.enumerated() {
            let x = x0 + step * (CGFloat(i) + 0.5) - bw / 2
            guard let v = v, let hi = hi, let lo = lo else { box(bg, CGRect(x: x, y: my - bw / 2, width: bw, height: bw), bw / 2, UIColor(white: 1, alpha: 0.2)); continue }
            let h = 12 + 98 * CGFloat(v - lo) / CGFloat(max(1, hi - lo))
            box(bg, CGRect(x: x, y: my - h / 2, width: bw, height: h), bw / 2, col)
        }
        if let hi = hi, let lo = lo { Renderer.drawText(bg, "\(hi)", sf, 340, 120, soft); Renderer.drawText(bg, "\(lo)", sf, 340, 220, soft) }
        Renderer.drawText(bg, "00:00", sf, 36, 256, soft); mid(bg, "12:00", sf, x0 + w / 2, 256, soft); right(bg, "24:00", sf, x0 + w, 256, soft)
        Renderer.drawText(bg, "Şu an", sys(26, .medium), 32, 324, white)
        let d = Draw.Digits(sys(84, .bold), white)
        L.items.append(d.item(30, 408, pulse ? DataType.heart : Gallery.typeStress, Align.left, a.last?.v ?? (pulse ? 72 : 28)))
        let ux = CGFloat(30 + (pulse ? 3 : 2) * d.w + 12), uf = sys(25, .regular), ff = sys(24, .regular), dim = UIColor(white: 1, alpha: 0.64)
        if pulse {
            Gallery.symAny(bg, ["heart"], 28, col, cx: ux + 16, cy: 360)
            Renderer.drawText(bg, "atım/dk", uf, ux, 406, white)
            // en düşük ve en yüksek saatte canlı
            let n = Draw.Digits(ff, dim), r = 32 + Int(Renderer.advance(ff, "Bugün ")) + (lo ?? 60 > 99 ? 3 : 2) * n.w, dash = Renderer.advance(ff, " - ")
            Renderer.drawText(bg, "Bugün ", ff, 32, 454, dim)
            L.items.append(n.item(r, 454, Gallery.typeHeartMin, Align.right, lo ?? 60))
            Renderer.drawText(bg, " - ", ff, CGFloat(r), 454, dim)
            L.items.append(n.item(r + Int(dash), 454, Gallery.typeHeartMax, Align.left, hi ?? 110))
        } else {
            let av = a.isEmpty ? nil : a.map(\.v).reduce(0, +) / a.count
            Gallery.symAny(bg, (av ?? 0) < 60 ? ["face.smiling.inverse", "face.smiling"] : ["face.dashed.fill", "face.dashed"], 30, col, cx: ux + 16, cy: 360)
            Renderer.drawText(bg, av.map { "Gün " + DayGraph.word($0) } ?? "Ölçüm yok", uf, ux, 406, col)
            Renderer.drawText(bg, lo.flatMap { l in hi.map { "Bugün \(l) - \($0)" } } ?? "Bugün ölçüm yok", ff, 32, 454, dim)
        }
        return L
    }

    // MARK: 457 · Sosyal profil
    static func socialFace() -> Renderer.Layout {
        let s = Profil.style, light = s == 1, bg = Bitmap(Renderer.W, Renderer.H), c = bg.ctx, ink = light ? Draw.rgb(11, 11, 12) : white, soft = light ? Draw.rgb(102, 102, 108) : Draw.rgb(168, 168, 174)
        let ring = [Draw.rgb(255, 177, 61), Draw.rgb(240, 56, 107), Draw.rgb(154, 61, 240)]
        c.setFillColor((light ? white : UIColor.black).cgColor); c.fillBox(CGRect(x: 0, y: 0, width: 410, height: 502))
        let u = fit(Profil.user, 25, .bold, 260); mid(bg, u.1, u.0, 205, 52, ink)
        // renkli halka
        let p = CGPoint(x: 86, y: 118), o = UIBezierPath(ovalIn: CGRect(x: p.x - 50, y: p.y - 50, width: 100, height: 100))
        shade(bg, o, ring, [0, 0.5, 1], CGPoint(x: 36, y: 168), CGPoint(x: 136, y: 68))
        Draw.dot(c, p.x, p.y, 44, 44, light ? white : .black)
        avatar(bg, p, 39, Draw.rgb(43, 47, 58), white)
        var L = Renderer.Layout(bg: bg)
        let nf = sys(29, .bold), d = Draw.Digits(nf, ink), tf = sys(19, .regular)
        L.items.append(d.item(190, 118, DataType.steps, Align.center, 6240)); mid(bg, "Adım", tf, 190, 144, soft)
        L.items.append(d.item(272, 118, DataType.heart, Align.center, 72)); mid(bg, "Nabız", tf, 272, 144, soft)
        let pw = Renderer.advance(nf, "%"), bx = 346 - (pw + CGFloat(2 * d.w)) / 2
        Renderer.drawText(bg, "%", nf, bx, 118, ink)
        L.items.append(d.item(Int(bx + pw), 118, DataType.battery, Align.left, 84)); mid(bg, "Pil", tf, 346, 144, soft)
        let n = fit(Profil.name, 25, .bold, 340); Renderer.drawText(bg, n.1, n.0, 30, 204, ink)
        var z: CGFloat = 21
        let tail = " · " + Profil.place + " -88°"
        while z > 15, dateWidth(sys(z, .regular)) + Renderer.advance(sys(z, .regular), tail) > 350 { z -= 0.5 }
        let f = sys(z, .regular), e = dateLeft(&L, f, 30, 233, soft)
        weather(&L, f, CGFloat(e), 233, soft, " · ")
        let tb = UIBezierPath(roundedRect: CGRect(x: 28, y: 250, width: 354, height: 62), cornerRadius: 18)
        if s == 2 { shade(bg, tb, ring, [0, 0.5, 1], CGPoint(x: 60, y: 340), CGPoint(x: 350, y: 222)) } else { c.setFillColor((light ? Draw.rgb(239, 239, 241) : Draw.rgb(38, 38, 41)).cgColor); c.fillPart(tb) }
        time(&L, sys(50, .regular), 205, 299, s == 1 ? ink : white)
        for i in 0..<3 {
            let r = CGRect(x: 18 + CGFloat(i) * 126, y: 328, width: 122, height: 140), q = UIBezierPath(rect: r)
            if let im = Profil.image(i + 2)?.cgImage { fill(bg, im, r, q); continue }
            let k: [UIColor]
            switch i {
            case 0: k = [Draw.rgb(58, 111, 216), Draw.rgb(242, 178, 122), Draw.rgb(39, 64, 107)]
            case 1: k = [Draw.rgb(240, 112, 90), Draw.rgb(255, 208, 138), Draw.rgb(106, 47, 74)]
            default: k = [Draw.rgb(28, 37, 80), Draw.rgb(106, 87, 184), Draw.rgb(20, 26, 53)]
            }
            let sun: [CGFloat] = [92, 32, 94], hills: [CGPoint] = [CGPoint(x: 0, y: 104), CGPoint(x: 34, y: 66), CGPoint(x: 62, y: 98), CGPoint(x: 88, y: 70), CGPoint(x: 122, y: 106), CGPoint(x: 122, y: 140)]
            shade(bg, q, [k[0], k[1]], [0, 1], r.origin, CGPoint(x: r.minX, y: r.maxY))
            Draw.dot(c, r.minX + sun[i], r.minY + 46, 14, 14, UIColor(white: 1, alpha: 0.85))
            let h = UIBezierPath(); h.move(to: CGPoint(x: r.minX, y: r.maxY)); for a in hills { h.addLine(to: CGPoint(x: r.minX + a.x, y: r.minY + a.y)) }; h.close()
            c.setFillColor(k[2].cgColor); c.fillPart(h)
        }
        return L
    }
}

extension PackFace {
    // MARK: 458 · Mavi profil
    static func blueFace() -> Renderer.Layout {
        let light = Profil.blueStyle == 1, bg = Bitmap(Renderer.W, Renderer.H), c = bg.ctx, paper = light ? white : Draw.rgb(24, 25, 27), ink = light ? Draw.rgb(11, 11, 12) : Draw.rgb(242, 242, 244)
        let soft = light ? Draw.rgb(98, 101, 108) : Draw.rgb(174, 176, 182), tile = light ? Draw.rgb(236, 238, 242) : Draw.rgb(44, 46, 51), sea = Draw.rgb(35, 116, 225)
        c.setFillColor(paper.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: 410, height: 502))
        let top = CGRect(x: 0, y: 0, width: 410, height: 172), q = UIBezierPath(rect: top)
        if let im = Profil.image(5)?.cgImage { fill(bg, im, top, q) }
        else {
            shade(bg, q, [Draw.rgb(58, 111, 216), Draw.rgb(242, 178, 122)], [0, 1], .zero, CGPoint(x: 0, y: 172))
            Draw.dot(c, 300, 64, 22, 22, UIColor(white: 1, alpha: 0.85))
            let h = UIBezierPath(); h.move(to: CGPoint(x: 0, y: 172)); for (a, b) in [(0, 150), (110, 84), (190, 140), (290, 90), (410, 150), (410, 172)] as [(CGFloat, CGFloat)] { h.addLine(to: CGPoint(x: a, y: b)) }; h.close()
            c.setFillColor(Draw.rgb(39, 64, 107).cgColor); c.fillPart(h)
        }
        Draw.dot(c, 90, 180, 62, 62, paper)
        avatar(bg, CGPoint(x: 90, y: 180), 55, Draw.rgb(43, 47, 58), white)
        var L = Renderer.Layout(bg: bg)
        let n = fit(Profil.name, 29, .bold, 222, least: 17); Renderer.drawText(bg, n.1, n.0, 164, 211, ink)
        let sd = Draw.Digits(sys(21, .bold), ink)
        L.items.append(sd.item(164, 240, DataType.steps, Align.left, 6240)); Renderer.drawText(bg, "adım", sys(21, .regular), CGFloat(164 + 5 * sd.w + 1), 240, soft)
        box(bg, CGRect(x: 24, y: 262, width: 200, height: 48), 15, sea); time(&L, sys(35, .medium), 124, 298, white)
        box(bg, CGRect(x: 234, y: 262, width: 152, height: 48), 15, tile)
        let bf = sys(25, .semibold), pt = sys(25, .regular), gw = Renderer.advance(pt, "pil") + 3, bd = Draw.Digits(bf, ink), pw = Renderer.advance(bf, "%"), bx = 310 - (pw + CGFloat(3 * bd.w) + gw) / 2
        Renderer.drawText(bg, "%", bf, bx, 295, ink); Renderer.drawText(bg, "pil", pt, bx + pw + CGFloat(3 * bd.w) + 3, 295, soft); L.items.append(bd.item(Int(bx + pw), 295, DataType.battery, Align.left, 84))
        box(bg, CGRect(x: 24, y: 324, width: 362, height: 146), 24, tile)
        _ = dateLeft(&L, sys(24, .semibold), 44, 364, ink)
        weather(&L, sys(21, .regular), 44, 395, soft, "")
        c.setFillColor(soft.withAlphaComponent(0.35).cgColor); c.fillBox(CGRect(x: 44, y: 412, width: 322, height: 1.5))
        Draw.dot(c, 80, 441, 14, 14, Draw.rgb(240, 56, 79)); Gallery.symAny(bg, ["heart.fill"], 14, white, cx: 80, cy: 442)
        Draw.dot(c, 58, 441, 16, 16, tile); Draw.dot(c, 58, 441, 14, 14, sea); Gallery.symAny(bg, ["hand.thumbsup.fill"], 14, white, cx: 58, cy: 440)
        let hd = Draw.Digits(sys(22, .bold), ink), hx = 104 + 2 * hd.w
        // üç haneli nabız sola taşmasın: birim üç hanenin sonunda
        L.items.append(hd.item(104, 449, DataType.heart, Align.left, 72)); Renderer.drawText(bg, "nabız", sys(22, .regular), CGFloat(hx + hd.w + 5), 449, soft)
        return L
    }
}

// MARK: - Ayar sayfaları
struct ProfilPage: View {
    enum Face { case card, social, blue, lock, term, desk, phone }
    let face: Face
    private var social: Bool { face == .social }
    @State private var tone = Profil.blueStyle
    @State private var name = Profil.name
    @State private var user = Profil.user
    @State private var style = Profil.style
    @State private var rev = 0
    @State private var pick: PhotosPickerItem?
    @State private var slot = 0
    @State private var open = false
    @State private var busy = false
    init(_ f: Face) { face = f }
    private func row(_ i: Int, _ t: String, _ none: String) -> some View {
        HStack(spacing: 12) {
            Group {
                if rev >= 0, let u = Profil.image(i)?.preparingThumbnail(of: CGSize(width: 132, height: 132)) { Image(uiImage: u).resizable().scaledToFill() }
                else { ZStack { Color(white: 0.5).opacity(0.18); Image(systemName: i == 0 ? "person.fill" : "photo").foregroundColor(.gray) } }
            }.frame(width: 46, height: 46).clipShape(RoundedRectangle(cornerRadius: i == 0 ? 23 : 10))
            VStack(alignment: .leading, spacing: 2) { Text(t); if Profil.image(i) == nil { Text(none).font(.footnote).foregroundColor(.gray) } }
            Spacer()
            if Profil.image(i) != nil { Button { Profil.remove(i); done() } label: { Image(systemName: "trash") }.buttonStyle(.borderless).tint(.red).accessibilityLabel("Fotoğrafı kaldır") }
            Button(Profil.image(i) == nil ? "Seç" : "Değiştir") { slot = i; open = true }.buttonStyle(.borderless).tint(ContentView.violet).disabled(busy)
        }
    }
    private func done() { rev += 1; Profil.changed() }
    var body: some View {
        Form {
            Section {
                if face != .lock, face != .term { row(0, "Profil resmi", "Baş harflerin yazar") }
                if let k = [Face.desk: 6, .phone: 7, .lock: 8][face] { row(k, "Arka plan", "Hazır resim durur") }
                else if face == .term { Text("Bu kadranda fotoğraf yok.").foregroundColor(.gray) }
                else if social { ForEach(0..<3, id: \.self) { i in row(i + 2, "\(i + 1). fotoğraf", "Örnek resim durur") } }
                else if face == .blue { row(5, "Kapak resmi", "Örnek resim durur") }
                else { row(1, "Üstteki resim", "Kırmızı desen durur") }
            } header: { Text("Fotoğraflar") } footer: { Text(face == .lock || face == .term ? "" : "Profil resmi bütün profil kadranlarında aynıdır.") }
            Section {
                if face != .lock { HStack { Text("Ad"); TextField("Ali Kıyak", text: $name).multilineTextAlignment(.trailing).submitLabel(.done).onSubmit { keep() } } }
                if social {
                    HStack { Text("Kullanıcı adı"); TextField("ali.kiyak", text: $user).multilineTextAlignment(.trailing).textInputAutocapitalization(.never).autocorrectionDisabled().submitLabel(.done).onSubmit { keep() } }
                    Picker("Görünüm", selection: Binding(get: { style }, set: { style = $0; Profil.style = $0; done() })) { Text("Koyu").tag(0); Text("Açık").tag(1); Text("Renkli saat").tag(2) }
                }
                if face == .blue { Picker("Görünüm", selection: Binding(get: { tone }, set: { tone = $0; Profil.blueStyle = $0; done() })) { Text("Koyu").tag(0); Text("Açık").tag(1) } }
            } footer: { Text("Bir şey değişince kadran saate bir kez yüklenir.") }
            if face == .lock { LockSteps(); AlarmSteps() }
        }
        .photosPicker(isPresented: $open, selection: $pick, matching: .images)
        .onChange(of: pick) { p in
            guard let p = p else { return }
            busy = true
            Task {
                if let d = try? await p.loadTransferable(type: Data.self), let im = UIImage(data: d) { Profil.save(im, slot) }
                await MainActor.run { pick = nil; busy = false; done() }
            }
        }
        .onDisappear { keep() }
    }
    private func keep() { guard name != Profil.name || user != Profil.user else { return }; Profil.name = name; Profil.user = user; name = Profil.name; user = Profil.user; done() }
}
struct GraphPage: View {
    let pulse: Bool
    @State private var note = ""
    init(pulse: Bool) { self.pulse = pulse }
    var body: some View {
        let a = DayGraph.today(pulse)
        Form {
            Section {
                HStack { Text("Bugünkü ölçüm"); Spacer(); Text("\(a.count)").foregroundColor(.gray) }
                if let l = a.last { HStack { Text("Son ölçüm"); Spacer(); Text("\(l.v) · " + DayBell.text(l.t, "HH:mm")).foregroundColor(.gray) } }
                Button(note.isEmpty ? "Grafiği şimdi yenile" : note) {
                    note = "Saatten okunuyor…"; Model.shared.readHealth()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 15) { PackFace.changed(pulse ? PackFace.pulse : PackFace.stress); Model.shared.render(); note = "" }
                }.tint(ContentView.violet).disabled(!note.isEmpty)
            } footer: { Text("Şu anki sayı saatte kendiliğinden değişir. Grafik gündüz en çok dört saatte bir yenilenir, her seferinde kadran bir kez yüklenir. Uzun çubuk \(pulse ? "yüksek nabız" : "yüksek stres") demektir.") }
            Section {} footer: { Text(pulse ? "Ne sıklıkta ölçüleceği Ayarlar › Ekran ve ölçümler › Otomatik nabız'dadır." : "Grafik için Ayarlar › Ekran ve ölçümler › Otomatik stres açık olmalı.") }
        }
    }
}
/// Denetim görüntüleri: ayar-pa<sayfa>
struct Pack10Shot: View {
    let name: String
    var body: some View {
        switch name {
        case "ayar-pamasa": ProfilPage(.desk)
        case "ayar-pakilit": ProfilPage(.lock)
        case "ayar-pakart": ProfilPage(.card)
        case "ayar-pamavi": ProfilPage(.blue)
        case "ayar-pasosyal": ProfilPage(.social)
        case "ayar-pastres": GraphPage(pulse: false)
        default: GraphPage(pulse: true)
        }
    }
}
extension FaceCheck {
    static func pack10(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        let ud = UserDefaults.standard, c = Calendar.current, day = c.startOfDay(for: Date())
        for i in 0..<6 { Profil.remove(i) }
        HealthLog.save("hHeart", [HeartRec]()); HealthLog.save("hBody", [BodyRec]())
        ud.set("Mamak, Misket", forKey: "xCity"); ud.set(4, forKey: "cTemp")
        for n in PackFace.ten { one(n, "bos", nil, Look1()) }
        PackFace.testNow = day.addingTimeInterval(23.6 * 3600)
        var hh: [HeartRec] = []
        for i in 0..<141 {
            var v = 62 + (i * 7) % 9
            v += Int(14 * abs(sin(Double(i) * 0.31)))
            if i % 37 == 20 { v += 50 }
            hh.append(HeartRec(t: day.addingTimeInterval(Double(i) * 600), bpm: v))
        }
        HealthLog.save("hHeart", hh)
        var bb: [BodyRec] = []
        for i in 0..<23 { let v = 22 + (i * 13) % 31; bb.append(BodyRec(t: day.addingTimeInterval(Double(i) * 3600), stress: v, spo2: 97)) }
        HealthLog.save("hBody", bb)
        for n in [PackFace.pulse, PackFace.stress] { one(n, "a", nil, Look1()) }
        var few: [HeartRec] = []
        for i in 0..<10 { few.append(HeartRec(t: day.addingTimeInterval(Double(i) * 3600), bpm: 104 + i * 7)) }
        HealthLog.save("hHeart", few); one(PackFace.pulse, "az", nil, Look1())
        PackFace.testNow = nil
        for (i, n) in ["sehir_anit", "sehir_kale", "sehir_kale_gece", "sehir_anit_gece", "sehir_aksam", "sehir_anit"].enumerated() { if let u = Bundle.main.url(forResource: n, withExtension: "jpg"), let im = UIImage(contentsOfFile: u.path) { Profil.save(im, i) } }
        one(PackFace.card, "foto", nil, Look1())
        for s in 0..<3 { Profil.style = s; ud.set(s == 1 ? -12 : 4, forKey: "cTemp"); one(PackFace.social, "foto\(s)", nil, Look1()) }
        Profil.style = 0
        for s in 0..<2 { Profil.blueStyle = s; ud.set(s == 1 ? -12 : 4, forKey: "cTemp"); one(PackFace.blue, "foto\(s)", nil, Look1()) }
        Profil.blueStyle = 0
    }
}
