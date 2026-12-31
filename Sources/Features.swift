import SwiftUI
import Charts
import UserNotifications
import AppIntents
import PhotosUI

// MARK: - Sağlık kayıtları (saatten okunan adım ve uyku verileri). Yönetici: Ali Kıyak

/// Saatin hareket kaydı. Kalori, metre ve dakika 27.12.2026 kaydıyla KIE OS ekranından doğrulandı (55 adım, 29 m, 1 dk, 10 kcal)
struct StepRec: Codable, Identifiable {
    var id: Date { t }
    var t: Date; var steps: Int
    var cal: Int? = nil, meters: Int? = nil, mins: Int? = nil
    // eski kayıtlarda yalnız adım var: KIE OS oranlarıyla tahmin
    var kcal: Double { cal.map { Double($0) / 1000 } ?? Double(steps) * 0.035 }
    var km: Double { meters.map { Double($0) / 1000 } ?? Double(steps) * 0.000659 }
    var minutes: Double { mins.map { Double($0) } ?? Double(steps) / 125 }
}
struct SleepRec: Codable, Identifiable { var t: Date; var stage: Int; var id: Date { t } }

struct HeartRec: Codable { var t: Date; var bpm: Int }
struct BodyRec: Codable { var t: Date; var stress: Int; var spo2: Int }

enum HealthLog {
    static func load<T: Decodable>(_ k: String) -> [T] {
        guard let d = UserDefaults.standard.data(forKey: k), let v = try? JSONDecoder().decode([T].self, from: d) else { return [] }
        return v
    }
    static func save<T: Encodable>(_ k: String, _ v: [T]) { if let d = try? JSONEncoder().encode(v) { UserDefaults.standard.set(d, forKey: k) } }

    static var steps: [StepRec] { load("hSteps") }
    static var sleep: [SleepRec] { load("hSleep") }

    static func le32(_ b: [UInt8], _ i: Int) -> Int { i + 3 < b.count ? Int(b[i]) | Int(b[i + 1]) << 8 | Int(b[i + 2]) << 16 | Int(b[i + 3]) << 24 : 0 }

    /// 0x54: [sıra 2][zaman 4][adım 4]…  0x56: [sıra 2][zaman 4][evre 1]…
    static func merge(_ rawSteps: [[UInt8]], _ rawSleep: [[UInt8]]) {
        let cut = Date().addingTimeInterval(-60 * 86400)
        var st = Dictionary(steps.map { ($0.t, $0) }, uniquingKeysWith: { a, _ in a })
        for r in rawSteps where r.count >= 10 {
            let t = Date(timeIntervalSince1970: TimeInterval(le32(r, 2)))
            st[t] = r.count >= 22 ? StepRec(t: t, steps: le32(r, 6), cal: le32(r, 10), meters: le32(r, 14), mins: le32(r, 18)) : StepRec(t: t, steps: le32(r, 6))
        }
        save("hSteps", st.values.filter { $0.t > cut }.sorted { $0.t < $1.t })
        var sl = Dictionary(sleep.map { ($0.t, $0) }, uniquingKeysWith: { a, _ in a })
        for r in rawSleep where r.count >= 7 {
            let t = Date(timeIntervalSince1970: TimeInterval(le32(r, 2)))
            sl[t] = SleepRec(t: t, stage: Int(r[6]))
        }
        save("hSleep", sl.values.filter { $0.t > cut }.sorted { $0.t < $1.t })
        UserDefaults.standard.set(Date(), forKey: "hAt")
    }

    static var heart: [HeartRec] { load("hHeart") }
    static var body: [BodyRec] { load("hBody") }
    /// 0x5b: [sıra 2][zaman 4][nabız 1]   0x5f: [sıra 2][zaman 4][? 2][stres 1][? 1][SpO2 1][? 1]
    static func mergeBody(_ rawHeart: [[UInt8]], _ rawBody: [[UInt8]]) {
        let cut = Date().addingTimeInterval(-30 * 86400)
        var h = Dictionary(heart.map { ($0.t, $0) }, uniquingKeysWith: { a, _ in a })
        for r in rawHeart where r.count >= 7 && r[6] > 0 && r[6] < 255 {
            let t = Date(timeIntervalSince1970: TimeInterval(le32(r, 2)))
            h[t] = HeartRec(t: t, bpm: Int(r[6]))
        }
        save("hHeart", h.values.filter { $0.t > cut }.sorted { $0.t < $1.t })
        var b = Dictionary(body.map { ($0.t, $0) }, uniquingKeysWith: { a, _ in a })
        for r in rawBody where r.count >= 11 {
            let t = Date(timeIntervalSince1970: TimeInterval(le32(r, 2)))
            b[t] = BodyRec(t: t, stress: Int(r[8]), spo2: Int(r[10]) <= 100 ? Int(r[10]) : 0)
        }
        save("hBody", b.values.filter { $0.t > cut }.sorted { $0.t < $1.t })
        DayLog.refresh()
        RestHeart.check()
        Model.shared.objectWillChange.send()
    }
    /// Kart: son ölçüm, bugünün en yüksek ve en düşüğü, ölçümün saati
    struct Card { var last: Int?, top: Int?, low: Int?, at: Date? }
    static func card(_ a: [(Date, Int)], now: Date = Date()) -> Card {
        guard let l = a.last else { return Card() }
        let day = a.filter { Calendar.current.isDate($0.0, inSameDayAs: l.0) }.map { $0.1 }
        return Card(last: l.1, top: day.max(), low: day.min(), at: l.0)
    }
    static var heartCard: Card { card(heart.map { ($0.t, $0.bpm) }) }
    static var oxygenCard: Card { card(body.filter { $0.spo2 > 0 }.map { ($0.t, $0.spo2) }) }
    static var stressCard: Card { card(body.filter { $0.stress > 0 }.map { ($0.t, $0.stress) }) }

