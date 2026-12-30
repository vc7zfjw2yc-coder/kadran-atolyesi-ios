import SwiftUI

/// Saatin pili azalınca parlaklık düşer, ölçümler seyrekleşir; pil dolunca eski ayarlar geri yazılır. Yönetici: Ali Kıyak
enum WatchSaver {
    struct Old: Codable, Equatable { var light: Int?, every: Int?, stress: Bool?, oxygen: Bool? }
    private static var ud: UserDefaults { .standard }
    static var on: Bool { ud.bool(forKey: "saveOn") }
    static var at: Int { ud.object(forKey: "saveAt") as? Int ?? 20 }
    static var light: Int { ud.object(forKey: "saveLight") as? Int ?? 20 }
    static var less: Bool { ud.object(forKey: "saveLess") as? Bool ?? true }
    static var old: Old? {
        get { ud.data(forKey: "saveOld").flatMap { try? JSONDecoder().decode(Old.self, from: $0) } }
        set { if let v = newValue { ud.set(try? JSONEncoder().encode(v), forKey: "saveOld") } else { ud.removeObject(forKey: "saveOld") } }
    }
    static var active: Bool { old != nil }
    /// Pil %15 ve altında, şarjda değilken: yalnız hava değişti diye kadran baştan yüklenmez (Ayarlardan kapatılır)
    static var holdWeather: Bool { ud.object(forKey: "saveNoWx") as? Bool ?? true && StripAlert.nearlyEmpty }
    private static var working = false
    /// Sınırda gidip gelmesin: 5 puan üstüne çıkınca biter
    static func want(_ v: Int, active: Bool, at: Int) -> Bool { active ? v < at + 5 : v <= at }

    static func tick() {
        let m = Model.shared
        guard let v = BatteryLog.all().last?.v else { return }
        let go = on && want(v, active: active, at: at)
        guard go != active, !SleepMode.holds, !working, !m.busy, !m.up.busy, m.deviceId != nil, !Coach.active, !WatchSport.active else { return }
        // saat uzaktaysa on dakikada bir denenir
        guard Date().timeIntervalSince(ud.object(forKey: "saveTry") as? Date ?? .distantPast) > 590 else { return }
        ud.set(Date(), forKey: "saveTry")
        working = true
        var good = false, now = WatchPrefs.Values(), note = ""
        let lower = light, thin = less, back = old
        WatchAlarms.talk({ t in
            func set(_ c: UInt8, _ p: [UInt8]) -> Bool { t.ask(c, 0x71, p) != nil }
            if go {
                // önce eski değerler okunur: okunamayan ayara dokunulmaz
                guard let l = t.ask(0x07, 0x70, [0])?.first else { note = "parlaklık okunamadı"; return }
                var keep = Old(light: Int(l))
                if thin {
                    if let e = t.ask(0x5c, 0x70, [0])?.first { keep.every = Int(e) }
                    if let k = t.ask(0x90, 0x70, [WatchPrefs.wristKey]) { keep.stress = WatchPrefs.bit(k, WatchPrefs.stressKey); keep.oxygen = WatchPrefs.bit(k, WatchPrefs.oxygenKey) }
                }
                old = keep
                good = Int(l) <= lower || set(0x07, [UInt8(max(20, min(100, lower)))])
                if let e = keep.every, e > 0, e < 60 { _ = set(0x5c, [60]) }
                if keep.stress == true { _ = set(0x90, [1, WatchPrefs.stressKey, 0]) }
                if keep.oxygen == true { _ = set(0x90, [1, WatchPrefs.oxygenKey, 0]) }
                now.every = (keep.every ?? 60) > 0 ? 60 : 0; now.stress = false; now.oxygen = false
            } else if let o = back {
                good = o.light.map { set(0x07, [UInt8(max(20, min(100, $0)))]) } ?? true
                if let e = o.every, e > 0, e < 60 { good = set(0x5c, [UInt8(e)]) && good }
                if o.stress == true { good = set(0x90, [1, WatchPrefs.stressKey, 1]) && good }
                if o.oxygen == true { good = set(0x90, [1, WatchPrefs.oxygenKey, 1]) && good }
                now.every = o.every ?? 60; now.stress = o.stress ?? true; now.oxygen = o.oxygen ?? true
            }
        }) { ok, why in
            working = false
            if go {
                if ok, good { LightUse.seen(min(lower, old?.light ?? 100), app: true); if old?.every != nil, old?.stress != nil { MeasureUse.seen(now) } }
                Model.keepLog(ok && good ? "Saat pil tasarrufunda (%\(v))" : "Pil tasarrufu açılamadı: " + (ok ? note.isEmpty ? "yanıt gelmedi" : note : why))
            } else {
                // yarıda kaldıysa eski değerler silinmez, bir dakika sonra yeniden yazılır
                if ok, good {
                    if let l = back?.light { LightUse.seen(l, app: true) }
                    if back?.every != nil, back?.stress != nil { MeasureUse.seen(now) }
                    old = nil; ud.removeObject(forKey: "lightSent")
                }
                Model.keepLog(ok && good ? "Pil tasarrufu bitti, saatin ayarları geri yazıldı (%\(v))" : "Saatin ayarları geri yazılamadı: " + (ok ? "yanıt gelmedi" : why))
            }
        }
    }
}

struct WatchSaverRows: View {
    let acc: Color
    @AppStorage("saveOn") private var on = false
    @AppStorage("saveAt") private var at = 20
    @AppStorage("saveLight") private var light = 20
    @AppStorage("saveLess") private var less = true
    @AppStorage("saveNoWx") private var noWeather = true
    init(acc: Color) { self.acc = acc }
    var body: some View {
        Section {
            Toggle("Pil azalınca tasarruf", isOn: $on).tint(acc)
            if on {
                Picker("Pil bu kadar kalınca", selection: $at) { ForEach([15, 20, 30, 40], id: \.self) { Text("%\($0)").tag($0) } }
                Picker("Parlaklık", selection: $light) { ForEach([20, 40, 60], id: \.self) { Text("%\($0)").tag($0) } }
                Toggle("Ölçümler de seyrelsin", isOn: $less).tint(acc)
            }
        } header: { if WatchSaver.active { Text("Şu an: tasarrufta") } } footer: {
            Text(on ? "Seyrelince nabız saatte bir ölçülür, otomatik stres ve SpO2 durur. Pil %\(at + 5) olunca eski ayarların geri yazılır. Telefon saate yakın olmalı." : "Saatin pili azalınca ekran kısılır, ölçümler seyrekleşir.")
        }
        .onChange(of: "\(on) \(at)") { _ in UserDefaults.standard.removeObject(forKey: "saveTry"); WatchSaver.tick() }
        Section {
            Toggle("Pil azken hava için yükleme", isOn: Binding(get: { !noWeather }, set: { noWeather = !$0 })).tint(acc)
        } footer: {
            Text(noWeather ? "Kapalı: pil %15 ve altındayken hava değişse de kadran baştan yüklenmez, şarja takınca yeniden güncellenir." : "Açık: pil az olsa da hava değişince kadran baştan yüklenir.")
        }
    }
}
