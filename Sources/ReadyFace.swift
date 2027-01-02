import UIKit

/// Hazırlık puanı: son gecenin uykusu, dinlenme nabzı ve dünkü hareketten 0–10 arası bir fikir. Sağlık ölçümü değildir.
/// Düzen Ali'nin gönderdiği görseldeki gibi; puan sabah bir kez yenilenir. Yönetici: Ali Kıyak
enum ReadyFace {
    static let name = "Hazırlık puanı"
    struct Score: Equatable {
        var move: Double?, heart: Double?, sleep: Double?   // 0…1; nil: ölçüm yok
        var points: Int? {
            let a = [(move, 3.0), (heart, 3.0), (sleep, 4.0)].compactMap { p in p.0.map { ($0 * p.1, p.1) } }
            let full = a.reduce(0) { $0 + $1.1 }
            return full > 0 ? Int((a.reduce(0) { $0 + $1.0 } / full * 10).rounded()) : nil
        }
        var word: String { guard let p = points else { return "Bilgi yok" }; return p >= 8 ? "Hadi başla" : p >= 5 ? "Normal devam" : "Bugün dinlen" }
        var key: String { "\(points ?? -1)|\([move, heart, sleep].map { ($0 ?? 0) >= 0.7 ? "1" : "0" }.joined())" }
    }
    static func of(_ all: [DayRec], goal: Int, now: Date = Date()) -> Score {
        let cal = Calendar.current, today = cal.startOfDay(for: now), before = cal.startOfDay(for: today.addingTimeInterval(-43200))
        func cap(_ v: Double) -> Double { min(1, max(0, v)) }
        var s = Score()
        // uyku: 4 saat 0, 7 saat ve üstü tam
        if let d = all.first(where: { $0.day == today }), d.sleep > 0 { s.sleep = cap((Double(d.sleep) - 240) / 180) }
        // dinlenme nabzı: son biten gün, önceki günlerin ortancasına göre; 2 atım fazlasına kadar tam, 9 fazlası 0
        let rest = all.filter { $0.day < today && ($0.rest ?? 0) > 0 }.sorted { $0.day < $1.day }
        if rest.count >= 4, let l = rest.last, today.timeIntervalSince(l.day) < 3.5 * 86400, let v = l.rest {
            let old = rest.dropLast().suffix(21).compactMap { $0.rest }.sorted()
            s.heart = cap(1 - Double(v - old[old.count / 2] - 2) / 7)
        }
        if let d = all.first(where: { $0.day == before }), d.steps > 0 { s.move = cap(Double(d.steps) / Double(max(1000, goal))) }
        return s
    }
    static var test: Score? = nil   // denetim için
    private static let lock = NSLock()
    private static var kept: (at: Date, s: Score)?
    static var score: Score {
        if let t = test { return t }
        lock.lock(); defer { lock.unlock() }
        if let k = kept, Date().timeIntervalSince(k.at) < 60, Calendar.current.isDateInToday(k.at) { return k.s }
        let s = of(DayLog.all, goal: UserDefaults.standard.object(forKey: "stepGoal") as? Int ?? 7000)
        kept = (Date(), s)
        return s
    }

