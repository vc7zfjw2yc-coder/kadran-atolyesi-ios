import SwiftUI
import UIKit
import UserNotifications

/// Yüklemesiz uyarılar: sayacın yerinde çıkan kısa yazılar (pil, ilaç, cevapsız, yağmur, telefon pili, su ve hareket).
/// Aynı anda bir tanesi görünür; öncelik sırası listedeki sıradır. Sayaç çalışıyorsa önce sayaç görünür. Design: Ali Kıyak
enum StripAlert: String, CaseIterable, Identifiable {
    /// yagis: yağmur uyarısının %80 üstü resmi. Listede ayrı görünmez, yağmurla birlikte açılır
    /// yonIleri…yonVar: arabanın yönü (Yön bul). Listede görünmez, "Seçili kadranımda çıksın" açıkken konur
    case pil, ilac, takvim, cevapsiz, yagiyor, yagis, yagmur, telefon, su, yonIleri, yonSag, yonArka, yonSol, yonVar
    static let ways: [StripAlert] = [.yonIleri, .yonSag, .yonArka, .yonSol, .yonVar]
    var way: Bool { StripAlert.ways.contains(self) }
    /// Kendi zemini olan uyarı: yanına gelince yeşil
    var fill: UIColor? { self == .yonVar ? Draw.rgb(80, 184, 96) : nil }
    static var listed: [StripAlert] { allCases.filter { $0 != .yagis && $0 != .yagiyor && !$0.way } }
    /// Kadrana konan resmin adı. Yağmurun resmi değişti (29.12.2026): eski resmi taşıyan kadranda yeni sayı görünmesin
    var key: String { self == .yagmur ? "yagmur60" : self == .yagis ? "yagmur80" : rawValue }
    var id: String { rawValue }
    private static var ud: UserDefaults { .standard }

    var name: String {
        switch self {
        case .pil: return "Saatin pili yetmeyecek"
        case .ilac: return "İlaç vakti"
        case .takvim: return "Yaklaşan randevu"
        case .cevapsiz: return "Cevapsız arama"
        case .yagmur, .yagis, .yagiyor: return "Yağmur ve kar"
        case .telefon: return "Telefonun pili"
        case .su: return "Su ve hareket"
        case .yonIleri, .yonSag, .yonArka, .yonSol, .yonVar: return "Arabanın yönü"
        }
    }
    var note: String {
        switch self {
        case .pil: return "Akşam ve sabah kontrolünde pil yetmeyecekse. Şarja takınca kalkar."
        case .ilac: return "Seçtiğin saatlerde yarım saat durur. Bildirimi basılı tutup \"İlacı aldım\" dersen hemen kalkar."
        case .takvim: return "iPhone takvimindeki randevu yaklaşınca kalan dakika. Adı bildirimde yazar."
        case .cevapsiz: return "Cevapsızların sayısı. Uygulamayı açınca kalkar. Arayanın adını iPhone vermiyor."
        case .yagmur, .yagis, .yagiyor: return "Şu an yağıyorsa bunu yazar. 3 saat içinde yağış ihtimali %60'ı geçerse beklenen saati yazar, o saat gelince kalkar. Gece 00-06 arası çıkmaz."
        case .telefon: return "Telefonun pili azalınca ya da şarjı dolunca."
        case .su: return "09:00-21:00 arası su içme aralığında ve uzun oturunca 10 dakika durur."
        case .yonIleri, .yonSag, .yonArka, .yonSol, .yonVar: return ""
        }
    }
    var symbols: [String] {
        switch self {
        case .pil: return ["battery.25percent", "battery.25"]
        case .ilac: return ["pills.fill"]
        case .takvim: return ["calendar"]
        case .cevapsiz: return ["phone.down.fill"]
        case .yagmur, .yagis, .yagiyor: return ["umbrella.fill"]
        case .telefon: return ["iphone"]
        case .su: return ["drop.fill"]
        case .yonIleri: return ["arrow.up"]
        case .yonSag: return ["arrow.right"]
        case .yonArka: return ["arrow.down"]
        case .yonSol: return ["arrow.left"]
        case .yonVar: return ["checkmark.circle.fill"]
        }
    }
    var tint: UIColor {
        switch self {
        case .pil, .cevapsiz: return Draw.rgb(255, 96, 86)
        case .ilac: return Draw.rgb(255, 170, 70)
        case .takvim: return Draw.rgb(176, 152, 255)
        case .yagmur, .yagis, .yagiyor, .su: return Draw.rgb(96, 170, 255)
        case .telefon: return Draw.rgb(90, 210, 130)
        case .yonIleri, .yonSag, .yonArka, .yonSol, .yonVar: return .white
        }
    }
    /// number: ilk satırın solunda canlı sayı durur
    var number: Bool { self != .ilac && self != .su && self != .yagiyor && self != .yonVar }
    /// clock: canlı sayı saattir, yanına ":00" gelir
    var clock: Bool { self == .yagmur || self == .yagis }
    var lines: (String, String) {
        switch self {
        case .pil: return ("yüzde pil", "yetmez, şarj et")
        case .ilac: return ("İlaç vakti", "almayı unutma")
        case .takvim: return ("dakika sonra", "randevu")
        case .cevapsiz: return ("cevapsız", "arama")
        case .yagmur: return ("%60+ yağış", "bekleniyor")
        case .yagis: return ("%80+ yağış", "bekleniyor")
        case .yagiyor: return ("Şu an", "yağıyor")
        case .telefon: return ("yüzde", "telefon")
        case .su: return ("Kalk, yürü", "su iç")
        case .yonIleri: return ("m", "ileride")
        case .yonSag: return ("m", "sağda")
        case .yonArka: return ("m", "arkanda")
        case .yonSol: return ("m", "solda")
        case .yonVar: return ("Yaklaştın", "çevrene bak")
        }
    }

