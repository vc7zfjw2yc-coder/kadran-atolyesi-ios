import SwiftUI
import CoreBluetooth

/// Başka bir saati tanır: servislerini listeler, yalnız sürüm (A1), pil (A2) ve kadran ekranı bilgisini (26 01) sorar.
/// Kadran, saat ayarı ya da hava göndermez. KS Pro ve Kr bağlantısından ayrıdır. Yönetici: Ali Kıyak
final class WatchProbe: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    struct Found: Identifiable, Equatable { let id: UUID; let name: String }
    @Published var found: [Found] = []
    @Published var result = ""
    @Published var log: [String] = []
    @Published var busy = false

    private var central: CBCentralManager!
    private var devices: [UUID: CBPeripheral] = [:]
    private var target: CBPeripheral?
    private var left = 0
    private var asked = false
    private var write: CBCharacteristic?
    private var hasData = false
    private var step = -1
    private var turn = 0            // eski zamanlayıcılar yeni işi etkilemesin
    private var version = "?", battery = "?", screen = ""
    /// Yalnız okuyan komutlar
    private let commands: [[UInt8]] = [[0xA1], [0xA2], [0x26, 0x01]]

    // hepsi ana iş parçacığında
    func start() { if central == nil { central = CBCentralManager(delegate: self, queue: .main) } else { scan() } }
    func stop() {
        turn += 1
        guard let c = central, c.state == .poweredOn else { return }
        c.stopScan()
        if let p = target { c.cancelPeripheralConnection(p) }
        target = nil; busy = false
    }
    private func scan() {
        guard central.state == .poweredOn else { return }
        // telefona bağlı saat yayın yapmaz: KS Pro (6006/1530) ve öbürleri buradan bulunur
        for p in central.retrieveConnectedPeripherals(withServices: ["55FF", "6006", "1530", "180A"].map { CBUUID(string: $0) }) { note(p, p.name) }
        central.scanForPeripherals(withServices: nil, options: nil)
    }
    private func note(_ p: CBPeripheral, _ name: String?) {
        guard let n = name, !n.isEmpty, devices[p.identifier] == nil else { return }
        devices[p.identifier] = p
        let l = n.lowercased(), f = Found(id: p.identifier, name: n)
        if l.contains("qcy") || l.hasPrefix("kr(id") || Uploader.looksLikeKieslect(n) { found.insert(f, at: 0) } else { found.append(f) }
    }

    func ask(_ f: Found) {
        guard !busy, let p = devices[f.id] else { return }
        turn += 1; busy = true; log = [f.name]; result = "\(f.name)\nBağlanılıyor…"
        write = nil; hasData = false; asked = false; step = -1; version = "?"; battery = "?"; screen = ""
        target = p; p.delegate = self
        central.stopScan(); central.connect(p, options: nil)
        later(20) { [weak self] in self?.finish("Bağlanılamadı ya da saat yanıt vermedi. Saatin ekranını aç; başka telefona bağlıysa o telefonun Bluetooth'unu kapat.") }
    }
    private func later(_ s: Double, _ go: @escaping () -> Void) {
        let t = turn
        DispatchQueue.main.asyncAfter(deadline: .now() + s) { [weak self] in if self?.turn == t { go() } }
    }
    private func finish(_ text: String) {
        guard let p = target else { return }
        turn += 1
        result = "\(p.name ?? "Saat")\n\(text)"
        log.append(text)
        target = nil; busy = false
        central.cancelPeripheralConnection(p)
    }

    /// Sıradaki soruyu sorar; yanıt gelmezse atlar
    private func next() {
        guard let p = target, let w = write else { return }
        turn += 1; step += 1
        guard step < commands.count else {
            finish("Sürüm: \(version)\nPil: \(battery)\nKadran kanalı (56FF): \(hasData ? "var" : "yok")\n\(screen.isEmpty ? "Ekran bilgisi vermedi." : screen)")
            return
        }
        let c = commands[step]
        log.append("→ " + hex(c))
        p.writeValue(Data(c), for: w, type: .withResponse)
        later(5) { [weak self] in self?.log.append("yanıt yok"); self?.next() }
    }
    private func hex(_ b: [UInt8]) -> String { b.map { String(format: "%02X", $0) }.joined() }

    private func got(_ b: [UInt8]) {
        log.append("← " + hex(b))
        guard step >= 0, step < commands.count, b.starts(with: commands[step]) else { return }
        switch step {
        case 0: version = String(decoding: b.dropFirst().filter { $0 >= 32 && $0 < 127 }, as: UTF8.self)
        case 1: if b.count > 1 { battery = "%\(b[1])" }
        default:
            if b.count >= 16 {
                func be(_ r: Range<Int>) -> Int { b[r].reduce(0) { $0 * 256 + Int($1) } }
                screen = "Ekran: \(be(6..<8)) × \(be(8..<10))\nEn büyük kadran: \(be(11..<15) / 1024) KB\nKadran türü: \(b[15])" + (b[15] == 2 ? " (Kr ile aynı)" : " (Kr'de 2)")
            } else { screen = "Ekran bilgisi eksik geldi." }
        }
        next()
    }

    // MARK: Bluetooth

    func centralManagerDidUpdateState(_ c: CBCentralManager) {
        if c.state == .poweredOn { scan() } else { target = nil; busy = false; result = c.state == .unauthorized ? "Bluetooth izni verilmemiş." : "Bluetooth kapalı." }
    }
    func centralManager(_ c: CBCentralManager, didDiscover p: CBPeripheral, advertisementData a: [String: Any], rssi: NSNumber) {
        note(p, (a[CBAdvertisementDataLocalNameKey] as? String) ?? p.name)
    }
    func centralManager(_ c: CBCentralManager, didConnect p: CBPeripheral) { if p == target { p.discoverServices(nil) } }
    func centralManager(_ c: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) { if p == target { finish("Bağlanılamadı.") } }
    func centralManager(_ c: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) { if p == target { finish("Bağlantı koptu. Yeniden dene.") } }
    func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
        guard p == target else { return }
        let s = p.services ?? []
        left = s.count
        if s.isEmpty { finish("Saatin servisleri okunamadı."); return }
        s.forEach { p.discoverCharacteristics(nil, for: $0) }
    }
    func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor s: CBService, error: Error?) {
        guard p == target else { return }
        let cs = s.characteristics ?? []
        log.append("servis \(s.uuid.uuidString): " + cs.map { "\($0.uuid.uuidString)/\(String($0.properties.rawValue, radix: 16))" }.joined(separator: " "))
        left -= 1
        guard left == 0 else { return }
        let all = p.services ?? []
        hasData = all.contains { $0.uuid == CBUUID(string: "56FF") }
        let cmd = all.first { $0.uuid == CBUUID(string: "55FF") }?.characteristics ?? []
        write = cmd.first { $0.uuid == CBUUID(string: "33F1") }
        guard write != nil, let n = cmd.first(where: { $0.uuid == CBUUID(string: "33F2") }) else {
            // başka sistem (KS Pro): hiçbir şey yazılmaz; yalnız standart cihaz bilgisi okunur
            for c in all.first(where: { $0.uuid == CBUUID(string: "180A") })?.characteristics ?? [] where c.properties.contains(.read) { p.readValue(for: c) }
            // KS Pro: okunabilen tek özel kanal. Yalnız okunur
            for c in all.first(where: { $0.uuid == CBUUID(string: "1530") })?.characteristics ?? [] where c.uuid == CBUUID(string: "1532") && c.properties.contains(.read) { log.append("1532 okunuyor…"); p.readValue(for: c) }
            later(3) { [weak self] in self?.finish("Hizmet listesi aşağıda (\(all.count) hizmet). \"Sonucu kopyala\"ya basıp gönder.") }
            return
        }
        p.setNotifyValue(true, for: n)
    }
    func peripheral(_ p: CBPeripheral, didUpdateNotificationStateFor ch: CBCharacteristic, error: Error?) {
        guard p == target, !asked else { return }
        if let e = error { finish("Yanıt kanalı açılamadı: \(e.localizedDescription)"); return }
        asked = true; next()
    }
    func peripheral(_ p: CBPeripheral, didUpdateValueFor ch: CBCharacteristic, error: Error?) {
        guard p == target else { return }
        if ch.uuid == CBUUID(string: "1532") {
            if let e = error { log.append("1532 okunamadı: \(e.localizedDescription)"); return }
            let v = ch.value ?? Data()
            log.append("1532: \(v.count) bayt [\(hex([UInt8](v)))] \(String(decoding: v.filter { $0 >= 32 && $0 < 127 }, as: UTF8.self))")
            return
        }
        guard let v = ch.value else { return }
        if ch.service?.uuid == CBUUID(string: "180A") {
            log.append("bilgi \(ch.uuid.uuidString): \(String(decoding: v.filter { $0 >= 32 && $0 < 127 }, as: UTF8.self)) [\(hex([UInt8](v)))]"); return
        }
        got([UInt8](v))
    }
}

