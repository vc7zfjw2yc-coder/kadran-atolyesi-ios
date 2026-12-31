import AppIntents
import CoreMotion
import UIKit

// Telefonu unutma uyarısı ve eşten gelen not. Yönetici: Ali Kıyak

/// Telefon geride kalınca bağlantı kopar ve saate hiçbir şey gönderilemez. O yüzden sinyal zayıflarken, kopmadan önce saate mesaj gider
final class PhoneLeft {
    static let shared = PhoneLeft()
    private static var ud: UserDefaults { .standard }
    static var on: Bool { get { ud.bool(forKey: "telUnut") } set { ud.set(newValue, forKey: "telUnut"); if !newValue, LeftAlarm.set { LeftAlarm.off() }; shared.watch() } }
    /// 0 erken, 1 normal, 2 geç
    static var level: Int { get { ud.object(forKey: "telUnutSev") as? Int ?? 1 } set { ud.set(newValue, forKey: "telUnutSev"); shared.rule = Rule() } }
    /// Uyarı biçimi. true: saatte "Saatimi bul" ekranı açılır, Dur'a basana dek kalır; false: bildirim (Ali'nin seçimi, 31.12.2026)
    static var find: Bool { get { ud.object(forKey: "telUnutBul") as? Bool ?? true } set { ud.set(newValue, forKey: "telUnutBul") } }
    static var notHome: Bool { get { ud.bool(forKey: "telUnutEv") } set { ud.set(newValue, forKey: "telUnutEv") } }
    static var last: Date? { get { ud.object(forKey: "telUnutSon") as? Date } set { ud.set(newValue, forKey: "telUnutSon") } }
    /// Bağlantı kopunca kadrandaki bağlantı simgesi gri yerine kırmızı
    static var red: Bool { get { ud.bool(forKey: "kopukKirmizi") } set { ud.set(newValue, forKey: "kopukKirmizi"); ud.set(true, forKey: "facePending"); Model.shared.render() } }
    static let limits = [-82, -88, -93]
    static func word(_ v: Int) -> String { v >= -70 ? "Güçlü" : v >= -82 ? "Orta" : "Zayıf" }

    /// Karar: arka arkaya iki zayıf ölçüm bir uyarı. Sinyal yeniden düzelmeden ikinci uyarı yok
    struct Rule {
        var weak = 0, good = 0, armed = true
        /// true: şimdi uyar (telefon hareketsizse)
        mutating func feed(_ v: Int, limit: Int) -> Bool {
            if v <= limit { weak += 1; good = 0 } else { weak = 0; if v >= limit + 8 { good += 1 } }
            if !armed, good >= 3 { armed = true }
            return armed && weak >= 2
        }
        mutating func done() { armed = false; weak = 0; good = 0 }
    }
    private var rule = Rule(), timer: DispatchSourceTimer?, wait = 0, checking = false
    private let motion = CMMotionManager()

