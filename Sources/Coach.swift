import CoreLocation
import SwiftUI
import UserNotifications

/// Pomodoro ve Koşu programı: başlayınca saate kendi ekranımız (geçici kadran) bir kez yüklenir, aşamalar yeniden yüklenmeden
/// küçük hava paketiyle değişir (Gökyüzü hava 4'teki yöntem: tür 21 sayısının 10 değeri), bitince seçili kadran geri gelir.
/// Bütün zamanlar mutlak saattir: uygulama kapanıp açılsa da doğru aşamadan devam eder. Design: Ali Kıyak
enum Coach {
    enum Kind: String, Codable { case pomodoro, run, timers
        var name: String { self == .run ? "Koşu" : self == .timers ? "Sayaç" : "Pomodoro" }
    }
    enum Look: Int, Codable { case work, rest, run, walk, done }

    /// Saatteki kadranın içinde hazır duran bir ekran
    struct Screen: Codable, Equatable { var look: Look; var title: String; var sub: String; var part: Double; var rows: [Row]? = nil }
    /// Zaman çizelgesi: hangi ekran, ne zaman biter
    struct Step: Codable { var screen: Int; var end: Date; var spoken: String; var key: String? = nil }
    struct Plan: Codable {
        var kind: Kind, test: Bool, screens: [Screen], steps: [Step], start: Date
        /// Saniyeli geri sayım (CountFace): bitiş anı, renk, Pomodoro bölümleri ve kaçıncısı olduğu
        var count: Bool? = nil, goal: Date? = nil, tint: Int? = nil, phases: [Phase]? = nil, at: Int? = nil
        var end: Date { steps.last?.end ?? start }
        /// Şu anki aşama; bittiyse nil
        func index(_ now: Date = Date()) -> Int? { steps.firstIndex { now < $0.end } }
    }

