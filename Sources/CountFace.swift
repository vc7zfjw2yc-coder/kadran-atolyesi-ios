import SwiftUI

/// Saniyeli geri sayım: saatte kalan süre saniye saniye geriye gider (Ali'nin gönderdiği kırmızı dilimli sayaç, 28.12.2026).
/// Saat saniyeyi ve dakikayı canlı sayı olarak verir; rakam resimleri ters dizilince geri sayar. Bitiş 10 saniyenin katında olmalı:
/// saniyenin onları ve birleri tek tek ters çevrilir. Kalan dakika saatin dakikası değişmeden, araya düşen bir saniyede azalır:
/// bu yüzden iki dakika rakamı satır satır iç içe durur (çift satırlar biri, tek satırlar öbürü), saniyenin onları birini örter.
/// Dakikanın onlar basamağını telefon küçük paketle seçer (10 dakikada bir). Eski ekranlar durur, hangisinin geleceğini kullanıcı seçer. Yönetici: Ali Kıyak
enum CountFace {
    /// 10 değerin sonuncusu "bitti" ekranı: en çok 89 dakika
    static let most = 89
    /// Yüklemesiz sayaçta dakikayı telefon yazar: 98 dakikaya kadar
    static var longest: Int { HideTimer.ready ? 98 : most }
    private static let cx: CGFloat = 205, cy: CGFloat = 196, R: CGFloat = 168
    private static let disc = Draw.rgb(17, 17, 18)
    /// Rakamların yeri: iki dakika, iki nokta, iki saniye
    static let w = 41, h = 64, m1 = 115, s1 = 213, top = 160

    static func upMinute(_ d: Date) -> Date { Date(timeIntervalSinceReferenceDate: ceil(d.timeIntervalSinceReferenceDate / 60) * 60) }
    /// En yakın tam dakika (en çok 30 saniye oynar); kalan süre least saniyeden az çıkacaksa bir sonraki
    static func nearMinute(_ d: Date, _ least: Double = 25, now: Date = Date()) -> Date {
        let g = Date(timeIntervalSinceReferenceDate: (d.timeIntervalSinceReferenceDate / 60).rounded() * 60)
        return g.timeIntervalSince(now) < least ? upMinute(d) : g
    }
    static func whole(_ d: Date) -> Bool { abs(d.timeIntervalSince(upMinute(d.addingTimeInterval(-1)))) < 0.05 }
    /// En yakın 10 saniye: süre en çok 5 saniye oynar
    static func near(_ d: Date) -> Date { Date(timeIntervalSinceReferenceDate: (d.timeIntervalSinceReferenceDate / 10).rounded() * 10) }
    static func fits(_ d: Date) -> Bool { abs(d.timeIntervalSince(near(d))) < 0.05 }