    static func stageName(_ s: Int) -> String {
        switch s { case 0: return "Derin"; case 1: return "Hafif"; case 2: return "Uyanık"; case 5: return "REM"; default: return "Evre \(s)" }
    }
    static func stageColor(_ s: Int) -> Color {
        switch s { case 0: return Color(red: 0.3, green: 0.3, blue: 0.85); case 1: return Color(red: 0.4, green: 0.6, blue: 1); case 2: return Color(red: 1, green: 0.6, blue: 0.3); case 5: return Color(red: 0.6, green: 0.4, blue: 1); default: return .gray }
    }

    /// Son gecenin uyku evreleri (dün 18:00 – bugün 14:00)
    static func lastNight() -> [(start: Date, end: Date, stage: Int)] { night(endingOn: Date()) }
    /// Verilen günün sabahında biten gecenin evreleri (önceki gün 18:00 – o gün 14:00)
    static func night(endingOn day: Date) -> [(start: Date, end: Date, stage: Int)] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: day)
        let from = today.addingTimeInterval(-6 * 3600), to = today.addingTimeInterval(14 * 3600)
        let r = sleep.filter { $0.t >= from && $0.t <= to }
        var out: [(Date, Date, Int)] = []
        // saatle karşılaştırıldı: 0 derin, 1 hafif, 2 uyanık, 5 REM; başka bir kod uykunun bittiği an (uyanma zamanı)
        for (i, s) in r.enumerated() where [0, 1, 2, 5].contains(s.stage) {
            let e = i + 1 < r.count ? r[i + 1].t : s.t.addingTimeInterval(600)
            out.append((s.t, e, s.stage))
        }
        return out.map { (start: $0.0, end: $0.1, stage: $0.2) }
    }
}

// MARK: - Akıllı uyarılar, otomatik kadran, günün fotoğrafı

