import AppIntents
import Foundation

/// Kestirmeler: "Saat pilini öğren" (son okunan yüzdeyi döndürür ve söyler). Design: Ali Kıyak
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
    }
}
