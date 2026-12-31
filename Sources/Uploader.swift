import Foundation
import CoreBluetooth

/// KS Pro'ya kadran dosyası gönderir (KIE OS Bluetooth kaydından çıkarılan akış).
/// Komut kanalı 6006/8001 (yaz) + 8002 (bildirim), dosya kanalı 1530/1531 (kontrol) + 1532 (veri).
/// Yönetici: Ali Kıyak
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
    /// Bağlantıyı açık tut (saatte bağlantı simgesi dolu yeşil olur; koparsa kendiliğinden yeniden bağlanır)
    var keepAlive = false
    /// Kalıcı bağlantı (yeniden) kurulunca çağrılır; uygulama arka plandayken de
    var onLinked: (() -> Void)?
    var busy = false
    /// bağlantı kurulunca (yükleme sırasında da) çağrılır: bekleyen "bağlantı koptu" uyarısını iptal etmek için
    var onLinkUp: (() -> Void)?
    /// bilerek kapatılan bağlantıda "koptu" uyarısı verme
    private var quietDrop = false
    private var linkReady = false
    private var attaching = false
    private var keepId: UUID?

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: q)
    }

    /// iOS uygulamayı arka planda kapattıysa, saat bağlanınca uygulamayı yeniden uyandırır
    func centralManager(_ c: CBCentralManager, willRestoreState dict: [String: Any]) {
        let ps = (dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral]) ?? []
        let saved = UserDefaults.standard.string(forKey: "dev").flatMap { UUID(uuidString: $0) }
        guard let p = ps.first(where: { $0.identifier == saved }) ?? ps.first else { return }
        keepAlive = true
        keepId = p.identifier
        p.delegate = self
        peripheral = p
    }

    // MARK: - saat bulma

    /// Kieslect saat adları: "Ks Pro", "KS2", "Kieslect …", "KR Pro"…
    static func looksLikeKieslect(_ n: String) -> Bool {
        if isKr(n) { return false }   // yuvarlak Kr başka sistem: Araçlar › Kr saat
        let l = n.lowercased().trimmingCharacters(in: .whitespaces)
        return l.hasPrefix("ks") || l.hasPrefix("kr") || l.contains("kieslect") || l.hasPrefix("lora") || l.hasPrefix("calling")
    }

    /// Kieslect Kr, Bluetooth'ta "Kr(ID-0A12)" gibi görünür
    static func isKr(_ n: String) -> Bool { n.lowercased().hasPrefix("kr(id") }

    func scan() {
        q.async {
            guard self.central.state == .poweredOn else { return }
            // Saat iPhone'a zaten bağlıysa (KIE OS aracılığıyla) reklam yapmaz; sistemden bağlı olanları al
            // yalnız Kieslect saatleri: saatin kendi servisleri olanlar ya da adı Kieslect saatine benzeyenler
            let own = Set(self.central.retrieveConnectedPeripherals(withServices: [Uploader.sCmd, Uploader.sFile]).map { $0.identifier })
            for p in self.central.retrieveConnectedPeripherals(withServices: [Uploader.sCmd, Uploader.sFile, CBUUID(string: "180A"), CBUUID(string: "1800")])
                where own.contains(p.identifier) || Uploader.looksLikeKieslect(p.name ?? "") {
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

    /// Saate kalıcı bağlan (bağlantı yoksa iOS saat yakına gelince kendisi bağlar)
    func keep(id: UUID) {
        q.async {
            self.keepAlive = true
            self.keepId = id
            guard self.central.state == .poweredOn, !self.busy, let p = self.lookup(id: id) else { return }
            p.delegate = self
            self.peripheral = p
            if p.state == .disconnected { self.central.connect(p, options: nil) }
            else if p.state == .connected && !self.linkReady { self.attach(p) }
        }
    }

    private func attach(_ p: CBPeripheral) {
        p.delegate = self
        peripheral = p
        chars.removeAll()
        attaching = true
        p.discoverServices([Uploader.sCmd, Uploader.sFile])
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
        if c.state == .poweredOn {
            scan()
            if keepAlive, let id = keepId { keep(id: id) }
        }
    }

    func centralManager(_ c: CBCentralManager, didDiscover p: CBPeripheral, advertisementData: [String: Any], rssi: NSNumber) {
        var name = p.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? ""
        let svcs = (advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID]) ?? []
        let isWatch = svcs.contains(Uploader.sCmd) || svcs.contains(Uploader.sFile) || Uploader.looksLikeKieslect(name)
        // bilgisayar, kulaklık, başka marka saat gibi cihazlar listelenmez
        guard isWatch else { return }
        if name.isEmpty { name = "Saat (isimsiz)" }
        if found[p.identifier] == nil {
            found[p.identifier] = Found(id: p.identifier, name: name, peripheral: p, connected: false)
            publish()
        }
    }

    // MARK: - gönderme

    /// file nil ise yalnız hava durumu gönderilir
    /// Simge turu: aynı bildirim komutu, her seferinde başka uygulama numarasıyla (nil: tek mesaj, numara 14)
    var noticeCodes: [UInt8]?
    /// Sessiz bildirim denemesi: her mesajın başındaki 5 baytlık alan (KIE OS hep 00 gönderiyor)
    var noticeHeads: [[UInt8]]?
    /// Saatin onaylamadığı numaralar
    private(set) var noticeRefused: [UInt8] = []
    /// Bildirim izni maskesi (0x05). nil: KIE OS'un "hepsi açık" maskesi
    var notifyMask: [UInt8]? = nil
    /// Ayar bulucu: true iken bağlantıda saatin ayarları okunur (0x90 ve birkaç bilinmeyen komut), probeOut'a yazılır
    var probeOn = false
    /// KIE OS "Saati bul" komutu (kayıt 18.12.2026: 6f 1a 71 01 00 22 8f). Saat titreşim kapalıyken de titrer
    var findBuzz = false
    /// Saatin ayarları: sırayla (komut, 0x70 oku / 0x71 yaz, veri); okunanlar answers'a yazılır
    /// Yanıta göre süren konuşma (alarm listesi gibi); arka plan iş parçacığında çalışır
    struct Talk {
        /// Sor ya da yaz; yanıt gelmezse nil
        let ask: (UInt8, UInt8, [UInt8]) -> [UInt8]?
        /// Aynı komutun sıradaki yanıtı
        let next: (UInt8) -> [UInt8]?
    }
    var script: ((Talk) -> Void)?
    var asks: [(UInt8, UInt8, [UInt8])] = []
    var answers: [UInt8: [UInt8]] = [:]
    /// Geniş okuma: 0x90 ayarlarının 64–255 arası da okunur (yalnız okuma)
    var probeWide = false
    var probeOut: [(String, String)] = []
    /// Ayar bulucu ile bulunan ayarı yazmak için: [anahtar, değer...] (0x90 set)
    var setting90: [UInt8]? = nil

    func upload(id: UUID, file: Data?, faceId: Int, weather: [UInt8]? = nil, contacts: [[UInt8]]? = nil, aod: Bool? = nil, notice: (String, String)? = nil, noticeApp: UInt8 = 0x0e, notifyAll: Bool = false, health: Bool = false, profile: [UInt8]? = nil, done: @escaping (Bool, String) -> Void) {
        WatchWork.add(file != nil ? .face : weather != nil ? .weather : notice != nil ? .notice : health ? .health : .other)   // yalnız pil sayfası için kayıt
        DispatchQueue.global().async {
            var ok = true
            var message = file != nil ? (weather != nil ? "Kadran ve hava durumu saate gönderildi." : "Kadran saate gönderildi.")
                : (weather != nil ? "Hava durumu saate gönderildi." : "Saat ayarlandı.")
            self.busy = true
            do {
                do {
                    try self.run(id: id, file: file, faceId: faceId, weather: weather, contacts: contacts, aod: aod, notice: notice, noticeApp: noticeApp, notifyAll: notifyAll, health: health, profile: profile)
                } catch let e as Fail where e.m.contains("yanıtsız") || e.m.contains("yanıt vermedi") || e.m.contains("yazma zaman aşımı") || e.m.contains("bağlantı koptu") {
                    // Uzun süre açık kalan bağlantıda saat yanıt göndermeyi bırakabiliyor (bildirim aboneliği düşüyor).
                    // Bağlantıyı kapatıp baştan kur ve bir kez daha dene.
                    self.log("Saat yanıt vermedi, bağlantı yenileniyor…")
                    self.linkReady = false
                    if let p = self.peripheral { self.quietDrop = true; self.central.cancelPeripheralConnection(p) }
                    Thread.sleep(forTimeInterval: 3)
                    try self.run(id: id, file: file, faceId: faceId, weather: weather, contacts: contacts, aod: aod, notice: notice, noticeApp: noticeApp, notifyAll: notifyAll, health: health, profile: profile)
                }
                if health { message = "Sağlık verileri saatten alındı." }
                if profile != nil { message = "Profil saate gönderildi." }
                if notice != nil { message = "Mesaj saate gönderildi." }
                if notifyAll { message = self.notifyMask == nil ? "Saatin bütün bildirimleri açıldı." : "Bildirim ayarları saate gönderildi." }
                if contacts != nil { message = "Rehber saate gönderildi." }
                if let a = aod { message = a ? "Daima açık ekran açıldı." : "Daima açık ekran kapatıldı." }
            } catch {
                ok = false; message = "Hata: \(error.localizedDescription)"
            }
            self.busy = false
            if let p = self.peripheral {
                if !self.keepAlive { self.central.cancelPeripheralConnection(p); self.linkReady = false }
                else if p.state != .connected { self.linkReady = false; self.central.connect(p, options: nil) }
            }
            DispatchQueue.main.async { done(ok, message) }
        }
    }

    struct Fail: LocalizedError {
        let m: String
        init(_ m: String) { self.m = m }
        var errorDescription: String? { m }
    }

    var onBattery: ((Int) -> Void)?
    var onHealth: (([[UInt8]], [[UInt8]]) -> Void)?
    var onDisconnect: (() -> Void)?
    var onEvent: (([UInt8]) -> Void)?
    /// Deneme sayfası: saatten gelen her paket (kanal, veri, o sırada gönderim sürüyor mu)
    var onRaw: ((String, [UInt8], Bool) -> Void)?

    private func log(_ s: String) { DispatchQueue.main.async { self.onLog?(s) } }

    private func waitOp(_ sec: Double, _ err: String) throws {
        if op.wait(timeout: .now() + sec) == .timedOut { throw Fail(err) }
        if !connected { throw Fail("bağlantı koptu") }
    }

    private func run(id: UUID, file: Data?, faceId: Int, weather: [UInt8]?, contacts: [[UInt8]]?, aod: Bool?, notice: (String, String)? = nil, noticeApp: UInt8 = 0x0e, notifyAll: Bool = false, health: Bool = false, profile: [UInt8]? = nil) throws {
        // arka planda yeni açılmışsa Bluetooth'un hazır olmasını kısa süre bekle
        blind = false
        func waitReady(_ n: Int) { for _ in 0..<n where central.state == .unknown || central.state == .resetting { Thread.sleep(forTimeInterval: 0.1) } }
        waitReady(80)
        if central.state == .unknown || central.state == .resetting || central.state == .unsupported {
            // Bluetooth yöneticisi takılı kaldıysa yeniden oluştur
            q.sync { self.central = CBCentralManager(delegate: self, queue: self.q) }
            waitReady(60)
        }
        switch central.state {
        case .poweredOn: break
        case .unauthorized: throw Fail("Bluetooth izni yok. Ayarlar › Kadran Atölyesi › Bluetooth'u aç.")
        case .poweredOff: throw Fail("iPhone'da Bluetooth kapalı. Ayarlar › Bluetooth'tan aç.")
        default: throw Fail("Bluetooth hazır değil (durum \(central.state.rawValue)). Uygulamayı kapatıp yeniden aç.")
        }
        guard let p = q.sync(execute: { self.lookup(id: id) }) else { throw Fail("saat bulunamadı") }
        // kalıcı bağlantı hazırsa yeniden bağlanmadan kullan
        let reuse = peripheral?.identifier == p.identifier && p.state == .connected && linkReady && !attaching
            && (chars[Uploader.cCmdN]?.isNotifying ?? false) && (chars[Uploader.cFileCtrl]?.isNotifying ?? false)
            && chars[Uploader.cCmdW] != nil && chars[Uploader.cCmdN] != nil && chars[Uploader.cFileCtrl] != nil && chars[Uploader.cFileData] != nil
        peripheral = p
        // önceki denemeden kalan sinyalleri temizle
        while op.wait(timeout: .now()) == .success {}
        while msg.wait(timeout: .now()) == .success {}
        lock.lock(); cmdQ.removeAll(); fileQ.removeAll(); lock.unlock()
        if reuse { connected = true; log("Saat bağlı.") } else {
        chars.removeAll()
        log("Saate bağlanılıyor… (\(p.name ?? "saat"), durum \(p.state.rawValue))")
        p.delegate = self
        connected = false
        // saat bir önceki bağlantıdan yeni ayrıldıysa kendini tekrar duyurması birkaç saniye sürebilir: 3 deneme
        attaching = false
        var linked = false
        if p.state == .connected { linked = true; connected = true }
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
        if linked { DispatchQueue.main.async { self.onLinkUp?() } }
        if !linked { throw Fail("bağlantı kurulamadı (zaman aşımı). Saatin ekranını açıp tekrar dene; olmazsa iPhone'un Bluetooth'unu kapatıp aç.") }
        if !connected { throw Fail("bağlantı kurulamadı (\(lastError ?? "saat bağlantıyı reddetti"))") }
        lastError = nil
        p.discoverServices([Uploader.sCmd, Uploader.sFile])
        try waitOp(15, "servisler bulunamadı")
        if chars.isEmpty { throw Fail("saat servisleri bulunamadı (bu cihaz saat olmayabilir)") }
        guard let cn = chars[Uploader.cCmdN], let fc = chars[Uploader.cFileCtrl] else { throw Fail("saat özellikleri eksik") }
        for c in [cn, chars[Uploader.cAuxN], fc].compactMap({ $0 }) {
            p.setNotifyValue(true, for: c)
            try waitOp(5, "bildirim açılamadı")
        }
        Thread.sleep(forTimeInterval: 0.4)
        lock.lock(); cmdQ.removeAll(); fileQ.removeAll(); lock.unlock()
        linkReady = true
        }
        guard let cw = chars[Uploader.cCmdW], let fc = chars[Uploader.cFileCtrl], let fd = chars[Uploader.cFileData] else { throw Fail("saat özellikleri eksik") }
        // saat ve tarihi telefonla eşitle (KIE OS her bağlantıda bunu yapıyor)
        try cmd(p, cw, 0x04, 0x71, Uploader.timePayload())
        _ = try? waitCmd(0x01, 5)
        // saatin dili: KIE OS kaydında her bağlantıda 0x0b 0x71 [0x25] (Türkçe) gönderiyor.
        // Sıfırlamadan sonra saat İngilizce açılırsa bununla Türkçeye döner
        if (try? cmd(p, cw, 0x0b, 0x71, [0x25])) != nil { _ = try? waitCmd(0x01, 3) }
        // saatin pil yüzdesi (KIE OS kaydından: 0x08 sorgu, yanıtın ilk baytı yüzde)
        if (try? cmd(p, cw, 0x08, 0x70, [0])) != nil, let r = try? waitCmd(0x08, 4), let v = r.first, v <= 100 {
            let lv = Int(v)
            DispatchQueue.main.async { self.onBattery?(lv) }
        }
        if probeOn {
            var out: [(String, String)] = []
            // 0x90 ayarlar: [anahtar] sor, yanıt [anahtar, değer…]
            for k in 0..<64 {
                if (try? cmd(p, cw, 0x90, 0x70, [UInt8(k)])) == nil { continue }
                if let r = try? waitCmd(0x90, 0.7) { out.append((String(format: "90:%02x", k), hex(r))) }
            }
            if probeWide {
                for k in 64..<256 {
                    // geciken yanıt bir sonrakine karışmasın
                    lock.lock(); cmdQ.removeAll(); lock.unlock()
                    if (try? cmd(p, cw, 0x90, 0x70, [UInt8(k)])) == nil { continue }
                    if let r = try? waitCmd(0x90, 0.35) { out.append((String(format: "90:%02x", k), hex(r))) }
                }
            }
            // KIE OS kaydında görülen diğer sorgular
            for (c, pl) in [(0x2e, [0]), (0x2e, [1]), (0x2d, [0]), (0x2a, [0]), (0x94, [0]), (0x40, [0]), (0x9e, [0]), (0x9e, [1]), (0x50, [0]), (0x66, [0]), (0x02, [0]), (0x03, [0]), (0x03, [7]), (0x03, [8])] as [(UInt8, [UInt8])] {
                if (try? cmd(p, cw, c, 0x70, pl)) == nil { continue }
                if let r = try? waitCmd(c, 1.0) { out.append((String(format: "%02x:", c) + hex(pl), hex(r))) }
            }
            probeOut = out
        }
        if let go = script {
            go(Talk(ask: { c, t, d in
                self.lock.lock(); self.cmdQ.removeAll(); self.lock.unlock()
                do { try self.cmd(p, cw, c, t, d) } catch { return nil }
                return try? self.waitCmd(t == 0x70 ? c : 0x01, 4)
            }, next: { c in try? self.waitCmd(c, 4) }))
        }
        for a in asks {
            lock.lock(); cmdQ.removeAll(); lock.unlock()
            try cmd(p, cw, a.0, a.1, a.2)
            if a.1 == 0x70 { if let r = try? waitCmd(a.0, 3) { answers[a.0] = r } } else { _ = try waitCmd(0x01, 5) }
        }
        if findBuzz {
            try cmd(p, cw, 0x1a, 0x71, [0x22])
            _ = try? waitCmd(0x01, 3)
        }
        if let st = setting90 {
            try cmd(p, cw, 0x90, 0x71, [1] + st)
            _ = try waitCmd(0x01, 5)
        }
        if notifyAll {
            // 6. bayt saatin hazır kadranının sırasıymış (27.12.2026 kaydı): 0 gönderince saat kendi kadranına geçiyordu, ff dokunmaz
            try cmd(p, cw, 0x05, 0x71, notifyMask ?? [0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff])
            _ = try waitCmd(0x01, 5)
        }
        if let n = notice {
            // KIE OS kaydından: 0x79 = saate bildirim; [uzunluk16][5 x 00] + öğeler [uzunluk16][tür][veri]: 01 uygulama, 02 başlık, 03 metin, 04 zaman
            func send(_ app: UInt8, _ title: String, _ body: String, head: [UInt8] = [0, 0, 0, 0, 0]) throws {
                try cmd(p, cw, 0x79, 0x71, Uploader.noticeBytes(app, title, body, head: head))
                _ = try waitCmd(0x01, 5)
            }
            if let heads = noticeHeads {
                noticeRefused = []
                for (i, h) in heads.enumerated() {
                    let name = String(UnicodeScalar(UInt8(65 + i)))
                    log("Deneme \(name) gönderiliyor…")
                    do { try send(0x01, "Deneme \(name)", "Bunu titreşimsiz mi aldın?", head: h) } catch { noticeRefused.append(UInt8(i)); if noticeRefused.count > 2 { throw error } }
                    Thread.sleep(forTimeInterval: 6)
                }
            } else if let codes = noticeCodes {
                noticeRefused = []
                for c in codes {
                    log("Numara \(c) gönderiliyor…")
                    do { try send(c, "Numara \(c)", n.1) } catch { noticeRefused.append(c); if noticeRefused.count > 2 { throw error } }
                    Thread.sleep(forTimeInterval: 2)
                }
            } else { try send(noticeApp, n.0, n.1) }
        }
        if let pr = profile {
            // KIE OS kaydından: 0x30 = profil [cinsiyet][yaş][boy cm][kilo x10, 2 bayt]
            try cmd(p, cw, 0x30, 0x71, pr)
            _ = try waitCmd(0x01, 5)
        }
        if health {
            // KIE OS kaydından: 0x52 kayıt sayıları; 0x54 adım kayıtları (yarım saatlik); 0x56 uyku evreleri. Saatteki kayıtlar silinmez.
            try cmd(p, cw, 0x52, 0x70, [0])
            let cnt = try waitCmd(0x52, 5)
            let nSteps = cnt.count >= 2 ? Int(cnt[0]) | Int(cnt[1]) << 8 : 0
            let nSleep = cnt.count >= 4 ? Int(cnt[2]) | Int(cnt[3]) << 8 : 0
            var steps: [[UInt8]] = [], sleep: [[UInt8]] = []
            if nSteps > 0 {
                log("Adım kayıtları alınıyor… (\(nSteps))")
                try cmd(p, cw, 0x54, 0x70, [0, 0])
                for _ in 0..<nSteps { guard let r = try? waitCmd(0x54, 4) else { break }; steps.append(r) }
            }
            if nSleep > 0 {
                log("Uyku kayıtları alınıyor… (\(nSleep))")
                try cmd(p, cw, 0x56, 0x70, [0, 0])
                for _ in 0..<nSleep { guard let r = try? waitCmd(0x56, 4) else { break }; sleep.append(r) }
            }
            // kayıt 27.12.2026: 0x5b nabız, 0x5f stres ve SpO2 (sayıları 0x52'nin 5. ve 7. baytında)
            let nHeart = cnt.count >= 6 ? Int(cnt[4]) | Int(cnt[5]) << 8 : 0
            let nBody = cnt.count >= 8 ? Int(cnt[6]) | Int(cnt[7]) << 8 : 0
            var heart: [[UInt8]] = [], body: [[UInt8]] = []
            if nHeart > 0 {
                log("Nabız kayıtları alınıyor… (\(nHeart))")
                try cmd(p, cw, 0x5b, 0x70, [0, 0])
                for _ in 0..<nHeart { guard let r = try? waitCmd(0x5b, 4) else { break }; heart.append(r) }
            }
            if nBody > 0 {
                log("SpO2 ve stres kayıtları alınıyor… (\(nBody))")
                try cmd(p, cw, 0x5f, 0x70, [0, 0])
                for _ in 0..<nBody { guard let r = try? waitCmd(0x5f, 4) else { break }; body.append(r) }
            }
            DispatchQueue.main.async { self.onHealth?(steps, sleep); HealthLog.mergeBody(heart, body) }
        }
        if let file = file { try sendFile(p, cw, fc, fd, file, faceId) }
        if let w = weather {
            log("Hava durumu gönderiliyor…")
            try cmd(p, cw, 0x22, 0x71, [1, 0])
            _ = try waitCmd(0x01, 8)
            try cmd(p, cw, 0x78, 0x71, w)
            _ = try waitCmd(0x01, 8)
        }
        if let a = aod {
            // KIE OS kaydından: 0x90 ayar komutu, 0x1c = daima açık ekran (1 açık, 0 kapalı)
            try cmd(p, cw, 0x90, 0x71, [1, 0x1c, a ? 1 : 0])
            _ = try waitCmd(0x01, 5)
        }
        if let list = contacts {
            for (i, pk) in list.enumerated() {
                log("Rehber gönderiliyor… (\(i + 1)/\(list.count))")
                try cmd(p, cw, 0x06, 0x71, pk)
                let r = try waitCmd(0x01, 8)
                if r.count >= 2 && r[1] != 0 { throw Fail("saat rehberi kabul etmedi (\(hex(r))). Saati yeniden başlatıp tekrar dene.") }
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
        // saat ~370 KB üstünü 2. adımda "0200" diye reddediyor: boşuna denemeden anlaşılır uyarı ver
        if size > Renderer.hardLimit + 20_000 {
            let bg = Renderer.lastBgBytes / 1024, rest = max(0, size / 1024 - bg)
            throw Fail("kadran saate sığmıyor (\(size / 1024) KB, sınır ~370 KB: fotoğraf \(bg) KB, saat ve diğer öğeler \(rest) KB). Meşhur yer'de \"Başka bir meşhur yer göster\"e bas ya da kadrandaki ek bilgilerden birkaçını kapat. En çok yer: \(Renderer.lastBreakdown)")
        }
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
    /// Arka planda iPhone "yazmaya hazır" sinyalini (canSendWriteWithoutResponse) hiç vermeyebiliyor; kadran gönderimi bu yüzden
    /// "yazma zaman aşımı" ile duruyordu. Sinyal 1 sn gelmezse o gönderimde sinyali beklemeden, paketler arasında kısa ara vererek yaz.
    /// Saat her 2 KB'ı ayrıca onayladığı için eksik giden olursa yine fark edilir.
    private var blind = false
    private func write(_ p: CBPeripheral, _ c: CBCharacteristic, _ v: [UInt8]) throws {
        if blind {
            if !connected { throw Fail("bağlantı koptu") }
            if p.canSendWriteWithoutResponse { p.writeValue(Data(v), for: c, type: .withoutResponse); return }
            Thread.sleep(forTimeInterval: 0.02)
            p.writeValue(Data(v), for: c, type: .withoutResponse)
            return
        }
        let end = Date().addingTimeInterval(10), soft = Date().addingTimeInterval(2), stuck = Date().addingTimeInterval(1)
        while !p.canSendWriteWithoutResponse {
            if !connected { throw Fail("bağlantı koptu") }
            if Date() > stuck {
                blind = true
                log("Saat yazmaya hazır sinyali gelmedi, aralıklı yazılıyor…")
                Thread.sleep(forTimeInterval: 0.02)
                p.writeValue(Data(v), for: c, type: .withoutResponse)
                return
            }
            // iPhone "yazmaya hazır" sinyalini bazen hiç vermiyor (uzun açık kalan bağlantıda): yanıtlı yazmaya geç
            if Date() > soft && c.properties.contains(.write) {
                p.writeValue(Data(v), for: c, type: .withResponse)
                return
            }
            if Date() > end { throw Fail("yazma zaman aşımı") }
            _ = ready.wait(timeout: .now() + 0.05)
        }
        p.writeValue(Data(v), for: c, type: .withoutResponse)
    }

    /// 0x79 bildirim paketi
    static func noticeBytes(_ app: UInt8, _ title: String, _ body: String, head: [UInt8] = [0, 0, 0, 0, 0]) -> [UInt8] {
        func item(_ type: UInt8, _ d: [UInt8]) -> [UInt8] { let l = d.count + 1; return [UInt8(l & 0xff), UInt8(l >> 8), type] + d }
        func utf(_ t: String, _ max: Int) -> [UInt8] {
            // Kestirmeler bazen "Ç"yi C + kuyruk diye iki parça veriyor, saat onu "C ocuk" yazıyor: tek harfe çevir
            var b = [UInt8](t.precomposedStringWithCanonicalMapping.utf8)
            if b.count > max { b = Array(b.prefix(max)); while let last = b.last, last & 0xc0 == 0x80 { b.removeLast() }; if let last = b.last, last >= 0xc0 { b.removeLast() } }
            return b
        }
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyyMMdd'T'HHmmss"
        var rest: [UInt8] = head
        rest += item(0x01, [app])
        rest += item(0x02, utf(title, 40))
        rest += item(0x03, utf(body, 160))
        rest += item(0x04, [UInt8](f.string(from: Date()).utf8))
        return [UInt8(rest.count & 0xff), UInt8(rest.count >> 8)] + rest
    }

    /// Hazır bağlantıdan tek küçük komut (egzersiz saniyesi gibi): saat eşitleme ve bekleme yok. Bağlantı yoksa ya da gönderim sürüyorsa false
    func quick(_ code: UInt8, _ type: UInt8, _ payload: [UInt8], _ done: @escaping (Bool) -> Void) {
        q.async {
            guard !self.busy, self.linkReady, let p = self.peripheral, p.state == .connected, let c = self.chars[Uploader.cCmdW] else {
                DispatchQueue.main.async { done(false) }
                return
            }
            var f: [UInt8] = [0x6f, code, type, UInt8(payload.count & 0xff), UInt8((payload.count >> 8) & 0xff)]
            f += payload
            f.append(0x8f)
            p.writeValue(Data(f), for: c, type: .withoutResponse)
            DispatchQueue.main.async { done(true) }
        }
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

    func centralManager(_ c: CBCentralManager, didConnect p: CBPeripheral) {
        connected = true; op.signal()
        if !busy && keepAlive { attach(p) }
    }
    func centralManager(_ c: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) {
        lastError = error?.localizedDescription; connected = false; op.signal()
    }
    func centralManager(_ c: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
        if error != nil { WatchWork.add(.lost) }
        connected = false; linkReady = false; attaching = false; op.signal(); ready.signal()
        if keepAlive && !quietDrop && !busy { DispatchQueue.main.async { self.onDisconnect?() } }
        quietDrop = false
        // kalıcı bağlantı: saat uzaklaşınca/kapanınca bekleyen bağlantı isteği bırak, yakına gelince iOS bağlar
        if keepAlive && !busy { q.asyncAfter(deadline: .now() + 2) { if !self.busy && p.state == .disconnected { self.central.connect(p, options: nil) } } }
    }

    /// Bluetooth sinyal gücü (dBm); bağlı değilse ya da 3 sn'de yanıt gelmezse nil
    private var rssiDone: ((Int?) -> Void)?
    func rssi(_ done: @escaping (Int?) -> Void) {
        q.async {
            guard self.rssiDone == nil, let p = self.peripheral, p.state == .connected else { DispatchQueue.main.async { done(nil) }; return }
            self.rssiDone = done
            p.readRSSI()
            self.q.asyncAfter(deadline: .now() + 3) {
                if let d = self.rssiDone { self.rssiDone = nil; DispatchQueue.main.async { d(nil) } }
            }
        }
    }
    func peripheral(_ p: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        guard let d = rssiDone else { return }
        rssiDone = nil
        let v = error == nil ? RSSI.intValue : nil
        DispatchQueue.main.async { d(v) }
    }

    func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
        let svcs = p.services ?? []
        pendingServices = svcs.count
        if svcs.isEmpty { op.signal(); return }
        for s in svcs { p.discoverCharacteristics(nil, for: s) }
    }

    func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor s: CBService, error: Error?) {
        for c in s.characteristics ?? [] { chars[c.uuid] = c }
        pendingServices -= 1
        if pendingServices <= 0 {
            op.signal()
            if attaching && !busy {
                attaching = false
                for c in [chars[Uploader.cCmdN], chars[Uploader.cAuxN], chars[Uploader.cFileCtrl]].compactMap({ $0 }) { p.setNotifyValue(true, for: c) }
                linkReady = true
                DispatchQueue.main.async { self.onLinked?() }
            }
        }
    }

    func peripheral(_ p: CBPeripheral, didUpdateNotificationStateFor c: CBCharacteristic, error: Error?) { op.signal() }

    func peripheralIsReady(toSendWriteWithoutResponse p: CBPeripheral) { ready.signal() }

    func peripheral(_ p: CBPeripheral, didUpdateValueFor c: CBCharacteristic, error: Error?) {
        guard let v = c.value else { return }
        onRaw?(c.uuid.uuidString, [UInt8](v), busy)
        if WorkoutTracker.shared.on || WatchSport.finding { let b = [UInt8](v), bz = busy; DispatchQueue.main.async { WatchSport.heard(b, bz) } }
        // egzersiz sırasında saatin canlı verisi
        if v.count > 6, v[v.startIndex] == 0x6f, v[v.startIndex + 1] == 0xe4 {
            let b = [UInt8](v), n = min(b.count - 6, Int(b[3]) | (Int(b[4]) << 8))
            let p = Array(b[5..<(5 + max(0, n))])
            DispatchQueue.main.async { WatchSport.got(p) }
        }
        // saatte Telefonu bul (27.12.2026'da ölçüldü): 6f d2 71 01 00 00 8f basıldı, … 01 8f kapatıldı
        if v.count >= 7, v[v.startIndex] == 0x6f, v[v.startIndex + 1] == 0xd2, v[v.startIndex + 2] == 0x71 {
            let on = v[v.startIndex + 5] == 0
            DispatchQueue.main.async { WatchFind.got(on) }
        }
        // saatte Müzik açıldı
        if v.count >= 7, v[v.startIndex] == 0x6f, v[v.startIndex + 1] == 0xd0, v[v.startIndex + 2] == 0x70 { DispatchQueue.main.async { WatchFind.musicOpened() } }
        if v.count >= 7, v[v.startIndex] == 0x6f, v[v.startIndex + 1] == 0xd1, v[v.startIndex + 2] == 0x71 { DispatchQueue.main.async { WatchFind.cameraUsed() } }
        // boştayken saatten kendiliğinden gelenler (kamera deklanşörü, müzik vb. olaylar)
        if !busy && c.uuid != Uploader.cFileCtrl {
            let b = [UInt8](v)
            DispatchQueue.main.async { self.onEvent?(b) }
            return
        }
        lock.lock()
        if c.uuid == Uploader.cFileCtrl { fileQ.append(v) } else if c.uuid == Uploader.cCmdN { cmdQ.append(v) }
        lock.unlock()
        msg.signal()
    }
}
