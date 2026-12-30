import SwiftUI

/// Daima açık ekranı kendiliğinden açıp kapatır: saat şarjdayken ve şarjda değilken ayrı ayrı seçilen saat aralıklarında.
/// Saatin şarj ekranı değiştirilemiyor ama daima açık ekran onun önüne geçiyor (Ali saatte denedi, 26 Aralık 2026).
/// Saat şarjda olduğunu söylemiyor; pilin artıp artmadığından anlaşılır. Yönetici: Ali Kıyak
enum ChargeClock {
    /// Saat aralığı (gece yarısından dakika). Başlangıç ve bitiş aynıysa bütün gün
    struct Span: Codable, Equatable {
        var from: Int, to: Int
        func has(_ m: Int) -> Bool { from == to || ChargeClock.inside(m, from, to) }
        var text: String {
            func f(_ m: Int) -> String { String(format: "%02d:%02d", m / 60, m % 60) }
            return from == to ? "Bütün gün" : f(from) + "–" + f(to)
        }
    }
    struct Sample: Codable, Equatable { var t: Date; var v: Int }

    private static var ud: UserDefaults { .standard }
    /// Önceki sürümün gece / gündüz / hep seçimi saat aralığına çevrilir
    static func old(_ mode: Int, _ from: Int, _ to: Int) -> [Span] {
        switch mode { case 1: return [Span(from: from, to: to)]; case 2: return [Span(from: to, to: from)]; case 3: return [Span(from: 0, to: 0)]; default: return [] }
    }
    private static func load(_ k: String, _ mode: () -> Int) -> [Span] {
        if let d = ud.data(forKey: k), let v = try? JSONDecoder().decode([Span].self, from: d) { return v }
        return old(mode(), ud.object(forKey: "ccFrom") as? Int ?? 21 * 60, ud.object(forKey: "ccTo") as? Int ?? 7 * 60 + 30)
    }
    /// Şarjdayken; boşsa kapalı
    static var charge: [Span] {
        get { load("ccSpansC") { ud.object(forKey: "ccModeC") != nil ? ud.integer(forKey: "ccModeC") : (ud.bool(forKey: "ccOn") ? 1 : 0) } }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "ccSpansC") }
    }
    /// Şarjda değilken; boşsa kapalı
    static var free: [Span] {
        get { load("ccSpansF") { ud.object(forKey: "ccModeF") != nil ? ud.integer(forKey: "ccModeF") : (ud.bool(forKey: "ccOn") && !ud.bool(forKey: "ccOnlyCharge") ? 1 : 0) } }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "ccSpansF") }
    }
    static var on: Bool { !charge.isEmpty || !free.isEmpty }
    static func covers(_ a: [Span], _ m: Int) -> Bool { a.contains { $0.has(m) } }
    /// Ayar satırının altındaki kısa özet
    static var summary: String {
        var a: [String] = []
        if !charge.isEmpty { a.append("Şarjda " + charge.map { $0.text }.joined(separator: ", ")) }
        if !free.isEmpty { a.append((charge.isEmpty ? "Şarjsız " : "şarjsız ") + free.map { $0.text }.joined(separator: ", ")) }
        return a.isEmpty ? "Kendiliğinden açılmaz" : a.joined(separator: " · ")
    }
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
    static func want(charging: Bool, charge: Bool, free: Bool, active: Bool, v: Int?) -> Bool {
        if charging { return charge }
        guard free else { return false }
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
            if covers(charge, minute(now)) { active = false }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { tick() }   // sonucu beklemeden uygula
    }
    private static func minute(_ d: Date) -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
    /// Hangi aralıktayız: aralık ya da şarj durumu değişince değişir
    private static var key: String {
        let a = charging ? charge : free, m = minute(Date())
        return (charging ? "sarj" : "bos") + (a.firstIndex { $0.has(m) }.map { String($0) } ?? "-")
    }
    /// Uygulamadaki anahtar elle değişti: kapatıldıysa durum değişene kadar (aralık, şarj) bir daha açma
    static func manual(_ value: Bool) {
        active = false
        if value { ud.removeObject(forKey: "ccSkip") } else { ud.set(key, forKey: "ccSkip") }
    }

    /// Dakikada bir ve her pil okumasından sonra
    static func tick() {
        guard on || active else { return }
        let m = Model.shared, now = Date(), inC = covers(charge, minute(now)), inF = covers(free, minute(now))
        if ud.string(forKey: "ccSkip") != key { ud.removeObject(forKey: "ccSkip") }
        guard m.deviceId != nil, !m.busy, !m.up.busy, !ud.bool(forKey: "facePending") else { return }
        let last = samples.last.flatMap { now.timeIntervalSince($0.t) < 3 * 3600 ? $0.v : nil }
        let open = on && want(charging: charging, charge: inC, free: inF, active: active, v: last)
        if active != open, !(open && ud.string(forKey: "ccSkip") != nil) { send(open); return }
        // şarj durumu sonucu değiştirecekse pil sık okunur: şarjdayken 3, değilken 5 dakikada bir
        guard on, inC != inF, now.timeIntervalSince(ud.object(forKey: "ccRead") as? Date ?? .distantPast) >= (charging ? 3 : 5) * 60 - 20 else { return }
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
        func w(_ c: Bool, _ a: Bool, _ b: Bool, _ act: Bool = false, _ v: Int? = 60) -> Bool { want(charging: c, charge: a, free: b, active: act, v: v) }
        r += [w(true, true, false), !w(false, true, false), !w(true, false, false), w(false, false, true), !w(true, false, true), w(false, false, true, false, nil)]
        r += [!w(false, false, true, false, 23), w(false, false, true, true, 23), !w(false, false, true, true, 20), w(true, true, true, true, 10)]
        // 2 aralık: 21:00–07:30 ve 12:00–13:00; bütün gün; eski ayarın çevrilmesi
        let two = [Span(from: 1260, to: 450), Span(from: 720, to: 780)]
        r += [covers(two, 1300), covers(two, 60), covers(two, 750), !covers(two, 780), !covers(two, 450), !covers([], 60), covers([Span(from: 0, to: 0)], 900)]
        r += [ChargeClock.old(1, 1260, 450) == [Span(from: 1260, to: 450)], ChargeClock.old(2, 1260, 450) == [Span(from: 450, to: 1260)], ChargeClock.old(3, 1, 2)[0].has(5), ChargeClock.old(0, 1, 2).isEmpty, two[0].text == "21:00–07:30"]
        r += [inside(1290, 1260, 450), inside(100, 1260, 450), !inside(450, 1260, 450), !inside(800, 1260, 450)]
        return ["SARJSAAT|" + (r.allSatisfy { $0 } ? "tamam" : "HATA") + "|\(r.count)|" + r.map { $0 ? "1" : "0" }.joined()]
    }
}