    // MARK: ses
    /// Kendi sesli bildirimi olanlar (ötekiler kendi ayarından haber verir)
    var canRing: Bool { self == .ilac || self == .yagmur || self == .takvim }
    var ring: Bool { get { UserDefaults.standard.object(forKey: "stripRing." + rawValue) as? Bool ?? true } nonmutating set { UserDefaults.standard.set(newValue, forKey: "stripRing." + rawValue); if self == .ilac { StripAlert.scheduleMedicine() }; if self == .takvim { CalAlert.refresh() } } }
    /// Yağmur uyarısı ilk çıktığında bir kez; 6 saat içinde yeniden çalmaz
    private static func ringRain() {
        guard enabled.contains(.yagmur), StripAlert.yagmur.ring, let r = rain(), Date().timeIntervalSince(ud.object(forKey: "stripRainAt") as? Date ?? .distantPast) > 6 * 3600 else { return }
        ud.set(Date(), forKey: "stripRainAt")
        let n = UNMutableNotificationContent()
        n.title = "Yağış bekleniyor"; n.body = "\(r.hour):00 gibi yağış bekleniyor, ihtimal %\(r.chance)."; n.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "serit-yagmur", content: n, trigger: nil))
    }

    // MARK: hangileri açık
    static var enabled: [StripAlert] {
        get { let a = ud.stringArray(forKey: "stripAlerts") ?? ["pil", "cevapsiz", "yagmur"]; return listed.filter { a.contains($0.rawValue) } }
        set { ud.set(newValue.map { $0.rawValue }, forKey: "stripAlerts") }
    }

    // MARK: şu anki değer (nil: gösterilecek bir şey yok)
    static var medicine: [Int] { get { ud.array(forKey: "ilacTimes") as? [Int] ?? [] } set { ud.set(Array(newValue.sorted().prefix(4)), forKey: "ilacTimes") } }
    private static func minute(_ d: Date) -> Int { let c = Calendar.current.dateComponents([.hour, .minute], from: d); return (c.hour ?? 0) * 60 + (c.minute ?? 0) }
    /// Şu an vakti gelmiş ve "aldım" denmemiş ilaç saati
    static func due(_ now: Date = Date()) -> Int? {
        let m = minute(now), t = ud.object(forKey: "ilacTaken") as? Date
        let done = t.flatMap { Calendar.current.isDate($0, inSameDayAs: now) ? minute($0) : nil } ?? -1
        return (medicine + planTimes(now)).sorted().first { m >= $0 && m < $0 + 30 && done < $0 }
    }
    /// Araçlarım › İlaç Takip'ten aktarılanlar: [sıradaki ilaç anı (ms), kaç günde bir]
    static var plan: [[Double]] { get { ud.array(forKey: "ilacPlan") as? [[Double]] ?? [] } set { ud.set(newValue, forKey: "ilacPlan") } }
    /// Aktarılanlardan o gün ilaç günü olanların saati (gece yarısından dakika)
    static func planTimes(_ now: Date) -> [Int] {
        let cal = Calendar.current
        return plan.compactMap { p in
            guard p.count == 2, p[1] >= 1 else { return nil }
            let first = Date(timeIntervalSince1970: p[0] / 1000)
            let days = cal.dateComponents([.day], from: cal.startOfDay(for: first), to: cal.startOfDay(for: now)).day ?? -1
            return days >= 0 && days % Int(p[1]) == 0 ? minute(first) : nil
        }
    }
    /// kadranatolyesi://ilac?d=… : Araçlarım'daki "Saate aktar"
    static func receive(_ url: URL) -> String? {
        guard url.scheme == "kadranatolyesi", url.host == "ilac",
              let q = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "d" })?.value,
              let data = Data(base64Encoded: q.replacingOccurrences(of: " ", with: "+")),
              let list = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return nil }
        plan = list.prefix(4).compactMap { m in
            guard let t = (m["t"] as? NSNumber)?.doubleValue, let a = (m["a"] as? NSNumber)?.doubleValue else { return nil }
            return [t, a]
        }
        guard let next = plan.map({ $0[0] }).min() else { return "Araçlarım'dan ilaç günü gelmedi." }
        if !enabled.contains(.ilac) { enabled = enabled + [.ilac] }
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM HH:mm"
        return "İlaç günleri alındı. Sıradaki: \(f.string(from: Date(timeIntervalSince1970: next / 1000)))"
    }
    static func taken() {
        ud.set(Date(), forKey: "ilacTaken")
        Model.keepLog("İlaç alındı")
        for k in [0.1, 5, 15] { DispatchQueue.main.asyncAfter(deadline: .now() + k) { tick() } }
    }
    /// 3 saat içinde başlayacak yağış: beklendiği saat ve ihtimali. Tahmindeki her değer bir önceki saate aittir (Open-Meteo): 10:00'ın değeri 09-10 arasını anlatır
    static func rain(_ now: Date = Date()) -> (hour: Int, chance: Int)? {
        guard let codes = ud.array(forKey: "hCodes") as? [Int], minute(now) >= 360 else { return nil }
        let pop = ud.array(forKey: "hPop") as? [Int] ?? [], start = ud.integer(forKey: "hStart"), h = minute(now) / 60
        // listenin ilk saati hStart; gece yarısını geçince fark eksiye düşmesin
        let skip = (h - start + 24) % 24
        func chance(_ i: Int) -> Int {
            guard i < codes.count else { return 0 }
            let w = codes[i], wet = (51...77).contains(w) || (80...86).contains(w) || (95...99).contains(w)
            return i < pop.count ? pop[i] : wet ? 70 : 0
        }
        // yağış bu saatte başladıysa haber değildir
        guard chance(skip + 1) <= 60 else { return nil }
        for i in (skip + 2)...(skip + 4) where chance(i) > 60 { return ((start + i - 1) % 24, min(100, chance(i))) }
        return nil
    }
    /// Son hava bilgisine göre (en çok 90 dakikalık) şu an yağış var mı
    static func raining(_ now: Date = Date()) -> Bool {
        guard let at = ud.object(forKey: "xAt") as? Date, now.timeIntervalSince(at) < 5400, let w = ud.object(forKey: "cCode") as? Int else { return false }
        return (51...77).contains(w) || (80...86).contains(w) || (95...99).contains(w)
    }
    func value(_ now: Date = Date()) -> Int? {
        let ud = UserDefaults.standard, m = StripAlert.minute(now)
        if ud.string(forKey: "stripTest") == rawValue, now < ud.object(forKey: "stripTestTo") as? Date ?? .distantPast { return self == .cevapsiz ? 2 : self == .yagmur ? (m / 60 + 2) % 24 : self == .telefon ? 34 : self == .takvim ? 30 : self == .pil ? FaceAlert.level : 0 }
        switch self {
        case .yonIleri, .yonSag, .yonArka, .yonSol: return WayFinder.state != 9 && WayFinder.quad > 0 && StripAlert.ways[WayFinder.quad - 1] == self ? WayFinder.tens : nil
        case .yonVar: return WayFinder.state == 9 ? 0 : nil
        case .pil: return FaceAlert.liveValue > 0 || StripAlert.nearlyEmpty ? FaceAlert.level : nil
        case .ilac: return StripAlert.due(now) == nil ? nil : 0
        case .takvim: return CalAlert.left(CalAlert.events, now, lead: CalAlert.lead)
        case .cevapsiz: return MissedCalls.count > 0 ? min(99, MissedCalls.count) : nil
        case .yagmur: return StripAlert.rain(now)?.hour
        case .yagiyor: return StripAlert.raining(now) ? 0 : nil
        case .yagis: return StripAlert.rain(now).flatMap { $0.chance > 80 ? $0.hour : nil }
        case .telefon:
            let d = UIDevice.current, v = Int((d.batteryLevel * 100).rounded())
            guard v >= 0 else { return nil }
            if d.batteryState == .full || d.batteryState == .charging { return v >= 100 ? 99 : nil }
            return v <= Smart.phoneBatLevel ? max(1, v) : nil
        case .su:
            if let at = ud.object(forKey: "stripMoveAt") as? Date, now.timeIntervalSince(at) < 600 { return 0 }
            let every = max(30, Smart.waterEvery)
            return m >= 540 && m < 1270 && (m - 540) % every < 10 ? 0 : nil
        }
    }
    /// Gösterilecek uyarının örtüdeki yeri ve sayısı. slots: saatteki kadrana konan uyarılar
    /// Pil %15 ve altında: günlük kontrol saati beklenmez, şarja takılınca kalkar
    static var nearlyEmpty: Bool {
        let a = BatteryLog.all()
        guard let l = a.last, l.v <= 15, Date().timeIntervalSince(l.t) < 3 * 3600 else { return false }
        return !BatteryLog.charging(a)
    }
    /// Uyarı şeridi olmayan kadranda pil %15'e inince bildirim (saate de düşer); şarj edilene kadar bir kez
    static func lowNotice() {
        let ud = UserDefaults.standard, v = BatteryLog.all().last?.v ?? 100
        if v > 20 { ud.removeObject(forKey: "lowNoted"); return }
        guard StripAlert.enabled.contains(.pil), nearlyEmpty, !ud.bool(forKey: "lowNoted") else { return }
        guard !(HideTimer.ready && LiveText.onFace.slots.contains(StripAlert.pil.key)) else { return }
        ud.set(true, forKey: "lowNoted")
        Smart.notify("pil-az", "Saatin pili az", "Pil %\(v). Şarja tak.", at: Date().addingTimeInterval(2))
    }
    static func current(_ slots: [String], _ now: Date = Date()) -> (Int, Int)? {
        // denenen uyarı hepsinin önünde; sonra ilaç (yarım saat sürer, kaçmasın), sonra pil ve ötekiler
        let ud = UserDefaults.standard, trying = now < ud.object(forKey: "stripTestTo") as? Date ?? .distantPast ? ud.string(forKey: "stripTest").flatMap { StripAlert(rawValue: $0) } : nil
        let order = [trying].compactMap { $0 } + ways + [.ilac] + allCases
        for a in order { if let i = slots.firstIndex(of: a.key), let v = a.value(now) { return (HideTimer.cityMax + i, v) } }
        return nil
    }
    private static func code() -> String { current(LiveText.onFace.slots).map { "\($0.0)-\($0.1)" } ?? "" }
    /// Saatteki uyarı şu anki durumla aynı mı
    static var settled: Bool { code() == ud.string(forKey: "stripSent") ?? "" }
    /// Hava paketi gitti: saatte artık şimdiki uyarı duruyor
    static func mark() { ud.set(code(), forKey: "stripSent") }

    /// Dakikalık kontrol ve olay anı: değiştiyse küçük paket gider
    static func tick() {
        if HideTimer.ready { ringRain() }
        let m = Model.shared
        guard HideTimer.ready, !Coach.active, !m.busy, !m.up.busy, code() != ud.string(forKey: "stripSent") ?? "", let id = m.deviceId, let wx = ud.data(forKey: "lastWx") else { return }
        let want = code()
        m.busy = true; m.up.keep(id: id)
        m.up.upload(id: id, file: nil, faceId: 0, weather: WxStamp.outgoing([UInt8](wx), at: ud.object(forKey: "xAt") as? Date ?? Date())) { ok, t in
            m.busy = false
            if ok { ud.set(want, forKey: "stripSent") }
            let who = LiveText.onFace.slots.enumerated().first { want.hasPrefix("\(HideTimer.cityMax + $0.offset)-") }.flatMap { q in allCases.first { $0.key == q.element }?.name }
            // yön birkaç saniyede bir değişir: günlüğü doldurmasın
            if !ok || who != StripAlert.yonVar.name { Model.keepLog("Kadran uyarısı: " + (who ?? "kalktı") + (ok ? "" : ", gitmedi: " + t)) }
        }
    }
    func test() {
        let ud = UserDefaults.standard
        ud.set(rawValue, forKey: "stripTest"); ud.set(Date().addingTimeInterval(20), forKey: "stripTestTo")
        for k in [0.1, 4, 21, 27, 40] { DispatchQueue.main.asyncAfter(deadline: .now() + k) { StripAlert.tick() } }
    }

    /// İlaç saatleri telefona da bildirim olarak kurulur (saate de düşer)
    static func scheduleMedicine() {
        let c = UNUserNotificationCenter.current()
        c.removePendingNotificationRequests(withIdentifiers: (0..<4).map { "ilac-\($0)" })
        guard enabled.contains(.ilac), !medicine.isEmpty else { return }
        c.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            guard ok else { return }
            for (i, t) in medicine.enumerated() {
                let n = UNMutableNotificationContent(); n.title = "İlaç vakti"; n.body = "İlacını almayı unutma."; n.sound = StripAlert.ilac.ring ? Timers.alarm : nil; n.categoryIdentifier = AlertActions.pill
                var d = DateComponents(); d.hour = t / 60; d.minute = t % 60
                c.add(UNNotificationRequest(identifier: "ilac-\(i)", content: n, trigger: UNCalendarNotificationTrigger(dateMatching: d, repeats: true)))
            }
        }
    }
}

