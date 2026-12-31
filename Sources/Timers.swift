import SwiftUI
import UserNotifications

/// Sayaçlarım: adı, süresi, simgesi ve rengi kullanıcıya ait sayaçlar. Her biri ayrı başlar, ayrı biter.
/// Saatteki ekran Coach'un geçici kadranıdır; Pomodoro ya da koşu saatteyse sayaçlar yine sürer, bitince saat titrer. Yönetici: Ali Kıyak
struct MyTimer: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var name = "", minutes = 10, icon = 0, color = 0
    var end: Date?
}

enum Timers {
    static let icons = ["cup.and.saucer.fill", "flame.fill", "washer.fill", "mug.fill", "oval.portrait.fill", "car.fill", "pills.fill", "book.fill", "bell.fill", "figure.walk", "leaf.fill", "gamecontroller.fill"]
    /// Saatte siyah üstünde okunan açık tonlar
    static let bright: [UIColor] = [Draw.rgb(255, 176, 77), Draw.rgb(255, 122, 92), Draw.rgb(110, 175, 255), Draw.rgb(79, 211, 155), Draw.rgb(160, 140, 255), Draw.rgb(255, 135, 185)]
    static let solid: [Color] = [Color(red: 0.88, green: 0.54, blue: 0.12), Color(red: 0.85, green: 0.28, blue: 0.18), Color(red: 0.18, green: 0.5, blue: 0.88), Color(red: 0.14, green: 0.63, blue: 0.42), ContentView.violet, Color(red: 0.85, green: 0.31, blue: 0.54)]
    static let most = 4

