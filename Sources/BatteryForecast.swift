import SwiftUI
import UserNotifications

/// Saatin pili ne zaman biter, günde ne kadar gidiyor, sabaha yeter mi, normalden hızlı mı bitiyor. Yönetici: Ali Kıyak
enum BatteryForecast {
    private static var ud: UserDefaults { .standard }

    // MARK: Hız

    /// Boşalma aralıkları (şarj ve uzun boşluklar sayılmaz): saatte yüzde kaç. Yeterli kayıt yoksa nil
    private static func rate(_ a: [BatterySample], from: Date, to: Date, minHours: Double, hours: ClosedRange<Int>? = nil) -> Double? {
        guard a.count > 1 else { return nil }
        var h = 0.0, drop = 0.0
        for i in 1..<a.count {
            let x = a[i - 1], y = a[i]
            let dt = y.t.timeIntervalSince(x.t) / 3600
            guard x.t >= from, y.t <= to, dt > 0, dt <= 2, y.v <= x.v else { continue }
            if let r = hours, !r.contains(Calendar.current.component(.hour, from: x.t)) { continue }
            h += dt; drop += Double(x.v - y.v)
        }
        return h >= minHours ? drop / h : nil
    }

    /// Bitiş tahmini için hız: son şarjdan beri; şarjdan yeni çıktıysa son günlerin ortalaması
    static func drain(_ a: [BatterySample]) -> Double? {
        if let d = BatteryLog.drainPerHour(a), d > 0 { return d }
        let now = Date()
        if let r = rate(a, from: now.addingTimeInterval(-7 * 86400), to: now, minHours: 12), r > 0 { return r }
        if let days = BatteryHealth.avgDays(BatteryHealth.all().suffix(3)), days > 0 { return 100 / (days * 24) }
        return nil
    }

    /// Pilin biteceği an (son okumadan hesaplanır); şarjdayken ya da kayıt azken nil
    static func end(_ a: [BatterySample]) -> Date? {
        guard let l = a.last, !BatteryLog.charging(a) else { return nil }
        // pil her aralıkta aynı hızla inmiyor: önce harita, yoksa ortalama hız
        if let h = BatteryCurve.hours(a, from: l.v) { return l.t.addingTimeInterval(h * 3600) }
        guard let d = drain(a) else { return nil }
        return l.t.addingTimeInterval(Double(l.v) / d * 3600)
    }

    // MARK: Yazılar

    private static func fmt(_ f: String, _ d: Date) -> String {
        let df = DateFormatter(); df.locale = Locale(identifier: "tr_TR"); df.dateFormat = f
        return df.string(from: d)
    }
    /// En yakın 10 dakika: tahmine dakikası dakikasına saat yazılmasın
    private static func round10(_ d: Date) -> Date { Date(timeIntervalSince1970: (d.timeIntervalSince1970 / 600).rounded() * 600) }

    static func left(_ sec: TimeInterval) -> String {
        let h = sec / 3600
        if h >= 36 {
            let t = String(format: "%.1f", (h / 24 * 2).rounded() / 2).replacingOccurrences(of: ".0", with: "").replacingOccurrences(of: ".", with: ",")
            return "yaklaşık \(t) gün"
        }
        let m = max(5, Int((sec / 600).rounded()) * 10)
        if m < 60 { return "yaklaşık \(m) dk" }
        return "yaklaşık \(m / 60) saat" + (m % 60 > 0 ? " \(m % 60) dk" : "")
    }

    /// Saatim kutusundaki iki satır
    static func lines(_ a: [BatterySample]) -> (title: String, sub: String) {
        guard let l = a.last else { return ("Bitiş tahmini hazırlanıyor", "Saat bağlanınca pil okunur") }
        if BatteryLog.charging(a) {
            if l.v >= 100 { return ("Pil dolu", "Saati şarjdan alabilirsin") }
            guard let r = BatteryLog.chargePerHour(a), r > 0 else { return ("Şarj oluyor", "Dolacağı saat hesaplanıyor") }
            // son %10 genelde yavaşlar
            let h = Double(max(0, 90 - l.v)) / r + Double(min(100 - l.v, 10)) / (r / 2)
            let at = max(l.t.addingTimeInterval(h * 3600), Date().addingTimeInterval(300))
            return (fmt("HH:mm", at) + " gibi dolar", "Şarj oluyor, " + left(at.timeIntervalSinceNow))
        }
        guard let e = end(a) else { return ("Bitiş tahmini hazırlanıyor", "Birkaç saat daha pil kaydı gerekiyor") }
        let s = e.timeIntervalSinceNow
        if s <= 0 { return ("Pil bitmiş olabilir", "Son okuma: " + fmt("d MMMM HH:mm", l.t) + ", %\(l.v)") }
        if s < 36 * 3600 { return (fmt("d MMMM EEEE HH:mm", round10(e)) + " gibi biter", left(s) + " kaldı") }
        let h = Calendar.current.component(.hour, from: e)
        let part = h < 5 ? "gece" : h < 11 ? "sabah" : h < 14 ? "öğlen" : h < 18 ? "öğleden sonra" : h < 23 ? "akşam" : "gece"
        return (fmt("d MMMM EEEE", e) + " " + part + " biter", left(s) + " kaldı")
    }