    /// 3 saniyede bir bakar; sinyal güçlüyken her ikinci turu atlar
    func watch() {
        guard Self.on else { timer?.cancel(); timer = nil; return }
        guard timer == nil else { return }
        rule = Rule()
        let t = DispatchSource.makeTimerSource(queue: .main)
        t.schedule(deadline: .now() + 3, repeating: 3, leeway: .milliseconds(500))
        t.setEventHandler { [weak self] in self?.look() }
        t.resume(); timer = t
    }
    private func look() {
        let m = Model.shared
        if wait > 0 { wait -= 1; return }
        guard !checking, !m.busy, !m.up.busy, m.deviceId != nil else { return }
        m.up.rssi { [weak self] v in
            guard let self = self, let v = v, v < 0, v > -127 else { return }   // 127: ölçülemedi
            let limit = Self.limits[min(2, max(0, Self.level))]
            LeftAlarm.beat(v, limit)
            if v >= -68, !LeftAlarm.set { self.wait = 1 }
            guard self.rule.feed(v, limit: limit) else { return }
            guard Date().timeIntervalSince(Self.last ?? .distantPast) > 180, !(Self.notHome && Self.atHome) else { return }
            self.checking = true
            self.carried { moving in
                self.checking = false
                guard Self.on, !moving else { self.rule.weak = 0; return }
                self.rule.done()
                Self.ring(v)
            }
        }
    }
    static var atHome: Bool {
        guard let h = HomeWay.home, let l = KeepAwake.lastLoc, Date().timeIntervalSince(l.timestamp) < 900 else { return false }
        return l.distance(from: h.loc) < 120 + min(150, max(0, l.horizontalAccuracy))
    }
    /// Telefon kıpırdıyorsa üstündedir (cepte sinyal bedenden dolayı zayıflar)
    private func carried(_ done: @escaping (Bool) -> Void) {
        guard motion.isAccelerometerAvailable else { done(false); return }
        var a: [Double] = []
        motion.accelerometerUpdateInterval = 0.05
        motion.startAccelerometerUpdates(to: .main) { d, _ in if let g = d?.acceleration { a.append((g.x * g.x + g.y * g.y + g.z * g.z).squareRoot()) } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { self.motion.stopAccelerometerUpdates(); done(Self.moving(a)) }
    }
    static func moving(_ a: [Double]) -> Bool {
        guard a.count > 5 else { return false }
        let m = a.reduce(0, +) / Double(a.count)
        return (a.map { ($0 - m) * ($0 - m) }.reduce(0, +) / Double(a.count)).squareRoot() > 0.03
    }
    static func ring(_ v: Int?) {
        if SleepMode.silent("Telefon uzakta uyarısı") { return }
        let m = Model.shared, t = "Telefonun uzakta", b = "Yanında mı? Unutma."
        if v != nil { last = Date() }
        Model.keepLog("Telefon uzakta uyarısı" + (v.map { " (\($0) dBm)" } ?? " denemesi"))
        if v != nil { LeftAlarm.arm() }
        // zayıf sinyalde beklemeden tek paket; hat hazır değilse olağan yol
        if find { m.up.quick(0x1a, 0x71, [0x22]) { ok in if !ok { m.buzzWatch(log: true) } }; return }
        m.up.quick(0x79, 0x71, Uploader.noticeBytes(0x0e, t, b)) { ok in if !ok { m.sendNotice(t, b, quiet: true) } }
    }
}

/// Bağlantı kopunca saatin kendi alarmı çalar. Uyarıyla birlikte bir sonraki dakikaya kurulur; bağlantı sürdükçe dakikası gelmeden ileri atılır,
/// telefon yaklaşınca kapatılır. Böylece yalnız gerçekten kopunca çalar
enum LeftAlarm {
    private static var ud: UserDefaults { .standard }
    static let name = "Telefonunu al"
    static var on: Bool { get { ud.bool(forKey: "telUnutAlarm") } set { ud.set(newValue, forKey: "telUnutAlarm"); if newValue { ready() } else if set { off() } } }
    /// Saatte bize ayrılan alarmın numarası; 0: henüz yok
    static var slot: Int { get { ud.integer(forKey: "telUnutYer") } set { ud.set(newValue, forKey: "telUnutYer") } }
    /// Saatte kurulu duruyor
    private(set) static var set: Bool { get { ud.bool(forKey: "telUnutKurulu") } set { ud.set(newValue, forKey: "telUnutKurulu") } }
    private static var at: Date { get { ud.object(forKey: "telUnutAn") as? Date ?? .distantPast } set { ud.set(newValue, forKey: "telUnutAn") } }
    private static var good = 0, working = false, tried = Date.distantPast