    private static var ud: UserDefaults { .standard }
    static var list: [MyTimer] {
        get {
            if let d = ud.data(forKey: "timList"), let a = try? JSONDecoder().decode([MyTimer].self, from: d) { return a }
            return [MyTimer(id: "cay", name: "Çay", minutes: 15, icon: 0, color: 0), MyTimer(id: "firin", name: "Fırın", minutes: 40, icon: 1, color: 1),
                    MyTimer(id: "camasir", name: "Çamaşır", minutes: 90, icon: 2, color: 2), MyTimer(id: "mola", name: "Mola", minutes: 30, icon: 3, color: 3)]
        }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "timList"); TimerCard.changed() }
    }
    static var running: [MyTimer] { list.filter { $0.end != nil }.sorted { $0.end! < $1.end! } }
    /// Bitince telefon da uzun çalsın (24 saniyelik bildirim sesi)
    static var phone: Bool { ud.object(forKey: "timPhone") as? Bool ?? true }
    static var alarm: UNNotificationSound { UNNotificationSound(named: UNNotificationSoundName("sayac-alarm.wav")) }
    private static var dirty: Bool { get { ud.bool(forKey: "timDirty") } set { ud.set(newValue, forKey: "timDirty") } }
    /// Sayfada görünen son bilgi
    static var note: String { get { ud.string(forKey: "timNote") ?? "" } set { ud.set(newValue, forKey: "timNote") } }
    /// Saatteki ekran bizim mi
    static var onWatch: Bool { Coach.active && Coach.plan?.kind == .timers }

    static func save(_ t: MyTimer) {
        var a = list
        if let i = a.firstIndex(where: { $0.id == t.id }) { a[i] = t } else { a.append(t) }
        list = a
    }
    static func delete(_ id: String) { cancel([id]); list = list.filter { $0.id != id } }

    static func start(_ id: String) {
        var a = list
        guard let i = a.firstIndex(where: { $0.id == id }), a[i].end == nil else { return }
        guard running.count < most else { note = "Aynı anda en fazla \(most) sayaç çalışır. Birini durdurup yeniden dene."; return }
        a[i].end = Date().addingTimeInterval(Double(a[i].minutes) * 60)
        // saniyeli ekran tam dakikada ya da 10 saniyenin katında biter
        if Coach.countTimers, a[i].minutes < CountFace.longest { a[i].end = Coach.goal(a[i].end!) }
        list = a
        note = "\(a[i].name) başladı."
        Model.keepLog("Sayaç başladı: \(a[i].name), \(a[i].minutes) dk")
        CoachTracker.shared.ensure()
        sync()
    }
    static func stop(_ id: String) {
        var a = list
        guard let i = a.firstIndex(where: { $0.id == id }), a[i].end != nil else { return }
        a[i].end = nil; list = a
        cancel([id])
        note = "\(a[i].name) durduruldu."
        Model.keepLog("Sayaç durduruldu: \(a[i].name)")
        sync()
    }

    /// Saatteki ekranı çalışan sayaçlara uydur. Saat meşgulse birazdan yeniden denenir; sayaçlar bunu beklemez
    static func sync() {
        dirty = false
        HideTimer.align()
        // alarm, ekran yüklendikten sonra yazılır: önce ekran sıraya girsin
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { TimerAlarm.apply() }
        let r = running
        if ud.bool(forKey: "coachLoading") { dirty = true; notify(0); return }
        if Coach.active, !onWatch {
            notify(0)
            if !r.isEmpty { note = "Saatte Pomodoro ya da koşu ekranı duruyor. Sayaç yine çalışıyor; bitince saat titrer, telefona bildirim gelir." }
            return
        }
        guard !r.isEmpty else { if onWatch { Coach.stop() }; return }
        notify(0)
        let m = Model.shared
        if m.busy || m.up.busy || FaceAlert.active && !FaceAlert.live || FaceAlert.restoring {
            dirty = true; lastTry = Date()
            note = "Sayaç çalışıyor. Saat şu an meşgul, ekranı birazdan gidecek."
            return
        }
        // görünen geri sayım yine en erken biten sayaçsa yeniden yükleme
        if onWatch, let p = Coach.plan, p.count == true, !p.test, let n = Coach.countTimers ? Coach.countdown(r) : nil, n.goal == p.goal, n.steps.last?.key == p.steps.last?.key { note = "Saatte görünüyor."; return }
        if !HideTimer.on { note = "Sayaç çalışıyor, ekranı saate yükleniyor. Telefon saate yakın dursun." }
        Coach.begin({ (Coach.countTimers ? Coach.countdown(running) : nil) ?? Coach.timers(running) }) { ok, t in
            note = ok ? "Saatte görünüyor." : dirty ? "" : t + " Sayaç yine çalışıyor, bitince telefona bildirim gelir."
            CoachTracker.shared.ensure()
        }
    }
    private static var lastTry = Date.distantPast

    /// Her saniye (CoachTracker)
    static func tick() {
        let now = Date(), m = Model.shared
        if dirty, !ud.bool(forKey: "coachLoading"), now.timeIntervalSince(lastTry) > 5 { lastTry = now; sync() }
        let over = running.filter { $0.end! <= now }
        guard !over.isEmpty else { return }
        var a = list
        for t in over {
            let shown = onWatch && Coach.plan?.steps.contains(where: { $0.key == t.id && $0.end > t.end! }) == true
            if !shown, now.timeIntervalSince(t.end!) < 90 {
                if m.busy || m.up.busy { continue }   // saat boşalınca titretilir
                if Coach.vibrate { m.buzzWatch() }
                Model.keepLog("Sayaç bitti: \(t.name)")
            }
            if let i = a.firstIndex(where: { $0.id == t.id }) { a[i].end = nil }
        }
        list = a
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { TimerAlarm.apply() }
        if running.isEmpty { note = "" }
        if running.isEmpty, !Coach.active { DispatchQueue.main.asyncAfter(deadline: .now() + 20) { Coach.quit() } }
    }

    /// Telefon bildirimi: sayaç saatte görünüyorsa yalnız saate gidemezse düşsün diye 25 saniye sonraya kurulur
    static func notify(_ wait: Double) {
        let late = phone ? 0 : wait
        let c = UNUserNotificationCenter.current(), r = running
        cancel(list.map { $0.id })
        guard !r.isEmpty else { return }
        c.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            guard ok else { return }
            for t in r {
                let left = t.end!.addingTimeInterval(late).timeIntervalSinceNow
                guard left > 1 else { continue }
                let n = UNMutableNotificationContent()
                n.title = "\(t.name) bitti"; n.body = "\(t.minutes) dakika doldu."; n.sound = phone ? alarm : .default
                c.add(UNNotificationRequest(identifier: "sayac-" + t.id, content: n, trigger: UNTimeIntervalNotificationTrigger(timeInterval: left, repeats: false)))
            }
        }
    }
    static func cancel(_ ids: [String]) { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids.map { "sayac-" + $0 }) }
}

