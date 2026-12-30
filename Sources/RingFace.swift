import SwiftUI

/// Halka kadranları (Ali'nin gönderdiği halkalı örneklerden, 28.12.2026): Nabız, Günüm, Oksijen, Uyku. Nabız, en düşük, en yüksek,
/// stres, adım ve pil canlıdır; noktalar, uyku ve oksijen çizilidir, yeni ölçüm gelince kadran kendiliğinden yenilenir. Yönetici: Ali Kıyak
enum RingFace {
    static let heart = "Nabız halkası", day = "Günüm halkası", oxygen = "Oksijen halkası", sleep = "Uyku halkası"
    static let list = [heart, day, oxygen, sleep]
    private static let red = Draw.rgb(255, 69, 58), gray = Draw.rgb(150, 150, 158), track = Draw.rgb(28, 28, 31), knob = Draw.rgb(44, 44, 48), blue = Draw.rgb(64, 150, 255), violet = Draw.rgb(150, 140, 255)
    /// Uyku evresi renkleri (uygulamadaki uyku sayfasıyla aynı)
    static func stage(_ s: Int) -> UIColor { s == 0 ? Draw.rgb(98, 100, 240) : s == 1 ? Draw.rgb(96, 165, 255) : s == 5 ? Draw.rgb(90, 215, 225) : Draw.rgb(255, 176, 77) }

