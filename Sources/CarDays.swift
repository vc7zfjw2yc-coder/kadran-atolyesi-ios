import SwiftUI
import UIKit
import UserNotifications

@_silgen_name("notify_register_check") private func nRegister(_ name: UnsafePointer<CChar>, _ token: UnsafeMutablePointer<Int32>) -> UInt32
@_silgen_name("notify_set_state") private func nSet(_ token: Int32, _ state: UInt64) -> UInt32
@_silgen_name("notify_get_state") private func nGet(_ token: Int32, _ state: UnsafeMutablePointer<UInt64>) -> UInt32
@_silgen_name("notify_post") private func nPost(_ name: UnsafePointer<CChar>) -> UInt32

/// Muayene, sigorta ve kasko günleri Araçlarım'dan telefonun içinde geçer (park yeri gibi): 64 bitlik sayıda üç tarih,
/// her biri 1 Ocak 2020'den beri gün, 16 bit; 0: yazılmamış. Yönetici: Ali Kıyak
enum GunKopru {
    static let ad = "com.alikiyak.aracgun"
    private static let token: Int32 = { var t: Int32 = -1; return nRegister(ad, &t) == 0 ? t : -1 }()
    private static let im: UInt64 = 91
    static func yaz(_ g: [Int]) {
        guard token >= 0, g.count == 3 else { return }
        var v = im << 57
        for (i, x) in g.enumerated() { v |= UInt64(max(0, min(65535, x))) << UInt64(i * 16) }
        _ = nSet(token, v); _ = nPost(ad)
    }
    static func oku() -> [Int]? {
        var v: UInt64 = 0
        guard token >= 0, nGet(token, &v) == 0, v >> 57 == im else { return nil }
        return (0..<3).map { Int(v >> UInt64($0 * 16) & 0xffff) }
    }
}

enum CarDays {
    private static var ud: UserDefaults { .standard }
    static let names = ["Muayene", "Trafik sigortası", "Kasko"], icons = ["checkmark.seal.fill", "shield.fill", "car.fill"], leads = [30, 7, 1]
    private static let to = ["Muayeneye", "Sigortanın bitmesine", "Kaskonun bitmesine"]
    static var days: [Int] { get { let a = ud.array(forKey: "carDays") as? [Int] ?? []; return a.count == 3 ? a : [0, 0, 0] } set { ud.set(newValue, forKey: "carDays") } }
    /// Kaç gün kala haber verilecek. Başta kapalı: Araçlarım bu günlerde zaten kendisi bildirim gönderiyor
    static var on: Set<Int> { get { Set(ud.array(forKey: "carDaysOn") as? [Int] ?? []) } set { ud.set(Array(newValue), forKey: "carDaysOn"); plan() } }
    static func date(_ n: Int) -> Date? {
        guard n > 0, let z = Calendar.current.date(from: DateComponents(year: 2020, month: 1, day: 1)) else { return nil }
        return Calendar.current.date(byAdding: .day, value: n, to: z)
    }
    static func left(_ n: Int, _ now: Date = Date()) -> Int? {
        let c = Calendar.current
        return date(n).flatMap { c.dateComponents([.day], from: c.startOfDay(for: now), to: $0).day }
    }
    static func pull() {
        guard let g = GunKopru.oku(), g != days else { return }
        days = g; plan()
        Model.keepLog("Araç günleri Araçlarım'dan alındı")
        Model.shared.objectWillChange.send()
    }
    static func listen() {
        pull()
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, _, _, _ in DispatchQueue.main.async { CarDays.pull() } }, GunKopru.ad as CFString, nil, .deliverImmediately)
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in pull() }
    }
    /// Bildirimler önceden kurulur, uygulama kapalıyken de gelir (sabah 10:00)
    static func plan() {
        let c = UNUserNotificationCenter.current(), cal = Calendar.current, g = days, l = on
        c.removePendingNotificationRequests(withIdentifiers: (0..<3).flatMap { i in leads.map { "arac-\(i)-\($0)" } })
        guard !l.isEmpty else { return }
        c.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            guard ok else { return }
            let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM"
            for (i, n) in g.enumerated() {
                guard let e = date(n) else { continue }
                for k in leads where l.contains(k) {
                    guard let d = cal.date(byAdding: .day, value: -k, to: e), let at = cal.date(bySettingHour: 10, minute: 0, second: 0, of: d), at > Date() else { continue }
                    let q = UNMutableNotificationContent()
                    q.title = "\(to[i]) \(k) gün kaldı"; q.body = "Son gün \(f.string(from: e))"; q.sound = .default
                    c.add(UNNotificationRequest(identifier: "arac-\(i)-\(k)", content: q, trigger: UNCalendarNotificationTrigger(dateMatching: cal.dateComponents([.year, .month, .day, .hour, .minute], from: at), repeats: false)))
                }
            }
        }
    }
    static var short: String {
        guard let a = days.enumerated().compactMap({ i, n in left(n).map { (i, $0) } }).min(by: { $0.1 < $1.1 }) else { return "Muayene, sigorta, kasko" }
        return names[a.0] + (a.1 < 0 ? " geçti" : a.1 == 0 ? " bugün" : " \(a.1) gün")
    }
}

struct CarDaysPage: View {
    @ObservedObject var m: Model
    @State private var on = CarDays.on
    init(m: Model) { self.m = m }
    private func text(_ n: Int) -> (String, Color) {
        guard let d = CarDays.left(n) else { return ("Yazılmamış", .gray) }
        return d < 0 ? ("\(-d) gün geçti", .red) : d == 0 ? ("Bugün", .red) : ("\(d) gün kaldı", d <= 7 ? .red : d <= 30 ? .orange : .gray)
    }
    var body: some View {
        let g = CarDays.days, f: DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM yyyy"; return f }()
        Form {
            CarCostSection()
            Section {
                ForEach(0..<3, id: \.self) { i in
                    HStack(spacing: 12) {
                        Image(systemName: CarDays.icons[i]).foregroundColor(ContentView.violet).frame(width: 26)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(CarDays.names[i])
                            if let d = CarDays.date(g[i]) { Text(f.string(from: d)).font(.subheadline).foregroundColor(.gray) }
                        }
                        Spacer()
                        Text(text(g[i]).0).fontWeight(.medium).foregroundColor(text(g[i]).1)
                    }
                }
            } header: { Text("Günler") } footer: { Text(g == [0, 0, 0] ? "Araçlarım'ın son sürümünü kurup Fatura Takip'i bir kez aç, tarihler buraya gelir." : "Tarihler Araçlarım'dan kendiliğinden gelir, orada değiştirilir.") }
            Section {
                ForEach(CarDays.leads, id: \.self) { k in
                    Toggle("\(k) gün kala", isOn: Binding(get: { on.contains(k) }, set: { v in if v { on.insert(k) } else { on.remove(k) }; CarDays.on = on })).tint(ContentView.violet)
                }
            } header: { Text("Buradan da haber versin") } footer: { Text("Araçlarım bu günlerde zaten bildirim gönderir. Burada da açarsan iki kez gelir.") }
        }
    }
}