/// Saatte Telefonu bul'a basılınca: telefonu çaldırır ya da seçilen sayacı başlatır (yeniden basınca durdurur)
enum WatchFind {
    static let ring = "cal", off = "yok", workout = "egzersiz", car = "araba"
    private static var ud: UserDefaults { .standard }
    static var action: String { ud.string(forKey: "findAct") ?? ring }
    private static var last = Date.distantPast, held = Date.distantPast
    private static let note = "telefonu-bul"

    static func got(_ on: Bool) {
        guard !WatchSignals.shared.on else { return }
        let c = UNUserNotificationCenter.current()
        guard on else { held = .distantPast; c.removePendingNotificationRequests(withIdentifiers: [note]); c.removeDeliveredNotifications(withIdentifiers: [note]); return }
        // saat, Telefonu bul ekranı açık durdukça aynı sinyali yineleyebilir: kapanmadan gelen yeni basış sayılmaz
        let again = Date().timeIntervalSince(held) < 60
        held = Date()
        guard !again, Date().timeIntervalSince(last) > 2 else { return }
        last = Date()
        run(action)
    }
    /// Saatte Müzik açılınca (28.12.2026'da ölçüldü: 6f d0 70 01 00 00 8f). Hızlı menüye konabildiği için tek dokunuşluk tuş olur; başta kapalı
    static var music: String { ud.string(forKey: "musicAct") ?? off }
    private static var lastMusic = Date.distantPast, rang = Date.distantPast
    static func musicOpened() {
        guard !WatchSignals.shared.on, !WatchSport.active, !WatchSport.pending, music != off, Date().timeIntervalSince(lastMusic) > 4 else { return }
        lastMusic = Date()
        press(music)
    }
    /// Saatin Kamera uygulaması (28.12.2026'da ölçüldü: 6f d1 71 01 00 01 8f, bir denemede dört kez). Başta kapalı.
    /// Açma, çekim ve kapama ayrı ayrı sinyal gönderebilir: aralarında 15 saniyeden az olanlar tek basış sayılır
    static var camera: String { ud.string(forKey: "cameraAct") ?? off }
    private static var lastCamera = Date.distantPast
    static func cameraUsed(now: Date = Date()) {
        guard !WatchSignals.shared.on, !WatchSport.active, !WatchSport.pending, camera != off, Model.shared.up.onEvent == nil else { return }
        let fresh = now.timeIntervalSince(lastCamera) > 15
        lastCamera = now
        if fresh { press(camera) }
    }
    /// Telefon çalarken yeniden basınca susar
    private static func press(_ a: String) {
        if a == ring, Date().timeIntervalSince(rang) < 60 {
            rang = .distantPast
            got(false)
            return
        }
        if a == ring { rang = Date() }
        run(a)
    }
    private static func run(_ a: String) {
        let c = UNUserNotificationCenter.current()
        guard a != off else { return }
        if a == workout { WorkoutTracker.shared.toggle(); return }
        if a == car {
            // Telefonu bul ekranı kapanınca ok görünür
            if WayFinder.shared.target != nil { WayFinder.shared.stop() }
            else if let p = WayFinder.car { WayFinder.shared.start(p) }
            else { Model.keepLog("Araba oku: arabanın yeri kayıtlı değil"); Model.shared.sendNotice("Araba oku", "Arabanın yeri kayıtlı değil.", quiet: true) }
            return
        }
        if let t = Timers.list.first(where: { $0.id == a }) {
            if t.end == nil { Timers.start(t.id) } else { Timers.stop(t.id) }
            return
        }
        Model.keepLog("Saatten telefon arandı")
        c.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            guard ok else { return }
            let n = UNMutableNotificationContent()
            n.title = "Telefonun burada"; n.body = "Saatten arandı."; n.sound = Timers.alarm
            c.add(UNNotificationRequest(identifier: note, content: n, trigger: nil))
        }
    }
}