enum Smart {
    static var ud: UserDefaults { .standard }
    // ayarlar
    static var morningOn: Bool { get { ud.bool(forKey: "sMorning") } set { ud.set(newValue, forKey: "sMorning") } }
    static var morningMin: Int { get { ud.object(forKey: "sMorningMin") as? Int ?? 7 * 60 + 30 } set { ud.set(newValue, forKey: "sMorningMin") } }
    // her sabah kendi yazdığın mesaj
    static var msgOn: Bool { get { ud.bool(forKey: "sMsg") } set { ud.set(newValue, forKey: "sMsg") } }
    static var msgMin: Int { get { ud.object(forKey: "sMsgMin") as? Int ?? 7 * 60 } set { ud.set(newValue, forKey: "sMsgMin") } }
    static var msgText: String { get { ud.string(forKey: "sMsgText") ?? "" } set { ud.set(newValue, forKey: "sMsgText") } }
    /// Her gün aynı saatte tekrarlanan bildirim: uygulama kapalıyken de gelir, saate düşer
    static func scheduleMsg() {
        let c = UNUserNotificationCenter.current()
        c.removePendingNotificationRequests(withIdentifiers: ["mesajim"])
        let t = msgText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard msgOn, !t.isEmpty else { return }
        let n = UNMutableNotificationContent(); n.title = "Günaydın"; n.body = t; n.sound = .default
        var dc = DateComponents(); dc.hour = msgMin / 60; dc.minute = msgMin % 60
        c.add(UNNotificationRequest(identifier: "mesajim", content: n, trigger: UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)))
    }
    static var rainOn: Bool { get { ud.bool(forKey: "sRain") } set { ud.set(newValue, forKey: "sRain") } }
    static var phoneBatOn: Bool { get { ud.bool(forKey: "sPhoneBat") } set { ud.set(newValue, forKey: "sPhoneBat") } }
    static var phoneBatLevel: Int { get { ud.object(forKey: "sPhoneBatLv") as? Int ?? 20 } set { ud.set(newValue, forKey: "sPhoneBatLv") } }
    static var lostOn: Bool { get { ud.bool(forKey: "sLost") } set { ud.set(newValue, forKey: "sLost") } }
    static var autoFaceOn: Bool { get { ud.bool(forKey: "sAutoFace") } set { ud.set(newValue, forKey: "sAutoFace") } }
    static var dayFace: Int { get { ud.object(forKey: "sDayFace") as? Int ?? AutoFace.last } set { ud.set(newValue, forKey: "sDayFace") } }
    static var nightFace: Int { get { ud.object(forKey: "sNightFace") as? Int ?? Gallery.all.first { $0.name == NightClock.green }?.template ?? 117 } set { ud.set(newValue, forKey: "sNightFace") } }
    static var dayStart: Int { get { ud.object(forKey: "sDayStart") as? Int ?? 7 } set { ud.set(newValue, forKey: "sDayStart") } }
    static var nightStart: Int { get { ud.object(forKey: "sNightStart") as? Int ?? 19 } set { ud.set(newValue, forKey: "sNightStart") } }
    static var rotateOn: Bool { get { ud.bool(forKey: "sRotate") } set { ud.set(newValue, forKey: "sRotate") } }

    static func ask() { UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in } }

    static func notify(_ id: String, _ title: String, _ body: String, at: Date?) {
        if WatchDirect.waiting(id) { return }
        let c = UNUserNotificationCenter.current()
        c.removePendingNotificationRequests(withIdentifiers: [id])
        let n = UNMutableNotificationContent(); n.title = title; n.body = body; n.sound = .default
        // önce doğrudan saate; telefon bildirimi yalnız saate gidemezse düşer
        if WatchDirect.covers(id) {
            let when = at ?? Date().addingTimeInterval(3)
            WatchDirect.plan(id, title, body, when)
            c.add(UNNotificationRequest(identifier: id, content: n, trigger: UNTimeIntervalNotificationTrigger(timeInterval: max(5, when.timeIntervalSinceNow + WatchDirect.late), repeats: false)))
            return
        }
        WatchDirect.cancel(id)
        let trig: UNNotificationTrigger
        if let at = at {
            trig = UNCalendarNotificationTrigger(dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: at), repeats: false)
        } else { trig = UNTimeIntervalNotificationTrigger(timeInterval: 60, repeats: false) }
        c.add(UNNotificationRequest(identifier: id, content: n, trigger: trig))
    }

    /// Sabah özeti metni (son alınan hava durumundan)
    static func morningText() -> String {
        let city = ud.string(forKey: "xCity") ?? ""
        let code = ud.integer(forKey: "cCode")
        let cond = Weather.names[Weather.iconFor(code, true)]
        var t = "\(city.isEmpty ? "" : city + ": ")\(cond), \(ud.integer(forKey: "dLo"))° / \(ud.integer(forKey: "dHi"))°"
        let pop = ud.integer(forKey: "xPop")
        if pop >= 50 { t += ". Yağış olasılığı %\(pop), şemsiyeni al." } else if pop > 0 { t += ". Yağış olasılığı %\(pop)." }
        return t
    }

    /// Hava her yenilendiğinde: sabah özetini ve yağmur uyarısını yeniden kur
    static func reschedule() {
        let c = UNUserNotificationCenter.current()
        if morningOn {
            let cal = Calendar.current
            var next = cal.date(bySettingHour: morningMin / 60, minute: morningMin % 60, second: 0, of: Date())!
            if next <= Date() { next = cal.date(byAdding: .day, value: 1, to: next)! }
            notify("sabah", "Günaydın", morningText(), at: next)
        } else { c.removePendingNotificationRequests(withIdentifiers: ["sabah"]); WatchDirect.cancel("sabah") }
        if rainOn, let codes = ud.array(forKey: "hCodes") as? [Int] {
            let start = ud.integer(forKey: "hStart")
            let cal = Calendar.current
            var base = cal.date(bySettingHour: start, minute: 0, second: 0, of: Date())!
            if base > Date().addingTimeInterval(3600) { base = cal.date(byAdding: .day, value: -1, to: base)! }
            base = base.addingTimeInterval(-3600)   // yağış kodu bir önceki saate aittir
            for (i, w) in codes.enumerated() where (51...67).contains(w) || (80...82).contains(w) || (95...99).contains(w) || (71...77).contains(w) || w == 85 || w == 86 {
                let when = base.addingTimeInterval(Double(i) * 3600)
                guard when > Date() else { continue }
                if ud.double(forKey: "sRainFor") == when.timeIntervalSince1970 { break }   // bu yağmur için zaten kuruldu
                let snow = (71...77).contains(w) || w == 85 || w == 86
                let f = DateFormatter(); f.dateFormat = "HH:mm"
                let fire = max(Date().addingTimeInterval(60), when.addingTimeInterval(-30 * 60))
                notify("yagmur", snow ? "Kar bekleniyor" : "Yağmur bekleniyor", "Saat \(f.string(from: when)) civarı \(snow ? "kar" : "yağmur") başlayabilir\(snow ? "." : ", şemsiyeni al.")", at: fire)
                ud.set(when.timeIntervalSince1970, forKey: "sRainFor")
                break
            }
        } else if !rainOn { c.removePendingNotificationRequests(withIdentifiers: ["yagmur"]); WatchDirect.cancel("yagmur") }
    }
}

