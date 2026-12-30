import UIKit
import CoreBluetooth

/// Kr'ye kadran gönderir. Sıra, GloryFit'in Kr'ye gönderdiği komutların aynısıdır (25.12.2026 günlüğü):
/// saat ayarı A3 → 26 01 (ekran bilgisi) → A2 (pil) → 26 02 (başla) → 27 + parça no + veri (her 4 KB'ta 26 03 04 beklenir) → 26 03 00 (bitir).
/// Yalnız 55FF ve 56FF servisleri kullanılır. KS Pro'nun bağlantısına (Uploader) dokunmaz.
/// Yönetici: Ali Kıyak
final class KrLink: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    /// Tek bağlantı: Kr sayfası ve kendiliğinden hava gönderimi aynısını kullanır
    static let shared = KrLink(.kr)
    static let qcy = KrLink(.qcy)
    static func of(_ m: KrModel) -> KrLink { m == .kr ? shared : qcy }
    let model: KrModel
    struct Found: Identifiable, Equatable { let id: UUID; let name: String }
    @Published var found: [Found] = []
    @Published var status = ""
    @Published var failed = false
    @Published var busy = false
    @Published var progress: Double? = nil
    @Published var log: [String] = []
    @Published var chosen: UUID? = nil

    init(_ m: KrModel) {
        model = m
        super.init()
        chosen = UserDefaults.standard.string(forKey: m.key("Dev")).flatMap { UUID(uuidString: $0) }
    }

    private static let sCmd = CBUUID(string: "55FF"), sData = CBUUID(string: "56FF")
    private static let cCmdW = CBUUID(string: "33F1"), cCmdN = CBUUID(string: "33F2"), cDataW = CBUUID(string: "34F1"), cDataN = CBUUID(string: "34F2")

    private let q = DispatchQueue(label: "kr.ble")
    private var central: CBCentralManager!
    private var devices: [UUID: CBPeripheral] = [:]
    private var chars: [CBUUID: CBCharacteristic] = [:]
    private var servicesLeft = 0
    private var notifying = 0
    private var link = false

    /// Bluetooth kuyruğunun bildirdikleri: gelen paketler ve olaylar
    private let cond = NSCondition()
    private var inbox: [[UInt8]] = []
    private var events: Set<String> = []

    struct Fail: Error { let text: String }

    private var seek = false   // yalnız Kr sayfası açıkken aranır

    func start() {
        q.async { self.seek = true }
        if central == nil { central = CBCentralManager(delegate: self, queue: q, options: [CBCentralManagerOptionShowPowerAlertKey: true]) } else { q.async { self.scan() } }
    }
    func stop() { q.async { self.seek = false; if self.central?.state == .poweredOn { self.central.stopScan() } } }
    func pick(_ f: Found) {
        chosen = f.id
        UserDefaults.standard.set(f.id.uuidString, forKey: model.key("Dev")); UserDefaults.standard.set(f.name, forKey: model.key("Name"))
    }

    private func scan() {
        guard central.state == .poweredOn else { return }
        for p in central.retrieveConnectedPeripherals(withServices: [KrLink.sCmd]) { note(p, p.name) }
        if let u = chosen, let p = central.retrievePeripherals(withIdentifiers: [u]).first { note(p, p.name ?? UserDefaults.standard.string(forKey: model.key("Name"))) }
        central.scanForPeripherals(withServices: nil, options: nil)
        q.asyncAfter(deadline: .now() + 30) { if self.central.state == .poweredOn { self.central.stopScan() } }
    }
    private func note(_ p: CBPeripheral, _ name: String?) {
        guard let n = name, model.owns(n) else { return }
        devices[p.identifier] = p
        let f = Found(id: p.identifier, name: n)
        DispatchQueue.main.async { if !self.found.contains(where: { $0.id == f.id }) { self.found.append(f) } }
    }

    private func say(_ t: String) {
        let s = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium) + "  " + t
        DispatchQueue.main.async { self.log.append(s); if self.log.count > 120 { self.log.removeFirst() } }
    }
    /// Yazılar Kr için yazılmış; öbür saatte "Saat" denir
    private func named(_ t: String) -> String {
        model == .kr ? t : t.replacingOccurrences(of: "Kr'nin", with: "Saatin").replacingOccurrences(of: "Kr'ye", with: "Saate").replacingOccurrences(of: "Kr ", with: "Saat ")
    }
    private func show(_ text: String, _ bad: Bool = false) { let t = named(text); DispatchQueue.main.async { self.status = t; self.failed = bad } }

    // MARK: gönderme

    /// quiet: kendiliğinden yenileme. Saat uzaktaysa hata göstermez, 10 dakika sonraki havada yeniden dener
    func send(_ face: KrFace, quiet: Bool = false) {
        guard !busy, face.model == model, let id = chosen else { return }
        if central == nil { central = CBCentralManager(delegate: self, queue: q, options: [CBCentralManagerOptionShowPowerAlertKey: !quiet]) }
        busy = true; progress = nil; log = []; show(quiet ? "" : "Kadran hazırlanıyor…")
        var bg = UIBackgroundTaskIdentifier.invalid
        bg = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(bg); bg = .invalid }
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let city = KrFace.city, look = face.look, file = face.make().file
                if let p = KrDial.problem(file, self.model) { throw Fail(text: "Kadran dosyası hatalı: \(p). Saate hiçbir şey gönderilmedi.") }
                self.say("\(face.name): \(file.count / 1024) KB")
                let (p, cw, dw) = try self.open(id)
                // yükleme başlayıp yarıda kalırsa kendiliğinden denemeler saatte bire iner
                if quiet { UserDefaults.standard.set(Date(), forKey: self.model.key("DialTry")) }
                try self.dial(p, cw, dw, [UInt8](file))
                KrWeather.dialSent(face, city: city, look: look)
                // hava gitmezse kadran yine gönderilmiş sayılır
                var wx = ""
                if let n = KrWeather.current() {
                    do { try self.weather(p, cw, n); wx = " Hava da gönderildi: \(n.text)." } catch let e as Fail { self.say("Hava: " + e.text); wx = " Hava gönderilemedi." }
                }
                self.show((quiet ? "Kadran kendiliğinden yenilendi." : "Kadran gönderildi. Saatine bak.") + wx)
            } catch let e as Fail { self.say("HATA: " + e.text); self.show(quiet ? "" : e.text, !quiet) } catch { self.show(quiet ? "" : "Beklenmeyen hata: \(error.localizedDescription)", !quiet) }
            self.close(id)
            DispatchQueue.main.async { if bg != .invalid { UIApplication.shared.endBackgroundTask(bg); bg = .invalid } }
        }
    }

    /// quiet: kendiliğinden gönderim. Saat uzaktaysa hata göstermez
    func sendWeather(quiet: Bool = false) {
        guard !busy, let id = chosen else { return }
        if central == nil { central = CBCentralManager(delegate: self, queue: q, options: [CBCentralManagerOptionShowPowerAlertKey: !quiet]) }
        busy = true; progress = nil; log = []; show(quiet ? "" : "Hava hazırlanıyor…")
        var bg = UIBackgroundTaskIdentifier.invalid
        bg = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(bg); bg = .invalid }
        DispatchQueue.global(qos: .userInitiated).async {
            var opened = false
            do {
                guard let n = KrWeather.current() else { throw Fail(text: "Yeni hava bilgisi yok. Kadran sayfasında havayı yenileyip tekrar dene.") }
                if !(quiet && KrWeather.same(n, self.model)) {
                    opened = true
                    let (p, cw, _) = try self.open(id)
                    try self.weather(p, cw, n)
                    self.show("Hava gönderildi: \(n.text). Saatine bak.")
                }
            } catch let e as Fail { self.say("HATA: " + e.text); self.show(quiet ? "" : e.text, !quiet) } catch { self.show(quiet ? "" : "Beklenmeyen hata: \(error.localizedDescription)", !quiet) }
            if opened { self.close(id) } else { DispatchQueue.main.async { self.busy = false } }
            DispatchQueue.main.async { if bg != .invalid { UIApplication.shared.endBackgroundTask(bg); bg = .invalid } }
        }
    }

    private func weather(_ p: CBPeripheral, _ cw: CBCharacteristic, _ n: KrWeather.Now) throws {
        for k in n.packets { _ = try ask(p, cw, k, Array(k.prefix(2)), 5, "hava \(k[1])") }
        KrWeather.sent(n, model)
    }

    /// Bağlantıyı kapatır; kopma bildirimi sonraki gönderime karışmasın diye bekler
    private func close(_ id: UUID) {
        var live = false
        q.sync { if let p = devices[id], p.state != .disconnected { live = true; central.cancelPeripheralConnection(p) } }
        if live { _ = wait("koptu", 3) }
        DispatchQueue.main.async { self.busy = false; self.progress = nil }
    }

    /// Bağlanır, kanalları hazırlar, saat ayarını gönderir
    private func open(_ id: UUID) throws -> (CBPeripheral, CBCharacteristic, CBCharacteristic) {
        for _ in 0..<20 where central != nil && central.state == .unknown { Thread.sleep(forTimeInterval: 0.1) }
        guard central != nil, central.state == .poweredOn else { throw Fail(text: "Bluetooth kapalı.") }
        var dev: CBPeripheral?
        q.sync { dev = devices[id] ?? central.retrievePeripherals(withIdentifiers: [id]).first; if let d = dev { devices[id] = d } }
        guard let p = dev else { throw Fail(text: "Kr bulunamadı. Ekranını açıp yeniden dene.") }
        show("Kr'ye bağlanılıyor…")
        reset(all: true)
        q.async { self.link = false; self.chars = [:]; p.delegate = self; self.central.stopScan(); self.central.connect(p, options: nil) }
        guard wait("bagli", 20) else { throw Fail(text: "Kr'ye bağlanılamadı. Ekranını aç; başka telefona bağlıysa o telefonun Bluetooth'unu kapat.") }
        guard wait("hazir", 15) else { throw Fail(text: "Kr'nin kadran servisi bulunamadı.") }
        guard let cw = chars[KrLink.cCmdW], let dw = chars[KrLink.cDataW] else { throw Fail(text: "Kr'nin kadran kanalı bulunamadı.") }

        // saat ayarı: bağlantının çalıştığını da gösterir
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day, .hour, .minute, .second], from: Date())
        let y: Int = c.year ?? 2026
        let parts: [Int] = [0xA3, y >> 8, y & 0xff, c.month ?? 1, c.day ?? 1, c.hour ?? 0, c.minute ?? 0, c.second ?? 0]
        _ = try ask(p, cw, parts.map { UInt8($0) }, [0xA3], 5, "saat ayarı")
        return (p, cw, dw)
    }

    private func dial(_ p: CBPeripheral, _ cw: CBCharacteristic, _ dw: CBCharacteristic, _ file: [UInt8]) throws {
        let info = try ask(p, cw, [0x26, 0x01], [0x26, 0x01], 5, "ekran bilgisi")
        guard info.count >= 16 else { throw Fail(text: "Kr ekran bilgisini vermedi.") }
        func be(_ r: Range<Int>) -> Int { info[r].reduce(0) { $0 * 256 + Int($1) } }
        let w = be(6..<8), h = be(8..<10), cap = be(11..<15)
        guard w == model.w, h == model.h, info[10] == model.screen, info[15] == 2 else { throw Fail(text: "Bu saatin kadran türü farklı (\(w)×\(h), ekran \(info[10]), tür \(info[15])). Saate hiçbir şey gönderilmedi.") }
        guard file.count <= cap else { throw Fail(text: "Kadran bu saat için büyük.") }
        let bat = try ask(p, cw, [0xA2], [0xA2], 5, "pil")
        if bat.count >= 2, bat[1] < 15 { throw Fail(text: "Kr'nin pili %\(bat[1]). Yükleme yarıda kalmasın diye önce şarja tak, %15'i geçince yeniden dene.") }

        show("Kadran gönderiliyor…")
        _ = try ask(p, cw, [0x26, 0x02], [0x26, 0x02], 8, "yüklemeye başlama")
        let step = min(241, max(20, p.maximumWriteValueLength(for: .withoutResponse) - 3))
        say("parça \(step) bayt")
        var at = 0, no = 0, mark = 0
        while at < file.count {
            let n = min(step, file.count - at)
            let first: [UInt8] = [0x27, UInt8((no >> 8) & 0xff), UInt8(no & 0xff)]
            var part = Data(first)
            part.append(contentsOf: file[at..<at + n])
            try push(p, dw, part)
            at += n; no += 1
            // sondaki yarım parçadan sonra saat onay göndermez
            let tail = at == file.count && n < step
            if !tail, at / 4096 > mark {
                guard let _ = take([0x26, 0x03, 0x04], 12) else { throw Fail(text: "Kr yüklemeyi %\(at * 100 / file.count)'de onaylamadı. Eski kadran bozulduysa yeniden gönder.") }
            }
            mark = at / 4096
            if no % 8 == 0 { let v = Double(at) / Double(file.count); DispatchQueue.main.async { self.progress = v } }
        }
        DispatchQueue.main.async { self.progress = 1 }
        Thread.sleep(forTimeInterval: 0.5)
        let end = try ask(p, cw, [0x26, 0x03, 0x00], [0x26, 0x03], 15, "bitirme", skip: [0x26, 0x03, 0x04])
        guard end.count >= 3, end[2] == 0 else { throw Fail(text: "Kr kadranı kabul etmedi (\(KrLink.hex(end))).") }
    }

    private static func hex(_ b: [UInt8]) -> String { b.map { String(format: "%02X", $0) }.joined() }

    /// Komut yazar, beklenen başlangıçla gelen yanıtı döner
    private func ask(_ p: CBPeripheral, _ ch: CBCharacteristic, _ cmd: [UInt8], _ head: [UInt8], _ t: TimeInterval, _ name: String, skip: [UInt8]? = nil) throws -> [UInt8] {
        reset(all: false)
        say("→ " + KrLink.hex(cmd))
        q.async { p.writeValue(Data(cmd), for: ch, type: .withResponse) }
        guard let r = take(head, t, skip: skip) else {
            throw Fail(text: isLinked ? "Kr yanıt vermedi (\(name))." : "Kr'nin bağlantısı koptu (\(name)).")
        }
        say("← " + KrLink.hex(r))
        return r
    }
    private var isLinked: Bool { cond.lock(); defer { cond.unlock() }; return !events.contains("koptu") }

    /// Yanıtsız yazma: iPhone'un tamponu doluysa boşalmasını bekler
    private func push(_ p: CBPeripheral, _ ch: CBCharacteristic, _ d: Data) throws {
        let end = Date().addingTimeInterval(10)
        while true {
            var ok = false
            q.sync {
                if p.state == .connected, p.canSendWriteWithoutResponse { p.writeValue(d, for: ch, type: .withoutResponse); ok = true }
            }
            if ok { return }
            if !isLinked { throw Fail(text: "Gönderirken Kr'nin bağlantısı koptu. Yakınında tutup yeniden gönder.") }
            if Date() > end { throw Fail(text: "Kr veriyi almayı bıraktı. Yeniden dene.") }
            Thread.sleep(forTimeInterval: 0.004)
        }
    }

    private func reset(all: Bool) { cond.lock(); inbox.removeAll(); if all { events.removeAll() }; cond.unlock() }
    private func fire(_ e: String) { cond.lock(); events.insert(e); cond.broadcast(); cond.unlock() }
    private func wait(_ e: String, _ t: TimeInterval) -> Bool {
        let end = Date().addingTimeInterval(t)
        cond.lock(); defer { cond.unlock() }
        while !events.contains(e) { if events.contains("koptu") || !cond.wait(until: end) { return events.contains(e) } }
        return true
    }
    private func take(_ head: [UInt8], _ t: TimeInterval, skip: [UInt8]? = nil) -> [UInt8]? {
        let end = Date().addingTimeInterval(t)
        cond.lock(); defer { cond.unlock() }
        while true {
            while !inbox.isEmpty {
                let f = inbox.removeFirst()
                if let s = skip, f == s { continue }
                if f.starts(with: head) { return f }
            }
            if events.contains("koptu") || !cond.wait(until: end) { if inbox.isEmpty { return nil } }
        }
    }

    // MARK: Bluetooth

    func centralManagerDidUpdateState(_ c: CBCentralManager) { if c.state == .poweredOn, seek { scan() } }
    func centralManager(_ c: CBCentralManager, didDiscover p: CBPeripheral, advertisementData a: [String: Any], rssi: NSNumber) {
        note(p, (a[CBAdvertisementDataLocalNameKey] as? String) ?? p.name)
    }
    func centralManager(_ c: CBCentralManager, didConnect p: CBPeripheral) {
        fire("bagli"); servicesLeft = 2; notifying = 0
        p.discoverServices([KrLink.sCmd, KrLink.sData])
    }
    func centralManager(_ c: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) { fire("koptu") }
    func centralManager(_ c: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) { fire("koptu") }
    func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
        for s in p.services ?? [] { p.discoverCharacteristics([KrLink.cCmdW, KrLink.cCmdN, KrLink.cDataW, KrLink.cDataN], for: s) }
    }
    func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor s: CBService, error: Error?) {
        for ch in s.characteristics ?? [] { chars[ch.uuid] = ch }
        servicesLeft -= 1
        guard servicesLeft == 0, let a = chars[KrLink.cCmdN], let b = chars[KrLink.cDataN] else { return }
        p.setNotifyValue(true, for: a); p.setNotifyValue(true, for: b)
    }
    func peripheral(_ p: CBPeripheral, didUpdateNotificationStateFor ch: CBCharacteristic, error: Error?) {
        guard error == nil, ch.isNotifying else { return }
        notifying += 1
        if notifying == 2 { fire("hazir") }
    }
    func peripheral(_ p: CBPeripheral, didUpdateValueFor ch: CBCharacteristic, error: Error?) {
        guard let v = ch.value else { return }
        cond.lock(); inbox.append([UInt8](v)); cond.broadcast(); cond.unlock()
    }
}
