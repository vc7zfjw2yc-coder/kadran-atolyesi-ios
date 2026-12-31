import SwiftUI

/// Saatin kendi ayarları: parlaklık, ekran süresi, bileği kaldırınca açılma, otomatik nabız, stres, SpO2, nabız uyarısı.
/// Komutlar KIE OS kaydından (27.12.2026 22:51): 07 parlaklık, 25 ekran süresi, 5c nabız aralığı, 5d nabız uyarısı, 90 aç/kapa. Yönetici: Ali Kıyak
final class WatchPrefs: ObservableObject {
    struct Values: Equatable { var light = 60, seconds = 5, wrist = true, every = 60, stress = true, oxygen = true, high = 255, low = 0 }
    @Published var v = Values()
    @Published var known = false
    @Published var note = ""
    /// 0x90 anahtarları; okununca 32 bitlik maskede aynı sıradaki bittir
    static let wristKey: UInt8 = 0x0e, stressKey: UInt8 = 0x15, oxygenKey: UInt8 = 0x1d, aodKey: UInt8 = 0x1c

    static func bit(_ m: [UInt8], _ k: UInt8) -> Bool? {
        let i = Int(k) / 8
        return i < m.count ? m[i] & (1 << (k % 8)) != 0 : nil
    }
    static func parse(_ a: [UInt8: [UInt8]], _ old: Values = Values()) -> Values {
        var v = old
        if let x = a[0x07]?.first { v.light = Int(x) }
        if let x = a[0x25], x.count >= 2 { v.seconds = Int(x[0]) | Int(x[1]) << 8 }
        if let x = a[0x5c]?.first { v.every = Int(x) }
        if let x = a[0x5d], x.count >= 2 { v.high = Int(x[0]); v.low = Int(x[1]) }
        if let m = a[0x90] {
            v.wrist = bit(m, wristKey) ?? v.wrist
            v.stress = bit(m, stressKey) ?? v.stress
            v.oxygen = bit(m, oxygenKey) ?? v.oxygen
        }
        return v
    }

    private func run(_ list: [(UInt8, UInt8, [UInt8])], left: Int = 25, _ done: @escaping (Bool) -> Void) {
        let m = Model.shared
        guard let id = m.deviceId else { note = "Önce saati seç."; done(false); return }
        guard !m.busy, !m.up.busy else {
            if left > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.run(list, left: left - 1, done) } } else { note = "Saat meşgul, biraz sonra yeniden dene."; done(false) }
            return
        }
        m.busy = true
        m.up.asks = list; m.up.answers = [:]
        m.up.upload(id: id, file: nil, faceId: 0) { ok, t in
            m.up.asks = []; m.busy = false
            if !ok { self.note = t }
            done(ok)
        }
    }
    /// 1a 71 [11]: KIE OS kaydında (28.12.2026 00:07) saat 10 saniye sonra koptu, 20 saniyede geri geldi. [24] fabrika ayarına döndürür, kullanılmaz
    func restart() {
        note = "Saate gönderiliyor…"
        run([(0x1a, 0x71, [0x11])]) { ok in if ok { self.note = "Saat yeniden başlıyor, yarım dakika bekle." } }
    }
    func read() {
        note = "Saatten okunuyor…"
        run([(0x07, 0x70, [0]), (0x25, 0x70, [0]), (0x5c, 0x70, [0]), (0x5d, 0x70, [0]), (0x90, 0x70, [WatchPrefs.wristKey])]) { ok in
            guard ok else { return }
            let a = Model.shared.up.answers
            guard !a.isEmpty else { self.note = "Saat ayarlarını göndermedi, yeniden dene."; return }
            self.v = WatchPrefs.parse(a, self.v); self.known = true; self.note = ""
            if a[0x07]?.first != nil { LightUse.seen(self.v.light) }
            if a[0x5c] != nil, a[0x90] != nil { MeasureUse.seen(self.v) }
            if let on = a[0x90].flatMap({ WatchPrefs.bit($0, WatchPrefs.aodKey) }) { Model.shared.aod = on }
        }
    }
    /// Değer önce ekranda değişir, saat almazsa geri döner
    func set(_ change: (inout Values) -> Void, _ code: UInt8, _ p: [UInt8], _ done: ((Bool) -> Void)? = nil) {
        let old = v
        change(&v); note = "Saate gönderiliyor…"
        run([(code, 0x71, p)]) { ok in
            if ok { self.note = "Saate gönderildi."; if code == 0x07 { LightUse.seen(self.v.light, app: true) }; if code == 0x5c || code == 0x90 { MeasureUse.seen(self.v) } } else { self.v = old }
            done?(ok)
        }
    }
    func flag(_ key: UInt8, _ on: Bool, _ change: (inout Values) -> Void) { set(change, 0x90, [1, key, on ? 1 : 0]) }
}

/// Daima açık ekran, saatleri ve saatin saatini düzeltme (Ayarlar düzenlenince buraya taşındı)
struct AlwaysOnRows: View {
    @ObservedObject var m: Model
    let acc: Color
    var body: some View {
        Section {
            Toggle("Daima açık ekran", isOn: Binding(get: { m.aod }, set: { m.setAOD($0) })).tint(acc).disabled(m.busy)
            NavigationLink { Form { ChargeClockRows(acc: acc) }.navigationTitle("Daima açık ekran saatleri").navigationBarTitleDisplayMode(.inline) } label: {
                HStack { Text("Daima açık ekran saatleri"); Spacer(minLength: 6); Text(ChargeClock.summary).font(.footnote).foregroundColor(.gray).lineLimit(1) }
            }
            Button("Saati şimdi ayarla") { m.syncTime() }.disabled(m.busy)
        } footer: { if m.status.isEmpty || m.status.hasPrefix("Göndermeden önce") { Text("\"Saati şimdi ayarla\" saatin saatini telefona göre düzeltir.") } else { Text(m.status).foregroundColor(m.statusColor) } }
    }
}