/// Araçlar › Başka saat tanı
struct WatchProbeView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var probe = WatchProbe()
    @State private var copied = false
    private let accent = Color(red: 0.42, green: 0.30, blue: 0.96)

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Yalnız bilgi okur. Saate kadran göndermez, ayarını değiştirmez.").font(.subheadline).foregroundColor(.gray)
                    if !probe.result.isEmpty {
                        Text(probe.result).font(.system(size: 18, weight: .medium)).lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(16).background(RoundedRectangle(cornerRadius: 16).fill(accent.opacity(0.13)))
                    }
                    if !probe.log.isEmpty {
                        Text(probe.log.joined(separator: "\n")).font(.system(size: 12, design: .monospaced)).foregroundColor(.gray).textSelection(.enabled)
                        Button { UIPasteboard.general.string = probe.result + "\n" + probe.log.joined(separator: "\n"); copied = true } label: {
                            Text(copied ? "Kopyalandı" : "Sonucu kopyala").font(.system(size: 16, weight: .semibold)).foregroundColor(accent)
                                .frame(maxWidth: .infinity).frame(height: 46).background(RoundedRectangle(cornerRadius: 14).fill(accent.opacity(0.13)))
                        }
                    }
                    if probe.found.isEmpty { HStack(spacing: 10) { ProgressView(); Text("Aranıyor. Saatin ekranını açıp telefona yaklaştır.").font(.subheadline).foregroundColor(.gray) } }
                    else { Text("Saatinin adına dokun").font(.headline) }
                    ForEach(probe.found) { f in
                        Button { copied = false; probe.ask(f) } label: {
                            Text(f.name).font(.system(size: 17, weight: .medium)).foregroundColor(.primary).frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14).background(RoundedRectangle(cornerRadius: 14).fill(Color.gray.opacity(0.13))).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).disabled(probe.busy)
                    }
                }
                .padding(18)
            }
            .navigationTitle("Saati tanı").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("Kapat") { dismiss() } } }
        }
        .navigationViewStyle(.stack)
        .onAppear { probe.start() }
        .onDisappear { probe.stop() }
    }
}
