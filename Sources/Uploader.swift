import Foundation
import CoreBluetooth

/// KS Pro'ya kadran dosyası gönderir (KIE OS Bluetooth kaydından çıkarılan akış).
/// Komut kanalı 6006/8001 (yaz) + 8002 (bildirim), dosya kanalı 1530/1531 (kontrol) + 1532 (veri).
/// Design: Ali Kıyak
final class Uploader: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {

    static let sCmd = CBUUID(string: "6006"), cCmdW = CBUUID(string: "8001"), cCmdN = CBUUID(string: "8002"), cAuxN = CBUUID(string: "8004")
    static let sFile = CBUUID(string: "1530"), cFileCtrl = CBUUID(string: "1531"), cFileData = CBUUID(string: "1532")

    struct Found: Identifiable { let id: UUID; let name: String; let peripheral: CBPeripheral; let connected: Bool }

    var onLog: ((String) -> Void)?
    var onProgress: ((Int) -> Void)?
    var onFound: (([Found]) -> Void)?

    private let q = DispatchQueue(label: "kadran.ble")
    private var central: CBCentralManager!
    private var peripheral: CBPeripheral?
    private var found: [UUID: Found] = [:]
    private var chars: [CBUUID: CBCharacteristic] = [:]

    private let op = DispatchSemaphore(value: 0)
    private let ready = DispatchSemaphore(value: 0)
    private let lock = NSLock()
    private var cmdQ: [Data] = []
    private var fileQ: [Data] = []
    private let msg = DispatchSemaphore(value: 0)
    private var connected = false
    private var pendingServices = 0
    private var lastError: String?
    private var lastSize = 0
    private var diag = ""

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: q)
    }

    // MARK: - saat bulma

    func scan() {
        q.async {
            guard self.central.state == .poweredOn else { return }
            // Saat iPhone'a zaten bağlıysa (KIE OS aracılığıyla) reklam yapmaz; sistemden bağlı olanları al
            for p in self.central.retrieveConnectedPeripherals(withServices: [Uploader.sCmd, Uploader.sFile, CBUUID(string: "180A"), CBUUID(string: "1800")]) {
                self.found[p.identifier] = Found(id: p.identifier, name: (p.name ?? "Saat") + " (bağlı)", peripheral: p, connected: true)
            }
            // daha önce seçilen saat: reklam yapmasa da kimliğiyle bulunabilir
            if let s = UserDefaults.standard.string(forKey: "dev"), let u = UUID(uuidString: s),
               let p = self.central.retrievePeripherals(withIdentifiers: [u]).first, self.found[u] == nil {
                self.found[u] = Found(id: u, name: (p.name ?? UserDefaults.standard.string(forKey: "devName") ?? "Saat") + " (kayıtlı)", peripheral: p, connected: false)
            }
            self.publish()
            self.central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
            self.q.asyncAfter(deadline: .now() + 15) { self.central.stopScan() }
        }
    }

    func lookup(id: UUID) -> CBPeripheral? {
        if let f = found[id] { return f.peripheral }
        return central.retrievePeripherals(withIdentifiers: [id]).first
    }

    private func publish() {
        let list = found.values.sorted { a, b in
            let ak = a.name.lowercased().contains("ks"), bk = b.name.lowercased().contains("ks")
            if ak != bk { return ak }
            if a.connected != b.connected { return a.connected }
            return a.name < b.name
        }
        DispatchQueue.main.async { self.onFound?(list) }
    }

    func centralManagerDidUpdateState(_ c: CBCentralManager) {
        if c.state == .poweredOn { scan() }
    }

    func centralManager(_ c: CBCentralManager, didDiscover p: CBPeripheral, advertisementData: [String: Any], rssi: NSNumber) {
        var name = p.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? ""
        let svcs = (advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID]) ?? []
        let isWatch = svcs.contains(Uploader.sCmd) || svcs.contains(Uploader.sFile) || name.lowercased().contains("ks")
        if name.isEmpty {
            // isimsiz reklam: yalnız saatin servislerini duyuruyorsa göster
            guard isWatch else { return }
            name = "Saat (isimsiz)"
        }
        if found[p.identifier] == nil {
            found[p.identifier] = Found(id: p.identifier, name: name, peripheral: p, connected: false)
            publish()
        }
    }

    // MARK: - gönderme

    /// file nil ise yalnız hava durumu gönderilir
    func upload(id: UUID, file: Data?, faceId: Int, weather: [UInt8]? = nil, contacts: [[UInt8]]? = nil, done: @escaping (Bool, String) -> Void) {
        DispatchQueue.global().async {
            var ok = true
            var message = file != nil ? (weather != nil ? "Kadran ve hava durumu saate gönderildi." : "Kadran saate gönderildi.")
                : (weather != nil ? "Hava durumu saate gönderildi." : "Saat ayarlandı.")
            self.diag = ""
            do {
                try self.run(id: id, file: file, faceId: faceId, weather: weather, contacts: contacts)
                if contacts != nil { message = "Rehber saate gönderildi.\n[tanı: " + self.diag + "]" }
            } catch {
                ok = false; message = "Hata: \(error.localizedDescription)"
            }
            if let p = self.peripheral { self.central.cancelPeripheralConnection(p) }
            DispatchQueue.main.async { done(ok, message) }
        }
    }

    struct Fail: LocalizedError {
        let m: String
        init(_ m: String) { self.m = m }
        var errorDescription: String? { m }
    }

    private func log(_ s: String) { DispatchQueue.main.async { self.onLog?(s) } }

    private func waitOp(_ sec: Double, _ err: String) throws {
        if op.wait(timeout: .now() + sec) == .timedOut { throw Fail(err) }
        if !connected { throw Fail("bağlantı koptu") }
    }

    private func run(id: UUID, file: Data?, faceId: Int, weather: [UInt8]?, contacts: [[UInt8]]?) throws {
        guard central.state == .poweredOn else { throw Fail("Bluetooth kapalı") }
        guard let p = q.sync(execute: { self.lookup(id: id) }) else { throw Fail("saat bulunamadı") }
        peripheral = p
        // önceki denemeden kalan sinyalleri temizle
        while op.wait(timeout: .now()) == .success {}
        while msg.wait(timeout: .now()) == .success {}
        lock.lock(); cmdQ.removeAll(); fileQ.removeAll(); lock.unlock()
        chars.removeAll()
        log("Saate bağlanılıyor… (\(p.name ?? "saat"), durum \(p.state.rawValue))")
        p.delegate = self
        connected = false
        // saat bir önceki bağlantıdan yeni ayrıldıysa kendini tekrar duyurması birkaç saniye sürebilir: 3 deneme
        var linked = false
        for attempt in 0..<3 where !linked {
            if attempt > 0 {
                log("Saat bekleniyor… (deneme \(attempt + 1)/3)")
                Thread.sleep(forTimeInterval: 2)
                while op.wait(timeout: .now()) == .success {}
            }
            central.connect(p, options: nil)
            if op.wait(timeout: .now() + 15) == .timedOut { central.cancelPeripheralConnection(p); continue }
            linked = true
        }
        if !linked { throw Fail("bağlantı kurulamadı (zaman aşımı). Saatin ekranını açıp tekrar dene; olmazsa iPhone'un Bluetooth'unu kapatıp aç.") }
        if !connected { throw Fail("bağlantı kurulamadı (\(lastError ?? "saat bağlantıyı reddetti"))") }
        lastError = nil
        p.discoverServices([Uploader.sCmd, Uploader.sFile])
        try waitOp(15, "servisler bulunamadı")
        if chars.isEmpty { throw Fail("saat servisleri bulunamadı (bu cihaz saat olmayabilir)") }
        guard let cw = chars[Uploader.cCmdW], let cn = chars[Uploader.cCmdN],
              let fc = chars[Uploader.cFileCtrl], let fd = chars[Uploader.cFileData] else { throw Fail("saat özellikleri eksik") }
        for c in [cn, chars[Uploader.cAuxN], fc].compactMap({ $0 }) {
            p.setNotifyValue(true, for: c)
            try waitOp(5, "bildirim açılamadı")
        }
        Thread.sleep(forTimeInterval: 0.4)
        lock.lock(); cmdQ.removeAll(); fileQ.removeAll(); lock.unlock()
        // saat ve tarihi telefonla eşitle (KIE OS her bağlantıda bunu yapıyor)
        try cmd(p, cw, 0x04, 0x71, Uploader.timePayload())
        _ = try? waitCmd(0x01, 5)
        if let file = file { try sendFile(p, cw, fc, fd, file, faceId) }
        if let w = weather {
            log("Hava durumu gönderiliyor…")
            try cmd(p, cw, 0x22, 0x71, [1, 0])
            _ = try waitCmd(0x01, 8)
            try cmd(p, cw, 0x78, 0x71, w)
            _ = try waitCmd(0x01, 8)
        }
        if let list = contacts {
            diag = "mtu \(p.maximumWriteValueLength(for: .withoutResponse)); "
            // KIE OS'un rehberden önceki sırası (kayıttan, birebir): arama özelliği aç, bağlama başla,
            // ayarlar (0c, saat, dil 0b, kullanıcı bilgisi 30), bağlama bitir
            let seq: [(UInt8, [UInt8])] = [
                (0x1a, [0x25, 0x01]), (0x91, [0x01, 0x01]), (0x93, [0x01]), (0x0c, [0x00]),
                (0x04, Uploader.timePayload()), (0x0b, [0x25]), (0x30, [0x00, 0x1a, 0xb4, 0x8a, 0x02]), (0x94, [0x01])
            ]
            for (c, pl) in seq {
                try cmd(p, cw, c, 0x71, pl)
                let r = (try? waitCmd(0x01, 4)) ?? []
                diag += String(format: "%02x", c) + "→" + hex(r) + " "
                if c == 0x91 { Thread.sleep(forTimeInterval: 1) }
            }
            Thread.sleep(forTimeInterval: 1)
            diag += "; "
            for (i, pk) in list.enumerated() {
                log("Rehber gönderiliyor… (\(i + 1)/\(list.count))")
                // saat meşgulse (yanıt 0601) biraz bekleyip yeniden dene
                var accepted = false
                for attempt in 0..<3 where !accepted {
                    if attempt > 0 { Thread.sleep(forTimeInterval: 2) }
                    try cmd(p, cw, 0x06, 0x71, pk)
                    let r = try waitCmd(0x01, 8)
                    diag += "p\(i + 1) \(pk.count + 6)B → \(hex(r)); "
                    accepted = r.count >= 2 && r[1] == 0
                }
                if !accepted { throw Fail("saat rehberi kabul etmedi [\(diag)]. Ayarlar > Bluetooth'tan \"Ks Pro\"yu eşleştirip tekrar dene.") }
            }
        }
    }

    private func sendFile(_ p: CBPeripheral, _ cw: CBCharacteristic, _ fc: CBCharacteristic, _ fd: CBCharacteristic, _ file: Data, _ faceId: Int) throws {
        let maxLen = p.maximumWriteValueLength(for: .withoutResponse)
        let chunk = min(240, maxLen)
        log("Saat hazırlanıyor… (paket \(chunk))")

        try cmd(p, cw, 0x19, 0x70, [2])
        _ = try waitCmd(0x19, 8)

        let idb = le32(faceId)
        try cmd(p, cw, 0x1e, 0x70, [1] + idb)
        let r = try waitCmd(0x1e, 8)
        guard r.count >= 4 else { throw Fail("adres alınamadı") }
        let addr = Array(r.suffix(4))

        try cmd(p, cw, 0x0e, 0x71, [0] + addr)
        _ = try waitCmd(0x01, 8)

        let size = file.count
        lastSize = size
        try write(p, fc, [1] + le32(size + 4))
        try expectFile(1, 10)
        try write(p, fc, [2, 4] + addr + le32(size) + idb + [0x14])
        try expectFile(2, 10)

        log("Kadran gönderiliyor (\(size / 1024) KB)…")
        let bytes = [UInt8](file)
        var sent = 0
        var fin = false
        while sent < size {
            let blockEnd = min(size, sent + 2048)
            while sent < blockEnd {
                let n = min(chunk, blockEnd - sent)
                try write(p, fd, Array(bytes[sent..<(sent + n)]))
                sent += n
            }
            guard let a = pollFile(15) else { throw Fail("saat yanıt vermedi (\(sent))") }
            if a.count >= 3 && a[0] == 3 && a[1] != 1 { throw Fail("saat veriyi reddetti (\(hex(a)))") }
            let pct = size > 0 ? 100 * sent / size : 100
            DispatchQueue.main.async { self.onProgress?(pct) }
            if a.count >= 3 && a[0] == 3 && a[2] == 4 { fin = true; break }
        }
        let end = Date().addingTimeInterval(20)
        while !fin && Date() < end {
            if let a = pollFile(2), a.count >= 3, a[0] == 3, a[2] == 4 { fin = true }
        }
        if !fin { throw Fail("saat dosyayı onaylamadı") }
        log("Tamamlanıyor…")
        try write(p, fc, [4]); try expectFile(4, 15)
        try write(p, fc, [5]); try expectFile(5, 15)
        DispatchQueue.main.async { self.onProgress?(100) }
    }

    /// Yerel saat: yıl(2) ay gün saat dakika saniye 01 00 01 saat_dilimi 00 (KIE OS kaydından)
    static func timePayload() -> [UInt8] {
        let cal = Calendar(identifier: .gregorian), d = Date()
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: d)
        let y = c.year ?? 2026
        let tz = TimeZone.current.secondsFromGMT(for: d) / 3600
        return [UInt8(y & 0xff), UInt8((y >> 8) & 0xff), UInt8(c.month ?? 1), UInt8(c.day ?? 1), UInt8(c.hour ?? 0),
                UInt8(c.minute ?? 0), UInt8(c.second ?? 0), 1, 0, 1, UInt8(bitPattern: Int8(tz)), 0]
    }

    // MARK: - yardımcılar

    private func le32(_ v: Int) -> [UInt8] { [UInt8(v & 0xff), UInt8((v >> 8) & 0xff), UInt8((v >> 16) & 0xff), UInt8((v >> 24) & 0xff)] }
    private func hex(_ d: [UInt8]) -> String { d.map { String(format: "%02x", $0) }.joined() }

    private func cmd(_ p: CBPeripheral, _ c: CBCharacteristic, _ code: UInt8, _ type: UInt8, _ payload: [UInt8]) throws {
        var f: [UInt8] = [0x6f, code, type, UInt8(payload.count & 0xff), UInt8((payload.count >> 8) & 0xff)]
        f += payload
        f.append(0x8f)
        // iPhone çoğu zaman MTU 185 ile bağlanır (tek yazma en fazla ~182 bayt); uzun paketler (rehber) parça parça yazılır, saat birleştirir
        let maxLen = max(20, p.maximumWriteValueLength(for: .withoutResponse))
        var i = 0
        while i < f.count {
            try write(p, c, Array(f[i..<min(f.count, i + maxLen)]))
            i += maxLen
        }
    }

    /// KIE OS tüm yazmaları yanıtsız (write command) yapıyor; akış kontrolü canSendWriteWithoutResponse ile
    private func write(_ p: CBPeripheral, _ c: CBCharacteristic, _ v: [UInt8]) throws {
        let end = Date().addingTimeInterval(10)
        while !p.canSendWriteWithoutResponse {
            if !connected { throw Fail("bağlantı koptu") }
            if Date() > end { throw Fail("yazma zaman aşımı") }
            _ = ready.wait(timeout: .now() + 0.05)
        }
        p.writeValue(Data(v), for: c, type: .withoutResponse)
    }

    private func nextMsg(file: Bool, _ sec: Double) -> [UInt8]? {
        let end = Date().addingTimeInterval(sec)
        while Date() < end {
            lock.lock()
            if file, !fileQ.isEmpty { let m = fileQ.removeFirst(); lock.unlock(); return [UInt8](m) }
            if !file, !cmdQ.isEmpty { let m = cmdQ.removeFirst(); lock.unlock(); return [UInt8](m) }
            lock.unlock()
            _ = msg.wait(timeout: .now() + 0.1)
        }
        return nil
    }

    private func pollFile(_ sec: Double) -> [UInt8]? { nextMsg(file: true, sec) }

    private func waitCmd(_ code: UInt8, _ sec: Double) throws -> [UInt8] {
        let end = Date().addingTimeInterval(sec)
        while Date() < end {
            guard let m = nextMsg(file: false, end.timeIntervalSinceNow) else { break }
            if m.count >= 6 && m[0] == 0x6f && m[1] == code {
                let len = Int(m[3]) | (Int(m[4]) << 8)
                let n = max(0, min(len, m.count - 6))
                return Array(m[5..<(5 + n)])
            }
        }
        throw Fail(String(format: "komut 0x%02x yanıtsız", code))
    }

    private func expectFile(_ code: UInt8, _ sec: Double) throws {
        let end = Date().addingTimeInterval(sec)
        while Date() < end {
            guard let m = nextMsg(file: true, end.timeIntervalSinceNow) else { break }
            if m.count >= 2 && m[0] == code {
                if m[1] != 1 { throw Fail("saat adımı reddetti (\(code), yanıt \(hex(m)), dosya \(lastSize / 1024) KB)") }
                return
            }
        }
        throw Fail("dosya adımı \(code) yanıtsız")
    }

    // MARK: - CoreBluetooth geri çağrıları

    func centralManager(_ c: CBCentralManager, didConnect p: CBPeripheral) { connected = true; op.signal() }
    func centralManager(_ c: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) {
        lastError = error?.localizedDescription; connected = false; op.signal()
    }
    func centralManager(_ c: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) { connected = false; op.signal(); ready.signal() }

    func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
        let svcs = p.services ?? []
        pendingServices = svcs.count
        if svcs.isEmpty { op.signal(); return }
        for s in svcs { p.discoverCharacteristics(nil, for: s) }
    }

    func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor s: CBService, error: Error?) {
        for c in s.characteristics ?? [] { chars[c.uuid] = c }
        pendingServices -= 1
        if pendingServices <= 0 { op.signal() }
    }

    func peripheral(_ p: CBPeripheral, didUpdateNotificationStateFor c: CBCharacteristic, error: Error?) { op.signal() }

    func peripheralIsReady(toSendWriteWithoutResponse p: CBPeripheral) { ready.signal() }

    func peripheral(_ p: CBPeripheral, didUpdateValueFor c: CBCharacteristic, error: Error?) {
        guard let v = c.value else { return }
        lock.lock()
        if c.uuid == Uploader.cFileCtrl { fileQ.append(v) } else if c.uuid == Uploader.cCmdN { cmdQ.append(v) }
        lock.unlock()
        msg.signal()
    }
}
