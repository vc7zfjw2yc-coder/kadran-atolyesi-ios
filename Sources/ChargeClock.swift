import SwiftUI

/// Daima açık ekranı kendiliğinden açıp kapatır: saat şarjdayken ve şarjda değilken ayrı ayrı gece, gündüz ya da hep.
/// Saatin şarj ekranı değiştirilemiyor ama daima açık ekran onun önüne geçiyor (Ali saatte denedi, 26 Aralık 2026).
/// Saat şarjda olduğunu söylemiyor; pilin artıp artmadığından anlaşılır. Design: Ali Kıyak
enum ChargeClock {
    enum Mode: Int, CaseIterable, Identifiable {
        case off, night, day, always
        var id: Int { rawValue }
        var title: String { ["Kapalı", "Gece", "Gündüz", "Hep"][rawValue] }
        func covers(_ isNight: Bool) -> Bool { self == .always || (self == .night && isNight) || (self == .day && !isNight) }
    }
    struct Sample: Codable, Equatable { var t: Date; var v: Int }

    private static var ud: UserDefaults { .standard }
    /// Önceki sürümün ayarı korunur
    static var chargeMode: Mode {
        get { Mode(rawValue: ud.object(forKey: "ccModeC") != nil ? ud.integer(forKey: "ccModeC") : (ud.bool(forKey: "ccOn") ? 1 : 0)) ?? .off }
        set { ud.set(newValue.rawValue, forKey: "ccModeC") }
    }
    static var freeMode: Mode {
        get { Mode(rawValue: ud.object(forKey: "ccModeF") != nil ? ud.integer(forKey: "ccModeF") : (ud.bool(forKey: "ccOn") && !ud.bool(forKey: "ccOnlyCharge") ? 1 : 0)) ?? .off }
        set { ud.set(newValue.rawValue, forKey: "ccModeF") }
    }
    static var on: Bool { chargeMode != .off || freeMode != .off }
    static var fromMin: Int { get { ud.object(forKey: "ccFrom") as? Int ?? 21 * 60 } set { ud.set(newValue, forKey: "ccFrom") } }
    static var toMin: Int { get { ud.object(forKey: "ccTo") as? Int ?? 7 * 60 + 30 } set { ud.set(newValue, forKey: "ccTo") } }
    /// Daima açık ekranı bu ayar mı açtı
    private static var active: Bool { get { ud.bool(forKey: "ccActive") } set { ud.set(newValue, forKey: "ccActive") } }
    /// Saat şarjda mı (tahmin)
    static var charging: Bool { get { ud.bool(forKey: "ccCharging") } set { ud.set(newValue, forKey: "ccCharging") } }
    static var samples: [Sample] {
        get { ud.data(forKey: "ccSamples").flatMap { try? JSONDecoder().decode([Sample].self, from: $0) } ?? [] }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "ccSamples") }
    }

    static func inside(_ m: Int, _ a: Int, _ b: Int) -> Bool { a <= b ? (m >= a && m < b) : (m >= a || m < b) }

    /// Son 45 dakikanın sonunda pil artıyorsa şarjdadır. Şarja takmadan önceki düşüş sayılmaz: sondan geriye, düşüş görülene kadar bakılır
    static func rising(_ a: [Sample], _ now: Date) -> Bool {
        let s = a.filter { now.timeIntervalSince($0.t) < 45 * 60 }
        guard let last = s.last else { return false }
        var low = last.v
        for x in s.reversed() { if x.v > low { break }; low = x.v }
        return last.v > low
    }
    /// Şarjdan alındı mı: pil düşmeye başladı ya da artık artmıyor. Dolmaya yakın yavaşladığı için %80 üstünde daha uzun beklenir, %95 üstünde artmaması sayılmaz
    static func removed(_ a: [Sample], since: Date) -> Bool {
        let s = a.filter { $0.t >= since }
        guard let last = s.last, let top = s.map({ $0.v }).max() else { return false }
        if last.v <= top - 2 { return true }
        if s.count >= 2, last.v < top, s[s.count - 2].v < top { return true }
        guard last.v < 95 else { return false }
        var first = last.t
        for x in s.reversed() { if x.v != last.v { break }; first = x.t }
        return last.t.timeIntervalSince(first) >= (last.v < 80 ? 9 : 15) * 60 - 30
    }
    /// Açık mı olmalı. Şarjda değilken pil %20'ye inince kapanır, %25'in üstüne çıkınca yine açılır
    static func want(charging: Bool, night: Bool, charge: Mode, free: Mode, active: Bool, v: Int?) -> Bool {
        if charging { return charge.covers(night) }
        guard free.covers(night) else { return false }
        guard let v = v else { return true }
        return v > (active ? 20 : 25)
    }

    /// Her pil okumasında
    static func seen(_ v: Int) {
        guard on else { return }
        let now = Date()
        var s = samples.filter { now.timeIntervalSince($0.t) < 3 * 3600 }
        s.append(Sample(t: now, v: v))
        if s.count > 80 { s.removeFirst(s.count - 80) }
        samples = s
        let at = ud.object(forKey: "ccSince") as? Date ?? .distantPast
        if charging {
            if removed(s, since: at) { charging = false; ud.set(now, forKey: "ccSince"); Model.keepLog("Saat şarjdan alındı (%\(v))") }
        } else if rising(s.filter { $0.t >= at }, now) {
            charging = true; ud.set(now, forKey: "ccSince"); Model.keepLog("Saat şarja takıldı (%\(v))")
            // saatin kendi panelinden kapatılmış olabilir, uygulama bunu bilmez: her şarja takılışta yeniden gönder
            if chargeMode.covers(isNight(now)) { active = false }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { tick() }   // sonucu beklemeden uygula
    }
    private static func isNight(_ d: Date) -> Bool {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return inside((c.hour ?? 0) * 60 + (c.minute ?? 0), fromMin, toMin)
    }
    private static var key: String { (isNight(Date()) ? "gece" : "gunduz") + (charging ? "+sarj" : "") }
    /// Uygulamadaki anahtar elle değişti: kapatıldıysa durum değişene kadar (gece/gündüz, şarj) bir daha açma
    static func manual(_ value: Bool) {
        active = false
        if value { ud.removeObject(forKey: "ccSkip") } else { ud.set(key, forKey: "ccSkip") }
    }

    /// Dakikada bir ve her pil okumasından sonra
    static func tick() {
        guard on || active else { return }
        let m = Model.shared, now = Date(), night = isNight(now)
        if ud.string(forKey: "ccSkip") != key { ud.removeObject(forKey: "ccSkip") }
        guard m.deviceId != nil, !m.busy, !m.up.busy, !ud.bool(forKey: "facePending") else { return }
        let last = samples.last.flatMap { now.timeIntervalSince($0.t) < 3 * 3600 ? $0.v : nil }
        let open = on && want(charging: charging, night: night, charge: chargeMode, free: freeMode, active: active, v: last)
        if active != open, !(open && ud.string(forKey: "ccSkip") != nil) { send(open); return }
        // şarj durumu sonucu değiştirecekse pil sık okunur: şarjdayken 3, değilken 5 dakikada bir
        guard on, chargeMode.covers(night) != freeMode.covers(night), now.timeIntervalSince(ud.object(forKey: "ccRead") as? Date ?? .distantPast) >= (charging ? 3 : 5) * 60 - 20 else { return }
        ud.set(now, forKey: "ccRead")
        m.readBattery(quiet: true)
    }
    private static func send(_ v: Bool) {
        // saat uzaktaysa 3 dakikada bir denenir
        let now = Date()
        if ud.object(forKey: "ccTryV") as? Bool == v, now.timeIntervalSince(ud.object(forKey: "ccTry") as? Date ?? .distantPast) < 170 { return }
        ud.set(now, forKey: "ccTry"); ud.set(v, forKey: "ccTryV")
        let m = Model.shared
        guard let id = m.deviceId else { return }
        m.up.upload(id: id, file: nil, faceId: 0, weather: nil, aod: v) { ok, _ in
            guard ok else { return }
            active = v
            m.aod = v; ud.set(v, forKey: "aod")
            Model.keepLog("Daima açık ekran kendiliğinden " + (v ? "açıldı" : "kapatıldı"))
        }
    }

    /// Denetim satırları: örnek pil kayıtlarıyla karar doğru mu
    static func check() -> [String] {
        let now = Date(), old = Date.distantPast
        func s(_ v: [Int], _ step: Double = 15) -> [Sample] { v.enumerated().map { Sample(t: now.addingTimeInterval(-Double(v.count - 1 - $0.offset) * step * 60), v: $0.element) } }
        var r: [Bool] = []
        r += [rising(s([40, 52]), now), rising(s([70, 68, 72]), now), rising(s([70, 60, 60, 61, 61], 6), now), rising(s([60, 71, 71]), now)]
        r += [!rising(s([71, 71, 71]), now), !rising(s([60, 72, 70]), now), !rising(s([72, 70]), now), !rising(s([50]), now), !rising(s([40, 60], 50), now)]
        r += [removed(s([60, 62, 62, 62, 62], 3), since: old), !removed(s([60, 62, 62, 62], 3), since: old), !removed(s([80, 85, 85, 85, 85], 3), since: old), removed(s([85, 85, 85, 85, 85, 85], 3), since: old)]
        r += [!removed(s([99, 100, 100, 100, 100, 100, 100], 3), since: old), !removed(s([100, 100, 99], 3), since: old), removed(s([100, 99, 99], 3), since: old), removed(s([70, 68], 3), since: old), !removed([], since: old)]
        func w(_ c: Bool, _ n: Bool, _ a: Mode, _ b: Mode, _ act: Bool = false, _ v: Int? = 60) -> Bool { want(charging: c, night: n, charge: a, free: b, active: act, v: v) }
        r += [w(true, true, .night, .off), !w(false, true, .night, .off), !w(true, false, .night, .off), w(true, false, .always, .off), w(false, false, .off, .day), !w(false, true, .off, .day)]
        r += [w(false, true, .off, .night), !w(false, true, .off, .night, false, 23), w(false, true, .off, .night, true, 23), !w(false, true, .off, .night, true, 20), w(true, true, .night, .night, true, 10), !w(true, true, .off, .off), !w(true, true, .off, .night)]
        r += [inside(1290, 1260, 450), inside(100, 1260, 450), !inside(450, 1260, 450), !inside(800, 1260, 450)]
        return ["SARJSAAT|" + (r.allSatisfy { $0 } ? "tamam" : "HATA") + "|\(r.count)|" + r.map { $0 ? "1" : "0" }.joined()]
    }
}

