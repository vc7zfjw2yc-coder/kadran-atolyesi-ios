import ActivityKit
import SwiftUI
import UIKit
import WidgetKit

/// Giriş ve çıkış saatine göre vardiya. Günlerin adı Vardiya Takvimi'nden (ya da döngüden) gelir, saatini kullanıcı bir kez yazar. Yönetici: Ali Kıyak
enum ShiftClock {
    private static var ud: UserDefaults { .standard }
    static let plain = "Hafta içi"
    /// Ad → [giriş, çıkış] (gece yarısından dakika). Saati yazılmamış ad (izin gibi) vardiya sayılmaz
    static var hours: [String: [Int]] {
        get { ud.dictionary(forKey: "shiftHours") as? [String: [Int]] ?? [:] }
        set { ud.set(newValue, forKey: "shiftHours"); Modes.sync(); StripAlert.tick() }
    }
    private static var cycle: [String] { (Model.shared.d.shiftCycle ?? "").split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } }
    /// Sayfada saati yazılacak adlar
    static var names: [String] {
        let a = Set(ShiftSync.days.values.filter { !$0.isEmpty })
        if !a.isEmpty { return a.sorted() }
        var o: [String] = []
        for n in cycle where !o.contains(n) { o.append(n) }
        return o.isEmpty ? [plain] : o
    }
    static func name(_ day: Date) -> String? {
        let g = ShiftSync.days
        if !g.isEmpty { return g[ShiftSync.dayKey(day)] }
        let c = cycle, cal = Calendar.current
        guard !c.isEmpty else { return cal.isDateInWeekend(day) ? nil : plain }
        let start = cal.startOfDay(for: Date(timeIntervalSince1970: Model.shared.d.shiftStart ?? Date().timeIntervalSince1970))
        let n = cal.dateComponents([.day], from: start, to: cal.startOfDay(for: day)).day ?? 0
        return c[((n % c.count) + c.count) % c.count]
    }
    static func span(_ day: Date, _ h: [String: [Int]]) -> ShiftSpan? {
        guard let n = name(day), let t = h[n], t.count == 2, t[0] != t[1] else { return nil }
        let cal = Calendar.current, d0 = cal.startOfDay(for: day)
        guard let a = cal.date(bySettingHour: t[0] / 60, minute: t[0] % 60, second: 0, of: d0),
              let d1 = t[1] > t[0] ? d0 : cal.date(byAdding: .day, value: 1, to: d0),
              let b = cal.date(bySettingHour: t[1] / 60 % 24, minute: t[1] % 60, second: 0, of: d1) else { return nil }
        return ShiftSpan(name: n, start: a, end: b)
    }
    /// Süren ve sonraki vardiyalar (dün başlayan gece vardiyası da sayılır)
    static func next(_ now: Date = Date()) -> [ShiftSpan] {
        let h = hours, cal = Calendar.current
        guard !h.isEmpty else { return [] }
        return (-1...8).compactMap { k in cal.date(byAdding: .day, value: k, to: now).flatMap { span($0, h) } }.filter { $0.end > now }.sorted { $0.start < $1.start }
    }
    static func active(_ now: Date = Date()) -> ShiftSpan? { next(now).first { $0.start <= now } }
    /// İş düğmesiyle kapatılan vardiya: o vardiya bitene kadar gösterilmez
    static var hidden: Bool {
        get { (ud.object(forKey: "shiftHide") as? Date ?? .distantPast) > Date() }
        set { ud.set(newValue ? active()?.end : nil, forKey: "shiftHide") }
    }
    /// Saatte gösterilecek dakika
    static func left(_ now: Date = Date()) -> Int? {
        guard !hidden, let s = active(now) else { return nil }
        return max(0, Int(ceil(s.end.timeIntervalSince(now) / 60)))
    }
    static var lock: Bool { get { ud.bool(forKey: "shiftLock") } set { ud.set(newValue, forKey: "shiftLock"); if newValue { card(open: true) } else { for a in Activity<ShiftCardAttributes>.activities { Task { await a.end(nil, dismissalPolicy: .immediate) } } } } }

    /// Kilit ekranı kartı. iOS kartı yalnız uygulama açıkken ya da widget düğmesine basılınca başlatır
    static func card(open: Bool) {
        let live = Activity<ShiftCardAttributes>.activities.filter { $0.activityState == .active || $0.activityState == .stale }
        guard let s = active(), !hidden, lock || open || !live.isEmpty else { for a in live { Task { await a.end(nil, dismissalPolicy: .immediate) } }; return }
        let c = ActivityContent(state: ShiftCardAttributes.ContentState(name: s.name, start: s.start, end: s.end), staleDate: s.end)
        if let a = live.first { if a.content.state.end != s.end { Task { await a.update(c) } } }
        else if open, ActivityAuthorizationInfo().areActivitiesEnabled {
            do { _ = try Activity.request(attributes: ShiftCardAttributes(), content: c) } catch { Model.keepLog("Vardiya kartı açılmadı: \(error.localizedDescription)") }
        }
    }
}

