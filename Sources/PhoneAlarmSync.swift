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
    static let most = 6, name = "Alarm"

    private static var phone: [Int] { on ? Array((PhoneAlarm.list ?? []).prefix(most)) : [] }
    /// Saatte çalacakların hepsi: telefon alarmları ve yaklaşan ilaçlar
    static var base: [Int] { Array(Set(phone + MedAlarm.now(3 * 3600) + ShiftAlarm.now().map { $0.minute })).sorted() }
    private static var labels: [Int: String] {
        var n = on ? PhoneAlarm.names : [:]
        for m in MedAlarm.now(3 * 3600) { n[m] = MedAlarm.name }
        for a in ShiftAlarm.now() where n[a.minute] == nil { n[a.minute] = a.name }
        return n
    }
    /// Saat kendi alarmı çalarken "Saatimi bul" komutunu yok sayıyor (1.1.2027'de saatte denendi). Sesli açıkken saatin kendi alarmı
    /// bu yüzden 1 dakika sonraya yedek yazılır; sesli çalarsa o günkü yedek kapatılır, dakikası geçince yeniden açılır
    static func backup(_ list: [Int], loud: Bool, quiet: Int?) -> [Int] {
        guard loud else { return list }
        var out: [Int] = []
        for m in list { let x = (m + 1) % 1440; if x != quiet, !out.contains(x) { out.append(x) } }
        return out
    }
    private static var quiet: Int? {
        guard let t = ud.object(forKey: "telSusBitis") as? Date, t > Date() else { return nil }
        return ud.object(forKey: "telSus") as? Int
    }
    /// Sesli çaldı: bir dakika sonraki yedek bugün çalmasın
    static func rang(_ m: Int) {
        ud.set((m + 1) % 1440, forKey: "telSus"); ud.set(Date().addingTimeInterval(150), forKey: "telSusBitis")
        fails = 0
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { apply() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 155) { apply() }
    }
    private static var want: [Int] { backup(base, loud: AlarmSound.on, quiet: quiet) }
    /// Saatte görünecek ad: "İlaç vakti", alarmın adı ya da "Alarm"
    static func title(_ m: Int, _ n: [Int: String]? = nil) -> String { let t = (n ?? labels)[m] ?? name; return t == MedAlarm.name ? "İlaç vakti" : t }
    private static func key(_ a: [Int], _ n: [Int: String] = [:]) -> String { a.map { PhoneAlarm.text($0) + (n[$0].map { " " + $0 } ?? "") }.joined(separator: ", ") }
    /// Saate yazılan dakikanın adı: yedek 1 dakika ileri olduğu için adı bir önceki dakikanınkidir
    private static var titles: [Int: String] {
        let n = labels, loud = AlarmSound.on
        guard !n.isEmpty else { return [:] }
        var o: [Int: String] = [:]
        for m in base { o[loud ? (m + 1) % 1440 : m] = n[m] ?? name }
        return o
    }

    /// Yapılacaklar: eldeki yerler yeni saatlere verilir, artanı kapatılır, yetmeyen eklenir.
    /// Kullanıcının saatte aynı dakikaya kurduğu açık alarm varsa ikincisi yazılmaz
    static func plan(_ want: [Int], _ have: [Int], _ now: [WatchAlarm], _ names: [Int: String] = [:]) -> (write: [WatchAlarm], add: [WatchAlarm], keep: [Int]) {
        let mine = now.filter { have.contains($0.number) }
        let others = Set(now.filter { a in a.on && a.days == 0x7f && !have.contains(a.number) }.map { $0.hour * 60 + $0.minute })
        var left = want.filter { !others.contains($0) }, free: [WatchAlarm] = [], write: [WatchAlarm] = []
        for a in mine {
            if let i = left.firstIndex(of: a.hour * 60 + a.minute) {
                left.remove(at: i)
                let n = names[a.hour * 60 + a.minute] ?? a.name
                if !a.on || a.name != n { var b = a; b.on = true; b.name = n; write.append(b) }
            } else { free.append(a) }
        }
        func made(_ m: Int) -> WatchAlarm { var a = WatchAlarm(); a.name = names[m] ?? name; a.hour = m / 60; a.minute = m % 60; a.on = true; return a }
        for a in free {
            if let m = left.first { left.removeFirst(); var b = made(m); b.number = a.number; write.append(b) }
            else if a.on { var b = a; b.on = false; write.append(b) }
        }
        return (write, left.map(made), mine.map { $0.number })
    }

    static func apply() {
        let w = want, tt = titles, k = key(w, tt), shown = key(base, labels), hush = quiet != nil
        guard !working, k != sent, Model.shared.deviceId != nil else { return }
        working = true
        let have = slots
        var used = have, good = true
        WatchAlarms.talk({ t in
            guard let now = WatchAlarms.list(t) else { good = false; return }
            let p = plan(w, have, now, tt)
            used = p.keep
            for a in p.write where !WatchAlarms.write(t, a) { good = false }
            for a in p.add { if let b = WatchAlarms.add(t, a) { used.append(b.number) } else { good = false } }
        }) { ok, why in
            working = false
            slots = used
            if ok, good {
                sent = k; fails = 0
                state = shown.isEmpty ? "" : "Saatte kurulu: " + shown
                if hush { Model.keepLog("Sesli çaldı, saatin yedek alarmı bugün için kapatıldı") }
                else { Model.keepLog(w.isEmpty ? "Alarmlar saatte kapatıldı" : "Alarmlar saate kuruldu: " + shown) }
                if key(want, titles) != k { apply() }   // bu sırada değişti
            } else {
                fails += 1
                state = "Henüz saate yazılamadı, yeniden denenecek."
                if fails == 1 { Model.keepLog("Alarmlar saate yazılamadı: " + (ok ? "yanıt gelmedi" : why)) }
                if fails < 40 { DispatchQueue.main.asyncAfter(deadline: .now() + (fails < 4 ? 3 : 30)) { apply() } }
            }
        }
    }
    static func resume() { fails = 0; apply(); AlarmSound.tick() }
}

