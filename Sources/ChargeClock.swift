import SwiftUI

/// Şarjda saat göster: akşam saat şarja takılınca daima açık ekranı açar, sabah ya da pil düşmeye başlayınca kapatır.
/// Saatin şarj ekranı değiştirilemiyor ama daima açık ekran onun önüne geçiyor (Ali saatte denedi, 26 Aralık 2026).
/// Elle açılmış daima açık ekrana dokunmaz. Design: Ali Kıyak
enum ChargeClock {
    private static var ud: UserDefaults { .standard }
    static var on: Bool { get { ud.bool(forKey: "ccOn") } set { ud.set(newValue, forKey: "ccOn") } }
    static var fromMin: Int { get { ud.object(forKey: "ccFrom") as? Int ?? 21 * 60 } set { ud.set(newValue, forKey: "ccFrom") } }
    static var toMin: Int { get { ud.object(forKey: "ccTo") as? Int ?? 7 * 60 + 30 } set { ud.set(newValue, forKey: "ccTo") } }
    /// Daima açık ekranı bu ayar mı açtı
    private static var active: Bool { get { ud.bool(forKey: "ccActive") } set { ud.set(newValue, forKey: "ccActive") } }

    static func inside(_ m: Int, _ a: Int, _ b: Int) -> Bool { a <= b ? (m >= a && m < b) : (m >= a || m < b) }
    /// Son 45 dakikada pil hiç düşmeden arttıysa şarjdadır
    static func rising(_ a: [BatterySample], _ now: Date) -> Bool {
        let s = a.filter { now.timeIntervalSince($0.t) < 45 * 60 }
        guard s.count >= 2, s[s.count - 1].v > s[0].v else { return false }
        return zip(s, s.dropFirst()).allSatisfy { $0.v <= $1.v }
    }
    /// Açıldıktan sonra ulaşılan en yüksek değerden en az 2 düştüyse saat şarjdan alınmıştır
    static func dropped(_ a: [BatterySample], since: Date) -> Bool {
        let s = a.filter { $0.t >= since }
        guard let last = s.last, let top = s.map({ $0.v }).max() else { return false }
        return last.v <= top - 2
    }
    /// Uygulamadaki anahtar elle değişti: kapatıldıysa bu gece bir daha açma
    static func manual(_ value: Bool) {
        active = false
        ud.set(!value, forKey: "ccSkip")
    }

    /// Dakikada bir
    static func tick() {
        guard on || active else { return }
        let m = Model.shared, now = Date(), c = Calendar.current.dateComponents([.hour, .minute], from: now)
        let night = on && inside((c.hour ?? 0) * 60 + (c.minute ?? 0), fromMin, toMin)
        if !night { ud.set(false, forKey: "ccSkip") }
        guard m.deviceId != nil, !m.busy, !m.up.busy, !ud.bool(forKey: "facePending") else { return }
        let log = BatteryLog.all()
        if active {
            let since = ud.object(forKey: "ccAt") as? Date ?? .distantPast
            if !night || dropped(log, since: since) { send(false); return }
        } else if night, !m.aod, !ud.bool(forKey: "ccSkip"), rising(log, now) { send(true); return }
        // akşam aralığında pil 15 dakikada bir okunur ki şarj erken anlaşılsın
        guard night, active || !m.aod, now.timeIntervalSince(ud.object(forKey: "ccRead") as? Date ?? .distantPast) >= 15 * 60 - 20 else { return }
        ud.set(now, forKey: "ccRead")
        m.readBattery(quiet: true)
    }
    private static func send(_ v: Bool) {
        // saat uzaktaysa 3 dakikada bir denenir
        let now = Date()
        guard now.timeIntervalSince(ud.object(forKey: "ccTry") as? Date ?? .distantPast) >= 170 else { return }
        ud.set(now, forKey: "ccTry")
        let m = Model.shared
        guard let id = m.deviceId else { return }
        m.up.upload(id: id, file: nil, faceId: 0, weather: nil, aod: v) { ok, _ in
            guard ok else { return }
            active = v
            if v { ud.set(Date(), forKey: "ccAt") }
            m.aod = v; ud.set(v, forKey: "aod")
            Model.keepLog(v ? "Saat şarjda: daima açık ekran açıldı" : "Daima açık ekran kapatıldı (şarjda saat)")
        }
    }

    /// Denetim satırları: örnek pil kayıtlarıyla karar doğru mu
    static func check() -> [String] {
        let now = Date()
        func s(_ v: [Int], _ step: Double = 15) -> [BatterySample] { v.enumerated().map { BatterySample(t: now.addingTimeInterval(-Double(v.count - 1 - $0.offset) * step * 60), v: $0.element) } }
        let r = [rising(s([40, 52]), now), rising(s([60, 71, 71]), now), !rising(s([71, 71, 71]), now), !rising(s([60, 72, 70]), now), !rising(s([72, 70]), now), !rising(s([50]), now), !rising(s([40, 60], 50), now),
                 !dropped(s([90, 100, 99]), since: .distantPast), dropped(s([90, 100, 98]), since: .distantPast), !dropped([], since: .distantPast),
                 inside(1290, 1260, 450), inside(100, 1260, 450), !inside(450, 1260, 450), !inside(800, 1260, 450)]
        return ["SARJSAAT|" + (r.allSatisfy { $0 } ? "tamam" : "HATA") + "|" + r.map { $0 ? "1" : "0" }.joined()]
    }
}

/// Pil ve şarj sayfasındaki satırlar
struct ChargeClockRows: View {
    let acc: Color
    @State private var on = ChargeClock.on
    @State private var from = ChargeClockRows.date(ChargeClock.fromMin)
    @State private var to = ChargeClockRows.date(ChargeClock.toMin)
    private static func date(_ m: Int) -> Date { Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Date()) ?? Date() }
    private static func mins(_ d: Date) -> Int { let c = Calendar.current.dateComponents([.hour, .minute], from: d); return (c.hour ?? 0) * 60 + (c.minute ?? 0) }
    var body: some View {
        Section {
            Toggle("Şarjda saat göster", isOn: $on).tint(acc)
                .onChange(of: on) { v in ChargeClock.on = v }
            if on {
                DatePicker("Başlangıç", selection: $from, displayedComponents: .hourAndMinute)
                    .onChange(of: from) { v in ChargeClock.fromMin = ChargeClockRows.mins(v) }
                DatePicker("Bitiş", selection: $to, displayedComponents: .hourAndMinute)
                    .onChange(of: to) { v in ChargeClock.toMin = ChargeClockRows.mins(v) }
            }
        } footer: { Text("Bu saatler arasında saat şarja takılınca daima açık ekran açılır, şarj ekranının önüne geçer. Bitişte ya da saat şarjdan alınınca kapanır. Şarj, pilin artmasından anlaşılır: açılması 15–30 dakika sürebilir. \"Arka planda canlı tut\" açık olmalı.") }
    }
}