/// Uyku modu: parlaklık 20, istenirse bildirimler kapalı. Saati gelince ya da yeniden basınca eski hâline döner
enum SleepMode {
    private static var ud: UserDefaults { .standard }
    /// İstenen bitiş anı; nil: kapalı
    static var until: Date? { get { ud.object(forKey: "sleepUntil") as? Date } set { ud.set(newValue, forKey: "sleepUntil") } }
    static var wake: Int { get { ud.object(forKey: "sleepWake") as? Int ?? 480 } set { ud.set(newValue, forKey: "sleepWake") } }
    static var mute: Bool { get { ud.object(forKey: "sleepMute") as? Bool ?? true } set { ud.set(newValue, forKey: "sleepMute") } }
    static var on: Bool { (until ?? .distantPast) > Date() }
    /// Uykuda uygulamanın kendi mesajları da saate gitmez (bunlar bildirim izinlerine bakmadan gösteriliyor)
    static func silent(_ what: String) -> Bool {
        guard on, mute else { return false }
        Model.keepLog("Uyku açık: \(what) saate gönderilmedi")
        return true
    }
    /// Saate yazılmış hâl: eski parlaklık ve bildirimlerin kapatılıp kapatılmadığı
    private static var old: Int? { get { ud.object(forKey: "sleepOld") as? Int } set { ud.set(newValue, forKey: "sleepOld") } }
    private static var muted: Bool { get { ud.bool(forKey: "sleepMuted") } set { ud.set(newValue, forKey: "sleepMuted") } }
    /// Parlaklığı bu mod tutuyor: otomatik parlaklık ve pil tasarrufu bekler
    static var holds: Bool { on || old != nil || muted }
    private static var working = false, last = Date.distantPast

    static func end(_ now: Date = Date()) -> Date {
        Calendar.current.nextDate(after: now, matching: DateComponents(hour: wake / 60, minute: wake % 60), matchingPolicy: .nextTime) ?? now.addingTimeInterval(8 * 3600)
    }
    static func toggle() { until = on ? nil : end(); last = .distantPast; Model.keepLog(on ? "Uyku modu açıldı, \(TimerLook.hm(until!))'e kadar" : "Uyku modu kapatıldı"); tick() }
    /// Dakikalık kontrol: saat uzaktaysa yaklaşınca yapılır
    static func tick() {
        let m = Model.shared, go = on
        if !go, until != nil { until = nil; Modes.sync() }
        let light = go ? old == nil : old != nil, quiet = !go && muted   // saat, iPhone'dan gelen bildirimlerde izin listesine bakmıyor: uykuda liste yazılmaz, eskiden yazılmışsa geri açılır
        guard light || quiet, !working, m.deviceId != nil, !Coach.active, !WatchSport.active, Date().timeIntervalSince(last) > 50 else { return }
        last = Date(); working = true
        func bells() {
            guard quiet, let id = m.deviceId else { working = false; Modes.sync(); return }
            wait(12) { free in
                guard free else { working = false; return }
                // aramaların biti kapatılmaz; açarken uygulamadaki seçim neyse o yazılır
                m.up.notifyMask = go ? NotifyApps.clear(Array(1...31) + NotifyApps.list.map { NotifyApps.bit($0.id) }.filter { $0 > 0 }) : NotifyApps.off.isEmpty ? nil : NotifyApps.mask(off: NotifyApps.off)
                m.busy = true
                m.up.upload(id: id, file: nil, faceId: 0, notifyAll: true) { ok, t in
                    m.busy = false; m.up.notifyMask = nil; working = false
                    if ok { muted = go }
                    Model.keepLog("Uyku: saatteki bildirimler " + (ok ? go ? "kapatıldı" : "açıldı" : "değişmedi: " + t))
                    Modes.sync()
                }
            }
        }
        guard light else { bells(); return }
        var good = false, was: Int?
        let back = old
        WatchAlarms.talk({ t in
            if go {
                guard let l = t.ask(0x07, 0x70, [0])?.first else { return }
                was = Int(l); good = l <= 20 || t.ask(0x07, 0x71, [20]) != nil
            } else if let b = back { good = t.ask(0x07, 0x71, [UInt8(max(20, min(100, b)))]) != nil }
        }) { ok, why in
            if ok, good {
                if go { old = was ?? 60; LightUse.seen(20, app: true) }
                else { if let b = back { LightUse.seen(b, app: true) }; old = nil; ud.removeObject(forKey: "lightSent") }   // otomatik parlaklık açıksa günün saatine göre yeniden ayarlar
                Model.keepLog(go ? "Uyku: parlaklık %20 yapıldı" : "Uyku bitti: parlaklık geri yazıldı")
            } else { Model.keepLog("Uyku: parlaklık değişmedi: " + (ok ? "yanıt gelmedi" : why)) }
            bells()
        }
    }
    private static func wait(_ n: Int, _ f: @escaping (Bool) -> Void) {
        let m = Model.shared
        if !m.busy, !m.up.busy { f(true) } else if n > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { wait(n - 1, f) } } else { f(false) }
    }
}