/// Alarm sesli çalsın: saatin sesi kapalıyken bile "Saatimi bul" komutu ses çıkarır (1.1.2027'de saatte denendi).
/// Alarm vakti gelince bu komut gider; ekrandaki "Merhaba, Buradayım" yazısı saatin içindedir, değişmez. Telefon uzaktaysa saatin kendi alarmı 1 dakika sonra çalar
enum AlarmSound {
    private static var ud: UserDefaults { .standard }
    static var on: Bool { get { ud.object(forKey: "telSesli") as? Bool ?? true } set { ud.set(newValue, forKey: "telSesli"); PhoneAlarmSync.resume() } }
    private static var waiting = ""
    /// Son sesli çalan alarm (gün-dakika): aynı alarm iki kez çalmaz
    private static var done: String { get { ud.string(forKey: "telSesKurulu") ?? "" } set { ud.set(newValue, forKey: "telSesKurulu") } }

    /// Bu dakikada ya da iki dakika içinde çalacak alarm: dakikası ve kalan saniye
    static func due(_ list: [Int], _ now: Date) -> (minute: Int, left: TimeInterval)? {
        let c = Calendar.current
        for m in list {
            for d in [0, 1] {
                guard let day = c.date(byAdding: .day, value: d, to: now), let at = c.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: day) else { continue }
                let left = at.timeIntervalSince(now)
                if left > -50, left <= 130 { return (m, max(0, left)) }
            }
        }
        return nil
    }
    /// Adın gönderileceği an: 10 saniye kala. 7 saniyeden az kaldıysa gitmez, sesin önüne geçmesin
    static func before(_ left: TimeInterval) -> TimeInterval? { left >= 7 ? max(0, left - 10) : nil }
    /// Dakikalık kontrol
    static func tick(_ now: Date = Date()) {
        guard Model.shared.deviceId != nil else { return }
        PhoneAlarmSync.apply()   // yedek alarm yeniden açılacaksa (değişen yoksa bir şey göndermez)
        guard on, let x = due(PhoneAlarmSync.base, now) else { return }
        let at = now.addingTimeInterval(x.left), k = "\(Calendar.current.component(.day, from: at))-\(x.minute)"
        guard done != k, waiting != k else { return }
        waiting = k
        // saat tek ekran gösterir: bildirim açılınca ses kesiliyor (1.1.2027'de saatte denendi). Ad bu yüzden sesten önce çıkar, ses başlayana kadar kendisi kapanır
        if let wait = before(x.left) {
            DispatchQueue.main.asyncAfter(deadline: .now() + wait) {
                guard on, waiting == k, PhoneAlarmSync.base.contains(x.minute), abs(at.timeIntervalSinceNow) < 14 else { return }
                let t = PhoneAlarmSync.title(x.minute)
                Task { @MainActor in _ = await Model.shared.sendIconNotice(.takvim, t, "Saat " + PhoneAlarm.text(x.minute)) }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + x.left + 0.5) {
            // bu arada telefonda kapatıldıysa ya da iPhone uygulamayı durdurup geciktirdiyse çalmaz
            guard on, PhoneAlarmSync.base.contains(x.minute), Date().timeIntervalSince(at) < 50 else { waiting = ""; return }
            ring(x.minute, k, at)
        }
    }
    private static func ring(_ m: Int, _ k: String, _ at: Date) {
        Model.shared.buzzWatch(log: true) { ok in
            if ok {
                done = k; waiting = ""
                Model.keepLog("Alarm sesi saate gönderildi: " + PhoneAlarm.text(m))
                PhoneAlarmSync.rang(m)
            } else if Date().timeIntervalSince(at) < 45 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 4) { ring(m, k, at) }
            } else {
                waiting = ""
                Model.keepLog("Alarm sesi saate gidemedi: " + PhoneAlarm.text(m) + ", saat kendi alarmını çalar")
            }
        }
    }
}