    // MARK: çizim
    private static func f(_ z: CGFloat, _ w: UIFont.Weight = .semibold) -> UIFont { FaceLook.sys(ofSize: z, weight: w) }
    /// 0 üst, saat yönünde
    private static func pol(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ a: CGFloat) -> CGPoint { let q = a * .pi / 180; return CGPoint(x: x + sin(q) * r, y: y - cos(q) * r) }
    private static func arc(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ a: CGFloat, _ b: CGFloat, _ w: CGFloat, _ col: UIColor, round: Bool = true) {
        c.setStrokeColor(col.cgColor); c.setLineWidth(w); c.setLineCap(round ? .round : .butt); c.beginPath()
        c.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: (a - 90) * .pi / 180, endAngle: (b - 90) * .pi / 180, clockwise: false)
        c.strokePath(); c.setLineCap(.butt)
    }
    private static func mix(_ a: UIColor, _ b: UIColor, _ t: CGFloat) -> UIColor {
        var r0: CGFloat = 0, g0: CGFloat = 0, b0: CGFloat = 0, r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, z: CGFloat = 0
        a.getRed(&r0, green: &g0, blue: &b0, alpha: &z); b.getRed(&r1, green: &g1, blue: &b1, alpha: &z)
        return UIColor(red: r0 + (r1 - r0) * t, green: g0 + (g1 - g0) * t, blue: b0 + (b1 - b0) * t, alpha: 1)
    }
    private static func fade(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ a: CGFloat, _ b: CGFloat, _ w: CGFloat, _ from: UIColor, _ to: UIColor) {
        let n = max(1, Int(abs(b - a) / 3))
        for k in 0..<n {
            let p = a + (b - a) * CGFloat(k) / CGFloat(n), q = a + (b - a) * CGFloat(k + 1) / CGFloat(n), col = mix(from, to, CGFloat(k) / CGFloat(n))
            arc(c, x, y, r, p, k + 1 == n ? q : q + 0.8, w, col, round: false)
        }
        for (g, col) in [(a, from), (b, to)] { let p = pol(x, y, r, g); Draw.dot(c, p.x, p.y, w / 2, w / 2, col) }
    }
    private static func start(_ title: String, _ col: UIColor) -> Renderer.Layout {
        let bg = Bitmap(Renderer.W, Renderer.H), t = Templates.now(), tf = f(25), d = Draw.Digits(tf, .white)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: bg.w, height: bg.h))
        Renderer.drawText(bg, title, tf, 52, 62, col)
        var L = Renderer.Layout(bg: bg)
        let x = 358 - 4 * d.w - 9
        L.items.append(d.item(x, 62, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(d.item(x + 2 * d.w + 9, 62, DataType.minute, Align.left, t.m, pad2: true))
        let cx = CGFloat(x + 2 * d.w) + 4.5
        for y in [48.5, 57.5] as [CGFloat] { Draw.dot(bg.ctx, cx, y, 1.9, 1.9, .white) }
        return L
    }
    /// Altta sayı ve adı
    private static func small(_ L: inout Renderer.Layout, _ name: String, _ x: Int, _ type: Int?, _ sample: Int, _ col: UIColor, text: String = "", percent: Bool = false) {
        let nf = f(27), base = 446
        if let t = type {
            let d = Draw.Digits(nf, col)
            if percent {
                let p = Int(ceil(Renderer.advance(nf, "%"))), x0 = x - (2 * d.w + p) / 2
                Renderer.drawText(L.bg, "%", nf, CGFloat(x0), CGFloat(base), col)
                L.items.append(d.item(x0 + p, base, t, Align.left, sample))
            } else { L.items.append(d.item(x, base, t, Align.center, sample)) }
        } else { Draw.text(L.bg, text, nf, CGFloat(x), CGFloat(base), col) }
        Draw.text(L.bg, name, f(17, .medium), CGFloat(x), CGFloat(base + 24), gray)
    }
    private static func hm(_ d: Date) -> String { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: d) }
    static func length(_ s: TimeInterval) -> String { "\(Int(s / 60) / 60):" + String(format: "%02d", Int(s / 60) % 60) }

    static func build(_ n: String) -> Renderer.Layout { n == heart ? heartFace() : n == day ? dayFace() : n == oxygen ? oxygenFace() : sleepFace() }

    /// Bugünün nabız ölçümleri
    private static func pulses() -> [HeartRec] { HealthLog.heart.filter { Calendar.current.isDateInToday($0.t) } }

    private static func heartFace() -> Renderer.Layout {
        var L = start("Nabız", red)
        let c = L.bg.ctx, x: CGFloat = 205, y: CGFloat = 238, r: CGFloat = 138, all = pulses(), card = HealthLog.heartCard
        arc(c, x, y, r, 32, 328, 50, track)
        let lo = all.map { $0.bpm }.min() ?? 0, hi = max(lo + 1, all.map { $0.bpm }.max() ?? 1)
        for (i, p) in all.suffix(110).enumerated() {
            // her ölçümün yeri ve boyu hep aynı kalsın: rastgele değil, sırasından
            let j = Double((i * 7919) % 97) / 97, a: Double = 312 - Double(p.bpm - lo) / Double(hi - lo) * 264, q = pol(x, y, r + CGFloat(j * 18 - 9), CGFloat(a)), s = 8 + CGFloat((i * 31) % 7)
            Draw.dot(c, q.x, q.y, s, s, red.withAlphaComponent(0.3))
        }
        let kf = f(22), kd = Draw.Digits(kf, Draw.rgb(205, 205, 212))
        for (a, type, v) in [(328, Gallery.typeHeartMin, card.low ?? 56), (32, Gallery.typeHeartMax, card.top ?? 118)] as [(CGFloat, Int, Int)] {
            let p = pol(x, y, r, a)
            Draw.dot(c, p.x, p.y, 25, 25, knob)
            L.items.append(kd.item(Int(p.x), Int(p.y) + 8, type, Align.center, v))
        }
        L.items.append(Draw.Digits(f(88), .white).item(205, 262, DataType.heart, Align.center, card.last ?? 72))
        Gallery.symAny(L.bg, ["heart.fill"], 19, red, cx: 174, cy: 289)
        Renderer.drawText(L.bg, "BPM", f(22), 190, 297, red)
        small(&L, "stres", 108, Gallery.typeStress, HealthLog.stressCard.last ?? 28, Draw.rgb(255, 200, 70))
        small(&L, "adım", 205, DataType.steps, 6240, Draw.rgb(110, 220, 120))
        small(&L, "pil", 302, DataType.battery, 82, .white, percent: true)
        return L
    }

    private static func dayFace() -> Renderer.Layout {
        var L = start("Günüm", Draw.rgb(90, 205, 220))
        let c = L.bg.ctx, x: CGFloat = 205, y: CGFloat = 250, cal = Calendar.current, night = HealthLog.lastNight()
        Draw.dot(c, x, y, 164, 164, track); Draw.dot(c, x, y, 116, 116, knob); Draw.dot(c, x, y, 100, 100, Draw.rgb(8, 8, 9))
        func turn(_ d: Date) -> CGFloat { let q = cal.dateComponents([.hour, .minute], from: d); return (CGFloat(q.hour ?? 0) + CGFloat(q.minute ?? 0) / 60) * 15 }
        let asleep = night.filter { $0.stage != 2 }.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }
        if let a = night.first?.start, let b = night.last?.end, asleep > 0 {
            var from = turn(a); let to = turn(b)
            if from > to { from -= 360 }
            fade(c, x, y, 146, from, to, 13, Draw.rgb(110, 96, 235), Draw.rgb(70, 205, 225))
        }
        for (a, t) in [(0, "00"), (90, "06"), (180, "12"), (270, "18")] as [(CGFloat, String)] {
            // yatak simgesinin altında kalan saat yazılmaz
            if asleep > 0, let b = night.first?.start { let q = abs(turn(b) - a); if min(q, 360 - q) < 17 { continue } }
            let p = pol(x, y, 146, a)
            Draw.dot(c, p.x, p.y, 18, 18, .black); Draw.text(L.bg, t, f(19), p.x, p.y + 7, .white)
        }
        if let a = night.first?.start, asleep > 0 {
            let p = pol(x, y, 146, turn(a))
            Draw.dot(c, p.x, p.y, 23, 23, Draw.rgb(104, 92, 225)); Gallery.symAny(L.bg, ["bed.double.fill"], 18, .white, cx: p.x, cy: p.y)
        }
        // 20 dakikalık çizgiler: günün ortalamasından 10 atım yüksek olanlar kırmızı
        let all = pulses(), mean = all.isEmpty ? 0 : Double(all.reduce(0) { $0 + $1.bpm }) / Double(all.count)
        var hot = Set<Int>()
        for (k, v) in Dictionary(grouping: all, by: { Int(turn($0.t) / 5) }) where Double(v.reduce(0) { $0 + $1.bpm }) / Double(v.count) >= mean + 10 { hot.insert(k) }
        c.setLineWidth(2.2)
        for k in 0..<72 {
            let p = pol(x, y, 95, CGFloat(k) * 5 + 2.5), q = pol(x, y, 85, CGFloat(k) * 5 + 2.5)
            c.setStrokeColor((hot.contains(k) ? red : Draw.rgb(92, 92, 98)).cgColor); c.move(to: p); c.addLine(to: q); c.strokePath()
        }
        Gallery.symAny(L.bg, ["heart.fill"], 24, red, cx: x, cy: y - 48)
        L.items.append(Draw.Digits(f(62), .white).item(205, 272, DataType.heart, Align.center, HealthLog.heartCard.last ?? 72))
        Draw.text(L.bg, "BPM", f(19), x, y + 49, gray)
        small(&L, "uyku", 120, nil, 0, violet, text: asleep > 0 ? length(asleep) : "--")
        small(&L, "adım", 290, DataType.steps, 6240, Draw.rgb(110, 220, 120))
        return L
    }

    // Oksijen: 91-100 arası yüklemesiz değişir. Büyük sayıyı tür 20, halkanın ucunu tür 21, ölçüm saatini hava kodu seçer
    static let oxyTag = "sabit_oksijen"
    static func oxyLive(_ v: Int?) -> Bool { LiveText.on && v.map { (91...100).contains($0) } == true }
    private static let oxyX: CGFloat = 205, oxyY: CGFloat = 244, oxyR: CGFloat = 138

    /// Halka: v'ye kadar dolu, ucunda beyaz yuvarlak
    private static func oxyRing(_ b: Bitmap, _ v: Int?) {
        let c = b.ctx, x = oxyX, y = oxyY, r = oxyR
        arc(c, x, y, r, -135, 135, 50, track)
        guard let v = v else { return }
        let a: CGFloat = -135 + 270 * CGFloat(min(30, max(0, v - 70))) / 30
        if a > -134 { fade(c, x, y, r, -135, a, 28, Draw.rgb(30, 90, 230), Draw.rgb(80, 190, 255)) }
        for (q, t, col) in [(-135, "70", Draw.rgb(210, 225, 255)), (135, "100", gray)] as [(CGFloat, String, UIColor)] where abs(q - a) > 14 { let p = pol(x, y, r, q); Draw.text(b, t, f(17), p.x, p.y + 6, col) }
        let p = pol(x, y, r, a)
        Draw.dot(c, p.x, p.y, 24, 24, .white); Draw.text(b, "\(v)", f(21), p.x, p.y + 7.5, Draw.rgb(20, 80, 210))
    }
    /// Ölçüm saati yazıları: ilki tam saat, sonrakiler yarım saatlik
    private static func oxyTimes(_ at: Date) -> [String] {
        var o = WxStamp.labels(at)
        if !Calendar.current.isDateInToday(at) { let g = DateFormatter(); g.locale = Locale(identifier: "tr_TR"); g.dateFormat = "d MMM HH:mm"; o[WxStamp.used[0]] = g.string(from: at) }
        return o
    }

    private static func oxygenFace() -> Renderer.Layout {
        var L = start("Oksijen", blue)
        let x = oxyX, y = oxyY, k = HealthLog.oxygenCard, live = oxyLive(k.last)
        oxyRing(L.bg, k.last)
        Draw.text(L.bg, "SpO2", f(22), x, y + 48, blue)
        Draw.text(L.bg, k.at == nil ? "saatte ölçüm yap" : "son ölçüm", f(18, .medium), x, y + 104, gray)
        if live, let v = k.last, let at = k.at {
            let nf = f(62), d = Draw.Digits(nf, .white), pw = Int(ceil(Renderer.advance(nf, "%"))), x0 = Int(x) - (pw + 2 * d.w) / 2, ground = L.bg.copy()
            Renderer.drawText(L.bg, "%", nf, CGFloat(x0), y + 16, .white)
            let num = d.item(x0 + pw, Int(y) + 16, LiveText.typeMissed, Align.left, v)
            // halkanın 91-100 bölümü: on ayrı resim
            let box = CGRect(x: 270, y: 118, width: 104, height: 252)
            let ends: [Bitmap] = (0..<10).map { (i: Int) -> Bitmap in
                let b = ground.copy()
                b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fill(box)
                oxyRing(b, 91 + i)
                return Gallery.crop(b, box)
            }
            let ring = Renderer.Item(6, ends, Int(box.minX), Int(box.minY), type: LiveText.typeCity, align: Align.left, dw: Int(box.width), dh: Int(box.height), sample: v - 91)
            let ws = Renderer.wordSet(f(24), oxyTimes(at), .white)
            let time = Renderer.Item(5, ws.imgs, Int(x) - ws.w / 2, Int(y) + 131 - ws.h * 3 / 4, type: Weather.typeIcon, sample: WxStamp.used[0])
            // sayı halkanın üstünde: 100 yazınca sağ ucu halka resminin altında kalmasın
            for it in [ring, num, time] { it.tag = oxyTag; L.items.append(it) }
        } else {
            Draw.text(L.bg, k.last.map { "%\($0)" } ?? "--", f(70), x, y + 18, .white)
            if let at = k.at { Draw.text(L.bg, oxyTimes(at)[WxStamp.used[0]], f(24), x, y + 131, .white) }
        }
        small(&L, "en düşük", 125, nil, 0, .white, text: k.low.map { "%\($0)" } ?? "--")
        small(&L, "en yüksek", 285, nil, 0, .white, text: k.top.map { "%\($0)" } ?? "--")
        return L
    }
    /// Pakete konacak ölçüm: son oksijen (91-100 dışındaysa sınıra çekilir, kadran zaten yenilenir)
    static func oxyValue() -> Int { max(91, min(100, HealthLog.oxygenCard.last ?? 97)) }
    /// Hava koduna ölçümün yarım saatini koyar. start: saatteki kadranın ilk ölçüm saati
    static func oxyStamp(_ p: [UInt8], _ start: Date?) -> [UInt8] {
        guard let at = HealthLog.oxygenCard.at else { return p }
        return WxStamp.stamp(p, at, start ?? at)
    }
    private static var oxyKey: String { "\(oxyValue())-\(Int(HealthLog.oxygenCard.at?.timeIntervalSince1970 ?? 0))" }
    static func oxyLoaded() { ud.set(HealthLog.oxygenCard.at, forKey: "oxyStart"); ud.set(oxyKey, forKey: "oxySent") }
    static var oxyStart: Date? { ud.object(forKey: "oxyStart") as? Date }
    /// Yeni ölçüm geldiyse yüklemesiz yollar
    private static func oxyPush(_ m: Model, _ id: UUID) -> Bool {
        guard LiveText.onFace.oxy, ud.string(forKey: "oxySent") != oxyKey, let wx = ud.data(forKey: "lastWx") else { return false }
        let key = oxyKey
        m.busy = true
        m.up.upload(id: id, file: nil, faceId: 0, weather: WxStamp.outgoing([UInt8](wx))) { ok, t in
            m.busy = false
            if ok { ud.set(key, forKey: "oxySent") }
            Model.keepLog("Oksijen yüklemesiz yenilendi" + (ok ? ": %\(oxyValue())" : ", gitmedi: " + t))
        }
        return true
    }

    private static func sleepFace() -> Renderer.Layout {
        var L = start("Uyku", violet)
        let c = L.bg.ctx, x: CGFloat = 205, y: CGFloat = 238, r: CGFloat = 138, n = SleepDetailView.Night(segs: HealthLog.lastNight())
        arc(c, x, y, r, -135, 135, 50, track)
        if let a = n.segs.first?.start, let b = n.segs.last?.end, b > a, n.asleep > 0 {
            let all = b.timeIntervalSince(a)
            for s in n.segs {
                let p = -135 + 270 * CGFloat(s.start.timeIntervalSince(a) / all), q = -135 + 270 * CGFloat(s.end.timeIntervalSince(a) / all)
                arc(c, x, y, r, p, min(135, q + 0.3), 32, stage(s.stage), round: false)
            }
            let e = pol(x, y, r, -135), w = pol(x, y, r, 135)
            Draw.dot(c, e.x, e.y, 25, 25, Draw.rgb(104, 92, 225)); Gallery.symAny(L.bg, ["bed.double.fill"], 19, .white, cx: e.x, cy: e.y)
            Draw.dot(c, w.x, w.y, 25, 25, Draw.rgb(255, 190, 60)); Gallery.symAny(L.bg, ["sun.max.fill"], 21, .white, cx: w.x, cy: w.y)
            Draw.text(L.bg, hm(a), f(19), e.x, 384, Draw.rgb(205, 205, 212)); Draw.text(L.bg, hm(b), f(19), w.x, 384, Draw.rgb(205, 205, 212))
            Draw.text(L.bg, length(n.asleep), f(74), x, y + 20, .white)
            Draw.text(L.bg, "puan \(n.score)", f(22), x, y + 50, violet)
        } else {
            Draw.text(L.bg, "--", f(74), x, y + 20, .white); Draw.text(L.bg, "uyku kaydı yok", f(20), x, y + 50, gray)
        }
        for (px, s, t) in [(84, 0, "derin"), (165, 1, "hafif"), (246, 5, "REM"), (327, 2, "uyanık")] as [(CGFloat, Int, String)] {
            Draw.text(L.bg, length(n.total(s)), f(23), px, 444, stage(s)); Draw.text(L.bg, t, f(16, .medium), px, 467, gray)
        }
        return L
    }

    // MARK: kendiliğinden yenileme
    private static var ud: UserDefaults { .standard }
    /// Çizili bölümün özeti
    static func key(_ n: String) -> String {
        let night = HealthLog.lastNight(), sl = night.isEmpty ? "-" : "\(Int(night.first!.start.timeIntervalSince1970))-\(Int(night.last!.end.timeIntervalSince1970))"
        switch n {
        case heart: return "\(pulses().count)"
        case day: return sl + "|\(pulses().count)"
        case oxygen:
            let k = HealthLog.oxygenCard
            // canlı hâlde yalnız çizili kalan en düşük ve en yüksek için yenilenir; saat yazıları 11 saat yeter
            guard LiveText.onFace.oxy, oxyLive(k.last) else { return "\(Int(k.at?.timeIntervalSince1970 ?? 0))" }
            let far = k.at.flatMap { a in oxyStart.map { WxStamp.index(a, $0) >= WxStamp.used.count - 1 } } ?? false
            return "\(k.low ?? 0)-\(k.top ?? 0)" + (far ? "-son" : "")
        default: return sl
        }
    }
    private static var lastRead = Date.distantPast
    /// Dakikalık: saatten saatte bir ölçüm okunur, çizim eskidiyse kadran sıraya girer. Gece 00–06 arası yükleme yok
    static func tick() {
        let m = Model.shared, now = Date()
        guard let n = Gallery.name(m.d.template), list.contains(n), let face = ud.object(forKey: "lastFace") as? Date else { return }
        if ud.object(forKey: "ringAt") as? Date != face { ud.set(face, forKey: "ringAt"); ud.set(key(n), forKey: "ringKey"); return }
        guard Calendar.current.component(.hour, from: now) >= 6, !m.busy, !m.up.busy, let id = m.deviceId else { return }
        if now.timeIntervalSince(ud.object(forKey: "hAt") as? Date ?? .distantPast) > 3600, now.timeIntervalSince(lastRead) > 1200 {
            lastRead = now
            m.up.upload(id: id, file: nil, faceId: 0, health: true) { _, _ in }
            return
        }
        if n == oxygen, oxyPush(m, id) { return }
        guard SkyAuto.enabled, !ud.bool(forKey: "facePending"), !FaceAlert.blocking, !FaceAlert.restoring, ud.string(forKey: "ringKey") != key(n) else { return }
        // yeni uyku kaydı hemen; oksijen en çok iki saatte bir, nabız noktaları üç saatte bir
        let old = (ud.string(forKey: "ringKey") ?? "").split(separator: "|").first, fresh = key(n).split(separator: "|").first
        let wait: Double = n == sleep || (n == day && old != fresh) ? 600 : n == oxygen ? (LiveText.onFace.oxy && oxyLive(HealthLog.oxygenCard.last) ? 11 : 2) * 3600 : 3 * 3600
        guard now.timeIntervalSince(face) >= wait else { return }
        Model.keepLog("\(n): yeni ölçüm geldi, kadran yenilenecek")
        ud.set(true, forKey: "facePending")
    }

    /// Denetim için örnek kayıtlar
    static func sample() {
        let day = Calendar.current.startOfDay(for: Date()), now = Date()
        var h: [HeartRec] = [], t = day, i = 0
        while t < now { let v = 64 + 14 * sin(Double(i) * 0.21) + Double((i * 37) % 19); h.append(HeartRec(t: t, bpm: Int(v) + ((i / 9) % 7 == 3 ? 38 : 0))); t += 600; i += 1 }
        HealthLog.save("hHeart", h)
        HealthLog.save("hBody", (0..<5).map { BodyRec(t: now.addingTimeInterval(Double($0 - 5) * 4000), stress: 24 + $0, spo2: 94 + $0) })
        var s: [SleepRec] = [], q = day.addingTimeInterval(-29 * 60)
        for (st, mn) in [(1, 44), (0, 53), (1, 62), (5, 26), (1, 44), (0, 44), (2, 10), (1, 53), (5, 44), (1, 34), (5, 26)] { s.append(SleepRec(t: q, stage: st)); q += Double(mn * 60) }
        s.append(SleepRec(t: q, stage: 9))
        HealthLog.save("hSleep", s)
    }
}