/// Şeridin renkleri: otomatik ya da seçilen
enum StripLook {
    private static var ud: UserDefaults { .standard }
    static let inks: [(String, UIColor)] = [("Beyaz", .white), ("Turuncu", Draw.rgb(255, 160, 60)), ("Sarı", Draw.rgb(255, 214, 70)), ("Yeşil", Draw.rgb(90, 214, 130)), ("Turkuaz", Draw.rgb(80, 210, 220)), ("Mavi", Draw.rgb(96, 170, 255)), ("Mor", Draw.rgb(160, 140, 255)), ("Pembe", Draw.rgb(255, 130, 190)), ("Kırmızı", Draw.rgb(255, 96, 86)), ("Siyah", Draw.rgb(16, 16, 16))]
    static let panels: [(String, UIColor)] = [("Siyah", Draw.rgb(16, 16, 16)), ("Gri", Draw.rgb(56, 56, 56)), ("Lacivert", Draw.rgb(16, 32, 72)), ("Koyu yeşil", Draw.rgb(16, 56, 40)), ("Bordo", Draw.rgb(80, 16, 32)), ("Mor", Draw.rgb(48, 32, 96)), ("Krem", Draw.rgb(240, 232, 216)), ("Beyaz", Draw.rgb(248, 252, 248))]
    /// -1 otomatik, -2 sayacın kendi rengi, 0… seçilen
    static var ink: Int { get { ud.object(forKey: "stripInk") as? Int ?? -1 } set { ud.set(newValue, forKey: "stripInk") } }
    static var panel: Int { get { ud.object(forKey: "stripPanel") as? Int ?? -1 } set { ud.set(newValue, forKey: "stripPanel") } }