    /// Günlük harcama: bugün, dün ve önceki 7 günün ortalaması (yüzde)
    static func daily(_ a: [BatterySample]) -> (today: Int?, yesterday: Int?, week: Int?) {
        let cal = Calendar.current
        let t0 = cal.startOfDay(for: Date())
        var drop: [Date: Double] = [:], hrs: [Date: Double] = [:]
        if a.count > 1 {
            for i in 1..<a.count {
                let x = a[i - 1], y = a[i]
                let dt = y.t.timeIntervalSince(x.t)
                guard dt > 0, dt <= 12 * 3600, y.v <= x.v else { continue }
                var t = x.t
                while t < y.t {
                    let day = cal.startOfDay(for: t)
                    guard let next = cal.date(byAdding: .day, value: 1, to: day) else { break }
                    let e = min(next, y.t), part = e.timeIntervalSince(t)
                    drop[day, default: 0] += Double(x.v - y.v) * part / dt
                    hrs[day, default: 0] += part / 3600
                    t = e
                }
            }
        }
        func day(_ n: Int) -> Date { cal.date(byAdding: .day, value: -n, to: t0) ?? t0 }
        // yarım kalmış günler ortalamayı bozmasın
        let full = (1...7).map(day).filter { (hrs[$0] ?? 0) >= 12 }.compactMap { drop[$0] }
        let y = day(1)
        return (hrs[t0] == nil ? nil : Int((drop[t0] ?? 0).rounded()),
                (hrs[y] ?? 0) >= 6 ? Int((drop[y] ?? 0).rounded()) : nil,
                full.isEmpty ? nil : Int((full.reduce(0, +) / Double(full.count)).rounded()))
    }

    // MARK: Uyarılar

    static func dayKey(_ d: Date) -> String { fmt("yyyy-MM-dd", d) }
    /// Tahmini bitişin yazılacak saati
    static func clock(_ d: Date) -> String { fmt("HH:mm", round10(d)) }
    /// Akşam sorulan "sabaha yeter mi", sabah sorulan "akşama yeter mi"
    enum Kind: CaseIterable {
        case night, day
        var id: String { self == .night ? "pil-sabah" : "pil-aksam" }
        var title: String { self == .night ? "Pil sabaha yetmez" : "Pil akşama yetmez" }
        var tail: String { self == .night ? "Yatmadan şarj et." : "Çıkmadan şarj et." }
        var on: Bool { self == .night ? nightOn : dayOn }
        /// Günün kaçıncı dakikasında bakılır
        var at: Int { self == .night ? eveMin : dayMin }
        /// Bugünün bildirimi kuruldu / uyarı kadranı gösterildi
        var setKey: String { self == .night ? "sBatNightSet" : "sBatDaySet" }
        var faceKey: String { self == .night ? "faDay" : "faDayAm" }
        /// Pilin yetmesi gereken an
        var deadline: Date {
            let cal = Calendar.current, now = Date()
            if self == .day { return cal.date(bySettingHour: dayUntil / 60, minute: dayUntil % 60, second: 0, of: now) ?? now }
            let t = cal.date(byAdding: .day, value: 1, to: now) ?? now.addingTimeInterval(86400)
            return cal.date(bySettingHour: mornMin / 60, minute: mornMin % 60, second: 0, of: t) ?? t
        }
        func body(_ end: Date) -> String { "Pil \(clock(end)) gibi biter. " + tail }
    }
    /// Pil yetmesi gereken andan önce bitecekse bitiş anı, yetecekse nil
    static func shortfall(_ a: [BatterySample], _ k: Kind) -> Date? {
        let now = Date()
        guard let e = end(a), let l = a.last, now.timeIntervalSince(l.t) < 6 * 3600, e > now, e < k.deadline else { return nil }
        return e
    }