extension Coach {
    /// Saatteki liste satırı
    struct Row: Codable, Equatable { var name: String; var icon: Int; var color: Int; var time: String; var over: Bool }

    /// Sırayla: liste, "Çay bitti", liste, "Fırın bitti"… En çok 4 sayaç: 8 ekran
    static func timers(_ all: [MyTimer], now: Date = Date()) -> Plan {
        let r = Array(all.filter { $0.end != nil }.sorted { $0.end! < $1.end! }.prefix(Timers.most))
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        var screens: [Screen] = [], steps: [Step] = [], t = now
        for (i, x) in r.enumerated() {
            let rows = r.enumerated().map { Row(name: $0.element.name, icon: $0.element.icon, color: $0.element.color, time: f.string(from: $0.element.end!), over: $0.offset < i) }
            screens.append(Screen(look: .work, title: "Sayaçlar", sub: "", part: 0, rows: rows))
            if x.end! > t { steps.append(Step(screen: screens.count - 1, end: x.end!, spoken: "Liste")) }
            screens.append(Screen(look: .done, title: x.name + " bitti", sub: "", part: 1, rows: [rows[i]]))
            // aynı anda bitenler de en az 20'şer saniye görünür
            let from = max(t, x.end!), next = i + 1 < r.count ? r[i + 1].end! : .distantFuture
            t = max(from.addingTimeInterval(20), min(x.end!.addingTimeInterval(60), next))
            steps.append(Step(screen: screens.count - 1, end: t, spoken: x.name + " bitti", key: x.id))
        }
        return Plan(kind: .timers, test: false, screens: screens, steps: steps, start: now)
    }

    static let midTop = 98, midH = 284, midW = 350, strips = 4
    /// Saatteki orta bölüm; dört şerit hâlinde yüklenir. oy: şeridin üst kenarı
    static func middle(_ b: Bitmap, _ s: Screen, _ oy: CGFloat) {
        let W = CGFloat(midW), rows = s.rows ?? []
        func font(_ z: CGFloat, _ w: UIFont.Weight) -> UIFont { UIFont.systemFont(ofSize: z, weight: w) }
        if s.look == .done, let r = rows.first {
            let col = Timers.bright[r.color % Timers.bright.count], c = b.ctx
            c.setLineWidth(14); c.setStrokeColor(col.cgColor); c.strokeEllipse(in: CGRect(x: W / 2 - 68, y: 86 - 68 - oy, width: 136, height: 136))
            Gallery.symAny(b, [Timers.icons[r.icon % Timers.icons.count], "timer"], 58, .white, cx: W / 2, cy: 86 - oy)
            var z: CGFloat = 58
            while z > 26, Renderer.advance(font(z, .semibold), s.title) > W - 10 { z -= 1 }
            Draw.text(b, s.title, font(z, .semibold), W / 2, 236 - oy, col)
            return
        }
        let step: CGFloat = 68, top = (CGFloat(midH) - step * CGFloat(rows.count)) / 2
        for (i, r) in rows.enumerated() {
            let cy = top + step * (CGFloat(i) + 0.5) - oy, col = r.over ? Draw.rgb(166, 166, 173) : Timers.bright[r.color % Timers.bright.count]
            Gallery.symAny(b, r.over ? ["checkmark"] : [Timers.icons[r.icon % Timers.icons.count], "timer"], 32, col, cx: 26, cy: cy)
            let tf = font(38, .semibold), time = r.over ? "bitti" : r.time, tw = Renderer.advance(tf, time)
            Renderer.drawText(b, time, tf, W - 6 - tw, cy + 13.5, col)
            var z: CGFloat = 37
            let room = W - 6 - tw - 14 - 58
            while z > 20, Renderer.advance(font(z, .medium), r.name) > room { z -= 1 }
            Renderer.drawText(b, r.name, font(z, .medium), 58, cy + z * 0.355, col)
        }
    }
}
