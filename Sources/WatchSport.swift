import Foundation

/// Saatteki egzersizi telefondan açar, saniyeyi gönderir, nabız ve kaloriyi alır, bitirir.
/// KIE OS kaydından (27.12.2026 22:56): 6e 71 başlat/bitir/güncelle, saatten e4 71 canlı veri. Yönetici: Ali Kıyak
enum WatchSport {
    private static var ud: UserDefaults { .standard }
    static var wanted: Bool { ud.object(forKey: "egzWatch") as? Bool ?? true }
    /// Uygulamadaki türün saatteki numarası. Kayıtta 1, 2 ve 5 (bisiklet) görüldü
    static let codes: [Int: UInt8] = [1: 1, 0: 2, 2: 5]
    /// Egzersiz ekranı saatte: kadran gönderilmez
    static var active: Bool { opened || finding }
    /// Numara arama sayfası saatte egzersiz açtı
    static var finding = false
    private(set) static var opened = false
    private static var asked: Date?, tries = 0
    /// Deneme: bu ana kadar ayırt edilebilir sayılar gönderilir
    private(set) static var probeEnd = Date.distantPast
    static func probe() { probeEnd = Date().addingTimeInterval(40) }

    // MARK: paketler
    static func startPacket(_ n: UInt8) -> [UInt8] { [1, 1, 1, 0, 1, n, 7, 2, 1, 0] }
    static func statePacket(_ s: UInt8) -> [UInt8] { [1, 1, s] }
    static func tick(_ sec: Int, _ a: Int = 0, _ b: Int = 0, _ c: Int = 0, _ d: Int = 0) -> [UInt8] {
        func u(_ t: UInt8, _ v: Int) -> [UInt8] {
            let x = UInt32(max(0, v))
            return [t, 4, UInt8(x & 0xff), UInt8((x >> 8) & 0xff), UInt8((x >> 16) & 0xff), UInt8((x >> 24) & 0xff)]
        }
        var o: [UInt8] = u(2, a)
        o += u(3, b); o += u(5, c); o += u(6, d); o += u(4, sec)
        return o
    }
    struct Live: Equatable { var sport = 0, state = 0, cal = 0, sec = 0, bpm = 0 }
    static func parse(_ p: [UInt8]) -> Live {
        var r = Live(), i = 0
        while i + 1 < p.count {
            let t = p[i], n = Int(p[i + 1])
            guard i + 2 + n <= p.count else { break }
            var v = 0
            for k in 0..<min(n, 4) { v |= Int(p[i + 2 + k]) << (8 * k) }
            switch t {
            case 0: r.sport = v
            case 1: r.state = v
            case 4: r.cal = v
            case 6: r.sec = v
            case 7: r.bpm = v
            default: break
            }
            i += 2 + n
        }
        return r
    }