/// Widget'ların uygulama yanı: dört kadran, modlar, vardiya
enum Modes {
    private static var ud: UserDefaults { .standard }
    private static var lastModes = "", lastShift = "", lastShelf = "", parking = false, note = "", noteAt = Date.distantPast
    private static let door = FaceDoor(), q = DispatchQueue(label: "kadran.raf", qos: .userInitiated)
    private static var sending = -1, drawing = false, port: UInt16 = 0

    static func setUp() {
        ModeHook.face = { go($0) }
        ModeHook.mode = { await press($0) }
        door.served = { v in DispatchQueue.main.async { ud.set(String(v), forKey: "rafGitti") } }   // kapı birazdan kendi kapanır: widget aynı anda iki kez okuyabilir
        for n in [UIApplication.didBecomeActiveNotification, UIApplication.willResignActiveNotification] { NotificationCenter.default.addObserver(forName: n, object: nil, queue: .main) { _ in
            sync()
            if UIApplication.shared.applicationState == .active { ShiftClock.card(open: ShiftClock.lock) }
        } }
        sync()
    }
    static func tick() { SleepMode.tick(); ShiftClock.card(open: false); sync() }

    // MARK: kadranlar
    /// Widget'taki dört kadran; seçilmediyse favoriler, o da azsa yeni kadranlar
    static var four: [Int] {
        get {
            var a = (ud.array(forKey: "rafKadran") as? [Int] ?? []).filter { Gallery.name($0) != nil }
            for t in (ud.array(forKey: "favs") as? [Int] ?? []) + [Model.shared.d.template] + GalleryGroup.newest.map(\.template) where a.count < 4 && !a.contains(t) && !FaceNumber.hidden(t) && Gallery.name(t) != nil { a.append(t) }
            return Array(a.prefix(4))
        }
        set { ud.set(newValue, forKey: "rafKadran"); sync() }
    }
    /// Kadranı seçip gönderir (Eve varış da kullanır)
    static func show(_ t: Int) { go(t) }
    private static func go(_ t: Int) {
        let m = Model.shared
        guard Gallery.name(t) != nil, m.deviceId != nil else { return }
        m.d.template = t; sending = t; sync()
        var bt = UIBackgroundTaskIdentifier.invalid
        bt = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(bt); bt = .invalid }
        func done() { sending = -1; sync(); if bt != .invalid { UIApplication.shared.endBackgroundTask(bt); bt = .invalid } }
        func watch(_ n: Int) {
            guard sending == t else { return }
            if n == 0 || (!m.busy && !m.up.busy) { done(); return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { watch(n - 1) }
        }
        func start(_ n: Int) {
            guard sending == t else { return }
            if m.busy || m.up.busy {
                // saat meşgul: bitmezse dakikalık kontrol yollar
                if n == 0 { ud.set(true, forKey: "facePending"); done() } else { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { start(n - 1) } }
                return
            }
            m.send(label: "Widget: " + (Gallery.name(t) ?? ""))
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { watch(110) }
        }
        start(20)
    }
    /// Resimler değiştiyse çizilir, widget okuyana kadar kapı açık durur
    private static func shelf() {
        let m = Model.shared, ids = four, d = m.d
        let enc = JSONEncoder(); enc.outputFormatting = .sortedKeys
        let looks = ids.map { d.looks?[String($0)] }, key = "\(ids)" + ((try? enc.encode(looks)).flatMap { String(data: $0, encoding: .utf8) } ?? "")
        let sameKey = ud.string(forKey: "rafAnahtar") == key
        var v = UInt32(ud.string(forKey: "rafSurum") ?? "") ?? 0
        if !sameKey || v == 0 { v = UInt32.random(in: 1...UInt32.max); ud.set(String(v), forKey: "rafSurum"); ud.set(key, forKey: "rafAnahtar") }
        func write() {
            var s = FaceShelf()
            s.version = v; s.port = port; s.now = ud.object(forKey: "faceTpl") as? Int ?? -1; s.sending = sending
            s.faces = ids.map { ($0, Gallery.name($0) ?? "") }
            guard s.packed != lastShelf else { return }
            lastShelf = s.packed
            TimerLink.shelf.write(s.packed)
            WidgetCenter.shared.reloadTimelines(ofKind: "Kadranlarim")
        }
        guard ud.string(forKey: "rafGitti") != String(v) else { write(); return }
        guard !drawing, port == 0 else { write(); return }
        // widget eklenmemişse boşuna çizilmesin
        drawing = true
        WidgetCenter.shared.getCurrentConfigurations { r in
            guard let l = try? r.get(), l.contains(where: { $0.kind == "Kadranlarim" }) else { DispatchQueue.main.async { drawing = false; write() }; return }
            let photo = m.photo
            q.async {
                let pics: [Data] = ids.map { t in autoreleasepool {
                    var x = d; x.template = t
                    let im = Renderer.compose(Renderer.layout(x, photo: photo)).scaled(205, 251)
                    return UIImage(cgImage: im.cgImage).jpegData(compressionQuality: 0.85) ?? Data()
                } }
                door.open(v, pics) { p in DispatchQueue.main.async {
                    drawing = false; port = p; write()
                    // okunmazsa kapı kapanır, uygulama yeniden açılınca bir daha denenir
                    DispatchQueue.main.asyncAfter(deadline: .now() + 45) { if port == p { door.close(); port = 0 } }
                } }
            }
        }
    }