    private static func back() -> Bitmap {
        let W = Renderer.W, H = Renderer.H, b = Bitmap(W, H), c = b.ctx
        c.setFillColor(UIColor.black.cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        // dıştaki ince ışık
        for (i, v) in ([14, 24, 36, 48] as [CGFloat]).enumerated() { let r = R + 8 - CGFloat(i) * 2; Draw.dot(c, cx, cy, r, r, Draw.rgb(v, v, v + 1)) }
        Draw.dot(c, cx, cy, R, R, Draw.rgb(29, 33, 40)); Draw.dot(c, cx, cy, 124, 124, disc)
        ticks(c, cx, cy, 0..<120) { _ in Draw.rgb(74, 78, 84) }
        return b
    }
    private static func ticks(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: Range<Int>, _ col: (Int) -> UIColor) {
        c.setLineWidth(1.4); c.setLineCap(.butt)
        for i in r {
            let a = CGFloat(i) * 3 * .pi / 180
            c.setStrokeColor(col(i).cgColor)
            c.move(to: CGPoint(x: x + sin(a) * (R - 20), y: y - cos(a) * (R - 20))); c.addLine(to: CGPoint(x: x + sin(a) * (R - 8), y: y - cos(a) * (R - 8))); c.strokePath()
        }
    }
    /// Saniyeyle dönen dilim: önü 12'ye bakar, 75 derece geriye doğru söner. Saydam, rakamların üstünden geçer
    private static func wedge(_ col: UIColor) -> MarkFace.Hand {
        let n = Int(R) + 2, b = Bitmap(n, n), px = n - 2, py = n - 1
        var r: CGFloat = 0, g: CGFloat = 0, bl: CGFloat = 0, al: CGFloat = 0
        col.getRed(&r, green: &g, blue: &bl, alpha: &al)
        guard let d = b.ctx.data else { return MarkFace.Hand(b: b, px: px, py: py) }
        let p = d.bindMemory(to: UInt32.self, capacity: b.w * b.h)
        for y in 0..<b.h { for x in 0..<b.w {
            let dx = Double(px - x), dy = Double(py - y), q = (dx * dx + dy * dy).squareRoot(), ang = atan2(dx, dy) * 180 / .pi
            guard dx >= 0, q < Double(R) - 2, ang <= 75 else { continue }
            let edge = min(1, Double(R) - 2 - q), a = 0.95 * (1 - ang / 75) * pow(q / Double(R), 1.7) * edge
            func ch(_ v: CGFloat) -> UInt32 { UInt32(max(0, min(255, Double(v) * 255 * a))) }
            p[y * b.w + x] = UInt32(a * 255) << 24 | ch(r) << 16 | ch(g) << 8 | ch(bl)
        } }
        let lit = UIColor(red: min(1, r + 0.24), green: min(1, g + 0.24), blue: min(1, bl + 0.24), alpha: 1)
        ticks(b.ctx, CGFloat(px), CGFloat(py), -24..<1) { lit.withAlphaComponent(1 + CGFloat($0) / 25) }
        return MarkFace.Hand(b: b, px: px, py: py)
    }
    /// Çift (0) ya da tek (1) satırlar; öbürleri saydam ya da düz zemin
    private static func rows(_ b: Bitmap, _ keep: Int, clear: Bool) -> Bitmap {
        guard let d = b.ctx.data else { return b }
        let p = d.bindMemory(to: UInt32.self, capacity: b.w * b.h), solid: UInt32 = 0xFF111112
        for y in 0..<b.h where y % 2 != keep { for x in 0..<b.w where p[y * b.w + x] != 0 { p[y * b.w + x] = clear ? 0 : solid } }
        return b
    }
    /// Zemini düz, tek rakamlık resim
    private static func glyph(_ t: String, _ f: UIFont, _ wide: Int) -> Bitmap {
        let b = Bitmap(wide, h)
        b.ctx.setFillColor(disc.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        if !t.isEmpty { Renderer.drawText(b, t, f, (CGFloat(w) - Renderer.advance(f, t)) / 2, 57, .white) }
        return b
    }

    static func layout(_ p: Coach.Plan, at screen: Int) -> Renderer.Layout {
        let goal = p.goal ?? Date(), W = Renderer.W, t = Templates.now(), sec = Calendar(identifier: .gregorian).component(.second, from: Date())
        let col = p.tint.map { Timers.bright[$0 % Timers.bright.count] } ?? (p.kind == .pomodoro && p.screens.first?.look == .rest ? Draw.rgb(232, 66, 62) : Draw.rgb(160, 140, 255))
        let bg = back(), c = bg.ctx, q = Calendar(identifier: .gregorian).dateComponents([.minute, .second], from: goal.addingTimeInterval(-0.5)), tenth = (q.second ?? 59) / 10, mixed = tenth < 5
        // iç içe rakamların yarısı görünür: daha kalın yazı aynı parlaklıkta durur
        let f = UIFont.systemFont(ofSize: 66, weight: mixed ? .regular : .thin), done = p.screens.count - 1
        c.setFillColor(UIColor.white.cgColor)
        for y in [181, 209] as [CGFloat] { c.fill(CGRect(x: cx - 2.6, y: y, width: 5.2, height: 5.2)) }
        Draw.text(bg, "dk", UIFont.systemFont(ofSize: 21, weight: .light), 283, 244, Draw.rgb(205, 205, 212))
        // ad, bitiş, saat
        let s = p.screens[0]
        var z: CGFloat = 34
        while z > 18, Renderer.advance(UIFont.systemFont(ofSize: z, weight: .semibold), s.title) > 330 { z -= 1 }
        Draw.text(bg, s.title, UIFont.systemFont(ofSize: z, weight: .semibold), cx, 412, col)
        Draw.text(bg, s.sub, UIFont.systemFont(ofSize: 21, weight: .regular), cx, 443, Draw.rgb(190, 190, 198))
        var L = Renderer.Layout(bg: bg)
        let cf = UIFont.systemFont(ofSize: 25, weight: .medium), cd = Draw.Digits(cf, .white), x0 = W / 2 - 2 * cd.w - 4
        L.items.append(cd.item(x0, 480, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(cd.item(x0 + 2 * cd.w + 8, 480, DataType.minute, Align.left, t.m, pad2: true))
        for y in [467, 476] as [CGFloat] { Draw.dot(c, CGFloat(W) / 2, y, 1.9, 1.9, .white) }

        let last = (q.minute ?? 0) % 10
        func digit(_ t: String, _ wide: Int = CountFace.w) -> Bitmap { let b = glyph(t, f, wide); return mixed ? rows(b, 0, clear: false) : b }
        func fixed(_ a: [Bitmap], _ x: Int, _ y: Int) {
            let it = Renderer.Item(6, a, x, y, type: LiveText.typeCity, align: Align.left, dw: a[0].w, dh: a[0].h, sample: screen)
            it.tag = "sabit_kocluk"; L.items.append(it)
        }
        // dakika: önce iki hane (soldaki yanlış), üstüne telefonun seçtiği onlar basamağı
        func minutes(_ a: [Bitmap]) { L.items.append(Renderer.Item(6, a, m1, top, type: DataType.minute, align: Align.left, dw: w, dh: h, sample: t.m, pad2: true)) }
        if mixed {
            minutes((0..<10).map { rows(glyph(String((last - $0 + 10) % 10), f, w), 0, clear: true) })
            minutes((0..<10).map { rows(glyph(String((last - $0 + 9) % 10), f, w), 1, clear: true) })
            // saniyenin onları: dakika henüz azalmadıysa tek, azaldıysa çift satırları örter. İkinci hanesi saniyenin altında kalır
            let gap = s1 - m1 - w
            L.items.append(Renderer.Item(6, (0..<10).map { rows(glyph("", f, gap), $0 <= tenth ? 1 : 0, clear: true) }, m1 + w, top, type: 14, align: Align.left, dw: gap, dh: h, sample: sec, pad2: true))
        } else { minutes((0..<10).map { digit(String((last - $0 + 10) % 10)) }) }
        fixed((0..<10).map { digit($0 < done ? String($0) : "") }, m1, top)
        // saniye: birler (soldaki yanlış), üstüne onlar; onların ikinci hanesi sağa düşer, zeminle örtülür
        L.items.append(Renderer.Item(6, (0..<10).map { digit(String(9 - $0)) }, s1, top, type: 14, align: Align.left, dw: w, dh: h, sample: sec, pad2: true))
        L.items.append(Renderer.Item(6, (0..<10).map { digit($0 < 6 ? String((tenth - $0 + 6) % 6) : "", 2 * w) }, s1, top, type: 14, align: Align.left, dw: 2 * w, dh: h, sample: sec, pad2: true))
        let cover = CGRect(x: s1 + 2 * w, y: top, width: w, height: h), patch = Renderer.Item(4, [Gallery.crop(bg, cover)], Int(cover.minX), Int(cover.minY))
        patch.tag = "sabit_ortu"; L.items.append(patch)
        // bitti: sayının tamamını örter
        let box = CGRect(x: 109, y: 146, width: 192, height: 106), e = p.screens[done]
        let over = Bitmap(Int(box.width), Int(box.height)), none = Bitmap(over.w, over.h)
        over.ctx.setFillColor(disc.cgColor); over.ctx.fill(CGRect(x: 0, y: 0, width: over.w, height: over.h))
        var ez: CGFloat = 40
        while ez > 18, Renderer.advance(UIFont.systemFont(ofSize: ez, weight: .semibold), e.title) > box.width - 8 { ez -= 1 }
        Gallery.symAny(over, ["checkmark"], 30, col, cx: box.width / 2, cy: 24)
        Draw.text(over, e.title, UIFont.systemFont(ofSize: ez, weight: .semibold), box.width / 2, 86, .white)
        fixed((0..<10).map { $0 >= done ? over : none }, Int(box.minX), Int(box.minY))
        let hand = wedge(col), it = Renderer.Item(8, [hand.b], Int(cx), Int(cy), type: DataType.handSecond, sample: sec * 6)
        it.px = hand.px; it.py = hand.py; L.items.append(it)
        return L
    }
}

extension Coach {
    /// Pomodoro'nun bir bölümü
    struct Phase: Codable { var title: String; var sub: String; var spoken: String; var end: Date; var rest: Bool }
    private static var pref: UserDefaults { .standard }
    /// Saniyeli ekran mı (yoksa eskisi)
    static var countTimers: Bool { HideTimer.ready || pref.integer(forKey: "timView") > 0 }
    /// Düz rakam: bitiş tam dakikada. Dakik: 10 saniyenin katında, rakamlar ince çizgili
    static func goal(_ d: Date) -> Date { (HideTimer.ready || pref.integer(forKey: "timView") == 2) ? CountFace.nearMinute(d, HideTimer.ready ? 25 : 45) : CountFace.near(d) }
    static var countPomo: Bool { HideTimer.ready || pref.integer(forKey: "pomoView") == 1 }

    /// Tek geri sayım: ekran numarası kalan dakikanın onlar basamağı, sonuncusu "bitti"
    static func count(_ kind: Kind, _ title: String, _ sub: String, _ done: String, goal: Date, rest: Bool = false, tint: Int? = nil, key: String?, hold: Double, now: Date) -> Plan {
        let left = max(0, Int(ceil(goal.timeIntervalSince(now) / 60)) - 1), tens = min(8, left / 10)
        var screens = (0...tens).map { _ in Screen(look: rest ? .rest : .work, title: title, sub: sub, part: 0) }
        screens.append(Screen(look: .done, title: done, sub: "", part: 1))
        var steps: [Step] = []
        for k in stride(from: tens, through: 0, by: -1) { steps.append(Step(screen: k, end: goal.addingTimeInterval(Double(-k * 600)), spoken: title)) }
        steps.append(Step(screen: screens.count - 1, end: goal.addingTimeInterval(hold), spoken: done, key: key))
        var p = Plan(kind: kind, test: false, screens: screens, steps: steps, start: now)
        p.count = true; p.goal = goal; p.tint = tint
        return p
    }
    /// En erken biten sayaç; 10 saniyenin katında bitmiyorsa ya da çok uzunsa nil (eski liste gösterilir)
    static func countdown(_ all: [MyTimer], now: Date = Date()) -> Plan? {
        guard let x = all.filter({ ($0.end ?? .distantPast) > now }).min(by: { $0.end! < $1.end! }), let e = x.end, CountFace.fits(e), e.timeIntervalSince(now) <= Double(CountFace.longest * 60) else { return nil }
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        let more = all.filter { $0.end != nil }.count - 1
        return count(.timers, x.name, "Bitiş " + f.string(from: e) + (more > 0 ? ", \(more) sayaç daha" : ""), "Bitti", goal: e, tint: x.color, key: x.id, hold: 45, now: now)
    }
    static func phases(_ p: Pomo, now: Date = Date()) -> [Phase] {
        let list = pomodoro(p, now: now)
        return list.steps.dropLast().map { s in let c = list.screens[s.screen]; return Phase(title: c.title, sub: c.sub, spoken: s.spoken, end: s.end, rest: c.look == .rest) }
    }
    static func phase(_ a: [Phase], _ i: Int, now: Date = Date()) -> Plan {
        let x = a[i], end = i + 1 >= a.count
        var p = count(.pomodoro, x.title, x.sub, end ? "Tamam" : a[i + 1].title, goal: x.end, rest: x.rest, key: "bolum", hold: end ? 60 : 3, now: now)
        for k in p.steps.indices.dropLast() { p.steps[k].spoken = x.spoken }
        p.phases = a; p.at = i
        return p
    }
    /// Bir dakikalık deneme
    static func countTrial(_ kind: Kind) -> Plan {
        let goal = kind == .pomodoro ? CountFace.upMinute(Date().addingTimeInterval(75)) : Coach.goal(Date().addingTimeInterval(90))
        var p = count(kind, "Deneme", "Bir dakika sayar", "Bitti", goal: goal, rest: true, tint: 1, key: "dene", hold: 20, now: Date())
        p.test = true
        return p
    }
    /// Sayfadaki halka: bölümün bitişi ve başı
    static func span(_ p: Plan, _ i: Int) -> (from: Date, to: Date) {
        guard p.count == true, let g = p.goal else { return (i == 0 ? p.start : p.steps[i - 1].end, p.steps[i].end) }
        let k = p.at ?? 0
        return (k > 0 ? p.phases?[k - 1].end ?? p.start : p.start, g)
    }
}

/// Saatte hangi ekran çıksın. Sayaçlarda üç seçenek: şimdiki, düz rakam (tam dakikada biter), dakik (ince çizgili rakam)
struct CountPicker: View {
    let key: String
    @State private var on = 0
    @State private var pics: [Int: UIImage] = [:]
    private var timers: Bool { key == "timView" }
    private var list: [(id: Int, name: String, note: String)] {
        timers ? [(0, "Şimdiki", "Bütün sayaçları ve bitiş saatlerini listeler."),
                  (2, "Saniyeli, düz", "Rakamlar düz. Bitiş en yakın tam dakikaya yuvarlanır, süre en çok 30 saniye oynar."),
                  (1, "Saniyeli, dakik", "Rakamlar ince çizgili. Süre en çok 5 saniye oynar.")]
            : [(0, "Şimdiki", "Bölümün adını ve bitiş saatini gösterir. Ekran bir kez yüklenir."),
               (1, "Saniyeli", "Kalan süre geriye sayar. Her bölümde saate yeni ekran yüklenir; telefon yakında olmalı, pil biraz fazla gider.")]
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Saatteki ekran").font(.system(size: 16, weight: .semibold))
            ForEach(list, id: \.id) { x in
                Button { on = x.id; UserDefaults.standard.set(x.id, forKey: key) } label: {
                    HStack(spacing: 12) {
                        ZStack { Color.black; if let p = pics[x.id] { Image(uiImage: p).resizable() } }.frame(width: 72, height: 88).clipShape(RoundedRectangle(cornerRadius: 15))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(x.name).font(.system(size: 16, weight: .medium)).foregroundColor(.uiInk)
                            Text(x.note).font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: on == x.id ? "checkmark.circle.fill" : "circle").font(.system(size: 21)).foregroundColor(on == x.id ? ContentView.violet : .gray)
                    }
                    .padding(8).background(RoundedRectangle(cornerRadius: 16).fill(on == x.id ? ContentView.violet.opacity(0.14) : Color.clear)).contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
            if timers { Text("Saniyeli ekranda önce biten sayaç görünür, öbürleri arkada sayar. Seçim sonraki başlatmada geçerli olur.").font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true) }
        }
        .onAppear { on = UserDefaults.standard.integer(forKey: key); draw() }
    }
    private func draw() {
        let t = timers
        DispatchQueue.global(qos: .userInitiated).async {
            let now = Date(), f = DateFormatter(); f.dateFormat = "HH:mm"
            func one(_ g: Date) -> UIImage { Coach.picture(Coach.count(t ? .timers : .pomodoro, t ? "Çay" : "Mola", "Bitiş " + f.string(from: g), "Bitti", goal: g, rest: !t, tint: t ? 0 : nil, key: nil, hold: 20, now: now), 0) }
            var out: [Int: UIImage] = [:]
            // dakik olanın farkı görünsün: tam dakikaya denk gelmeyen bir bitiş
            var odd = CountFace.near(now.addingTimeInterval(259)); if CountFace.whole(odd) { odd += 20 }
            let flat = CountFace.upMinute(now.addingTimeInterval(220))
            if t {
                out[0] = Coach.picture(Coach.timers([MyTimer(name: "Çay", minutes: 15, icon: 0, color: 0, end: now.addingTimeInterval(900)), MyTimer(name: "Fırın", minutes: 40, icon: 1, color: 1, end: now.addingTimeInterval(2400))]), 0)
                out[1] = one(odd); out[2] = one(flat)
            } else { out[0] = Coach.picture(Coach.pomodoro(Coach.pomo), 1); out[1] = one(flat) }
            DispatchQueue.main.async { pics = out }
        }
    }
}

extension FaceCheck {
    static func count(_ lines: inout [String], _ dir: URL) {
        let now = Date(), f = DateFormatter(); f.dateFormat = "HH:mm:ss"
        func note(_ n: String, _ p: Coach.Plan) {
            let d = Coach.file(p), L = Coach.layout(p, at: p.steps.first?.screen ?? 0)
            lines.append("GERI|\(n)|\(f.string(from: now))|öğe=\(L.items.filter { $0.kind != 8 }.count)|resim=\(FaceBuilder.lastImageCount)|bayt=\(d.count)|" + p.steps.map { "\($0.screen) \(f.string(from: $0.end)) \($0.spoken)\($0.key == nil ? "" : "*")" }.joined(separator: " · "))
            for i in Set([p.steps.first?.screen ?? 0, p.screens.count - 1]) { if let png = Coach.picture(p, i).pngData() { try? png.write(to: dir.appendingPathComponent("zz-geri-\(n)-\(i).png")) } }
        }
        func t(_ n: String, _ m: Double, _ c: Int) -> MyTimer { MyTimer(id: n, name: n, minutes: Int(m), icon: 0, color: c, end: CountFace.near(now.addingTimeInterval(m * 60))) }
        if let p = Coach.countdown([t("Çay", 12, 0), t("Çamaşır makinesi", 40, 2)], now: now) { note("cay", p) }
        if let p = Coach.countdown([t("Fırın", 88, 1)], now: now) { note("firin", p) }
        lines.append("GERI|uzun=\(Coach.countdown([t("Uzun", 95, 1)], now: now) == nil)|yarım=\(Coach.countdown([MyTimer(name: "a", end: now.addingTimeInterval(333.4))], now: now) == nil)")
        let a = Coach.phases(Coach.Pomo(work: 25, rest: 5, long: 15, rounds: 2), now: now)
        for i in a.indices { note("pomo\(i)", Coach.phase(a, i, now: i == 0 ? now : a[i - 1].end)) }
        // rakam dizilişi doğru mu: altı ayrı bitiş saniyesinde önümüzdeki 14 dakikanın her saniyesi
        let cal = Calendar(identifier: .gregorian), base = CountFace.upMinute(now.addingTimeInterval(13 * 60))
        for k in 0..<6 {
            let goal = base.addingTimeInterval(Double(k * 10)), q = cal.dateComponents([.minute, .second], from: goal.addingTimeInterval(-0.5)), last = (q.minute ?? 0) % 10, tenth = (q.second ?? 0) / 10
            let p = Coach.count(.timers, "a", "", "b", goal: goal, key: nil, hold: 5, now: now)
            var bad = 0, n = 0, x = Date(timeIntervalSinceReferenceDate: ceil(now.timeIntervalSinceReferenceDate))
            while x < goal {
                let c = cal.dateComponents([.minute, .second], from: x.addingTimeInterval(0.01)), left = Int(goal.timeIntervalSince(x).rounded()) - 1
                let m = (c.minute ?? 0) % 10, st = (c.second ?? 0) / 10, su = (c.second ?? 0) % 10
                let tens = p.index(x.addingTimeInterval(0.01)).map { p.steps[$0].screen } ?? -1
                let unit = st <= tenth ? (last - m + 10) % 10 : (last - m + 9) % 10, secs = (tenth - st + 6) % 6 * 10 + 9 - su
                if tens * 10 + unit != left / 60 || secs != left % 60 { bad += 1 }
                n += 1; x += 1
            }
            lines.append("GERI|dizilis|\(k * 10)|saniye=\(n)|yanlış=\(bad)")
        }
    }
}