/// İlaç vakti saatte alarm olarak çalar. Saatler Araçlarım › İlaç Takip'teki "Saate aktar"dan ve uyarılardaki ilaç saatlerinden gelir.
/// Saatin alarmı her gün tekrarladığı için gün aralıklı ilacın alarmı yalnız kendi günü, son 3 saatte yazılır ve çalınca kaldırılır: yanlış gün ilaç hatırlatmasın
enum MedAlarm {
    private static var ud: UserDefaults { .standard }
    static let name = "İlaç"
    static var on: Bool { get { ud.object(forKey: "ilacSaatte") as? Bool ?? true } set { ud.set(newValue, forKey: "ilacSaatte"); PhoneAlarmSync.resume() } }
    private static var open: Bool { on && StripAlert.enabled.contains(.ilac) }
    /// Her gün olanlar hep, ötekiler vaktine en çok ahead saniye kala. Vakti geçen 2 dakika daha durur ki yedek alarm çalabilsin
    static func now(_ ahead: TimeInterval, _ t: Date = Date()) -> [Int] { open ? pick(StripAlert.medicine, StripAlert.plan, ahead, t) : [] }
    static func pick(_ daily: [Int], _ plan: [[Double]], _ ahead: TimeInterval, _ t: Date) -> [Int] {
        let c = Calendar.current
        var out = Set(daily)
        for p in plan where p.count == 2 && p[1] >= 1 {
            let first = Date(timeIntervalSince1970: p[0] / 1000), m = c.component(.hour, from: first) * 60 + c.component(.minute, from: first)
            if p[1] == 1, first.timeIntervalSince(t) < 20 * 3600 { out.insert(m); continue }
            for d in [0, 1] {
                guard let day = c.date(byAdding: .day, value: d, to: t), let at = c.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: day) else { continue }
                let n = c.dateComponents([.day], from: c.startOfDay(for: first), to: c.startOfDay(for: at)).day ?? -1, left = at.timeIntervalSince(t)
                if n >= 0, n % Int(p[1]) == 0, left > -120, left < ahead { out.insert(m) }
            }
        }
        return out.sorted()
    }
    /// Ayar sayfasındaki yazı
    static var note: String {
        guard StripAlert.enabled.contains(.ilac) else { return "Araçlarım › İlaç Takip'te ⌚ Saate aktar'a bas, ilaç saatleri buraya gelir." }
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM HH:mm"
        var a = StripAlert.medicine.map { "her gün " + PhoneAlarm.text($0) }
        for p in StripAlert.plan where p.count == 2 && p[1] >= 1 {
            var d = Date(timeIntervalSince1970: p[0] / 1000)
            while d < Date(), let n = Calendar.current.date(byAdding: .day, value: Int(p[1]), to: d) { d = n }
            a.append(f.string(from: d) + (p[1] == 1 ? ", her gün" : ", \(Int(p[1])) günde bir"))
        }
        return a.isEmpty ? "Araçlarım › İlaç Takip'te ⌚ Saate aktar'a bas, ilaç saatleri buraya gelir." : "Sıradaki: " + a.joined(separator: " · ") + "\nİlacın günü ya da saati değişirse Araçlarım'da yeniden ⌚ Saate aktar'a bas."
    }
}