    static func layout(_ s: Design) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, t = Templates.now(), ink = UIColor.white, v = score
        let bg = FaceLook.ground() ?? {
            let b = Bitmap(W, H)
            b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [Draw.rgb(4, 50, 44).cgColor, Draw.rgb(2, 26, 23).cgColor, UIColor.black.cgColor] as CFArray, locations: [0, 0.5, 1]) {
                b.ctx.drawRadialGradient(g, startCenter: CGPoint(x: 205, y: 235), startRadius: 0, endCenter: CGPoint(x: 205, y: 235), endRadius: 262, options: [])
            }
            return b
        }()
        let c = bg.ctx, cx: CGFloat = 205, cy: CGFloat = 248, R: CGFloat = 123, mint = Draw.rgb(105, 225, 190)
        func arc(_ a: CGFloat, _ b: CGFloat, _ col: UIColor) {
            c.setStrokeColor(col.cgColor); c.setLineWidth(34); c.setLineCap(.round)
            c.addArc(center: CGPoint(x: cx, y: cy), radius: R, startAngle: a, endAngle: b, clockwise: false); c.strokePath()
        }
        arc(.pi, 2 * .pi, Draw.rgb(32, 52, 50))
        if let p = v.points {
            let a = CGFloat.pi * (1 + CGFloat(p) / 10), x = cx + R * cos(a), y = cy + R * sin(a)
            if p < 10 { arc(a, 2 * .pi, Draw.rgb(32, 84, 74)) }
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [UIColor(red: 0.24, green: 0.88, blue: 0.73, alpha: 0.75).cgColor, UIColor(red: 0.24, green: 0.88, blue: 0.73, alpha: 0).cgColor] as CFArray, locations: [0.3, 1]) {
                c.drawRadialGradient(g, startCenter: CGPoint(x: x, y: y), startRadius: 0, endCenter: CGPoint(x: x, y: y), endRadius: 30, options: [])
            }
            Draw.dot(c, x, y, 12, 12, Draw.rgb(110, 245, 210))
        }
        Draw.text(bg, v.points.map(String.init) ?? "–", FaceLook.sys(ofSize: 42, weight: .semibold), cx, 268, mint)
        Draw.text(bg, v.word, FaceLook.sys(ofSize: 34, weight: .medium), cx, 314, mint)

        let xs: [CGFloat] = [103, 205, 307], iy: CGFloat = 370
        for x in [154, 256] as [CGFloat] { for y in stride(from: 348 as CGFloat, to: 428, by: 6) { Draw.dot(c, x, y, 0.9, 0.9, Draw.rgb(84, 104, 100)) } }
        c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
        for q in [13.5, 9, 4.5] as [CGFloat] { c.strokeEllipse(in: CGRect(x: xs[0] - q, y: iy - q, width: 2 * q, height: 2 * q)) }
        c.setLineWidth(2.4)
        for (a, b) in [(0, -10), (10, 0), (0, 10), (-10, 0)] as [(CGFloat, CGFloat)] { c.strokeEllipse(in: CGRect(x: xs[1] + a - 4.4, y: iy + b - 4.4, width: 8.8, height: 8.8)) }
        Gallery.symAny(bg, ["bed.double.fill"], 27, ink, cx: xs[2], cy: iy)
        for (x, q) in zip(xs, [v.move, v.heart, v.sleep]) {
            if (q ?? 0) >= 0.7 {
                Draw.dot(c, x, 413, 14, 14, Draw.rgb(90, 165, 245))
                c.setStrokeColor(Draw.rgb(10, 25, 45).cgColor); c.setLineWidth(3.4); c.setLineCap(.round); c.setLineJoin(.round)
                c.move(to: CGPoint(x: x - 6, y: 413)); c.addLine(to: CGPoint(x: x - 1.5, y: 418)); c.addLine(to: CGPoint(x: x + 6.5, y: 408)); c.strokePath()
            } else { c.setStrokeColor(Draw.rgb(96, 108, 106).cgColor); c.setLineWidth(2.6); c.strokeEllipse(in: CGRect(x: x - 12.5, y: 400.5, width: 25, height: 25)) }
        }
        var L = Renderer.Layout(bg: bg)
        let tf = FaceLook.sys(ofSize: 31, weight: .semibold), td = Draw.Digits(tf, ink), colon = 10, x0 = 374 - 4 * td.w - colon
        L.items.append(td.item(x0, 82, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(td.item(x0 + 2 * td.w + colon, 82, DataType.minute, Align.left, t.m, pad2: true))
        Renderer.drawText(bg, ":", tf, CGFloat(x0 + 2 * td.w) + (CGFloat(colon) - Renderer.advance(tf, ":")) / 2, 81, ink)
        return L
    }
}

/// Ay yolu ve Hazırlık puanı saatte ne zaman yenilensin
enum NewFaceTick {
    private static var ud: UserDefaults { .standard }
    static func sent() { CityPic.sent(); PackFace.sent(); ud.set(ReadyFace.score.key, forKey: "readySent") }
    static func tick() {
        let t = Model.shared.d.template, n = Gallery.name(t) ?? "", h = Calendar.current.component(.hour, from: Date())
        guard n == MoonFace.name || n == ReadyFace.name, ud.object(forKey: "faceTpl") as? Int == t, !ud.bool(forKey: "facePending"), let last = ud.object(forKey: "lastFace") as? Date else { return }
        if n == MoonFace.name {
            // gündüz 5 saatte bir; gece saate bakılmaz
            guard h >= 7, Date().timeIntervalSince(last) >= 5 * 3600 else { return }
            Model.keepLog("Ay ilerledi: kadran yenilenecek")
        } else {
            // günde bir: uyku bilgisi gelince, gelmezse öğlen
            let s = ReadyFace.score
            guard h >= 6, ud.object(forKey: "readyDay") as? Date != Calendar.current.startOfDay(for: Date()), s.sleep != nil || h >= 12 else { return }
            ud.set(Calendar.current.startOfDay(for: Date()), forKey: "readyDay")
            guard s.key != ud.string(forKey: "readySent") else { return }
            Model.keepLog("Yeni günün hazırlık puanı: kadran yenilenecek")
        }
        ud.set(true, forKey: "facePending")
    }
}