    private static var ud: UserDefaults { .standard }
    static var plan: Plan? {
        get { ud.data(forKey: "coachPlan").flatMap { try? JSONDecoder().decode(Plan.self, from: $0) } }
        set { ud.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: "coachPlan") }
    }
    /// Ekranımız saatte (ya da yükleniyor): başka kadran gönderilmez
    static var active: Bool { ud.bool(forKey: "coachOn") }
    /// Saatte Pomodoro ya da koşu var (sayaç ekranının yerine bunlar gelebilir)
    static var fixed: Bool { active && plan?.kind != .timers }
    /// Hava paketine konacak değer
    static var value: Int? { active ? ud.integer(forKey: "coachVal") : nil }
    static var vibrate: Bool { ud.object(forKey: "coachBuzz") as? Bool ?? true }

    // MARK: Renkler ve ekranlar

    static func color(_ l: Look, _ k: Kind) -> UIColor {
        switch l {
        case .work: return Draw.rgb(160, 140, 255)
        case .rest, .walk: return Draw.rgb(79, 211, 155)
        case .run: return Draw.rgb(255, 138, 76)
        case .done: return k == .run ? Draw.rgb(255, 209, 102) : Draw.rgb(160, 140, 255)
        }
    }
    private static func symbol(_ l: Look) -> [String] {
        switch l {
        case .work: return ["laptopcomputer", "desktopcomputer"]
        case .rest: return ["cup.and.saucer.fill", "pause.fill"]
        case .run: return ["figure.run"]
        case .walk: return ["figure.walk"]
        case .done: return ["checkmark"]
        }
    }

    // MARK: Pomodoro planı

    struct Pomo { var work: Int, rest: Int, long: Int, rounds: Int }
    static var pomo: Pomo {
        get {
            func v(_ k: String, _ d: Int) -> Int { ud.object(forKey: k) as? Int ?? d }
            return Pomo(work: v("pomoWork", 25), rest: v("pomoRest", 5), long: v("pomoLong", 15), rounds: max(1, min(4, v("pomoRounds", 4))))
        }
        set { ud.set(newValue.work, forKey: "pomoWork"); ud.set(newValue.rest, forKey: "pomoRest"); ud.set(newValue.long, forKey: "pomoLong"); ud.set(newValue.rounds, forKey: "pomoRounds") }
    }
    private static func clock(_ d: Date) -> String { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: d) }

    /// Bitiş saatleri ekrana önceden yazılır: yükleme sürerken geçen zaman ilk aşamadan sayılır, saatler tam dakikaya oturur
    static func pomodoro(_ p: Pomo, now: Date = Date()) -> Plan {
        let base = Date(timeIntervalSinceReferenceDate: ceil((now.timeIntervalSinceReferenceDate + 45) / 60) * 60)
        var t = base, screens: [Screen] = [], steps: [Step] = []
        for r in 1...p.rounds {
            t += Double(p.work) * 60
            screens.append(Screen(look: .work, title: "Çalış", sub: "Bitiş \(clock(t)), tur \(r) / \(p.rounds)", part: (Double(r) - 0.5) / Double(p.rounds)))
            steps.append(Step(screen: screens.count - 1, end: t, spoken: "Çalışma \(r) / \(p.rounds)"))
            let long = r == p.rounds
            t += Double(long ? p.long : p.rest) * 60
            screens.append(Screen(look: .rest, title: long ? "Uzun mola" : "Mola", sub: "Bitiş \(clock(t)), tur \(r) / \(p.rounds)", part: Double(r) / Double(p.rounds)))
            steps.append(Step(screen: screens.count - 1, end: t, spoken: long ? "Uzun mola" : "Mola \(r) / \(p.rounds)"))
        }
        screens.append(Screen(look: .done, title: "Tamam", sub: "\(p.rounds) tur bitti", part: 1))
        steps.append(Step(screen: screens.count - 1, end: t + 60, spoken: "Tamam"))
        return Plan(kind: .pomodoro, test: false, screens: screens, steps: steps, start: now)
    }

    // MARK: Koşu planı

    static let levels = ["Başlangıç", "Orta", "İleri"]
    /// Haftalara göre (koşu, yürüyüş) dakikaları
    private static let weeks: [[(Int, Int)]] = [[(1, 2), (2, 2), (3, 2), (4, 1)], [(3, 2), (4, 2), (5, 1), (6, 1)], [(6, 1), (7, 1), (8, 1), (9, 1)]]
    static let edge = 4, laps = 4
    static func doneCount(_ level: Int) -> Int { ud.integer(forKey: "runDone\(level)") }
    static func week(_ level: Int) -> Int { min(3, doneCount(level) / 3) }
    static func minutes(_ level: Int) -> (run: Int, walk: Int) { let w = weeks[level][week(level)]; return (w.0, w.1) }
    static func total(_ level: Int) -> Int { let m = minutes(level); return 2 * edge + laps * (m.run + m.walk) }

    static func running(_ level: Int, now: Date = Date()) -> Plan {
        let m = minutes(level)
        // 10 değer: 0 yavaş yürüyüş (ısınma ve soğuma), 1–4 koşu, 5–8 yürüyüş, 9 bitti
        var screens = [Screen(look: .walk, title: "Yavaş yürü", sub: "\(edge) dk", part: 0.06)]
        for r in 1...laps { screens.append(Screen(look: .run, title: "Koş", sub: "\(m.run) dk, tur \(r) / \(laps)", part: (Double(r) - 0.6) / Double(laps))) }
        for r in 1...laps { screens.append(Screen(look: .walk, title: "Yürü", sub: "\(m.walk) dk, tur \(r) / \(laps)", part: (Double(r) - 0.3) / Double(laps))) }
        screens.append(Screen(look: .done, title: "Bitti", sub: "\(total(level)) dk tamam", part: 1))
        var t = now, steps: [Step] = []
        func add(_ s: Int, _ min: Int, _ n: String) { t += Double(min) * 60; steps.append(Step(screen: s, end: t, spoken: n)) }
        add(0, edge, "Isınma yürüyüşü")
        for r in 1...laps { add(r, m.run, "Koş, tur \(r) / \(laps)"); add(laps + r, m.walk, "Yürü, tur \(r) / \(laps)") }
        add(0, edge, "Soğuma yürüyüşü"); add(9, 1, "Bitti")
        return Plan(kind: .run, test: false, screens: screens, steps: steps, start: now)
    }

    /// Dene: üç ekran 15'er saniye
    static func trial(_ kind: Kind) -> Plan {
        let list = [MyTimer(name: "Çay", minutes: 15, icon: 0, color: 0, end: Date().addingTimeInterval(900)), MyTimer(name: "Fırın", minutes: 40, icon: 1, color: 1, end: Date().addingTimeInterval(2400))]
        var p = kind == .timers ? timers(list) : kind == .pomodoro ? pomodoro(Pomo(work: 25, rest: 5, long: 15, rounds: 4)) : running(0)
        p.test = true
        let ids = kind == .timers ? [0, 1, 2, 3] : kind == .pomodoro ? [2, 3, p.screens.count - 1] : [2, 6, 9]
        p.steps = ids.enumerated().map { Step(screen: $0.element, end: Date().addingTimeInterval(Double($0.offset + 1) * 15), spoken: p.screens[$0.element].title, key: kind == .timers && p.screens[$0.element].look == .done ? "dene" : nil) }
        return p
    }

    // MARK: Kadran

    static func layout(_ p: Plan, at screen: Int) -> Renderer.Layout {
        if p.count == true { return CountFace.layout(p, at: screen) }
        let W = Renderer.W, H = Renderer.H, bg = Bitmap(W, H), c = bg.ctx, t = Templates.now()
        c.setFillColor(UIColor.black.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        var L = Renderer.Layout(bg: bg)
        let soft = Draw.rgb(185, 185, 196), sub = Draw.rgb(216, 216, 224)
        func font(_ z: CGFloat, _ w: UIFont.Weight) -> UIFont { UIFont.systemFont(ofSize: z, weight: w) }

        // üst satır: hava ve pil, canlı
        let f = font(30, .medium), d = Draw.Digits(f, soft), now = UserDefaults.standard.object(forKey: "cTemp") as? Int ?? 21, base = 78
        let icons = CreamFace.symbols.map { (n: String) -> Bitmap in
            let b = Bitmap(48, 40)
            Gallery.symAny(b, [n, "cloud.fill"], 30, soft, cx: 24, cy: 20)
            return b
        }
        let ic = Renderer.Item(5, icons, 72, base - 11 - 20, type: Weather.typeIcon, sample: WxStamp.nowSlot)
        L.items.append(ic)
        let right = 128 + Glass.cells(now) * d.w
        let tp = d.item(right, base, Weather.typeTemp, Align.right, now)
        let minus = Bitmap(d.w, d.h)
        minus.ctx.setFillColor(soft.cgColor)
        minus.ctx.fillPart(UIBezierPath(roundedRect: CGRect(x: CGFloat(d.w) * 0.2, y: CGFloat(d.up) - f.capHeight * 0.5 - 1.5, width: CGFloat(d.w) * 0.6, height: 3), cornerRadius: 1.5))
        tp.minus = minus
        L.items.append(tp)
        Renderer.drawText(bg, "°", f, CGFloat(right), CGFloat(base), soft)
        c.setStrokeColor(soft.cgColor); c.setLineWidth(2.6)
        c.strokePart(UIBezierPath(roundedRect: CGRect(x: 217, y: 57, width: 38, height: 20), cornerRadius: 6))
        Draw.fill(c, UIBezierPath(roundedRect: CGRect(x: 258, y: 63, width: 3.5, height: 8), cornerRadius: 1.5), soft)
        L.items.append(Renderer.Item(5, (0...10).map { (i: Int) -> Bitmap in
            let q = Bitmap(28, 10)
            if i > 0 { Draw.fill(q.ctx, UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: max(4, 2.8 * CGFloat(i)), height: 10), cornerRadius: 2), soft) }
            return q
        }, 222, 62, type: Templates.gaugeBattery, sample: 8))
        Renderer.drawText(bg, "%", f, 270, CGFloat(base), soft)
        L.items.append(d.item(270 + Int(Renderer.advance(f, "%")), base, DataType.battery, Align.left, 82))

        // ortadaki üç parça: halka ve simge, başlık, alt yazı. Üçü de aynı sayıya bağlı, 10 hâli var
        if p.kind == .timers {
            let h = midH / strips, x = W / 2 - midW / 2
            for k in 0..<strips {
                let a = p.screens.map { (s: Screen) -> Bitmap in let b = Bitmap(midW, h); middle(b, s, CGFloat(k * h)); return b }
                let it = Renderer.Item(6, (0..<10).map { a[min($0, a.count - 1)] }, x, midTop + k * h, type: LiveText.typeCity, align: Align.left, dw: midW, dh: h, sample: screen)
                it.tag = "sabit_kocluk"
                L.items.append(it)
            }
        } else {
        var rings: [Bitmap] = [], titles: [Bitmap] = [], subs: [Bitmap] = []
        var tz: CGFloat = 62, sz: CGFloat = 29
        while tz > 30, p.screens.contains(where: { Renderer.advance(font(tz, .semibold), $0.title) > 340 }) { tz -= 1 }
        while sz > 18, p.screens.contains(where: { Renderer.advance(font(sz, .regular), $0.sub) > 344 }) { sz -= 1 }
        let R = 156, tw = 350, th = 78, sh = 40
        for s in p.screens {
            let col = color(s.look, p.kind)
            let r = Bitmap(R, R), rc = r.ctx, m = CGFloat(R) / 2
            rc.setLineWidth(14); rc.setLineCap(.round)
            rc.setStrokeColor(Draw.rgb(36, 36, 43).cgColor); rc.strokeEllipse(in: CGRect(x: m - 68, y: m - 68, width: 136, height: 136))
            rc.setStrokeColor(col.cgColor)
            rc.addPath(UIBezierPath(arcCenter: CGPoint(x: m, y: m), radius: 68, startAngle: -.pi / 2, endAngle: -.pi / 2 + 2 * .pi * CGFloat(min(0.9999, max(0.02, s.part))), clockwise: true).cgPath); rc.strokePath()
            Gallery.symAny(r, symbol(s.look), 58, .white, cx: m, cy: m)
            rings.append(r)
            let b = Bitmap(tw, th); Draw.text(b, s.title, font(tz, .semibold), CGFloat(tw) / 2, 58, col); titles.append(b)
            let q = Bitmap(tw, sh); Draw.text(q, s.sub, font(sz, .regular), CGFloat(tw) / 2, 29, sub); subs.append(q)
        }
        func ten(_ a: [Bitmap]) -> [Bitmap] { (0..<10).map { a[min($0, a.count - 1)] } }
        func put(_ imgs: [Bitmap], _ y: Int, _ w: Int, _ h: Int) {
            let x = W / 2 - w / 2
            let it = Renderer.Item(6, ten(imgs), x, y, type: LiveText.typeCity, align: Align.left, dw: w, dh: h, sample: screen)
            it.tag = "sabit_kocluk"
            L.items.append(it)
        }
        put(rings, 184 - R / 2, R, R)
        put(titles, 316 - 58, tw, th)
        put(subs, 358 - 29, tw, sh)
        }

        // saat
        let big = Draw.Digits(font(74, .semibold), .white), colon = 26, x0 = W / 2 - (4 * big.w + colon) / 2
        L.items.append(big.item(x0, 448, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(big.item(x0 + 2 * big.w + colon, 448, DataType.minute, Align.left, t.m, pad2: true))
        for y in [410, 440] as [CGFloat] { Draw.dot(c, CGFloat(W) / 2, y, 5, 5, .white) }
        return L
    }
    static func file(_ p: Plan) -> Data { Renderer.build(layout(p, at: p.steps.first?.screen ?? 0), Design(), kind: 1) }
    static func picture(_ p: Plan, _ screen: Int) -> UIImage { UIImage(cgImage: Renderer.compose(layout(p, at: screen)).cgImage) }

    // MARK: Başlat, geç, bitir

    static func begin(_ make: @escaping () -> Plan, _ done: @escaping (Bool, String) -> Void) {
        let m = Model.shared
        guard let id = m.deviceId else { done(false, "Önce saati seç."); return }
        // sayaç ekranının yerine Pomodoro ya da koşu gelebilir: sayaçlar titreşim ve bildirimle sürer
        let was = active
        guard !WatchSport.active else { done(false, "Saatte egzersiz sürüyor."); return }
        guard !WayFinder.temp else { done(false, "Saatte arabanın yönü duruyor, bitince yeniden dene."); return }
        guard !was || plan?.kind == .timers || plan?.phases != nil, !ud.bool(forKey: "coachLoading"), !FaceAlert.active || FaceAlert.live, !FaceAlert.restoring else { done(false, "Saatte geçici bir ekran duruyor, kadranın geri gelince yeniden dene."); return }
        guard !m.busy, !m.up.busy else { done(false, "Saate başka bir şey gönderiliyor, biraz sonra yeniden dene."); return }
        guard let wx = ud.data(forKey: "lastWx") else { done(false, "Önce kadranını bir kez Saate gönder: ekranlar hava paketiyle değişiyor."); return }
        let first = make()
        // yüklemesiz sayaç açıksa saate hiçbir zaman yükleme yapılmaz (Ali, 30.12.2026): kadranda sayaç yoksa yalnız telefonda sürer
        if HideTimer.on, first.kind != .run, !first.test, !was || HideTimer.running, !HideTimer.can(first) {
            Model.keepLog("Yüklemesiz sayaç olmadı, yükleme yapılmadı: " + (!LiveText.onFace.timer ? "saatteki kadranda sayaç yok" : first.count != true ? "süre çok uzun" : "bitiş tam dakikada değil"))
            CoachTracker.shared.ensure()
            done(false, LiveText.onFace.timer ? "Bu süre saatte yüklemesiz gösterilemiyor." : "Saatteki kadranda sayaç yok, kadranını bir kez Saate gönder.")
            return
        }
        CoachTracker.shared.start(first.kind, route: ud.object(forKey: "runRoute") as? Bool ?? true)
        ud.set(first.steps.first?.screen ?? 0, forKey: "coachVal")
        ud.set(true, forKey: "coachOn"); ud.set(true, forKey: "coachLoading")
        // kadranın içinde hazır duran sayaç: hiçbir şey yüklenmez, ekranı tick açar
        if HideTimer.can(first), !was || HideTimer.running {
            ud.set(true, forKey: "coachSoft"); ud.set(false, forKey: "coachLoading"); ud.set(false, forKey: "hideBack")
            plan = first; ud.set(-1, forKey: "coachSent"); ud.set(0, forKey: "coachStep"); lastTry = .distantPast
            Model.keepLog(first.kind.name + ": yüklemesiz sayaç")
            backup(first); Timers.notify(first.kind == .timers ? 25 : 0)
            if vibrate, first.kind != .timers, (first.at ?? 0) == 0 { buzzSoon = true }
            CoachTracker.shared.tick()
            done(true, "Başladı, saatte birazdan görünür.")
            return
        }
        if HideTimer.on { Model.keepLog("Yüklemesiz sayaç olmadı: " + (!LiveText.onFace.timer ? "saatteki kadranda sayaç yok" : was ? "saatte zaten yüklenmiş bir ekran var" : first.count != true ? "saniyeli olmayan ekran" : "bitiş tam dakikada değil")) }
        ud.set(false, forKey: "coachSoft")
        m.busy = true; m.progress = 0
        m.up.keep(id: id)
        DispatchQueue.global(qos: .userInitiated).async {
            let data = file(first)
            DispatchQueue.main.async {
                let pack = LiveText.patch([UInt8](wx), LiveText.onFace)
                m.up.upload(id: id, file: data, faceId: FaceBuilder.crc16(data), weather: pack) { ok, t in
                    m.busy = false
                    ud.set(false, forKey: "coachLoading")
                    Model.keepLog(first.kind.name + " ekranı" + (ok ? " gönderildi [\(data.count / 1024) KB]" : " gitmedi: " + t))
                    guard ok else {
                        if m.progress > 0 { ud.set(true, forKey: "faceBroken") }
                        // Pomodoro sürüyor: ekran gitmezse bölüm yine işler, birazdan yeniden denenir
                        if was, first.phases != nil, (first.at ?? 0) > 0 { done(false, "Ekran gitmedi: " + t); return }
                        if was { release() } else { ud.set(false, forKey: "coachOn"); quit() }
                        done(false, "Ekran gitmedi: " + t)
                        return
                    }
                    guard active else { release(); done(false, "Durduruldu."); return }   // yüklenirken Durdur'a basıldı
                    // koşunun ve denemenin süreleri ekran gelince başlar; Pomodoro'da bitiş saatleri ekrana yazılıdır
                    var p = first
                    if p.count != true, p.kind == .run || p.test {
                        let shift = Date().timeIntervalSince(p.start)
                        p.steps = p.steps.map { var s = $0; s.end = s.end.addingTimeInterval(shift); return s }
                        p.start = Date()
                    }
                    plan = p
                    ud.set(first.steps.first?.screen ?? 0, forKey: "coachSent"); ud.set(0, forKey: "coachStep")
                    backup(p)
                    Timers.notify(p.kind == .timers ? 25 : 0)
                    if vibrate, p.kind != .timers, (p.at ?? 0) == 0 { m.buzzWatch() }
                    CoachTracker.shared.tick()
                    done(true, p.count == true && p.test ? "Saatte bir dakika geriye sayar, sonra kadranın geri gelir." : p.test ? "Ekranlar saatte 15 saniyede bir değişecek, sonra kadranın geri gelir." : "Başladı.")
                }
            }
        }
    }

    /// Her saniye: aşama değiştiyse saate küçük paket, sonra titreşim
    static func tick() {
        guard active, !ud.bool(forKey: "coachLoading") else { return }
        guard let p = plan else { finish(); return }
        guard let i = p.index() else { finish(); return }
        let soft = HideTimer.running, m = Model.shared, v = soft ? HideTimer.values().map { $0.0 * 100 + $0.1 } ?? 0 : p.steps[i].screen
        if !soft { ud.set(v, forKey: "coachVal") }
        guard ud.integer(forKey: "coachStep") != i || ud.integer(forKey: "coachSent") != v else { return }
        guard !m.busy, !m.up.busy, Date().timeIntervalSince(lastTry) > 3, let id = m.deviceId, let wx = ud.data(forKey: "lastWx") else { return }
        lastTry = Date()
        m.busy = true
        m.up.keep(id: id)
        let sentAt = Date(), turn = ud.integer(forKey: "coachStep") != i, pack = soft ? WxStamp.outgoing([UInt8](wx), at: ud.object(forKey: "xAt") as? Date ?? Date()) : LiveText.patch([UInt8](wx), LiveText.onFace)
        m.up.upload(id: id, file: nil, faceId: 0, weather: pack) { ok, t in
            m.busy = false
            if !soft || turn || !ok { Model.keepLog(p.kind.name + ": " + p.steps[i].spoken + (ok ? "" : " gitmedi: " + t)) }
            if soft, ok { HideTimer.learn(Date().timeIntervalSince(sentAt)) }
            guard ok, active else { return }
            if buzzSoon { buzzSoon = false; m.buzzWatch() }
            if soft, !turn { ud.set(v, forKey: "coachSent"); return }
            ud.set(v, forKey: "coachSent"); ud.set(i, forKey: "coachStep")
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["kocluk-\(p.count == true ? (p.steps[i].key == nil ? -1 : (p.at ?? 0) + 1) : i)"])
            if let k = p.steps[i].key, !Timers.phone { Timers.cancel([k]) }
            if vibrate, p.count == true || p.kind == .timers ? p.steps[i].key != nil : true { m.buzzWatch() }
        }
    }
    private static var lastTry = Date.distantPast
    private static var buzzSoon = false

    /// Yedek: geçiş 25 saniye içinde saate gidemezse telefon bildirimi düşer
    private static func backup(_ p: Plan) {
        let c = UNUserNotificationCenter.current()
        guard !p.test, p.kind != .timers else { return }
        c.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            guard ok else { return }
            if let a = p.phases {
                for i in a.indices where i >= (p.at ?? 0) {
                    let left = a[i].end.addingTimeInterval(25).timeIntervalSinceNow
                    guard left > 1 else { continue }
                    let n = UNMutableNotificationContent(), more = i + 1 < a.count
                    n.title = more ? a[i + 1].title : "Tamam"; n.body = more ? a[i + 1].sub : "Pomodoro bitti"; n.sound = .default
                    c.add(UNNotificationRequest(identifier: "kocluk-\(i + 1)", content: n, trigger: UNTimeIntervalNotificationTrigger(timeInterval: left, repeats: false)))
                }
                return
            }
            for i in p.steps.indices.dropFirst() {
                let left = p.steps[i - 1].end.addingTimeInterval(25).timeIntervalSinceNow
                guard left > 1 else { continue }
                let n = UNMutableNotificationContent()
                n.title = p.screens[p.steps[i].screen].title; n.body = p.screens[p.steps[i].screen].sub; n.sound = .default
                c.add(UNNotificationRequest(identifier: "kocluk-\(i)", content: n, trigger: UNTimeIntervalNotificationTrigger(timeInterval: left, repeats: false)))
            }
        }
    }

    static func stop() {
        if ud.bool(forKey: "coachLoading") { ud.set(false, forKey: "coachOn"); return }   // yükleme bitince geri alınır
        guard active else { return }
        Model.keepLog((plan?.kind.name ?? "Ekran") + " durduruldu")
        release()
    }
    private static var lastNext = Date.distantPast
    /// Geri sayım bitti: sıradaki bölüm ya da sayaç varsa onun ekranı. true: bekleniyor
    private static func next(_ p: Plan) -> Bool {
        let now = Date(), wait = now.timeIntervalSince(lastNext) < 6
        if let a = p.phases {
            guard let i = a.firstIndex(where: { $0.end.timeIntervalSince(now) > 20 }), i > (p.at ?? 0) else {
                // kalan bölüm 20 saniyeden kısa: bitmesini bekle
                return a.contains { $0.end > now }
            }
            if wait { return true }
            lastNext = now
            begin({ phase(a, i) }) { ok, _ in if !ok { lastNext = Date().addingTimeInterval(9) } }
            return true
        }
        guard p.kind == .timers, !p.test, !Timers.running.isEmpty, now.timeIntervalSince(p.end) < 90 else { return false }
        if !wait { lastNext = now; Timers.sync() }
        return true
    }
    private static func finish() {
        if let p = plan, p.count == true, next(p) { return }
        if let p = plan, p.kind == .run, !p.test {
            let l = ud.integer(forKey: "runLevel")
            ud.set(doneCount(l) + 1, forKey: "runDone\(l)")
            ud.set(CoachTracker.shared.meters, forKey: "runLastMeters")
        }
        release()
    }
    /// Seçili kadranı geri yükle; telefon uzaktaysa yaklaşınca gider
    private static func release() {
        let c = UNUserNotificationCenter.current()
        c.removePendingNotificationRequests(withIdentifiers: (0..<14).map { "kocluk-\($0)" })
        plan = nil
        ud.set(false, forKey: "coachOn")
        if ud.bool(forKey: "coachSoft") {   // kadran yerinde duruyor: yalnız örtüsü kapanır
            ud.set(false, forKey: "coachSoft")
            HideTimer.close()
            DispatchQueue.main.asyncAfter(deadline: .now() + 160) { if !active { quit() } }
            if !Timers.running.isEmpty { Timers.notify(0) }
            return
        }
        ud.set(true, forKey: "faRestore"); ud.set(Date(), forKey: "faReleased")
        for k in [0.5, 63, 128, 200] { DispatchQueue.main.asyncAfter(deadline: .now() + k) { if FaceAlert.restoring, !active { Model.shared.autoSync() } } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 240) { if !active { quit() } }
        if !Timers.running.isEmpty { Timers.notify(0) }
    }
    /// Çalışan sayaç varsa saniyelik saat sürer, yoksa konum ve saat kapanır
    static func quit() {
        guard !active else { return }
        if Timers.running.isEmpty { CoachTracker.shared.stop() } else { CoachTracker.shared.start(.timers, route: false) }
    }
    /// Uygulama yeniden açıldı: yarım kalan yükleme sayılmaz, süren plan devam eder
    static func resume() {
        if !Timers.running.isEmpty { CoachTracker.shared.ensure() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) { TimerAlarm.resume() }
        guard active else { return }
        if ud.bool(forKey: "coachLoading") || plan == nil { ud.set(false, forKey: "coachLoading"); release(); return }
        CoachTracker.shared.start(plan?.kind ?? .pomodoro, route: ud.object(forKey: "runRoute") as? Bool ?? true)
    }
}

