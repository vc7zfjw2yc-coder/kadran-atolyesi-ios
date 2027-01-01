import SwiftUI

/// iPhone'un alarmlarını saatin kendi alarmına da yazar: saat kendisi çalar, telefon uzakta olsa bile.
/// Alarm saatleri "Alarmı kadrana yaz" kestirmesinden gelir (PhoneAlarm.list). Yönetici: Ali Kıyak
enum PhoneAlarmSync {
    private static var ud: UserDefaults { .standard }
    static var on: Bool { get { ud.object(forKey: "telSaatte") as? Bool ?? true } set { ud.set(newValue, forKey: "telSaatte"); fails = 0; apply() } }
    /// Saatte bu iş için kullanılan alarm yerleri
    private static var slots: [Int] { get { ud.array(forKey: "telYerler") as? [Int] ?? [] } set { ud.set(newValue, forKey: "telYerler") } }
    private static var sent: String { get { ud.string(forKey: "telYazilan") ?? "" } set { ud.set(newValue, forKey: "telYazilan") } }
    /// Ayar sayfasında görünen son durum
    private(set) static var state: String { get { ud.string(forKey: "telDurum") ?? "" } set { ud.set(newValue, forKey: "telDurum") } }
    private static var working = false, fails = 0
    static let most = 6, name = "Telefon"

    private static var want: [Int] { on ? Array((PhoneAlarm.list ?? []).prefix(most)) : [] }
    private static func key(_ a: [Int]) -> String { a.map(PhoneAlarm.text).joined(separator: ", ") }

    /// Yapılacaklar: eldeki yerler yeni saatlere verilir, artanı kapatılır, yetmeyen eklenir.
    /// Kullanıcının saatte aynı dakikaya kurduğu açık alarm varsa ikincisi yazılmaz
    static func plan(_ want: [Int], _ have: [Int], _ now: [WatchAlarm]) -> (write: [WatchAlarm], add: [WatchAlarm], keep: [Int]) {
        let mine = now.filter { have.contains($0.number) }
        let others = Set(now.filter { a in a.on && a.days == 0x7f && !have.contains(a.number) }.map { $0.hour * 60 + $0.minute })
        var left = want.filter { !others.contains($0) }, free: [WatchAlarm] = [], write: [WatchAlarm] = []
        for a in mine {
            if let i = left.firstIndex(of: a.hour * 60 + a.minute) {
                left.remove(at: i)
                if !a.on { var b = a; b.on = true; write.append(b) }
            } else { free.append(a) }
        }
        func made(_ m: Int) -> WatchAlarm { var a = WatchAlarm(); a.name = name; a.hour = m / 60; a.minute = m % 60; a.on = true; return a }
        for a in free {
            if let m = left.first { left.removeFirst(); var b = made(m); b.number = a.number; write.append(b) }
            else if a.on { var b = a; b.on = false; write.append(b) }
        }
        return (write, left.map(made), mine.map { $0.number })
    }

    static func apply() {
        let w = want, k = key(w)
        guard !working, k != sent, Model.shared.deviceId != nil else { return }
        working = true
        let have = slots
        var used = have, good = true
        WatchAlarms.talk({ t in
            guard let now = WatchAlarms.list(t) else { good = false; return }
            let p = plan(w, have, now)
            used = p.keep
            for a in p.write where !WatchAlarms.write(t, a) { good = false }
            for a in p.add { if let b = WatchAlarms.add(t, a) { used.append(b.number) } else { good = false } }
        }) { ok, why in
            working = false
            slots = used
            if ok, good {
                sent = k; fails = 0
                state = w.isEmpty ? "" : "Saatte kurulu: " + k
                Model.keepLog(w.isEmpty ? "iPhone alarmları saatte kapatıldı" : "iPhone alarmları saate kuruldu: " + k)
                if key(want) != k { apply() }   // bu sırada değişti
            } else {
                fails += 1
                state = "Henüz saate yazılamadı, yeniden denenecek."
                if fails == 1 { Model.keepLog("iPhone alarmları saate yazılamadı: " + (ok ? "yanıt gelmedi" : why)) }
                if fails < 40 { DispatchQueue.main.asyncAfter(deadline: .now() + (fails < 4 ? 3 : 30)) { apply() } }
            }
        }
    }
    static func resume() { fails = 0; apply() }
}

/// Alarm sayfasının altında: iPhone alarmı da saatte çalsın
struct PhoneAlarmRows: View {
    let acc: Color
    @State private var on = PhoneAlarmSync.on
    private var note: String {
        if PhoneAlarm.list == nil { return "Önce aşağıdaki kestirmeyi kur, alarm saatleri oradan gelir." }
        if on, !PhoneAlarmSync.state.isEmpty { return PhoneAlarmSync.state + "\nHer gün çalar. Telefonda alarmı kapatınca saatteki de kapanır." }
        return "Telefonda açık olan alarmlar saatte de çalar, telefon uzakta olsa bile."
    }
    var body: some View {
        Section { Toggle("iPhone alarmları saatte de çalsın", isOn: Binding(get: { on }, set: { on = $0; PhoneAlarmSync.on = $0 })).tint(acc) } footer: { Text(note) }
        AlarmSteps()
    }
}

extension FaceCheck {
    static func phoneAlarms(_ lines: inout [String]) {
        func a(_ n: Int, _ h: Int, _ m: Int, _ on: Bool, _ name: String = "Alarm") -> WatchAlarm { var x = WatchAlarm(); x.number = n; x.hour = h; x.minute = m; x.on = on; x.name = name; return x }
        func say(_ t: String, _ want: [Int], _ have: [Int], _ now: [WatchAlarm]) {
            let p = PhoneAlarmSync.plan(want, have, now)
            func s(_ x: WatchAlarm) -> String { "\(x.number)=\(PhoneAlarm.text(x.hour * 60 + x.minute))\(x.on ? "+" : "-")\(x.name)" }
            lines.append("TELALARM|\(t)|yaz \(p.write.map(s))|ekle \(p.add.map(s))|yer \(p.keep)")
        }
        let own = a(1, 7, 10, true), shut = a(2, 9, 0, false)
        say("ilk", [420, 430], [], [own, shut])
        say("aynı", [420], [3], [own, a(3, 7, 0, true, "Telefon")])
        say("değişti", [450], [3], [own, a(3, 7, 0, true, "Telefon")])
        say("kapandı", [], [3], [own, a(3, 7, 0, true, "Telefon")])
        say("yeniden açıldı", [420], [3], [own, a(3, 7, 0, false, "Telefon")])
        say("saatte silinmiş", [420], [3], [own])
        say("çoğaldı", [420, 500], [3], [own, a(3, 8, 20, true, "Telefon")])
    }
}
