import SwiftUI

/// Gece daima açık ekran: seçilen saatte açılır, sabah kapanır. İstenirse yalnız saat şarjdayken açılır (pil düşmeye başlayınca kapanır).
/// Saatin şarj ekranı değiştirilemiyor ama daima açık ekran onun önüne geçiyor (Ali saatte denedi, 26 Aralık 2026).
/// Elle kapatılırsa o gece bir daha açmaz. Design: Ali Kıyak
enum ChargeClock {
    private static var ud: UserDefaults { .standard }
    static var on: Bool { get { ud.bool(forKey: "ccOn") } set { ud.set(newValue, forKey: "ccOn") } }
    /// Kapalıysa şarja bakmadan saatinde açılır
    static var onlyCharging: Bool { get { ud.bool(forKey: "ccOnlyCharge") } set { ud.set(newValue, forKey: "ccOnlyCharge") } }
    static var fromMin: Int { get { ud.object(forKey: "ccFrom") as? Int ?? 21 * 60 } set { ud.set(newValue, forKey: "ccFrom") } }
    static var toMin: Int { get { ud.object(forKey: "ccTo") as? Int ?? 7 * 60 + 30 } set { ud.set(newValue, forKey: "ccTo") } }
    /// Daima açık ekranı bu ayar mı açtı
    private static var active: Bool { get { ud.bool(forKey: "ccActive") } set { ud.set(newValue, forKey: "ccActive") } }

    static func inside(_ m: Int, _ a: Int, _ b: Int) -> Bool { a <= b ? (m >= a && m < b) : (m >= a || m < b) }
    /// Son 45 dakikanın sonunda pil artıyorsa şarjdadır. Şarja takmadan önceki düşüş sayılmaz: sondan geriye, düşüş görülene kadar bakılır
    static func rising(_ a: [BatterySample], _ now: Date) -> Bool {
        let s = a.filter { now.timeIntervalSince($0.t) < 45 * 60 }
        guard let last = s.last else { return false }
        var low = last.v
        for x in s.reversed() { if x.v > low { break }; low = x.v }
        return last.v > low
    }
    /// Açıldıktan sonra ulaşılan en yüksek değerden en az 2 düştüyse saat şarjdan alınmıştır
    static func dropped(_ a: [BatterySample], since: Date) -> Bool {
        let s = a.filter { $0.t >= since }
        guard let last = s.last, let top = s.map({ $0.v }).max() else { return false }
        return last.v <= top - 2
    }
    /// Açık mı olmalı. Şarja bakılmıyorsa: saat şarjda değilken pil %20'ye inince kapanır, %25'in üstüne çıkınca yine açılır
    static func want(charge: Bool, active: Bool, rising: Bool, dropped: Bool, v: Int?) -> Bool {
        if charge { return active ? !dropped : rising }
        guard let v = v, !rising else { return true }
        return v > (active ? 20 : 25)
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
        let last = log.last.flatMap { now.timeIntervalSince($0.t) < 3 * 3600 ? $0.v : nil }
        let open = night && want(charge: onlyCharging, active: active, rising: rising(log, now), dropped: dropped(log, since: ud.object(forKey: "ccAt") as? Date ?? .distantPast), v: last)
        if active {
            if !open { send(false); return }
        } else if open, !ud.bool(forKey: "ccSkip") { send(true); return }
        // akşam aralığında pil 5 dakikada bir okunur ki şarj erken anlaşılsın
        guard night, onlyCharging, !ud.bool(forKey: "ccSkip"), now.timeIntervalSince(ud.object(forKey: "ccRead") as? Date ?? .distantPast) >= (active ? 15 : 5) * 60 - 20 else { return }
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
            Model.keepLog(v ? "Gece ayarı: daima açık ekran açıldı" : "Gece ayarı: daima açık ekran kapatıldı")
        }
    }

    /// Denetim satırları: örnek pil kayıtlarıyla karar doğru mu
    static func check() -> [String] {
        let now = Date()
        func s(_ v: [Int], _ step: Double = 15) -> [BatterySample] { v.enumerated().map { BatterySample(t: now.addingTimeInterval(-Double(v.count - 1 - $0.offset) * step * 60), v: $0.element) } }
        let r: [Bool] = [rising(s([40, 52]), now), rising(s([70, 68, 72]), now), rising(s([70, 60, 60, 61, 61], 6), now), rising(s([60, 71, 71]), now), !rising(s([71, 71, 71]), now), !rising(s([60, 72, 70]), now), !rising(s([72, 70]), now), !rising(s([50]), now), !rising(s([40, 60], 50), now),
                 !dropped(s([90, 100, 99]), since: .distantPast), dropped(s([90, 100, 98]), since: .distantPast), !dropped([], since: .distantPast),
                 want(charge: false, active: false, rising: false, dropped: false, v: 60), want(charge: false, active: false, rising: false, dropped: false, v: nil), !want(charge: false, active: false, rising: false, dropped: false, v: 23),
                 want(charge: false, active: true, rising: false, dropped: true, v: 23), !want(charge: false, active: true, rising: false, dropped: false, v: 20), want(charge: false, active: true, rising: true, dropped: false, v: 12),
                 !want(charge: true, active: false, rising: false, dropped: false, v: 60), want(charge: true, active: false, rising: true, dropped: false, v: 60), !want(charge: true, active: true, rising: false, dropped: true, v: 60),
                 inside(1290, 1260, 450), inside(100, 1260, 450), !inside(450, 1260, 450), !inside(800, 1260, 450)]
        return ["SARJSAAT|" + (r.allSatisfy { $0 } ? "tamam" : "HATA") + "|" + r.map { $0 ? "1" : "0" }.joined()]
    }
}

/// Pil ve şarj sayfasındaki satırlar
struct ChargeClockRows: View {
    let acc: Color
    @State private var on = ChargeClock.on
    @State private var only = ChargeClock.onlyCharging
    @State private var from = ChargeClockRows.date(ChargeClock.fromMin)
    @State private var to = ChargeClockRows.date(ChargeClock.toMin)
    private static func date(_ m: Int) -> Date { Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Date()) ?? Date() }
    private static func mins(_ d: Date) -> Int { let c = Calendar.current.dateComponents([.hour, .minute], from: d); return (c.hour ?? 0) * 60 + (c.minute ?? 0) }
    var body: some View {
        Section {
            Toggle("Gece daima açık ekran", isOn: $on).tint(acc)
                .onChange(of: on) { v in ChargeClock.on = v }
            if on {
                DatePicker("Başlangıç", selection: $from, displayedComponents: .hourAndMinute)
                    .onChange(of: from) { v in ChargeClock.fromMin = ChargeClockRows.mins(v) }
                DatePicker("Bitiş", selection: $to, displayedComponents: .hourAndMinute)
                    .onChange(of: to) { v in ChargeClock.toMin = ChargeClockRows.mins(v) }
                Toggle("Yalnız şarjdayken", isOn: $only).tint(acc)
                    .onChange(of: only) { v in ChargeClock.onlyCharging = v }
            }
        } footer: { Text(!on || !only ? "Başlangıçta açılır, bitişte kapanır. Şarjdayken şarj ekranının önüne geçer. Saat şarjda değilken pil %20'ye inerse kapanır. \"Arka planda canlı tut\" açık olmalı."
            : "Bu saatler arasında saat şarja takılınca açılır, şarjdan alınınca kapanır. Şarj, pilin artmasından anlaşılır: açılması 5–15 dakika sürebilir. \"Arka planda canlı tut\" açık olmalı.") }
    }
}