    static var nightOn: Bool { ud.object(forKey: "sBatNight") as? Bool ?? true }
    static var fastOn: Bool { ud.object(forKey: "sBatFast") as? Bool ?? true }
    static var eveMin: Int { ud.object(forKey: "sBatEve") as? Int ?? 21 * 60 }
    static var dayOn: Bool { ud.object(forKey: "sBatDay") as? Bool ?? true }
    static var dayMin: Int { ud.object(forKey: "sBatDayAt") as? Int ?? 8 * 60 }
    static var dayUntil: Int { ud.object(forKey: "sBatDayUntil") as? Int ?? 21 * 60 }
    static var mornMin: Int { ud.object(forKey: "sBatMorn") as? Int ?? 8 * 60 }

    /// Her pil okumasında: iki uyarıya bakar
    static func check() {
        let a = BatteryLog.all()
        for k in Kind.allCases { plan(a, k) }
        fast(a)
    }

    /// Bildirim bakılacak saate önceden kurulur, her okumada yenilenir: uygulama o an uyuyor olsa da vaktinde gelir
    private static func plan(_ a: [BatterySample], _ k: Kind) {
        let cal = Calendar.current, now = Date(), today = dayKey(now)
        func drop() { UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [k.id]) }
        guard let at = cal.date(bySettingHour: k.at / 60, minute: k.at % 60, second: 0, of: now) else { return }
        if now >= at, ud.string(forKey: k.setKey) == today {   // bugünkü geldi; şarja takıldıysa bekleyeni sil
            if BatteryLog.charging(a) { drop() }
            return
        }
        // bakılacak saatten önce bitecekse az pil uyarısı zaten gelir
        guard k.on, let e = shortfall(a, k), now >= at || e > at else { drop(); ud.removeObject(forKey: k.setKey); return }
        if now < at {
            // uyarı ekranı kaplayacaksa bildirim yedektir: kadran gidemezse birkaç dakika sonra gelir
            Smart.notify(k.id, k.title, k.body(e), at: FaceAlert.on && KeepAwake.on ? at.addingTimeInterval(Double(FaceAlert.fallback) * 60) : at)
        } else {
            guard now < at.addingTimeInterval(3 * 3600) else { return }
            Smart.notify(k.id, k.title, k.body(e), at: nil)
        }
        ud.set(today, forKey: k.setKey)
    }

    /// Son 3 saat, önceki günlerin en az iki katıysa günde bir kez
    private static func fast(_ a: [BatterySample]) {
        let now = Date(), today = fmt("yyyy-MM-dd", now)
        guard fastOn, ud.string(forKey: "sBatFastDay") != today, let first = a.first, now.timeIntervalSince(first.t) >= 3 * 86400 else { return }
        let cut = now.addingTimeInterval(-3 * 3600)
        let last = a.filter { $0.t >= cut }
        guard last.count > 2, zip(last, last.dropFirst()).allSatisfy({ $0.v >= $1.v }) else { return }   // arada şarj yok
        // gündüzü gündüzle, geceyi geceyle karşılaştır
        let h = Calendar.current.component(.hour, from: now)
        let same: ClosedRange<Int> = h >= 8 ? 8...23 : 0...7
        guard let r = rate(a, from: cut, to: now, minHours: 2),
              let normal = rate(a, from: now.addingTimeInterval(-7 * 86400), to: cut, minHours: 24, hours: same),
              r >= 3, r >= normal * 2 else { return }
        ud.set(today, forKey: "sBatFastDay")
        func n(_ d: Double) -> String { String(format: d >= 9.95 ? "%.0f" : "%.1f", d).replacingOccurrences(of: ".0", with: "").replacingOccurrences(of: ".", with: ",") }
        var body = "Saatte %\(n(r)) düşüyor, normalde %\(n(normal))."
        if let f = FaceUse.all().last?.n, !f.isEmpty { body += " Saatteki kadran: \(f)." }
        Smart.notify("pil-hizli", "Pil normalden hızlı bitiyor", body, at: nil)
    }
}

/// Akıllı özellikler sayfasındaki ayarlar
struct BatteryAlertRows: View {
    let acc: Color
    @AppStorage("sBatNight") private var night = true
    @AppStorage("sBatFast") private var fast = true
    @AppStorage("sBatEve") private var eve = 21 * 60
    @AppStorage("sBatMorn") private var morn = 8 * 60
    @AppStorage("sBatDay") private var day = true
    @AppStorage("sBatDayAt") private var dayAt = 8 * 60
    @AppStorage("sBatDayUntil") private var dayUntil = 21 * 60
    init(acc: Color) { self.acc = acc }