/// Saniyelik saat, arka planda çalışmayı sürdüren konum ve koşu mesafesi
final class CoachTracker: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = CoachTracker()
    private let lm = CLLocationManager()
    private var timer: DispatchSourceTimer?
    private var last: CLLocation?
    private var counting = false
    @Published var now = Date()
    @Published private(set) var meters: Double = 0

    func start(_ kind: Coach.Kind, route: Bool) {
        if timer == nil {
            let t = DispatchSource.makeTimerSource(queue: .main)
            t.schedule(deadline: .now() + 1, repeating: 1)
            t.setEventHandler { [weak self] in self?.tick() }
            t.resume(); timer = t
        }
        meters = 0; last = nil; counting = kind == .run && route
        lm.delegate = self
        if lm.authorizationStatus == .notDetermined { lm.requestWhenInUseAuthorization() }
        lm.desiredAccuracy = counting ? kCLLocationAccuracyBest : kCLLocationAccuracyKilometer
        lm.distanceFilter = kCLDistanceFilterNone
        lm.activityType = counting ? .fitness : .other
        lm.pausesLocationUpdatesAutomatically = false
        lm.allowsBackgroundLocationUpdates = true
        lm.startUpdatingLocation()
    }
    /// Sayaç başladı: saat zaten işliyorsa (koşu sürerken) dokunma
    func ensure() { if timer == nil { start(.timers, route: false) } }
    func tick() { now = Date(); Coach.tick(); Timers.tick() }
    func stop() {
        timer?.cancel(); timer = nil
        lm.stopUpdatingLocation(); counting = false
        now = Date()
    }
    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        guard counting, Coach.plan != nil else { return }
        for l in locs where l.horizontalAccuracy > 0 && l.horizontalAccuracy < 30 {
            RouteLog.add(l)
            guard let p = last else { last = l; continue }
            let d = l.distance(from: p), s = l.timestamp.timeIntervalSince(p.timestamp)
            // dururken oynayan konum ve sıçramalar sayılmaz (en çok 36 km/s)
            guard d >= 5, s > 0 else { continue }
            if d / s < 10 { meters += d }
            last = l
        }
    }
    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}
}