/// Araçlarım › Vardiya takvimindeki alarmlar saatte de çalar; telefonun içinde kendiliğinden gelir (AlarmKopru).
/// Saatin alarmı her gün tekrarladığı için yalnız önümüzdeki 14 saatin alarmları saate yazılır, çalınca kaldırılır: izin günü çalmasın
enum ShiftAlarm {
    private static var ud: UserDefaults { .standard }
    static let names = ["Mesai", "2. alarm", "Mola bitti", "Alarm"], ahead: TimeInterval = 14 * 3600
    static var on: Bool { get { ud.object(forKey: "vardiyaSaatte") as? Bool ?? true } set { ud.set(newValue, forKey: "vardiyaSaatte"); PhoneAlarmSync.resume() } }
    private(set) static var list: [AlarmKopru.Bir] {
        get { ud.data(forKey: "vardiyaAlarm").flatMap { try? JSONDecoder().decode([AlarmKopru.Bir].self, from: $0) } ?? [] }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "vardiyaAlarm") }
    }
    static func now(_ t: Date = Date()) -> [(minute: Int, name: String)] { on ? pick(list, t) : [] }
    /// Vakti geçen 2 dakika daha durur ki yedek alarm çalabilsin
    static func pick(_ l: [AlarmKopru.Bir], _ t: Date) -> [(minute: Int, name: String)] {
        let c = Calendar.current
        return l.compactMap { a in
            let d = AlarmKopru.zaman(a.dakika), left = d.timeIntervalSince(t)
            guard left > -120, left < ahead else { return nil }
            return (c.component(.hour, from: d) * 60 + c.component(.minute, from: d), names[a.tur & 3])
        }
    }
    static func pull() {
        guard let l = AlarmKopru.oku(), l != list else { return }
        list = l
        Model.keepLog("Vardiya alarmları Araçlarım'dan alındı: \(l.count)")
        PhoneAlarmSync.resume()
    }
    static func listen() {
        pull()
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, _, _, _ in DispatchQueue.main.asyncAfter(deadline: .now() + 1) { ShiftAlarm.pull() } }, (AlarmKopru.ad + "0") as CFString, nil, .deliverImmediately)
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in pull() }
    }
    /// Ayar sayfasındaki yazı
    static var note: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM EEEE HH:mm"
        let n = list.map { AlarmKopru.zaman($0.dakika) }.filter { $0 > Date() }.sorted().prefix(2).map { f.string(from: $0) }
        return n.isEmpty ? "Araçlarım'da Vardiya takvimini bir kez aç, alarmlar buraya kendiliğinden gelir." : "Sıradaki: " + n.joined(separator: " · ") + ". Saate vaktinden 14 saat önce yazılır."
    }
}

/// Alarm sayfasının altında: iPhone alarmı da saatte çalsın
struct PhoneAlarmRows: View {
    let acc: Color
    @State private var on = PhoneAlarmSync.on
    @State private var loud = AlarmSound.on
    @State private var med = MedAlarm.on
    @State private var shift = ShiftAlarm.on
    private var note: String {
        if PhoneAlarm.list == nil { return "Önce aşağıdaki kestirmeyi kur, alarm saatleri oradan gelir." }
        if on, !PhoneAlarmSync.state.isEmpty { return PhoneAlarmSync.state + "\nHer gün çalar. Telefonda alarmı kapatınca saatteki de kapanır." }
        return "Telefonda açık olan alarmlar saatte de çalar, telefon uzakta olsa bile."
    }
    var body: some View {
        Section { Toggle("iPhone alarmları saatte de çalsın", isOn: Binding(get: { on }, set: { on = $0; PhoneAlarmSync.on = $0 })).tint(acc) } footer: { Text(note) }
        Section { Toggle("İlaç vakti saatte çalsın", isOn: Binding(get: { med }, set: { med = $0; MedAlarm.on = $0 })).tint(acc) } footer: { Text(MedAlarm.note) }
        Section { Toggle("Vardiya alarmı saatte çalsın", isOn: Binding(get: { shift }, set: { shift = $0; ShiftAlarm.on = $0 })).tint(acc) } footer: { Text(ShiftAlarm.note) }
        if on || med || shift {
            Section { Toggle("Sesli çalsın", isOn: Binding(get: { loud }, set: { loud = $0; AlarmSound.on = $0 })).tint(acc) } footer: { Text("Saatin sesi kapalı olsa da öter. 10 saniye önce alarmın adı çıkar, sonra ses başlar. Saatte \"Merhaba, Buradayım\" yazar, Dur'a basınca susar. Telefon yakında olmalı. Uzaktaysa saat 1 dakika sonra kendi alarmını çalar; saatte alarm bu yüzden 1 dakika ileri görünür.") }
        }
        AlarmSteps()
    }
}