    /// En az 15 saniye sonraki ilk tam dakika
    static func next(_ now: Date) -> Date { Date(timeIntervalSinceReferenceDate: ceil((now.timeIntervalSinceReferenceDate + 15) / 60) * 60) }
    static func alarm(_ d: Date, on: Bool) -> WatchAlarm {
        var a = WatchAlarm(); a.number = slot; a.name = name; a.on = on
        let c = Calendar.current.dateComponents([.hour, .minute], from: d); a.hour = c.hour ?? 0; a.minute = c.minute ?? 0
        return a
    }
    /// Yer bir kez ayrılır (kapalı alarm); silindiyse yeniden. Günde bir bakılır
    static func ready(_ done: ((Bool) -> Void)? = nil) {
        guard on, !working, Date().timeIntervalSince(tried) > 20 else { done?(slot > 0); return }
        working = true; tried = Date()
        var got = 0
        WatchAlarms.talk({ t in
            guard let l = WatchAlarms.list(t) else { return }
            if let old = l.first(where: { $0.name == name }) { got = old.number; if old.on { var b = old; b.on = false; _ = WatchAlarms.write(t, b) } }
            else { var a = alarm(Date(), on: false); a.number = 0; got = WatchAlarms.add(t, a)?.number ?? 0 }
        }) { ok, _ in
            working = false
            if ok, got > 0 { slot = got; set = false; ud.set(Date(), forKey: "telUnutBakis") } else { Model.keepLog("Telefon alarmı için saatte yer ayrılamadı") }
            done?(ok && got > 0)
        }
    }
    private static func write(_ a: WatchAlarm, _ done: @escaping (Bool) -> Void) { Model.shared.up.quick(0x9c, 0x71, a.packet(new: false), done) }
    static func arm(_ now: Date = Date()) {
        guard on, slot > 0 else { return }
        let d = next(now); good = 0
        write(alarm(d, on: true)) { if $0 { set = true; at = d } }
    }
    static func off() { guard slot > 0 else { set = false; return }; write(alarm(at, on: false)) { if $0 { set = false; good = 0 } } }
    enum Step { case none, push, off }
    /// Bağlantı varken her ölçümde: yakınsa kapat, hâlâ zayıfsa dakikası gelmeden ileri at
    static func step(_ v: Int, _ limit: Int, good: Int, left: TimeInterval) -> Step { v >= limit + 6 && good >= 2 ? .off : left < 9 ? .push : .none }
    static func beat(_ v: Int, _ limit: Int) {
        guard set else {
            if on, v >= -75, Date().timeIntervalSince(ud.object(forKey: "telUnutBakis") as? Date ?? .distantPast) > 86400 { if Date().timeIntervalSince(tried) > 600 { ready() } }
            return
        }
        good = v >= limit + 6 ? good + 1 : 0
        switch step(v, limit, good: good, left: at.timeIntervalSinceNow) {
        case .off: off()
        case .push: if on { arm() } else { off() }
        case .none: break
        }
    }
}

/// Eşin SMS'i: Kestirmeler mesaj otomasyonu "Eşimden not" eylemine verir, "not" ile başlayan saate yazılır
enum PartnerNote {
    private static var ud: UserDefaults { .standard }
    static var name: String { get { let s = (ud.string(forKey: "esAd") ?? "").trimmingCharacters(in: .whitespaces); return s.isEmpty ? "Eşim" : s } set { ud.set(newValue, forKey: "esAd") } }
    static var bell: Bool { get { ud.object(forKey: "esZil") as? Bool ?? true } set { ud.set(newValue, forKey: "esZil") } }
    /// Son gelen: ne oldu
    static var last: String { get { ud.string(forKey: "esSon") ?? "" } set { ud.set(newValue, forKey: "esSon") } }

    /// "Not: ekmek al" → "ekmek al". Not ile başlamayan mesaj nil
    static func text(_ raw: String) -> String? {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard s.prefix(3).lowercased(with: Locale(identifier: "en_US")) == "not" else { return nil }
        let rest = s.dropFirst(3)
        if let c = rest.first, c.isLetter || c.isNumber || c == "'" || c == "’" { return nil }   // "notlar", "not'u"
        let t = rest.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(.init(charactersIn: ":;,.-–—")))
        return t.isEmpty ? nil : t
    }
    /// Yazılan notu döner
    @discardableResult static func take(_ raw: String, now: Date = Date()) -> String? {
        let at = DayBell.text(now, "d MMM HH:mm")
        guard let t = text(raw) else { last = "\(at) · Mesaj geldi ama \"not\" ile başlamıyordu, yazılmadı."; return nil }
        // aynı mesaj iki kez tetiklenirse
        if let n = QuickNotes.list.first, n.from != nil, now.timeIntervalSince(n.at) < 30, n.text == QuickNotes.clean(t) { return nil }
        guard QuickNotes.add(t, from: name) else { return nil }
        last = "\(at) · \(QuickNotes.clean(t))"
        Model.keepLog("\(name) not gönderdi")
        return QuickNotes.clean(t)
    }
    static func ring(_ t: String, _ done: @escaping (Bool) -> Void) {
        let m = Model.shared
        guard bell, let id = m.deviceId, !SleepMode.silent("\(name) notu") else { done(false); return }
        func go(_ left: Int) {
            if m.busy || m.up.busy, left > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { go(left - 1) }; return }
            m.up.keep(id: id)
            m.up.upload(id: id, file: nil, faceId: 0, notice: (name, t)) { ok, _ in done(ok) }
        }
        go(12)
    }
}
struct PartnerNoteIntent: AppIntent {
    static var title: LocalizedStringResource = "Eşimden not"
    static var description = IntentDescription("Gelen mesaj \"not\" ile başlıyorsa Hızlı not kadranına yazar ve saati titretir. Mesaj otomasyonunda kullan.")
    static var openAppWhenRun = false
    @Parameter(title: "Mesaj", requestValueDialog: "Hangi mesaj?") var text: String
    @MainActor func perform() async throws -> some IntentResult {
        if let t = PartnerNote.take(text) {
            _ = await withCheckedContinuation { (c: CheckedContinuation<Bool, Never>) in PartnerNote.ring(t) { c.resume(returning: $0) } }
        }
        return .result()
    }
}