// MARK: - Sağlık sayfasındaki halkalı kartlar

/// Açık halka; colors: baştan sona geçiş
struct OpenRing: View {
    let part: Double, colors: [Color], width: CGFloat
    var body: some View {
        ZStack {
            Circle().trim(from: 0, to: 0.75).stroke(Color.tone(0.2), style: StrokeStyle(lineWidth: width, lineCap: .round))
            if part > 0 {
                Circle().trim(from: 0, to: 0.75 * min(1, max(0.01, part)))
                    .stroke(AngularGradient(colors: colors, center: .center, startAngle: .degrees(-8), endAngle: .degrees(270 * min(1, max(0.05, part)))), style: StrokeStyle(lineWidth: width, lineCap: .round))
            }
        }
        .rotationEffect(.degrees(135)).padding(width / 2)
    }
}
/// Uyku evreleri halkası
struct SleepRing: View {
    let night: SleepDetailView.Night, width: CGFloat
    var body: some View {
        let a = night.segs.first?.start ?? Date(), all = max(1, (night.segs.last?.end ?? a).timeIntervalSince(a))
        ZStack {
            Circle().trim(from: 0, to: 0.75).stroke(Color.tone(0.2), style: StrokeStyle(lineWidth: width, lineCap: .round))
            ForEach(night.segs.indices, id: \.self) { i in
                let s = night.segs[i], edge = i == 0 || i == night.segs.count - 1
                Circle().trim(from: 0.75 * s.start.timeIntervalSince(a) / all, to: 0.75 * min(1, s.end.timeIntervalSince(a) / all + 0.002))
                    .stroke(HealthUI.stageColor(s.stage), style: StrokeStyle(lineWidth: width * 0.62, lineCap: edge ? .round : .butt))
            }
            // yuvarlak uçlar komşu evrenin üstüne taşmasın
            ForEach(Array(night.segs.indices.dropFirst().dropLast()), id: \.self) { i in
                let s = night.segs[i]
                Circle().trim(from: 0.75 * s.start.timeIntervalSince(a) / all, to: 0.75 * min(1, s.end.timeIntervalSince(a) / all + 0.002)).stroke(HealthUI.stageColor(s.stage), style: StrokeStyle(lineWidth: width * 0.62, lineCap: .butt))
            }
        }
        .rotationEffect(.degrees(135)).padding(width / 2)
    }
}
struct RingCards: View {
    @ObservedObject var m: Model
    let open: (MeasureView.Kind) -> Void
    let openSleep: () -> Void
    @State private var face: FaceRef?
    struct FaceRef: Identifiable { let id: String }