extension FaceCheck {
    static func ilac(_ lines: inout [String]) {
        let c = Calendar.current
        func at(_ d: Int, _ h: Int, _ m: Int, _ s: Int = 0) -> Date { c.date(from: DateComponents(year: 2027, month: 1, day: d, hour: h, minute: m, second: s))! }
        let five: [[Double]] = [[at(2, 9, 0).timeIntervalSince1970 * 1000, 5]], daily: [[Double]] = [[at(2, 9, 0).timeIntervalSince1970 * 1000, 1]]
        func s(_ p: [[Double]], _ t: Date) -> String { MedAlarm.pick([], p, 3 * 3600, t).description }
        let a: [String] = [s(five, at(1, 9, 0)), s(five, at(2, 5, 0)), s(five, at(2, 7, 0)), s(five, at(2, 9, 1)), s(five, at(2, 9, 3)), s(five, at(3, 8, 0)), s(five, at(7, 8, 0))]
        lines.append("ILAC|5 günde bir: önceki gün, 05:00, 07:00, 09:01, 09:03, ertesi gün, 5 gün sonra = \(a.joined(separator: " "))|her gün: \(s(daily, at(1, 20, 0))) \(s(daily, at(5, 20, 0)))|elle \(MedAlarm.pick([540], [], 0, at(1, 1, 0)))")
    }
    static func vardiyaAlarm(_ lines: inout [String]) {
        let c = Calendar.current
        func at(_ d: Int, _ h: Int, _ m: Int) -> Date { c.date(from: DateComponents(year: 2027, month: 1, day: d, hour: h, minute: m))! }
        var l = [AlarmKopru.Bir(dakika: AlarmKopru.dakikaNo(at(9, 7, 55)), tur: 0), AlarmKopru.Bir(dakika: AlarmKopru.dakikaNo(at(9, 17, 59)), tur: 1)]
        func s(_ t: Date) -> String { ShiftAlarm.pick(l, t).map { PhoneAlarm.text($0.minute) + " " + $0.name }.joined(separator: "+") }
        let w = AlarmKopru.sayilar(l); var bad = w; bad[3] ^= 1 << 53
        let p = "önceki gün 17:00 [\(s(at(8, 17, 0)))] 18:30 [\(s(at(8, 18, 30)))]|sabah 05:00 [\(s(at(9, 5, 0)))] 07:56 [\(s(at(9, 7, 56)))] 07:58 [\(s(at(9, 7, 58)))]|ertesi gün [\(s(at(10, 5, 0)))]"
        let same = AlarmKopru.coz(w) == l, broken = AlarmKopru.coz(bad) == nil
        AlarmKopru.yaz(l); let live = AlarmKopru.oku() == l
        l = (0..<45).map { AlarmKopru.Bir(dakika: 3_700_000 + $0 * 700, tur: $0 % 3) }
        lines.append("VARDIYA|\(p)|aynı \(same)|bozuk \(broken)|canlı \(live)|40 \(AlarmKopru.coz(AlarmKopru.sayilar(l)) == Array(l.prefix(40)))|boş \(AlarmKopru.coz(AlarmKopru.sayilar([]))?.count ?? -1)")
        AlarmKopru.yaz([])
    }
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
        do {
            let c = Calendar.current, d = c.date(bySettingHour: 7, minute: 29, second: 20, of: Date())!, n = c.date(bySettingHour: 23, minute: 59, second: 30, of: Date())!
            func s(_ l: [Int], _ t: Date) -> String { AlarmSound.due(l, t).map { "\(PhoneAlarm.text($0.minute)) \(Int($0.left)) sn" } ?? "yok" }
            lines.append("TELSES|\(s([450], d))|uzak \(s([460], d))|geçti \(s([448], d))|az önce \(s([449], d))|gece yarısı \(s([0], n))")
        }
        lines.append("TELYEDEK|\(PhoneAlarmSync.backup([450, 451, 1439], loud: true, quiet: nil))|sustu \(PhoneAlarmSync.backup([450, 480], loud: true, quiet: 451))|sessiz \(PhoneAlarmSync.backup([450], loud: false, quiet: nil))")
        lines.append("ADONCE|130 sn: \(AlarmSound.before(130) ?? -1)|8 sn: \(AlarmSound.before(8) ?? -1)|3 sn: \(AlarmSound.before(3) ?? -1)|\(PhoneAlarmSync.title(540, [540: "İlaç"]))|\(PhoneAlarmSync.title(470, [470: "İşe kalk"]))|\(PhoneAlarmSync.title(1, [:]))")
        say("çoğaldı", [420, 500], [3], [own, a(3, 8, 20, true, "Telefon")])
    }
}