extension Model {
    static let shared = Model()

    func readHealth(tries: Int = 4) {
        guard let id = deviceId else { return }
        // başka bir iş (pil okuma, hava gönderme) sürüyorsa bekleyip yeniden dene
        if busy {
            if tries > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 4) { self.readHealth(tries: tries - 1) } }
            return
        }
        busy = true; statusColor = Color.tone(0.6); status = "Sağlık verileri alınıyor…"
        up.upload(id: id, file: nil, faceId: 0, health: true) { ok, m in
            self.busy = false
            self.status = m
            self.statusColor = ok ? Color.okText : Color.badText
            self.objectWillChange.send()
        }
    }

    func sendProfile(male: Bool, age: Int, height: Int, weightKg: Double) {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        let w = Int((weightKg * 10).rounded())
        busy = true; statusColor = Color.tone(0.6); status = "Profil gönderiliyor…"
        up.upload(id: id, file: nil, faceId: 0, profile: [male ? 0 : 1, UInt8(max(5, min(120, age))), UInt8(max(80, min(250, height))), UInt8(w & 0xff), UInt8(w >> 8)]) { ok, m in
            self.busy = false; self.status = m
            self.statusColor = ok ? Color.okText : Color.badText
        }
    }

    /// Uyandığı her an (açılış, bağlantı, zamanlayıcı): kadran planı, günün fotoğrafı, telefon pili
    func smartTick() {
        // telefon pili
        if Smart.phoneBatOn {
            UIDevice.current.isBatteryMonitoringEnabled = true
            let lv = Int((UIDevice.current.batteryLevel * 100).rounded())
            let st = UIDevice.current.batteryState
            let ud = UserDefaults.standard
            if st == .charging || st == .full { ud.set(false, forKey: "sPhoneBatSent") }
            else if lv >= 0 && lv <= Smart.phoneBatLevel && !ud.bool(forKey: "sPhoneBatSent") && !busy {
                ud.set(true, forKey: "sPhoneBatSent")
                sendNotice("Telefon", "Telefonun şarjı %\(lv). Şarja takmayı unutma.", quiet: true)
                return
            }
        }
        guard !busy, deviceId != nil, !FaceAlert.blocking else { return }
        // günün fotoğrafı
        if Smart.rotateOn {
            let n = Model.rotationCount()
            let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
            if n > 0 && UserDefaults.standard.integer(forKey: "sRotDay") != day {
                UserDefaults.standard.set(day, forKey: "sRotDay")
                if let img = UIImage(contentsOfFile: Model.rotationURL(day % n).path) {
                    photo = img
                    if d.style == Renderer.stylePhoto || Gallery.usesPhoto(d.template) { send(); return }
                }
            }
        }
        // gündüz / gece kadranı
        if Smart.autoFaceOn {
            AutoFace.tick()
        }
    }

    static func rotationURL(_ i: Int) -> URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("gunun-\(i).jpg") }
    static func rotationCount() -> Int { UserDefaults.standard.integer(forKey: "sRotCount") }
}

// MARK: - Ayar sayfaları

struct SmartView: View {
    @ObservedObject var m: Model
    @State var morningOn = Smart.morningOn
    @State var morningTime = Calendar.current.date(bySettingHour: Smart.morningMin / 60, minute: Smart.morningMin % 60, second: 0, of: Date())!
    @State var rainOn = Smart.rainOn
    @State var msgOn = Smart.msgOn
    @State var msgText = Smart.msgText
    @State var msgTime = Calendar.current.date(bySettingHour: Smart.msgMin / 60, minute: Smart.msgMin % 60, second: 0, of: Date())!
    @State var batOn = Smart.phoneBatOn
    @State var batLv = Double(Smart.phoneBatLevel)
    @State var lostOn = Smart.lostOn
    @State var autoFace = Smart.autoFaceOn
    @State var dayFace = Smart.dayFace
    @State var nightFace = Smart.nightFace
    @State var dayAt = Calendar.current.date(bySettingHour: AutoFace.dayMin / 60, minute: AutoFace.dayMin % 60, second: 0, of: Date())!
    @State var nightAt = Calendar.current.date(bySettingHour: AutoFace.nightMin / 60, minute: AutoFace.nightMin % 60, second: 0, of: Date())!
    @State var rotate = Smart.rotateOn
    @State var watchLow = Smart.watchLowOn
    @State var chargeMsg = Smart.chargeMsgOn
    @State var inact = Smart.inactOn
    @State var water = Smart.waterOn
    @State var waterEvery = Smart.waterEvery
    @State var sleepSum = Smart.sleepSumOn
    @State var weekly = Smart.weeklyOn
    @State var picks: [PhotosPickerItem] = []
    @State var rotCount = Model.rotationCount()
    let acc = Color(red: 0.49, green: 0.4, blue: 1)

