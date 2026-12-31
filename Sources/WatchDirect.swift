import UIKit
import UserNotifications

/// Uygulamanın kendi uyarıları (yağmur, saatin pili, sabah özeti) önce doğrudan saate gönderilir. iPhone'un bildirim paylaşımı bazen
/// saate ulaşmıyordu. Telefon bildirimi 100 saniye sonraya kurulur, saate gidince iptal edilir: iki kez gelmez, gidemezse yine haber verir.
/// Yönetici: Ali Kıyak
enum WatchDirect {
    struct Plan: Codable { var id: String, title: String, body: String, at: Date }
    static let ids: Set<String> = ["yagmur", "saat-pil", "sabah", "deprem", "dinlenme"], late = 100.0
    private static let key = "watchDirect"
    private static var sending = false
    static var list: [Plan] {
        get { (UserDefaults.standard.data(forKey: key)).flatMap { try? JSONDecoder().decode([Plan].self, from: $0) } ?? [] }
        set { if let d = try? JSONEncoder().encode(newValue) { UserDefaults.standard.set(d, forKey: key) } }
    }
    static func covers(_ id: String) -> Bool { ids.contains(id) && KeepAwake.on && Model.shared.deviceId != nil }
    /// Vakti gelmiş ama henüz gitmemiş uyarı: yeniden kurulmasın
    static func waiting(_ id: String) -> Bool { list.contains { $0.id == id && $0.at <= Date() && Date().timeIntervalSince($0.at) < late } }
    static func plan(_ id: String, _ title: String, _ body: String, _ at: Date) {
        list = list.filter { $0.id != id } + [Plan(id: id, title: title, body: body, at: at)]
        let left = at.timeIntervalSinceNow
        if left < 120 { DispatchQueue.main.asyncAfter(deadline: .now() + max(1, left + 1)) { tick() } }
    }
    static func cancel(_ id: String) { if list.contains(where: { $0.id == id }) { list = list.filter { $0.id != id } } }

    /// Dakikalık kontrol; saat meşgulse 10 saniyede bir yeniden denenir
    static func tick() {
        let now = Date()
        let old = list, keep = old.filter { now.timeIntervalSince($0.at) < late - 8 }
        if keep.count != old.count { list = keep }   // süresi geçti: telefon bildirimi haber verir
        guard !sending, let p = keep.first(where: { $0.at <= now }) else { return }
        // uykuda saate gitmez; zamanı gelince telefonun bildirimi haber verir
        if SleepMode.on, SleepMode.mute { return }
        let m = Model.shared
        guard let id = m.deviceId else { return }
        func again() { DispatchQueue.main.asyncAfter(deadline: .now() + 10) { tick() } }
        guard !m.busy, !m.up.busy else { again(); return }
        sending = true
        m.up.upload(id: id, file: nil, faceId: 0, notice: (p.title, p.body)) { ok, why in
            sending = false
            Model.keepLog(ok ? "Uyarı saate gitti: \(p.title)" : "Uyarı saate gitmedi (\(p.title)): \(why)")
            if ok {
                cancel(p.id)
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [p.id])
                if !list.isEmpty { tick() }
            } else { again() }
        }
    }
}