    struct Theme { var panel: UIColor, digit: UIColor, accent: UIColor?
        /// Kendi rengi olan yazı (sayaç adı, uyarı) zeminde okunacak kadar koyulaşır ya da açılır
        func on(_ c: UIColor) -> UIColor { StripLook.readable(c, panel) }
        func name(_ own: UIColor) -> UIColor { on(accent ?? own) }
    }
    static func parts(_ c: UIColor) -> (Double, Double, Double) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        c.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b))
    }
    /// Saatin 16 bitlik renginde tam karşılığı olan değer: karışık nokta (çizgi) çıkmaz
    static func exact(_ r: Double, _ g: Double, _ b: Double) -> UIColor {
        func q(_ v: Double, _ s: Int) -> Int { max(0, min(255, Int(v * 255))) / s * s }
        return Draw.rgb(CGFloat(q(r, 8)), CGFloat(q(g, 4)), CGFloat(q(b, 8)))
    }
    static func light(_ c: UIColor) -> Double {
        let p = parts(c)
        func l(_ v: Double) -> Double { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * l(p.0) + 0.7152 * l(p.1) + 0.0722 * l(p.2)
    }
    static func ratio(_ a: UIColor, _ b: UIColor) -> Double { let x = light(a), y = light(b); return (max(x, y) + 0.05) / (min(x, y) + 0.05) }
    static func readable(_ c: UIColor, _ ground: UIColor) -> UIColor {
        var p = parts(c), n = 0
        let to: Double = light(ground) > 0.3 ? 0 : 1
        while n < 12, ratio(UIColor(red: CGFloat(p.0), green: CGFloat(p.1), blue: CGFloat(p.2), alpha: 1), ground) < 4 { p = (p.0 + (to - p.0) * 0.15, p.1 + (to - p.1) * 0.15, p.2 + (to - p.2) * 0.15); n += 1 }
        return UIColor(red: CGFloat(p.0), green: CGFloat(p.1), blue: CGFloat(p.2), alpha: 1)
    }
    /// Kadranın öne çıkan rengi: canlı ve parlak noktaların en kalabalık tonu. Renksiz kadranda nil
    static func accent(_ b: Bitmap) -> UIColor? {
        let px = b.pixels()
        var n = [Double](repeating: 0, count: 18), s = [(Double, Double, Double)](repeating: (0, 0, 0), count: 18), all = 0.0
        for i in stride(from: 0, to: px.count, by: 7) {
            let v = px[i], r = Double((v >> 16) & 0xff) / 255, g = Double((v >> 8) & 0xff) / 255, bl = Double(v & 0xff) / 255, mx = max(r, g, bl), mn = min(r, g, bl), d = mx - mn
            all += 1
            guard mx > 0.55, d / mx > 0.4 else { continue }
            let h = mx == r ? (g - bl) / d : mx == g ? 2 + (bl - r) / d : 4 + (r - g) / d, k = Int(((h < 0 ? h + 6 : h) * 3)) % 18
            let w = d
            n[k] += w; s[k] = (s[k].0 + r * w, s[k].1 + g * w, s[k].2 + bl * w)
        }
        guard let k = n.indices.max(by: { n[$0] < n[$1] }), n[k] > all * 0.0015 else { return nil }
        return UIColor(red: CGFloat(s[k].0 / n[k]), green: CGFloat(s[k].1 / n[k]), blue: CGFloat(s[k].2 / n[k]), alpha: 1)
    }
    /// under: şeridin duracağı yer; whole: kadranın tamamı
    static func theme(_ under: Bitmap, _ whole: Bitmap) -> Theme {
        var ground: UIColor
        if panel >= 0, panel < panels.count { ground = panels[panel].1 } else {
            let px = under.pixels()
            var r = 0.0, g = 0.0, b = 0.0, n = 0.0
            for i in stride(from: 0, to: px.count, by: 5) { let v = px[i]; r += Double((v >> 16) & 0xff); g += Double((v >> 8) & 0xff); b += Double(v & 0xff); n += 1 }
            r /= n * 255; g /= n * 255; b /= n * 255
            let l = 0.3 * r + 0.59 * g + 0.11 * b
            // açık zeminde açık, koyu zeminde koyu şerit
            if l > 0.62 { ground = exact(r + (1 - r) * 0.45, g + (1 - g) * 0.45, b + (1 - b) * 0.45) }
            else { let k = l > 0.05 ? min(0.5, 0.17 / l) : 0; ground = k == 0 ? Draw.rgb(16, 16, 16) : exact(max(0.063, r * k), max(0.063, g * k), max(0.063, b * k)) }
        }
        let bright = light(ground) > 0.3, digit: UIColor = bright ? Draw.rgb(16, 16, 20) : .white
        let a: UIColor? = ink == -2 ? nil : ink >= 0 && ink < inks.count ? inks[ink].1 : accent(whole) ?? digit
        return Theme(panel: ground, digit: digit, accent: a)
    }
}
