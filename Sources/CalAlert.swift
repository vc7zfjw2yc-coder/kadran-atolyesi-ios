import EventKit
import SwiftUI
import UserNotifications

/// Yaklaşan randevu: iPhone takviminden okunur, kadranda "30 dakika sonra randevu" çıkar, randevunun adı bildirimde yazar.
/// Takvim yalnız okunur, hiçbir yere gönderilmez. Tüm gün süren etkinlikler sayılmaz. Yönetici: Ali Kıyak
enum CalAlert {
    struct Event: Codable, Equatable { var title: String, place: String, at: Date, end: Date? = nil }
    private static var ud: UserDefaults { .standard }
    private static let store = EKEventStore()
    private static var watching = false
    static var on: Bool { StripAlert.enabled.contains(.takvim) }
    /// Kaç dakika önce
    static var lead: Int { get { ud.object(forKey: "calLead") as? Int ?? 30 } set { ud.set(newValue, forKey: "calLead"); refresh() } }
    static var allowed: Bool {
        let s = EKEventStore.authorizationStatus(for: .event)
        if #available(iOS 17.0, *) { return s == .fullAccess }
        return s == .authorized
    }
    static var events: [Event] {
        get { ud.data(forKey: "calEvents").flatMap { try? JSONDecoder().decode([Event].self, from: $0) } ?? [] }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "calEvents") }
    }
    static func ask(_ done: @escaping (Bool) -> Void) {
        let end: (Bool, Error?) -> Void = { ok, _ in DispatchQueue.main.async { if ok { Smart.ask(); refresh() }; done(ok) } }
        if #available(iOS 17.0, *) { store.requestFullAccessToEvents(completion: end) } else { store.requestAccess(to: .event, completion: end) }
    }
    /// Takvim değişince ve çeyrek saatte bir: önümüzdeki 3 gün
    static func refresh() {
        let c = UNUserNotificationCenter.current(), ids = (0..<20).map { "takvim-\($0)" }
        guard on || AgendaFace.wanted, allowed else { c.removePendingNotificationRequests(withIdentifiers: ids); return }
        if !watching {
            watching = true
            NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { _ in refresh() }
        }
        ud.set(Date(), forKey: "calAt")
        let now = Date()
        let a = store.events(matching: store.predicateForEvents(withStart: now, end: now.addingTimeInterval(3 * 86400), calendars: nil))
            .filter { !$0.isAllDay && $0.status != .canceled && $0.endDate > now }.sorted { $0.startDate < $1.startDate }.prefix(20)
            .map { Event(title: $0.title ?? "Randevu", place: $0.location ?? "", at: $0.startDate, end: $0.endDate) }
        events = Array(a)
        c.removePendingNotificationRequests(withIdentifiers: ids)
        guard on else { return }
        for (i, e) in a.enumerated() {
            let left = e.at.addingTimeInterval(-Double(lead) * 60).timeIntervalSince(now)
            guard left > 5 else { continue }
            let n = UNMutableNotificationContent()
            n.title = e.title; n.body = "\(lead) dakika sonra, saat " + HealthUI.hm(e.at) + (e.place.isEmpty ? "" : ". " + e.place)
            n.sound = StripAlert.takvim.ring ? .default : nil
            c.add(UNNotificationRequest(identifier: ids[i], content: n, trigger: UNTimeIntervalNotificationTrigger(timeInterval: left, repeats: false)))
        }
    }
    static func tick() { if on || AgendaFace.wanted, Date().timeIntervalSince(ud.object(forKey: "calAt") as? Date ?? .distantPast) > 900 { refresh() } }
    /// Randevuya kalan dakika, beşer beşer: saate her dakika paket gitmesin
    static func left(_ a: [Event], _ now: Date, lead: Int) -> Int? {
        guard let e = a.first(where: { $0.at > now }) else { return nil }
        let m = e.at.timeIntervalSince(now) / 60
        guard m <= Double(lead) else { return nil }
        return min(99, Int((m / 5).rounded(.up)) * 5)
    }
}
