import CoreBluetooth
import CoreLocation
import SwiftUI
import UserNotifications

/// Her şey yolunda mı: bağlantı, izinler, son güncellemeler tek sayfada; sorunun yanında düzeltme düğmesi. Yönetici: Ali Kıyak
struct StatusCheck: Identifiable {
    enum Fix { case none, settings, weather, backup, send }
    let id: String, note: String, ok: Bool, fix: Fix, label: String
    init(_ id: String, _ ok: Bool, _ note: String, _ fix: Fix = .none, _ label: String = "") { self.id = id; self.ok = ok; self.note = note; self.fix = ok ? .none : fix; self.label = label }

    /// Son bilinen bildirim izni; Ayarlar satırındaki sayı sayfadakiyle aynı olsun
    static var known: Bool? { UserDefaults.standard.object(forKey: "statusNotices") as? Bool }
    static func probe(_ done: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { s in
            let ok = s.authorizationStatus == .authorized || s.authorizationStatus == .provisional
            DispatchQueue.main.async { UserDefaults.standard.set(ok, forKey: "statusNotices"); done(ok) }
        }
    }

    static func all(_ m: Model, notices: Bool?) -> [StatusCheck] {
        let ud = UserDefaults.standard, now = Date()
        func ago(_ d: Date) -> String {
            let k = Int(now.timeIntervalSince(d) / 60)
            return k < 1 ? "az önce" : k < 60 ? "\(k) dakika önce" : k < 1440 ? "\(k / 60) saat önce" : "\(k / 1440) gün önce"
        }
        var a: [StatusCheck] = []
        let linked = m.deviceId != nil && m.deviceName.contains("bağlı")
        a.append(.init("Saat", linked, linked ? "Bağlı" : m.deviceId == nil ? "Saat seçilmemiş" : "Bağlı değil. Saati telefona yaklaştır."))
        let bt = CBManager.authorization == .allowedAlways
        a.append(.init("Bluetooth izni", bt, bt ? "Açık" : "Kapalı. Saate hiçbir şey gitmez.", .settings, "Aç"))
        let place = CLLocationManager().authorizationStatus
        a.append(.init("Konum izni", place == .authorizedAlways, place == .authorizedAlways ? "Her zaman" : "\"Her Zaman\" olmalı, yoksa arkada çalışmaz.", .settings, "Aç"))
        if let n = notices { a.append(.init("Bildirim izni", n, n ? "Açık" : "Kapalı. Sayaç bitince telefon haber veremez.", .settings, "Aç")) }
        let low = ProcessInfo.processInfo.isLowPowerModeEnabled
        a.append(.init("Düşük güç modu", !low, low ? "Açık. Arkada çalışmayı durdurur." : "Kapalı"))
        a.append(.init("Arka planda güncelleme", KeepAwake.on && m.auto, KeepAwake.on && m.auto ? "Açık" : "Kapalı. Hava kendiliğinden gitmez."))
        if let s = ud.object(forKey: "lastSync") as? Date {
            let ok = now.timeIntervalSince(s) < 75 * 60
            a.append(.init("Saate giden hava", ok, ago(s), .weather, "Gönder"))
        } else { a.append(.init("Saate giden hava", false, "Hiç gitmedi", .weather, "Gönder")) }
        // kestirme kurulmadıysa satır çıkmaz; en uzun aralık gece 20:00–08:00
        if let t = AppleWx.at { let ok = now.timeIntervalSince(t) < 13 * 3600; a.append(.init("Apple derecesi", ok, ok ? ago(t) : ago(t) + ". Kestirme çalışmamış olabilir.")) }
        let wait = ud.bool(forKey: "faceBroken") || ud.bool(forKey: "facePending")
        a.append(.init("Kadran", !wait, wait ? "Saate gitmeyi bekliyor." : "Saatte", .send, "Gönder"))
        if let h = ud.object(forKey: "hAt") as? Date { let ok = now.timeIntervalSince(h) < 86400; a.append(.init("Sağlık bilgileri", ok, "Saatten alındı: " + ago(h))) }
        if let e = AppExpiry.date {
            let left = e.timeIntervalSince(now), d = Int(left / 86400)
            a.append(.init("Uygulama süresi", left > 86400, left <= 0 ? "Doldu. Yeniden kur." : d > 0 ? "\(d) gün kaldı" : "\(Int(left / 3600)) saat kaldı. Yeniden kur."))
        }
        let b = FullBackup.last, fresh = b.map { now.timeIntervalSince($0) < 30 * 86400 } ?? false
        a.append(.init("Yedek", fresh, b.map(ago) ?? "Henüz alınmadı", .backup, "Yedekle"))
        return a
    }
}

struct StatusPage: View {
    @ObservedObject var m: Model
    @State private var notices: Bool? = StatusCheck.known
    @State private var goBackup = false
    private func check() {
        StatusCheck.probe { notices = $0 }
    }
    private func fix(_ f: StatusCheck.Fix) {
        switch f {
        case .settings: if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
        case .weather: if !m.busy { m.sendWeather() }
        case .send: if !m.busy { m.send() }
        case .backup: goBackup = true
        case .none: break
        }
    }
    private func row(_ c: StatusCheck) -> some View {
        HStack(spacing: 12) {
            Image(systemName: c.ok ? "checkmark.circle.fill" : "exclamationmark.circle.fill").font(.system(size: 22)).foregroundColor(c.ok ? .green : .orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(c.id).font(.system(size: 16, weight: .medium))
                Text(c.note).font(.system(size: 14)).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if c.fix != .none { Button(c.label) { fix(c.fix) }.buttonStyle(.bordered).font(.system(size: 14)).disabled(m.busy && c.fix != .settings && c.fix != .backup) }
        }
        .padding(.vertical, 2)
    }
    var body: some View {
        let a = StatusCheck.all(m, notices: notices), bad = a.filter { !$0.ok }
        Form {
            Section {
                HStack(spacing: 14) {
                    Image(systemName: bad.isEmpty ? "checkmark.seal.fill" : "wrench.and.screwdriver.fill").font(.system(size: 34)).foregroundColor(bad.isEmpty ? .green : .orange)
                    Text(bad.isEmpty ? "Her şey yolunda" : bad.count == 1 ? "1 şeye bakman gerek" : "\(bad.count) şeye bakman gerek").font(.system(size: 20, weight: .semibold))
                }.padding(.vertical, 6)
            }
            if !bad.isEmpty { Section("Bakılacaklar") { ForEach(bad) { row($0) } } }
            Section("Çalışanlar") { ForEach(a.filter { $0.ok }) { row($0) } }
            Section {
                NavigationLink { WeatherSettings(m: m, acc: ContentView.violet, only: .kayit) } label: { SetRow(icon: "list.bullet", color: Color(white: 0.5), title: "Kayıtlar", note: "Sorun olursa buraya bak") }
            }
        }
        .background(NavigationLink(isActive: $goBackup) { Form { FullBackupRows() }.navigationTitle("Tam yedek").navigationBarTitleDisplayMode(.inline) } label: { EmptyView() }.hidden())
        .navigationTitle("Her şey yolunda mı").navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: check)
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in check() }
    }
}