    // MARK: gönderme
    /// Saat o an meşgulse kısa aralıkla yeniden denenir
    private static func send(_ type: UInt8, _ p: [UInt8], left: Int = 20) {
        if left == 20 { log("> 6e " + hex([type]) + " " + hex(p)) }
        Model.shared.up.quick(0x6e, type, p) { ok in
            if !ok, left > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { send(type, p, left: left - 1) } }
        }
    }
    static func open(_ type: Int) {
        opened = false; asked = nil; tries = 0; trace = []; lastHead = ""; from = Date()
        log("başlat: tür \(type), numara \(SportFinder.code(type).map { String($0) } ?? "yok")")
        guard wanted, let n = SportFinder.code(type) else { log("saatte açılmadı: " + (wanted ? "numara yok" : "ayar kapalı")); return }
        if let b = blocked { log("saatte açılmadı: " + b); WorkoutTracker.shared.note = "Saatte açılmadı: " + b + ". Kayıt telefonda sürüyor."; return }
        guard let id = Model.shared.deviceId else { return }
        Model.shared.up.keep(id: id)
        asked = Date(); tries = 1
        send(0x71, startPacket(n))
    }
    /// Saatte egzersiz açılmasına engel olan şey
    static var blocked: String? {
        if Model.shared.deviceId == nil { return "saat seçili değil" }
        if finding { return "Saatteki sporlar sayfası bir egzersiz açtı" }
        if Coach.active { return "saatte sayaç ekranı var, önce Sayaçlarım'dan kapat" }
        if FaceAlert.active { return "saatte uyarı ekranı var" }
        return nil
    }
    static func startTrace() { trace = []; lastHead = ""; from = Date() }
    static func resume() { opened = true }
    /// Her saniye
    static func beat(_ w: Workout) {
        if let a = asked, !opened, Date().timeIntervalSince(a) > 6 {
            if tries < 2, let n = SportFinder.code(w.type) { tries += 1; asked = Date(); send(0x71, startPacket(n)) }
            else { asked = nil; WorkoutTracker.shared.note = "Saatteki egzersiz ekranı açılmadı, kayıt telefonda sürüyor."; WorkoutTracker.shared.started() }
        }
        guard opened, w.pausedAt == nil else { return }
        let s = w.seconds()
        guard s > 0 else { return }
        let p = Date() < probeEnd ? tick(s, 1234, 2345, 3456, 4567) : tick(s)
        Model.shared.up.quick(0x6e, 0x71, p) { ok in if !ok { log("saniye \(s) gitmedi") } else if s < 4 { log("> saniye \(s)") } }
    }
    static func close() {
        asked = nil
        guard opened else { return }
        opened = false; probeEnd = .distantPast
        send(0x71, statePacket(2))
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { send(0x70, [0]) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { send(0x71, statePacket(3)) }
    }
    /// Saatten canlı veri (ana iş parçacığında)
    static func got(_ p: [UInt8]) {
        let r = parse(p), t = WorkoutTracker.shared
        if finding { SportFinder.shared.heard(); return }
        guard t.on else { return }
        if asked != nil, !opened {
            opened = true; asked = nil
            t.watchOpened()
            Model.keepLog("Saatte egzersiz ekranı açıldı")
        }
        guard opened else { return }
        switch react(r.state, sec: t.live?.seconds() ?? 0, paused: t.live?.pausedAt != nil) {
        case .pause: if Date() > hold { t.pause(true); Model.keepLog("Egzersiz saatte duraklatıldı") }
        case .resume: t.pause(false); t.watch(r)
        case .end: opened = false; asked = nil; t.stop("saatten bitirildi")
        case .leave:
            opened = false; asked = nil
            t.note = "Saat egzersiz ekranını kapattı, kayıt telefonda sürüyor."
            Model.keepLog("Saat egzersizi hemen kapattı, telefonda sürüyor")
        case .none: t.watch(r)
        }
    }
    /// Telefondan devam edilince saatin eski "duraklatıldı" yanıtı kısa süre sayılmaz
    static var hold = Date.distantPast
    enum Act { case none, pause, resume, end, leave }
    /// Saatin durumu: 1 başlıyor, 5 sürüyor, 2 duraklatıldı, 3 bitti (KIE OS: önce 2, onaylanınca 3).
    /// İlk 20 saniyede gelen duraklatma ya da bitiş telefondaki kaydı durdurmaz
    static func react(_ state: Int, sec: Int, paused: Bool) -> Act {
        if state == 3 { return sec < 20 ? .leave : .end }
        if state == 2 { return sec < 20 || paused ? .none : .pause }
        return (state == 4 || state == 5) && paused ? .resume : .none
    }

    // MARK: son egzersizde saatle konuşulanlar (sorun olursa kopyalanır)
    static var pending: Bool { asked != nil }
    private(set) static var trace: [String] = []
    private static var lastHead = "", from = Date.distantPast
    static func hex(_ b: [UInt8]) -> String { b.map { String(format: "%02x", $0) }.joined() }
    static func log(_ t: String) {
        guard Date().timeIntervalSince(from) < 9 * 3600, trace.count < 200 else { return }
        let f = DateFormatter(); f.dateFormat = "HH:mm:ss.SSS"
        trace.append(f.string(from: Date()) + " " + t)
    }
    /// Saatten gelen her paket; süren egzersizin her saniyelik tekrarı yazılmaz
    static func heard(_ b: [UInt8], _ busy: Bool) {
        guard WorkoutTracker.shared.on || finding, b.count > 5, b[0] == 0x6f else { return }
        let ack = b[1] == 0x01 && b.count > 6 && b[5] == 0x6e
        let head = b[1] == 0xe4 ? hex(Array(b.prefix(11))) : hex(b)
        guard !ack, head != lastHead else { return }
        lastHead = head
        log("< " + hex(Array(b.prefix(60))) + (busy ? " (uygulama)" : ""))
    }
}