/// Daima açık ekranın saat aralıkları (Pil ve şarj, Saat ayarları)
struct ChargeClockRows: View {
    let acc: Color
    @State private var charge = ChargeClock.charge
    @State private var free = ChargeClock.free

    var body: some View {
        part("Daima açık ekran · şarjdayken", $charge, "Şarj ekranının önüne geçer. Şarja takınca 5–10, alınca 10–15 dakikada fark eder.") { ChargeClock.charge = $0 }
        part("Daima açık ekran · şarjda değilken", $free, "Pil %20'ye inince kapanır. Uzun süre açık kalırsa pil çabuk biter.") { ChargeClock.free = $0 }
    }

    private func part(_ title: String, _ list: Binding<[ChargeClock.Span]>, _ note: String, _ save: @escaping ([ChargeClock.Span]) -> Void) -> some View {
        Section {
            Toggle("Kendiliğinden aç", isOn: Binding(get: { !list.wrappedValue.isEmpty }, set: { v in
                list.wrappedValue = v ? [ChargeClock.Span(from: 21 * 60, to: 7 * 60 + 30)] : []; save(list.wrappedValue)
            })).tint(acc)
            ForEach(list.wrappedValue.indices, id: \.self) { i in
                HStack(spacing: 8) {
                    time(list, i, \.from, save)
                    Text("–").foregroundColor(.gray)
                    time(list, i, \.to, save)
                    Spacer(minLength: 4)
                    if i < list.wrappedValue.count, list.wrappedValue[i].from == list.wrappedValue[i].to { Text("Bütün gün").font(.footnote).foregroundColor(.gray) }
                    if list.wrappedValue.count > 1 {
                        Button { if i < list.wrappedValue.count { list.wrappedValue.remove(at: i); save(list.wrappedValue) } } label: {
                            Image(systemName: "minus.circle.fill").font(.system(size: 21)).foregroundColor(Color(red: 0.92, green: 0.3, blue: 0.3))
                        }.buttonStyle(.borderless)
                    }
                }
            }
            if !list.wrappedValue.isEmpty, list.wrappedValue.count < 4 {
                Button("Aralık ekle") { list.wrappedValue.append(ChargeClock.Span(from: 12 * 60, to: 13 * 60)); save(list.wrappedValue) }
            }
        } header: { Text(title) } footer: { Text(list.wrappedValue.isEmpty ? "Kapalı." : note + " Başlangıç ve bitiş aynıysa bütün gün açık kalır.") }
    }
    private func time(_ list: Binding<[ChargeClock.Span]>, _ i: Int, _ k: WritableKeyPath<ChargeClock.Span, Int>, _ save: @escaping ([ChargeClock.Span]) -> Void) -> some View {
        DatePicker("", selection: Binding(get: {
            let m = i < list.wrappedValue.count ? list.wrappedValue[i][keyPath: k] : 0
            return Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: Date()) ?? Date()
        }, set: { d in
            guard i < list.wrappedValue.count else { return }
            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
            list.wrappedValue[i][keyPath: k] = (c.hour ?? 0) * 60 + (c.minute ?? 0); save(list.wrappedValue)
        }), displayedComponents: .hourAndMinute).labelsHidden()
    }
}