/// Pil ve şarj sayfasındaki satırlar
struct ChargeClockRows: View {
    let acc: Color
    @State private var charge = ChargeClock.chargeMode
    @State private var free = ChargeClock.freeMode
    @State private var from = ChargeClockRows.date(ChargeClock.fromMin)
    @State private var to = ChargeClockRows.date(ChargeClock.toMin)
    private static func date(_ m: Int) -> Date { Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Date()) ?? Date() }
    private static func mins(_ d: Date) -> Int { let c = Calendar.current.dateComponents([.hour, .minute], from: d); return (c.hour ?? 0) * 60 + (c.minute ?? 0) }
    private func options() -> some View { ForEach(ChargeClock.Mode.allCases) { m in Text(m.title).tag(m) } }
    var body: some View {
        Section {
            Picker("Şarjdayken", selection: $charge) { options() }
                .onChange(of: charge) { v in ChargeClock.chargeMode = v }
            Picker("Şarjda değilken", selection: $free) { options() }
                .onChange(of: free) { v in ChargeClock.freeMode = v }
            if charge != .off || free != .off {
                DatePicker("Gece başlar", selection: $from, displayedComponents: .hourAndMinute)
                    .onChange(of: from) { v in ChargeClock.fromMin = ChargeClockRows.mins(v) }
                DatePicker("Gündüz başlar", selection: $to, displayedComponents: .hourAndMinute)
                    .onChange(of: to) { v in ChargeClock.toMin = ChargeClockRows.mins(v) }
            }
        } header: { Text("Daima açık ekran") } footer: { Text(note) }
    }
    private var note: String {
        var s = "Seçtiğin zamanda kendiliğinden açılır, bitince kapanır. Şarjdayken şarj ekranının önüne geçer."
        if charge != .off { s += " Şarj pilin artmasından anlaşılır: takınca 5–10, alınca 10–15 dakikada fark eder." }
        if free == .day || free == .always { s += " Gündüz açık kalırsa saatin pili çok daha çabuk biter." }
        if free != .off { s += " Pil %20'ye inerse kapanır." }
        return s + " \"Arka planda canlı tut\" açık olmalı."
    }
}
