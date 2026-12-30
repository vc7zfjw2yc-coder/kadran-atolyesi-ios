import AppIntents
import Foundation

/// Kestirmeler: "Saat pilini öğren" (son okunan yüzdeyi döndürür ve söyler). Yönetici: Ali Kıyak
struct WatchBatteryIntent: AppIntent {
    static var title: LocalizedStringResource = "Saat pilini öğren"
    static var description = IntentDescription("Kieslect saatin son okunan pil yüzdesini söyler. Sayı olarak da döner; otomasyonlarda kullanılabilir.")
    static var openAppWhenRun = false

    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        guard let last = BatteryLog.all().last else {
            return .result(value: -1, dialog: "Saatin pili henüz okunmadı. Kadran Atölyesi'ni açıp saate bağlan.")
        }
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "tr_TR"); f.unitsStyle = .full
        let ago = f.localizedString(for: last.t, relativeTo: Date())
        let chg = BatteryLog.charging(BatteryLog.all()) ? ", şarj oluyor" : ""
        return .result(value: last.v, dialog: "Saatin pili yüzde \(last.v)\(chg). Son okuma \(ago).")
    }
}

/// Otomasyon için: "Telefon" uygulaması açılınca çalıştırılır, saatteki cevapsız yazısını kaldırır
struct ClearMissedIntent: AppIntent {
    static var title: LocalizedStringResource = "Cevapsızı sıfırla"
    static var description = IntentDescription("Saatteki cevapsız arama yazısını kaldırır. Telefon uygulaması açılınca çalışan bir otomasyonda kullan.")
    static var openAppWhenRun = false

    @MainActor
    func perform() async throws -> some IntentResult {
        MissedCalls.clear("Kestirmeler")
        return .result()
    }
}

struct KadranShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: WatchBatteryIntent(), phrases: [
            "\(.applicationName) saat pili",
            "\(.applicationName) ile saatin pilini öğren",
            "Saatimin şarjı \(.applicationName)",
        ])
        AppShortcut(intent: SendWatchMessageIntent(), phrases: [
            "\(.applicationName) saate mesaj gönder",
        ])
        AppShortcut(intent: WatchTimerIntent(), phrases: [
            "\(.applicationName) sayaç kur",
            "\(.applicationName) ile saate sayaç kur",
        ])
        AppShortcut(intent: StopWatchTimerIntent(), phrases: [
            "\(.applicationName) sayacı durdur",
        ])
        AppShortcut(intent: NextFaceIntent(), phrases: [
            "\(.applicationName) sonraki kadran",
            "\(.applicationName) kadranı değiştir",
            "\(.applicationName) sıradaki kadran",
        ])
        AppShortcut(intent: ClearMissedIntent(), phrases: [
            "\(.applicationName) cevapsızı sıfırla",
        ])
        AppShortcut(intent: CarParkedIntent(), phrases: [
            "\(.applicationName) arabayı park ettim",
        ])
    }
}


/// Favori kadranlardan sıradakini saate gönderir. Saat bizim kadranlardan yalnız birini tutuyor;
/// kadranın tamamı arka planda yarıda kalabildiği için uygulama öne açılır, gönderim bitince kapatılabilir.
struct NextFaceIntent: AppIntent {
    static var title: LocalizedStringResource = "Sıradaki favori kadran"
    static var description = IntentDescription("Kadran Atölyesi'nde favorilere (♥) eklediğin kadranlardan sıradakini saate gönderir. Ana ekrana ya da Siri'ye eklenebilir.")
    static var openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let r = Model.shared.nextFavorite()
        return .result(dialog: IntentDialog(stringLiteral: r))
    }
}

extension Model {
    /// Favorilerde şu anki kadrandan sonrakini seçip gönderir; ne olduğunu anlatan yazıyı döner
    @discardableResult
    func nextFavorite() -> String {
        let favs = (UserDefaults.standard.array(forKey: "favs") as? [Int] ?? []).filter { t in !FaceNumber.hidden(t) && Gallery.all.contains { $0.template == t } }
        guard !favs.isEmpty else { return "Önce galeride kadranların ♥ işaretine basıp favorilere ekle." }
        guard deviceId != nil else { return "Önce Kadran Atölyesi'nde saati seç." }
        guard !busy else { return "Saate gönderim sürüyor, bitince yeniden dene." }
        let next = favs[((favs.firstIndex(of: d.template) ?? -1) + 1) % favs.count]
        d.template = next
        send(label: "Sıradaki favori")
        let name = Gallery.name(next) ?? "kadran"
        return Smart.autoFaceOn ? "\(name) gönderiliyor. Gündüz/gece kadranı açık olduğu için saat geçişinde o kadrana döner." : "\(name) gönderiliyor."
    }
}