/// Eski Ayarlar düzeninde "Saati şimdi ayarla" burada durur
struct SyncTimeRow: View {
    @ObservedObject var m: Model
    var body: some View {
        Section { Button("Saati şimdi ayarla") { m.syncTime() }.disabled(m.busy) } footer: { Text(m.status.isEmpty || m.status.hasPrefix("Göndermeden önce") ? "Saatin saatini telefona göre düzeltir." : m.status) }
    }
}

struct WatchPrefsPage: View {
    let acc: Color
    @StateObject private var p = WatchPrefs()
    @State private var light: Double = 60
    @State private var ask = false
    private let model: Model?, sync: Model?, tools: AnyView?
    init(acc: Color, m: Model? = nil, sync: Model? = nil, tools: AnyView? = nil) { self.acc = acc; model = m; self.sync = sync; self.tools = tools }

    private func pick(_ t: String, _ now: Int, _ list: [Int], _ name: @escaping (Int) -> String, _ set: @escaping (Int) -> Void) -> some View {
        let all: [Int] = list.contains(now) ? list : (list + [now]).sorted()
        return Picker(t, selection: Binding(get: { now }, set: { set($0) })) { ForEach(all, id: \.self) { Text(name($0)).tag($0) } }
    }
    private func toggle(_ t: String, _ now: Bool, _ set: @escaping (Bool) -> Void) -> some View {
        Toggle(t, isOn: Binding(get: { now }, set: { set($0) })).tint(acc)
    }
    @ViewBuilder private var rows: some View {
        Section("Ekran") {
            VStack(alignment: .leading, spacing: 6) {
                HStack { Text("Parlaklık"); Spacer(); Text("%\(Int(light))").foregroundColor(.gray) }
                Slider(value: $light, in: 20...100, step: 20) { editing in
                    let n = Int(light)
                    if !editing, n != p.v.light { p.set({ $0.light = n }, 0x07, [UInt8(n)]) }
                }.tint(acc)
            }
            pick("Ekran açık kalsın", p.v.seconds, [5, 10, 15, 30, 45, 60], { "\($0) saniye" }) { n in p.set({ $0.seconds = n }, 0x25, [UInt8(n & 0xff), UInt8(n >> 8)]) }
            toggle("Bileği kaldırınca açılsın", p.v.wrist) { on in p.flag(WatchPrefs.wristKey, on) { $0.wrist = on } }
        }
        Section {
            pick("Otomatik nabız", p.v.every, [0, 5, 10, 15, 30, 60], { $0 == 0 ? "Kapalı" : "\($0) dakikada bir" }) { n in p.set({ $0.every = n }, 0x5c, [UInt8(n)]) }
            toggle("Otomatik stres", p.v.stress) { on in p.flag(WatchPrefs.stressKey, on) { $0.stress = on } }
            toggle("Otomatik SpO2", p.v.oxygen) { on in p.flag(WatchPrefs.oxygenKey, on) { $0.oxygen = on } }
        } header: { Text("Ölçümler") } footer: { Text("Sık ölçüm saatin pilini daha çabuk bitirir.") }
        Section("Nabız uyarısı") {
            pick("Yüksek nabız", p.v.high, [120, 130, 140, 150, 160, 170, 180, 190, 255], { $0 == 255 ? "Kapalı" : "\($0) üstü" }) { n in alarm(n, p.v.low) }
            pick("Düşük nabız", p.v.low, [0, 40, 50], { $0 == 0 ? "Kapalı" : "\($0) altı" }) { n in alarm(p.v.high, n) }
        }
    }
    private func alarm(_ hi: Int, _ lo: Int) { p.set({ $0.high = hi; $0.low = lo }, 0x5d, [UInt8(hi), UInt8(lo), 1]) }
    var body: some View {
        Form {
            if let m = model { AlwaysOnRows(m: m, acc: acc) }
            if p.known { rows.disabled(p.note.hasSuffix("…")) }
            WatchLightRows(acc: acc)
            WatchSaverRows(acc: acc)
            if let m = sync { SyncTimeRow(m: m) }
            Section {
                Button("Saati yeniden başlat") { ask = true }.disabled(p.note.hasSuffix("…"))
                    .confirmationDialog("Saat yeniden başlatılsın mı?", isPresented: $ask, titleVisibility: .visible) { Button("Yeniden başlat") { p.restart() }; Button("Vazgeç", role: .cancel) {} }
            } footer: { Text("Saat takılırsa kullan. Kadranlar ve ayarlar silinmez, bağlantı kısa süre kopar.") }
            Section {
                Button("Saatten yeniden oku") { p.read() }.disabled(p.note.hasSuffix("…"))
            } footer: { if !p.note.isEmpty { Text(p.note).foregroundColor(p.note == "Saate gönderildi." || p.note.hasPrefix("Saat yeniden") ? .gray : .orange) } }
            if let t = tools { Section { t } }
        }
        .onChange(of: p.v.light) { light = Double($0) }
        .onAppear { if CommandLine.arguments.contains("-sayfa") { p.known = true } else if !p.known { p.read() } }
    }
}
