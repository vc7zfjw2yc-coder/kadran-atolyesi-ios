import SwiftUI

/// Saatin ekran parlaklığı günün saatine göre kendiliğinden değişir (07 71, kadran yüklenmez). Design: Ali Kıyak
enum WatchLight {
    private static var ud: UserDefaults { .standard }
    static var on: Bool { ud.bool(forKey: "lightAuto") }
    static let keys = ["lightDay", "lightEve", "lightNight"], names = ["Gündüz", "Akşam", "Gece"], first = [100, 60, 20]
    static func level(_ i: Int) -> Int { ud.object(forKey: keys[i]) as? Int ?? first[i] }
    static var from: Int { ud.object(forKey: "lightFrom") as? Int ?? 22 * 60 }
    static var to: Int { ud.object(forKey: "lightTo") as? Int ?? 7 * 60 }
    /// 0 gündüz, 1 akşam, 2 gece. Seçilen gece saatleri güneşten önce gelir
    static func part(_ minute: Int, day: Bool, _ a: Int, _ b: Int) -> Int { NightSwitch.night(minute, a, b) ? 2 : day ? 0 : 1 }
    static var now: Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
        return part((c.hour ?? 0) * 60 + (c.minute ?? 0), day: WeatherFetcher.dayNow, from, to)
    }
    /// Son gönderilen bölüm ve değer: elle yapılan ayar bir sonraki geçişe kadar kalır
    static var key: String { let p = now; return "\(p)-\(level(p))" }
    private static var working = false
    static func tick() {
        let k = key, n = level(now), m = Model.shared
        guard on, k != ud.string(forKey: "lightSent"), !working, !m.busy, !m.up.busy, m.deviceId != nil, !Coach.active, !WatchSport.active else { return }
        working = true
        var good = false
        WatchAlarms.talk({ t in good = t.ask(0x07, 0x71, [UInt8(max(20, min(100, n)))]) != nil }) { ok, why in
            working = false
            if ok, good { ud.set(k, forKey: "lightSent") }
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
    init(acc: Color) { self.acc = acc }
    private func pick(_ t: String, _ v: Binding<Int>) -> some View {
        Picker(t, selection: v) { ForEach([20, 40, 60, 80, 100], id: \.self) { Text("%\($0)").tag($0) } }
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
                pick("Gündüz", $day)
                pick("Akşam", $eve)
                pick("Gece", $night)
                DatePicker("Gece başlasın", selection: clock($from), displayedComponents: .hourAndMinute)
                DatePicker("Gece bitsin", selection: clock($to), displayedComponents: .hourAndMinute)
            }
        } footer: { Text("Güneş doğunca gündüz, batınca akşam değerine geçer. Elle ayarlarsan bir sonraki geçişe kadar öyle kalır. Telefon saate yakın olmalı.") }
        .onChange(of: "\(day) \(eve) \(night) \(from) \(to)") { _ in WatchLight.tick() }
    }
}