    /// Denetimde ekran görüntüsü için: yalnız bu bölümü aç
    var only: Page? = nil
    @StateObject var faceThumbs = ThumbCache()

    enum Page: String, CaseIterable, Identifiable {
        case faces, morning, battery, health, quake, photo
        var id: String { rawValue }
        var title: String {
            switch self {
            case .faces: return "Kendiliğinden değişen kadran"
            case .quake: return "Deprem"
            case .morning: return "Sabah ve hava"
            case .battery: return "Pil ve şarj"
            case .health: return "Sağlık"
            case .photo: return "Günün fotoğrafı"
            }
        }
        var icon: String {
            switch self {
            case .faces: return "moon.fill"
            case .quake: return "waveform.path"
            case .morning: return "sun.max.fill"
            case .battery: return "battery.75"
            case .health: return "heart.fill"
            case .photo: return "photo.fill"
            }
        }
        var color: Color {
            switch self {
            case .faces: return Color(red: 0.35, green: 0.34, blue: 0.84)
            case .quake: return Color(red: 0.62, green: 0.4, blue: 0.24)
            case .morning: return Color(red: 1, green: 0.62, blue: 0.04)
            case .battery: return Color(red: 0.2, green: 0.74, blue: 0.36)
            case .health: return Color(red: 0.96, green: 0.26, blue: 0.35)
            case .photo: return Color(red: 0.1, green: 0.55, blue: 0.96)
            }
        }
    }

    var faces: [(Int, String)] {
        // galeriden kaldırılmış kadran yalnız zaten seçiliyse listede kalır
        Gallery.all.filter { !FaceNumber.hidden($0.template) || $0.template == dayFace || $0.template == nightFace }
            .map { ($0.template, FaceNumber.label($0.template) + $0.name) }
    }

