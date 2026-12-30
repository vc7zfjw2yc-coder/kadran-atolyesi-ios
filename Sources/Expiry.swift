import Foundation
import UserNotifications

/// Ücretsiz Apple kimliğiyle yüklenen uygulamanın bitiş tarihi (imzadaki embedded.mobileprovision'dan). Yönetici: Ali Kıyak
enum AppExpiry {
    static let date: Date? = {
        guard let p = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision"),
              let d = FileManager.default.contents(atPath: p),
              let s = String(data: d, encoding: .isoLatin1),
              let a = s.range(of: "<plist"), let b = s.range(of: "</plist>") else { return nil }
        let xml = String(s[a.lowerBound..<b.upperBound])
        guard let x = xml.data(using: .isoLatin1),
              let pl = try? PropertyListSerialization.propertyList(from: x, format: nil) as? [String: Any] else { return nil }
        return pl["ExpirationDate"] as? Date
    }()

    static func text() -> String {
        guard let e = date else { return "Bitiş tarihi okunamadı (bu yükleme biçiminde bilgi yok)." }
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM HH:mm"
        let left = e.timeIntervalSinceNow
        if left <= 0 { return "Süresi doldu (\(f.string(from: e))). Uygulamayı yeniden yükle." }
        let days = Int(left / 86400), hours = Int(left.truncatingRemainder(dividingBy: 86400) / 3600)
        return "\(f.string(from: e))'te sona erecek (" + (days > 0 ? "\(days) gün \(hours) saat" : "\(hours) saat") + " kaldı)"
    }

    /// Bitişten 1 gün ve 2 saat önce telefona hatırlatma
    static func schedule() {
        guard let e = date else { return }
        let c = UNUserNotificationCenter.current()
        c.removePendingNotificationRequests(withIdentifiers: ["bitis1", "bitis2"])
        for (id, before, body) in [("bitis1", 86400.0, "Kadran Atölyesi yarın sona eriyor. Bugün yeniden yüklersen kesinti olmaz."),
                                   ("bitis2", 7200.0, "Kadran Atölyesi 2 saat içinde sona eriyor. Şimdi yeniden yükle.")] {
            let at = e.addingTimeInterval(-before)
            guard at > Date() else { continue }
            let n = UNMutableNotificationContent(); n.title = "Uygulama süresi"; n.body = body; n.sound = .default
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: at)
            c.add(UNNotificationRequest(identifier: id, content: n, trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
        }
    }
}
