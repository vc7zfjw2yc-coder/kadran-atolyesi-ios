import SwiftUI

/// Saatin ekran parlaklığı günün saatine göre kendiliğinden değişir (07 71, kadran yüklenmez). Yönetici: Ali Kıyak
enum WatchLight {
    private static var ud: UserDefaults { .standard }
    static var on: Bool { ud.bool(forKey: "lightAuto") }
    static let keys = ["lightDay", "lightEve", "lightNight"], names = ["Gündüz", "Akşam", "Gece"], first = [100, 60, 20]
    static func level(_ i: Int) -> Int { ud.object(forKey: keys[i]) as? Int ?? first[i] }
    static var from: Int { ud.object(forKey: "lightFrom") as? Int ?? 22 * 60 }
    static var to: Int { ud.object(forKey: "lightTo") as? Int ?? 7 * 60 }
    /// Elle seçilen akşam başlangıcı; güneş batınca başlasın deniyorsa yok
    static var evening: Int? { ud.object(forKey: "lightEveSun") as? Bool ?? true ? nil : ud.object(forKey: "lightEveAt") as? Int ?? 18 * 60 }
    /// 0 gündüz, 1 akşam, 2 gece. Gece saatleri önce gelir; gece bitince gündüz, akşam saati gelince (ya da güneş batınca) akşam
    static func part(_ minute: Int, day: Bool, _ a: Int, _ b: Int, _ eve: Int? = nil) -> Int {
        if NightSwitch.night(minute, a, b) { return 2 }
        if let e = eve { return (minute - b + 1440) % 1440 < (e - b + 1440) % 1440 ? 0 : 1 }
        return day || minute < 720 ? 0 : 1
    }
    /// Bugünkü gün batımı ("17:28")
    static var sunset: String { (ud.stringArray(forKey: "xSet") ?? []).first.map { String($0.suffix(5)) } ?? "gün batımı" }
    static var now: Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
        return part((c.hour ?? 0) * 60 + (c.minute ?? 0), day: WeatherFetcher.dayNow, from, to, evening)
    }
    /// Son gönderilen bölüm ve değer: elle yapılan ayar bir sonraki geçişe kadar kalır
    static var key: String { let p = now; return "\(p)-\(level(p))" }
    private static var working = false
    static func tick() {
        let k = key, n = level(now), m = Model.shared
        guard on, !SleepMode.holds, !WatchSaver.active, k != ud.string(forKey: "lightSent"), !working, !m.busy, !m.up.busy, m.deviceId != nil, !Coach.active, !WatchSport.active else { return }
        working = true
        var good = false
        WatchAlarms.talk({ t in good = t.ask(0x07, 0x71, [UInt8(max(20, min(100, n)))]) != nil }) { ok, why in
            working = false
            if ok, good { ud.set(k, forKey: "lightSent"); LightUse.seen(max(20, min(100, n)), app: true) }
            Model.keepLog(ok && good ? "Saat parlaklığı %\(n) yapıldı" : "Saat parlaklığı değişmedi: " + (ok ? "yanıt gelmedi" : why))
        }
    }
}

struct WatchLightRows: View {
    let acc: Color
    @AppStorage("lightAuto") private var on = false
    @AppStorage("lightDay") private var day = 100
    @AppStorage("lightEve") private var eve = 60
    @AppStorage("lightNight") private var night = 20
    @AppStorage("lightFrom") private var from = 22 * 60
    @AppStorage("lightTo") private var to = 7 * 60
    @AppStorage("lightEveSun") private var sun = true
    @AppStorage("lightEveAt") private var eveAt = 18 * 60
    init(acc: Color) { self.acc = acc }
    private func hm(_ m: Int) -> String { String(format: "%02d:%02d", m / 60, m % 60) }
    private func pick(_ t: String, _ sub: String, _ v: Binding<Int>) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) { Text(t); Text(sub).font(.subheadline).foregroundColor(.gray) }
            Spacer(minLength: 8)
            Picker(t, selection: v) { ForEach([20, 40, 60, 80, 100], id: \.self) { Text("%\($0)").tag($0) } }.labelsHidden()
        }
    }
    private func clock(_ m: Binding<Int>) -> Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: m.wrappedValue / 60, minute: m.wrappedValue % 60, second: 0, of: Date()) ?? Date() }, set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
            m.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        })
    }
    var body: some View {
        Section {
            Toggle("Otomatik parlaklık", isOn: $on).tint(acc)
                .onChange(of: on) { v in UserDefaults.standard.removeObject(forKey: "lightSent"); if v { WatchLight.tick() } }
            if on {
                let eveStart = sun ? WatchLight.sunset : hm(eveAt)
                pick("Gündüz", hm(to) + " ile " + eveStart + " arası", $day)
                pick("Akşam", eveStart + " ile " + hm(from) + " arası", $eve)
                pick("Gece", hm(from) + " ile " + hm(to) + " arası", $night)
                DatePicker("Gündüz başlar", selection: clock($to), displayedComponents: .hourAndMinute)
                Toggle("Akşam güneş batınca başlasın", isOn: $sun).tint(acc)
                if !sun { DatePicker("Akşam başlar", selection: clock($eveAt), displayedComponents: .hourAndMinute) }
                DatePicker("Gece başlar", selection: clock($from), displayedComponents: .hourAndMinute)
                if from == to { Text("Gece başlangıcı ile gündüz başlangıcı aynı: gece hiç olmaz.").font(.subheadline).foregroundColor(.orange) }
            }
        } header: { if on { Text("Şu an: \(WatchLight.names[WatchLight.now]), %\(WatchLight.level(WatchLight.now))") } } footer: { Text(on ? "Parlaklığı elle değiştirirsen sonraki geçişe kadar öyle kalır. Telefon saate yakın olmalı." : "Parlaklık gündüz, akşam ve gece kendiliğinden değişir.") }
        .onChange(of: "\(day) \(eve) \(night) \(from) \(to) \(sun) \(eveAt)") { _ in WatchLight.tick() }
        LightHistoryRow()
    }
}