    private func hm(_ t: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: t)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }
    /// Satırın altındaki kısa özet: neyin açık olduğu bölüme girmeden görülür
    func summary(_ p: Page) -> String {
        var a: [String] = []
        switch p {
        case .faces:
            if autoFace { a.append("Gece \(hm(nightAt)), gündüz \(hm(dayAt))") }
            if DayPlan.on { a.append("Günlere göre") }
        case .quake: return Quakes.on ? "\(Quakes.size(Quakes.minMag)) ve üstü" + (Quakes.radius > 0 ? ", \(Quakes.radius) km" : "") : "Kapalı"
        case .morning:
            if msgOn { a.append("Mesaj \(hm(msgTime))") }
            if morningOn { a.append("Hava \(hm(morningTime))") }
            if rainOn { a.append("Yağmur") }
        case .battery:
            if batOn { a.append("Telefon %\(Int(batLv))") }
            if watchLow { a.append("Saat %20, %10, %5") }
            if chargeMsg { a.append("Şarj") }
            if ChargeClock.on { a.append("Daima açık ekran") }
        case .health:
            if water { a.append("Su") }
            if inact { a.append("Hareket") }
            if sleepSum { a.append("Uyku") }
            if weekly { a.append("Haftalık") }
        case .photo: return rotate ? "\(rotCount) fotoğraf" : "Kapalı"
        }
        return a.isEmpty ? "Kapalı" : a.joined(separator: " · ")
    }

    func link(_ p: Page) -> some View {
        NavigationLink { page(p) } label: {
            HStack(spacing: 13) {
                Image(systemName: p.icon).font(.system(size: 15, weight: .semibold)).foregroundColor(.white)
                    .frame(width: 32, height: 32).background(RoundedRectangle(cornerRadius: 8.5).fill(p.color))
                VStack(alignment: .leading, spacing: 2) {
                    Text(p.title)
                    Text(summary(p)).font(.footnote).foregroundColor(.gray).lineLimit(1)
                }
            }.padding(.vertical, 3)
        }
    }

    @ViewBuilder func page(_ p: Page) -> some View {
        Group {
            switch p {
            case .faces: facesPage
            case .quake: QuakePage(acc: acc)
            case .morning: morningPage
            case .battery: batteryPage
            case .health: healthPage
            case .photo: photoPage
            }
        }
        .navigationTitle(p.title).navigationBarTitleDisplayMode(.inline)
        .onDisappear { saveAll() }
    }

    var facesPage: some View {
        Form {
            Section {
                Toggle("Gece başka kadran", isOn: $autoFace).tint(acc)
            } footer: { Text("Saat gelince kadran kendiliğinden yüklenir. Saat uzaktaysa yaklaşınca yüklenir. \"Arka planda canlı tut\" açık olmalı.") }
            if autoFace {
                Section("Gece") {
                    DatePicker("Başlangıç", selection: $nightAt, displayedComponents: .hourAndMinute)
                    NavigationLink { FacePick(faces: faces, last: false, design: m.d, cache: faceThumbs, pick: $nightFace) } label: { faceRow(nightFace) }
                }
                Section("Gündüz") {
                    DatePicker("Başlangıç", selection: $dayAt, displayedComponents: .hourAndMinute)
                    NavigationLink { FacePick(faces: faces, last: true, design: m.d, cache: faceThumbs, pick: $dayFace) } label: { faceRow(dayFace) }
                }
            }
            DayPlanRows(acc: acc, row: { t in AnyView(faceRow(t)) }, picker: { b in AnyView(FacePick(faces: faces, last: true, design: m.d, cache: faceThumbs, pick: b)) })
        }
    }
    func faceRow(_ t: Int) -> some View {
        HStack(spacing: 14) {
            if t != AutoFace.last { FaceThumb(cache: faceThumbs, t: t, design: m.d, w: 62) }
            VStack(alignment: .leading, spacing: 3) {
                Text("Kadran").font(.footnote).foregroundColor(.gray)
                Text(t == AutoFace.last ? "En son kullandığım" : FaceNumber.label(t) + (Gallery.name(t) ?? "")).lineLimit(2)
            }
        }.padding(.vertical, 4)
    }

    var morningPage: some View {
        Form {
            Section {
                Toggle("Sabah mesajım", isOn: $msgOn).tint(acc)
                if msgOn {
                    TextField("Mesajını yaz (örn. İyi günler)", text: $msgText, axis: .vertical).lineLimit(1...4)
                    DatePicker("Saat", selection: $msgTime, displayedComponents: .hourAndMinute)
                    Button("Şimdi dene") {
                        Smart.ask()
                        Smart.notify("mesajimdeneme", "Günaydın", msgText.isEmpty ? "Mesajını yaz" : msgText, at: nil)
                    }
                }
            } footer: { Text(msgOn ? "\"Şimdi dene\" mesajı 1 dakika sonra gönderir." : "Yazdığın mesaj her sabah saate düşer.") }
            Section {
                Toggle("Sabah hava özeti", isOn: $morningOn).tint(acc)
                if morningOn { DatePicker("Saat", selection: $morningTime, displayedComponents: .hourAndMinute) }
            } footer: { Text("Günün havası, en düşük ve en yüksek derece, yağış olasılığı.") }
            Section {
                Toggle("Yağmur / kar uyarısı", isOn: $rainOn).tint(acc)
            } footer: { Text("Yağış başlamadan yarım saat önce haber verir.") }
        }
    }

    var batteryPage: some View {
        Form {
            ChargeClockRows(acc: acc)
            Section {
                Toggle("Telefonun pili azaldı", isOn: $batOn).tint(acc)
                if batOn { HStack { Text("Sınır %\(Int(batLv))"); Slider(value: $batLv, in: 5...50, step: 5).tint(acc) } }
            } footer: { Text("Saate mesaj gelir.") }
            Section {
                Toggle("Saatin pili azaldı", isOn: $watchLow).tint(acc)
            } footer: { Text("%20'nin altına düşünce telefona bildirim gelir.") }
            Section {
                Toggle("Şarj durumunu saate yaz", isOn: $chargeMsg).tint(acc)
            } footer: { Text("Şarj başlayınca, %50'de, %80'de ve dolunca saate mesaj gelir.") }
            BatteryAlertRows(acc: acc)
        }
    }

    var healthPage: some View {
        Form {
            Section {
                Toggle("Su içme hatırlatıcısı", isOn: $water).tint(acc)
                if water { Stepper("\(waterEvery) dakikada bir", value: $waterEvery, in: 30...240, step: 15) }
            } footer: { Text("09:00–21:00 arasında hatırlatır.") }
            Section {
                Toggle("Hareketsizlik uyarısı", isOn: $inact).tint(acc)
            } footer: { Text("09:00–21:00 arasında, son bir saatte 100 adımdan az attıysan.") }
            Section {
                Toggle("Sabah uyku özeti", isOn: $sleepSum).tint(acc)
                Toggle("Haftalık rapor", isOn: $weekly).tint(acc)
            } footer: { Text("Haftalık rapor pazar akşamı gelir: adım, uyku ve dinlenme nabzı. Ayrıntısı Sağlık › Hafta özeti'nde.") }
        }
    }

    var photoPage: some View {
        Form {
            Section {
                Toggle("Her gün başka fotoğraf", isOn: $rotate).tint(acc)
                if rotate { photoPicker }
            } footer: { Text("\"Fotoğraflı hava\" kadranında ya da arka plan \"Fotoğrafım\" iken çalışır.") }
        }
    }
    var photoPicker: some View {
        PhotosPicker(selection: $picks, maxSelectionCount: 30, matching: .images) {
            Label(rotCount == 0 ? "Fotoğrafları seç (en fazla 30)" : "\(rotCount) fotoğraf seçili, değiştir", systemImage: "photo.on.rectangle")
        }
        .onChange(of: picks) { items in
            Task {
                var n = 0
                for it in items {
                    if let data = try? await it.loadTransferable(type: Data.self), let img = UIImage(data: data),
                       let jpg = img.downsized(maxSide: 1200).jpegData(compressionQuality: 0.85) {
                        try? jpg.write(to: Model.rotationURL(n)); n += 1
                    }
                }
                await MainActor.run { UserDefaults.standard.set(n, forKey: "sRotCount"); rotCount = n; UserDefaults.standard.set(0, forKey: "sRotDay") }
            }
        }
    }

    var mainPage: some View {
        Form {
            Section { link(.faces) }
            Section {
                link(.morning)
                link(.battery)
                link(.health); link(.quake)
            } header: { Text("Uyarılar") }
            Section {
                Toggle("Bağlantı koptu uyarısı", isOn: $lostOn).tint(acc)
            } footer: { Text("Telefonu ya da saati bir yerde unutursan telefona bildirim gelir.") }
            Section { link(.photo) }
        }
        .navigationTitle("Akıllı özellikler").navigationBarTitleDisplayMode(.inline)
        .onDisappear { saveAll() }
    }

    var body: some View {
        NavigationView {
            if let p = only { page(p) } else { mainPage }
        }
        .navigationViewStyle(.stack)
        .onChange(of: morningOn) { _ in saveAll() }
        .onChange(of: rainOn) { _ in saveAll() }
        .onChange(of: msgOn) { _ in saveAll() }
        .onChange(of: msgTime) { _ in saveAll() }
        .onChange(of: autoFace) { _ in saveAll() }
        .onChange(of: rotate) { _ in saveAll() }
        .onChange(of: batOn) { _ in saveAll() }
        .onChange(of: lostOn) { _ in saveAll() }
        .onChange(of: water) { _ in saveAll() }
        .onChange(of: waterEvery) { _ in saveAll() }
        .onChange(of: inact) { _ in saveAll() }
        .onChange(of: sleepSum) { _ in saveAll() }
        .onChange(of: weekly) { _ in saveAll() }
        .onChange(of: watchLow) { _ in saveAll() }
        .onChange(of: chargeMsg) { _ in Smart.chargeMsgOn = chargeMsg }
    }

    func saveAll() {
        Smart.morningOn = morningOn
        let c = Calendar.current.dateComponents([.hour, .minute], from: morningTime)
        Smart.morningMin = (c.hour ?? 7) * 60 + (c.minute ?? 30)
        Smart.msgOn = msgOn; Smart.msgText = msgText
        let mc = Calendar.current.dateComponents([.hour, .minute], from: msgTime)
        Smart.msgMin = (mc.hour ?? 7) * 60 + (mc.minute ?? 0)
        Smart.scheduleMsg()
        Smart.rainOn = rainOn; Smart.phoneBatOn = batOn; Smart.phoneBatLevel = Int(batLv); Smart.lostOn = lostOn
        let oldNight = Smart.nightFace, oldDay = Smart.dayFace
        Smart.autoFaceOn = autoFace; Smart.dayFace = dayFace; Smart.nightFace = nightFace
        if autoFace { AutoFace.changed(oldDay: oldDay, oldNight: oldNight) }
        func mins(_ t: Date) -> Int { let c = Calendar.current.dateComponents([.hour, .minute], from: t); return (c.hour ?? 0) * 60 + (c.minute ?? 0) }
        AutoFace.dayMin = mins(dayAt); AutoFace.nightMin = mins(nightAt)
        Smart.rotateOn = rotate
        Smart.watchLowOn = watchLow; Smart.inactOn = inact; Smart.waterOn = water; Smart.waterEvery = waterEvery
        Smart.sleepSumOn = sleepSum; Smart.weeklyOn = weekly
        if msgOn || morningOn || rainOn || lostOn || water || watchLow { Smart.ask() }
        Smart.scheduleWater()
        UserDefaults.standard.removeObject(forKey: "sRainFor")
        Smart.reschedule()
        m.smartTick()
    }
}