    // MARK: modlar
    static var state: ModeState {
        var s = ModeState()
        s.parked = Car.at; s.sleep = SleepMode.on ? SleepMode.until : nil
        s.work = ShiftClock.active() != nil && !ShiftClock.hidden && (StripAlert.enabled.contains(.vardiya) || !Activity<ShiftCardAttributes>.activities.filter { $0.activityState == .active }.isEmpty)
        s.busy = parking ? "car" : ""
        if Date().timeIntervalSince(noteAt) < 60 { s.note = note }
        return s
    }
    static func say(_ t: String) { note = t; noteAt = Date() }
    @MainActor static func press(_ k: String) async {
        switch k {
        case "car":
            guard !parking else { return }
            parking = true; sync()
            let ok = await Car.park(quiet: true)
            parking = false
            if ok { WayCard.named(UserDefaults.standard.double(forKey: "carLat"), UserDefaults.standard.double(forKey: "carLon")) }
        case "work":
            if let s = ShiftClock.active() {
                if state.work { ShiftClock.hidden = true; ShiftClock.card(open: false) }
                else { ShiftClock.hidden = false; ShiftClock.card(open: true); Model.keepLog("İş modu: \(s.name), bitiş \(TimerLook.hm(s.end))") }
                StripAlert.tick()
            } else { say(ShiftClock.hours.isEmpty ? "Saatini yaz" : "Vardiya yok") }
        case "sleep": SleepMode.toggle()
        default: break
        }
        sync()
        try? await Task.sleep(nanoseconds: 600_000_000)
    }
    static func sync() {
        guard Thread.isMainThread else { DispatchQueue.main.async { sync() }; return }
        let s = state.packed, l = ShiftSpan.pack(ShiftClock.next())
        if s != lastModes { lastModes = s; TimerLink.modes.write(s); WidgetCenter.shared.reloadTimelines(ofKind: "Modlar") }
        if l != lastShift { lastShift = l; TimerLink.shift.write(l); WidgetCenter.shared.reloadTimelines(ofKind: "Vardiya") }
        shelf()
    }
}