extension FaceCheck {
    /// (-yeni3): üç yeni kadran
    static func newThree(_ lines: inout [String], _ dir: URL) {
        func one(_ name: String, _ tag: String, _ photo: UIImage?, _ look: Look1 = Look1()) {
            guard let t = Gallery.all.first(where: { $0.name == name })?.template else { lines.append("YENİ|\(name)|YOK"); return }
            var d = Design(); d.template = t; d.look = look; if tag == "saat" { d.setExtra("wxshort", true) }
            HideTimer.slim = 0
            let L = Renderer.layout(d, photo: photo), b = Renderer.bakeSet(L)
            let size = Renderer.buildFile(d, photo: photo).count, imgs = FaceBuilder.lastImageCount, L2 = Renderer.layout(d, photo: photo), st = LiveText.state(L2)
            lines.append("YENİ|\(t)|\(FaceNumber.of(t) ?? 0)|\(name)|\(tag)|öğe=\(L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count)|bayt=\(size)|resim=\(imgs)|sayaç=\(st.timer)|ok=\(st.slots.contains("yon"))|düşen=\(Renderer.lastDropped.joined(separator: ","))|\(Renderer.lastSqueeze)|aynı=\(FaceSame.mark(L).look == FaceSame.mark(Renderer.layout(d, photo: photo)).look)")
            HideTimer.slim = 0
            if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-yeni-\(t)-\(tag).png")) }
        }
        let ud = UserDefaults.standard
        ud.set(39.93, forKey: "lat"); ud.set(32.92, forKey: "lon")
        if ud.object(forKey: "xAt") == nil { ud.set(Date(), forKey: "xAt") }
        ud.set("Mamak", forKey: "xCity")
        Timers.list = [MyTimer(name: "Çay", minutes: 12, icon: 0, color: 0)]
        let keep = StripAlert.enabled; StripAlert.enabled = StripAlert.listed; HideTimer.on = true
        let f = ISO8601DateFormatter()
        var kisa: [String] = []
        for g in Gallery.all where FaceNumber.of(g.template) != nil { autoreleasepool {
            var d = Design(); d.template = g.template
            HideTimer.slim = 0
            let L = Renderer.layout(d, photo: nil), b = Renderer.bakeSet(L)
            FaceBuilder.tam255 = 0; FaceBuilder.uzun = 0
            let f = Renderer.build(L, d, kind: 1), n6 = L.items.filter { $0.kind == 6 }
            let big = n6.map { $0.dw * $0.dh }.max() ?? 0, hr = n6.filter { $0.type == DataType.hour }, hh = hr.map { "\($0.dw)x\($0.dh)" }.joined(separator: "+"), live = L.items.filter { !b.contains(ObjectIdentifier($0)) }.reduce(0) { $0 + $1.imgs.reduce(0) { $0 + $1.w * $1.h } }
            kisa.append("TARA|\(FaceNumber.of(g.template) ?? 0)|\(g.name)|bayt \(f.count)|resim \(FaceBuilder.lastImageCount)|255: \(FaceBuilder.tam255)|uzun \(FaceBuilder.uzun)|sayı \(big)|saat \(hh)|öğe \(L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count)|nokta \(live)")
        } }
        lines += kisa; lines.append("KISA|bitti"); if !lines.isEmpty { return }
        for (i, d) in ["2026-12-30T19:38:00Z", "2026-12-24T01:30:00Z", "2026-12-20T19:25:00Z", "2026-12-12T10:00:00Z", "2026-12-31T06:00:00Z"].enumerated() { MoonFace.testAt = f.date(from: d); one(MoonFace.name, "\(i)", nil) }
        MoonFace.testAt = nil
        for (i, s) in [ReadyFace.Score(move: 0.8, heart: 0.8, sleep: 0.8), ReadyFace.Score(move: 1, heart: 1, sleep: 1), ReadyFace.Score(move: 0.4, heart: 0.8, sleep: nil), ReadyFace.Score(move: 0, heart: 0.1, sleep: 0.2), ReadyFace.Score()].enumerated() { ReadyFace.test = s; one(ReadyFace.name, "\(i)", nil) }
        ReadyFace.test = nil
        modes(&lines, dir)
        var more: [String] = []
        city(&more, dir, one)
        pack5(&more, one)
        pack6(&more, dir, one)
        pack7(&more, one)
        lines += more
        ownPic(one)
        one(DepthFace.name, "bos", nil)
        if let a = Bundle.main.url(forResource: "deneme-araba", withExtension: "png"), let m = Bundle.main.url(forResource: "deneme-maske", withExtension: "png"), let im = UIImage(contentsOfFile: a.path), let k = UIImage(contentsOfFile: m.path)?.cgImage {
            one(DepthFace.name, "iphone", im)   // benzetimde ayırma çalışmayabilir
            DepthFace.testMask = k
            one(DepthFace.name, "araba", im)
            one(DepthFace.name, "yazi", im, Look1(font: 6))
            DepthFace.testMask = nil
        }
        for n in ["ust", "yakin", "kucuk"] {
            guard let a = Bundle.main.url(forResource: "deneme-" + n, withExtension: "png"), let m = Bundle.main.url(forResource: "deneme-" + n + "-maske", withExtension: "png"), let im = UIImage(contentsOfFile: a.path) else { continue }
            DepthFace.testMask = UIImage(contentsOfFile: m.path)?.cgImage
            one(DepthFace.name, n, im)
            DepthFace.testMask = nil
        }
        StripAlert.enabled = keep
    }
}