    private func time(_ b: Binding<Int>) -> Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: b.wrappedValue / 60, minute: b.wrappedValue % 60, second: 0, of: Date()) ?? Date() },
                set: { d in
                    let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                    b.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0)
                })
    }
    /// Ayar değişince bu akşamın bildirimi yeniden kurulsun
    private func again() {
        Smart.ask()
        BatteryForecast.check()
    }

    @ViewBuilder var body: some View {
        Section {
            Toggle("Pil sabaha yetmezse haber ver", isOn: $night).tint(acc)
            if night {
                DatePicker("Akşam kaçta bakılsın", selection: time($eve), displayedComponents: .hourAndMinute)
                DatePicker("Sabah kaça kadar yetmeli", selection: time($morn), displayedComponents: .hourAndMinute)
            }
            Toggle("Pil akşama yetmezse haber ver", isOn: $day).tint(acc)
            if day {
                DatePicker("Sabah kaçta bakılsın", selection: time($dayAt), displayedComponents: .hourAndMinute)
                DatePicker("Akşam kaça kadar yetmeli", selection: time($dayUntil), displayedComponents: .hourAndMinute)
            }
            if night || day { FaceAlertRows(acc: acc) }
        } header: { Text("Saatin pili yetecek mi") } footer: { Text("Yalnız yetmeyecekse haber verir.") }
        Section {
            fastRow
        } footer: { Text("Pil her zamankinin iki katı hızla düşerse, günde en fazla bir kez. En az 3 günlük kayıt gerekir.") }
    }
    private var fastRow: some View {
        Toggle("Pil hızlı bitiyorsa haber ver", isOn: $fast).tint(acc)
        .onChange(of: night) { _ in again() }
        .onChange(of: eve) { _ in again() }
        .onChange(of: morn) { _ in again() }
        .onChange(of: day) { _ in again() }
        .onChange(of: dayAt) { _ in again() }
        .onChange(of: dayUntil) { _ in again() }
    }
}

/// Saatim kutusunun altı: bitiş tahmini ve günlük harcama. Ayrı görünüm: kayıtlar ana sayfanın her çiziminde yeniden okunmasın
struct BatteryRows: View {
    let battery: Int?
    let stamp: Date?
    @Binding var open: Bool
    private static let green = Color(red: 0.19, green: 0.82, blue: 0.35)
    init(battery: Int?, stamp: Date?, open: Binding<Bool>) { self.battery = battery; self.stamp = stamp; self._open = open }

    var body: some View {
        TimelineView(.periodic(from: Date(), by: 60)) { _ in rows }
    }

    private var rows: some View {
        let a = BatteryLog.all()
        let t = BatteryForecast.lines(a), d = BatteryForecast.daily(a)
        let v = battery ?? a.last?.v ?? 100, chg = BatteryLog.charging(a)
        return VStack(spacing: 13) {
            Rectangle().fill(Color.tone(0.24)).frame(height: 0.7)
            Button { open = true } label: {
                HStack(spacing: 13) {
                    Image(systemName: chg ? "bolt.fill" : "hourglass").font(.system(size: 19, weight: .semibold))
                        .foregroundColor(chg ? BatteryRows.green : BatteryView.tone(v)).frame(width: 26)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(t.title).font(.system(size: 16.5, weight: .semibold)).foregroundColor(.uiInk).lineLimit(1).minimumScaleFactor(0.75)
                        Text(t.sub).font(.system(size: 14)).foregroundColor(Color.tone(0.7)).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Rectangle().fill(Color.tone(0.24)).frame(height: 0.7)
            HStack(spacing: 0) {
                dayCell("Bugün", d.today)
                dayCell("Dün", d.yesterday)
                dayCell("7 gün ort.", d.week)
            }
        }
    }
    private func dayCell(_ name: String, _ v: Int?) -> some View {
        VStack(spacing: 3) {
            Text(name).font(.system(size: 13)).foregroundColor(Color.tone(0.7))
            Text(v.map { "%\($0)" } ?? "—").font(.system(size: 19, weight: .bold)).foregroundColor(.uiInk)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine).accessibilityLabel("\(name) pil harcaması " + (v.map { "yüzde \($0)" } ?? "bilinmiyor"))
    }
}