/// Kadranın küçük resmi: görününce çizilir
struct FaceThumb: View {
    @ObservedObject var cache: ThumbCache
    let t: Int
    let design: Design
    let w: CGFloat
    var body: some View {
        ZStack {
            Color.black
            if let i = cache.images[t] { Image(uiImage: i).resizable() } else { ProgressView().tint(.white) }
        }
        .frame(width: w, height: w * 502 / 410)
        .clipShape(RoundedRectangle(cornerRadius: w * 0.2))
        .onAppear { cache.load(t, design) }
        .onChange(of: t) { v in cache.load(v, design) }
    }
}

/// Kadran seçimi: resimli liste, önce favoriler ve yeniler; numara ya da adla aranır
struct FacePick: View {
    let faces: [(Int, String)]
    let last: Bool
    let design: Design
    @ObservedObject var cache: ThumbCache
    @Binding var pick: Int
    @State private var q = ""
    @Environment(\.dismiss) private var dismiss
    private let cols = [GridItem](repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: 3)

    private struct Part: Identifiable { let id: String; let faces: [(Int, String)] }
    private var parts: [Part] {
        if !q.isEmpty { return [Part(id: "Bulunanlar", faces: faces.filter { $0.1.localizedCaseInsensitiveContains(q) })] }
        let favs = UserDefaults.standard.array(forKey: "favs") as? [Int] ?? [], new = GalleryGroup.newest.map { $0.template }
        func named(_ ids: [Int]) -> [(Int, String)] { ids.compactMap { t in faces.first { $0.0 == t } } }
        return [Part(id: "Favorilerin", faces: named(favs)), Part(id: "Yeni kadranlar", faces: named(new)), Part(id: "Hepsi", faces: faces)].filter { !$0.faces.isEmpty }
    }
    private func choose(_ t: Int) { pick = t; dismiss() }
    private func card(_ t: Int, _ name: String) -> some View {
        Button { choose(t) } label: {
            VStack(spacing: 6) {
                FaceThumb(cache: cache, t: t, design: design, w: 100)
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(pick == t ? Color.blue : Color.clear, lineWidth: 3))
                Text(name).font(.caption).foregroundColor(.uiInk).multilineTextAlignment(.center).lineLimit(2)
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    private var lastRow: some View {
        Button { choose(AutoFace.last) } label: {
            HStack {
                Text("En son kullandığım kadran").foregroundColor(.uiInk)
                Spacer()
                if pick == AutoFace.last { Image(systemName: "checkmark").foregroundColor(.blue) }
            }
            .padding(14).background(RoundedRectangle(cornerRadius: 14).fill(Color.gray.opacity(0.15))).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                if last, q.isEmpty { lastRow }
                ForEach(parts) { p in
                    Text(p.id).font(.headline).padding(.top, 6)
                    LazyVGrid(columns: cols, spacing: 16) { ForEach(p.faces, id: \.0) { f in card(f.0, f.1) } }
                }
            }
            .padding(16)
        }
        .searchable(text: $q, placement: .navigationBarDrawer(displayMode: .always), prompt: "Numara ya da ad")
        .navigationTitle("Kadran seç").navigationBarTitleDisplayMode(.inline)
    }
}

struct ProfileView: View {
    @ObservedObject var m: Model
    @AppStorage("pMale") var male = true
    @AppStorage("pAge") var age = 26
    @AppStorage("pHeight") var height = 180
    @AppStorage("pWeight") var weight = 65.0
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("", selection: $male) { Text("Erkek").tag(true); Text("Kadın").tag(false) }.pickerStyle(.segmented)
            Stepper("Yaş: \(age)", value: $age, in: 5...110)
            Stepper("Boy: \(height) cm", value: $height, in: 100...230)
            Stepper("Kilo: \(String(format: "%.1f", weight)) kg", value: $weight, in: 30...200, step: 0.5)
            Button("Profili saate gönder") { m.sendProfile(male: male, age: age, height: height, weightKg: weight) }
                .buttonStyle(Pill(fill: Color(red: 0.48, green: 0.36, blue: 1))).disabled(m.busy)
            Text("Saat adım uzunluğunu ve kaloriyi bunlara göre hesaplar.").font(.footnote).foregroundColor(.gray)
        }
    }
}

// MARK: - Kestirme: saate mesaj gönder

struct SendWatchMessageIntent: AppIntent {
    static var title: LocalizedStringResource = "Saate mesaj gönder"
    static var description = IntentDescription("Kieslect saate başlık ve metinle bir mesaj gönderir; saat titrer ve ekranda gösterir.")
    static var openAppWhenRun = false

    @Parameter(title: "Başlık", default: "Kadran Atölyesi") var title: String
    @Parameter(title: "Mesaj") var body: String

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let ok: Bool = await withCheckedContinuation { cont in
            DispatchQueue.main.async {
                let m = Model.shared
                guard let id = m.deviceId else { cont.resume(returning: false); return }
                m.up.keep(id: id)
                m.up.upload(id: id, file: nil, faceId: 0, notice: (title, body)) { ok, _ in cont.resume(returning: ok) }
            }
        }
        let msg = ok ? "Mesaj saate gönderildi." : "Mesaj gönderilemedi; saat yakında ve Bluetooth açık mı?"
        return .result(dialog: IntentDialog(stringLiteral: msg))
    }
}