    private func num(_ v: Int?) -> String { v.map { "\($0)" } ?? "--" }
    private func when(_ d: Date?) -> String {
        guard let d = d else { return "ölçüm yok" }
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = Calendar.current.isDateInToday(d) ? "HH:mm" : "d MMM HH:mm"
        return f.string(from: d)
    }
    private func card<V: View>(_ title: String, _ sub: String, _ kind: String, _ go: @escaping () -> Void, @ViewBuilder _ v: () -> V) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) { Text(title).font(.system(size: 18, weight: .semibold)).foregroundColor(HealthUI.ink); Text(sub).font(.footnote).foregroundColor(HealthUI.sub).lineLimit(1).minimumScaleFactor(0.8) }
                Spacer(minLength: 0)
                Button { face = FaceRef(id: kind) } label: {
                    Image(systemName: "applewatch.watchface").font(.system(size: 18, weight: .medium)).foregroundColor(ContentView.violet).frame(width: 38, height: 38).background(Circle().fill(ContentView.violet.opacity(0.13)))
                }.buttonStyle(.plain).accessibilityLabel(kind + " kadranı")
            }
            Button(action: go) { v().contentShape(Rectangle()) }.buttonStyle(.plain)
        }
        .padding(15).frame(maxWidth: .infinity).background(RoundedRectangle(cornerRadius: 22).fill(HealthUI.cardBg)).overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.uiInk.opacity(0.06)))
    }
    private func mark(_ v: String, _ t: String) -> some View { VStack(spacing: 1) { Text(v).font(.system(size: 18, weight: .semibold)).foregroundColor(HealthUI.ink); Text(t).font(.caption).foregroundColor(HealthUI.sub) } }
    private func mini(_ part: Double, _ cols: [Color], _ v: String, _ unit: String) -> some View {
        ZStack {
            OpenRing(part: part, colors: cols, width: 14)
            VStack(spacing: 0) { Text(v).font(.system(size: 27, weight: .semibold)).foregroundColor(HealthUI.ink).minimumScaleFactor(0.6).lineLimit(1); Text(unit).font(.caption).foregroundColor(HealthUI.sub) }.padding(.horizontal, 20)
        }.frame(width: 118, height: 118).frame(maxWidth: .infinity)
    }
    private func dur(_ s: TimeInterval) -> String { let k = Int(s / 60); return k >= 60 ? "\(k / 60) sa \(k % 60) dk" : "\(k) dk" }

    var body: some View {
        let heart = HealthLog.heartCard, oxy = HealthLog.oxygenCard, stress = HealthLog.stressCard, n = SleepDetailView.Night(segs: HealthLog.lastNight())
        let level = stress.last.map { $0 < 30 ? "sakin" : $0 < 60 ? "normal" : $0 < 80 ? "orta" : "yüksek" } ?? ""
        VStack(spacing: 12) {
            card("Nabız", when(heart.at), RingFace.heart, { open(.heart) }) {
                ZStack(alignment: .bottom) {
                    ZStack {
                        OpenRing(part: heart.last.map { (Double($0) - 40) / 140 } ?? 0, colors: [Color(red: 1, green: 0.62, blue: 0.56), HealthUI.red], width: 25)
                        VStack(spacing: 0) { Text(num(heart.last)).font(.system(size: 58, weight: .semibold)).foregroundColor(HealthUI.ink); Text("BPM").font(.footnote).foregroundColor(HealthUI.sub) }
                    }.frame(width: 204, height: 204)
                    HStack { mark(num(heart.low), "en düşük"); Spacer(); mark(num(heart.top), "en yüksek") }.padding(.horizontal, 18)
                }.frame(maxWidth: .infinity)
            }
            HStack(alignment: .top, spacing: 12) {
                card("Oksijen", when(oxy.at), RingFace.oxygen, { open(.oxygen) }) { mini(oxy.last.map { Double($0 - 70) / 30 } ?? 0, [Color(red: 0.24, green: 0.43, blue: 0.94), Color(red: 0.35, green: 0.78, blue: 1)], oxy.last.map { "%\($0)" } ?? "--", "SpO2") }
                card("Stres", when(stress.at), RingFace.heart, { open(.stress) }) { mini(stress.last.map { Double($0) / 100 } ?? 0, [Color(red: 1, green: 0.82, blue: 0.35), Color(red: 1, green: 0.6, blue: 0.16)], num(stress.last), level) }
            }
            card("Uyku", n.asleep > 0 ? "dün gece" : "kayıt yok", RingFace.sleep, openSleep) {
                HStack(spacing: 16) {
                    VStack(spacing: 0) {
                        ZStack {
                            if n.asleep > 0 { SleepRing(night: n, width: 23) } else { OpenRing(part: 0, colors: [.gray], width: 23) }
                            VStack(spacing: 0) { Text(n.asleep > 0 ? RingFace.length(n.asleep) : "--").font(.system(size: 34, weight: .semibold)).foregroundColor(HealthUI.ink); if n.asleep > 0 { Text("puan \(n.score)").font(.footnote).foregroundColor(HealthUI.sub) } }
                        }.frame(width: 168, height: 168)
                        if let a = n.segs.first?.start, let b = n.segs.last?.end { HStack { Text(HealthUI.hm(a)); Spacer(); Text(HealthUI.hm(b)) }.font(.footnote).foregroundColor(HealthUI.sub).frame(width: 150).offset(y: -12) }
                    }
                    VStack(alignment: .leading, spacing: 9) {
                        ForEach([(0, "Derin"), (1, "Hafif"), (5, "REM"), (2, "Uyanık")], id: \.0) { s, t in
                            HStack(alignment: .top, spacing: 7) {
                                Circle().fill(HealthUI.stageColor(s)).frame(width: 10, height: 10).padding(.top, 4)
                                VStack(alignment: .leading, spacing: 0) { Text(t).font(.footnote).foregroundColor(HealthUI.sub); Text(dur(n.total(s))).font(.system(size: 15.5, weight: .semibold)).foregroundColor(HealthUI.ink) }
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .sheet(item: $face) { f in RingFaceSheet(m: m, name: f.id) }
    }
}
/// Kartın kadranı: önizleme ve saate gönder
struct RingFaceSheet: View {
    @ObservedObject var m: Model
    @State var name: String
    @Environment(\.dismiss) private var dismiss
    @State private var pic: UIImage?
    @State private var sent = false
    var body: some View {
        VStack(spacing: 18) {
            HStack { Text(name).font(.system(size: 24, weight: .bold)); Spacer(); Button("Kapat") { dismiss() }.tint(ContentView.violet) }
            Picker("Kadran", selection: $name) { ForEach(RingFace.list, id: \.self) { Text($0.replacingOccurrences(of: " halkası", with: "")).tag($0) } }.pickerStyle(.segmented)
            ZStack { Color.black; if let p = pic { Image(uiImage: p).resizable() } else { ProgressView().tint(.white) } }.frame(width: 230, height: 282).clipShape(RoundedRectangle(cornerRadius: 50))
            Button {
                guard let t = Gallery.all.first(where: { $0.name == name })?.template else { return }
                m.d.template = t; sent = true; m.send()
            } label: { Text(m.busy ? "Gönderiliyor…" : "Saate gönder").font(.system(size: 18, weight: .semibold)).foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 54).background(RoundedRectangle(cornerRadius: 17).fill(m.busy || m.deviceId == nil ? Color.gray : ContentView.violet)) }
                .buttonStyle(.plain).disabled(m.busy || m.deviceId == nil)
            if m.busy, m.progress > 0 { ProgressView(value: m.progress).tint(ContentView.violet) }
            Text(m.deviceId == nil ? "Önce Saatim sayfasından saatini seç." : sent && !m.status.isEmpty ? m.status : "Saatteki kadranın yerine geçer. Eskisine dönmek için Kadran sayfasından seçip yeniden gönder.").font(.footnote).foregroundColor(.gray).multilineTextAlignment(.center)
            Spacer(minLength: 0)
        }
        .padding(22).background(Color.uiPage.ignoresSafeArea())
        .onAppear { draw() }.onChange(of: name) { _ in sent = false; draw() }
    }
    private func draw() {
        let n = name
        var d = m.d; d.template = Gallery.all.first { $0.name == n }?.template ?? d.template
        DispatchQueue.global(qos: .userInitiated).async { let p = UIImage(cgImage: Renderer.compose(Renderer.layout(d, photo: nil)).cgImage); DispatchQueue.main.async { if n == name { pic = p } } }
    }
}

extension FaceCheck {
    /// (-halka) dört kadran: örnek kayıtla, kayıtsız ve simgeler açıkken
    static func rings(_ lines: inout [String], _ dir: URL) {
        for (k, on) in [("bos", false), ("dolu", true)] {
            if on { RingFace.sample() } else { for x in ["hHeart", "hBody", "hSleep"] { UserDefaults.standard.removeObject(forKey: x) } }
            for (i, n) in RingFace.list.enumerated() {
                guard let t = Gallery.all.first(where: { $0.name == n })?.template else { lines.append("HALKA|yok|\(n)"); continue }
                var d = Design(); d.template = t
                let L = Renderer.layout(d, photo: nil), b = Renderer.bakeSet(L)
                lines.append("HALKA|\(k)|\(n)|\(t)|no=\(FaceNumber.of(t) ?? 0)|öğe=\(L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count)|bayt=\(Renderer.buildFile(d, photo: nil).count)|\(Renderer.lastSqueeze)|\(RingFace.key(n))")
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-halka-\(k)-\(i).png")) }
            }
        }
    }
}
