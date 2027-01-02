import AppIntents
import SwiftUI
import UIKit
import UserNotifications

@_silgen_name("notify_register_check") private func nRegister(_ name: UnsafePointer<CChar>, _ token: UnsafeMutablePointer<Int32>) -> UInt32
@_silgen_name("notify_get_state") private func nGet(_ token: Int32, _ state: UnsafeMutablePointer<UInt64>) -> UInt32
@_silgen_name("notify_set_state") private func nSet(_ token: Int32, _ state: UInt64) -> UInt32

// Beşinci paket (31.12.2026): Fotoğraf albümü, Özel günler, Yakıt ve masraf, Hızlı not, Maaş günü, Ramazan. Yönetici: Ali Kıyak

/// Bildirimleri bir ön adla topluca kurar: eskiler silinir, geçmiş saatler atlanır
enum DayBell {
    static func plan(_ prefix: String, _ list: [(id: String, at: Date, title: String, body: String)]) {
        if CommandLine.arguments.contains("-sayfa") || CommandLine.arguments.contains("-faceCheck") { return }
        let c = UNUserNotificationCenter.current()
        c.getPendingNotificationRequests { r in
            c.removePendingNotificationRequests(withIdentifiers: r.map(\.identifier).filter { $0.hasPrefix(prefix) })
            let go = list.filter { $0.at > Date() }.sorted { $0.at < $1.at }.prefix(12)
            guard !go.isEmpty else { return }
            c.requestAuthorization(options: [.alert, .sound]) { ok, _ in
                guard ok else { return }
                for n in go {
                    let q = UNMutableNotificationContent(); q.title = n.title; q.body = n.body; q.sound = .default
                    let d = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: n.at)
                    c.add(UNNotificationRequest(identifier: prefix + n.id, content: q, trigger: UNCalendarNotificationTrigger(dateMatching: d, repeats: false)))
                }
            }
        }
    }
    static func text(_ d: Date, _ f: String = "d MMMM") -> String { let x = DateFormatter(); x.locale = Locale(identifier: "tr_TR"); x.dateFormat = f; return x.string(from: d) }
    static func left(_ d: Date, _ now: Date = Date()) -> Int {
        let c = Calendar.current
        return c.dateComponents([.day], from: c.startOfDay(for: now), to: c.startOfDay(for: d)).day ?? 0
    }
    static func word(_ n: Int) -> String { n == 0 ? "bugün" : n == 1 ? "yarın" : "\(n) gün" }
}

// MARK: - Fotoğraf albümü
enum Album {
    struct Pic: Codable, Equatable, Identifiable { var id: String, name: String }
    private static var ud: UserDefaults { .standard }
    static let most = 12
    static var list: [Pic] {
        get { ud.data(forKey: "album").flatMap { try? JSONDecoder().decode([Pic].self, from: $0) } ?? [] }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "album") }
    }
    /// 0 her sabah, 1 haftada bir, 2 yalnız elle
    static var every: Int { get { ud.integer(forKey: "albumEvery") } set { ud.set(newValue, forKey: "albumEvery") } }
    static var named: Bool { get { ud.object(forKey: "albumName") as? Bool ?? true } set { ud.set(newValue, forKey: "albumName") } }
    static var at: Int { get { let n = list.count; return n == 0 ? 0 : min(max(0, ud.integer(forKey: "albumAt")), n - 1) } set { ud.set(newValue, forKey: "albumAt"); ud.set(Date(), forKey: "albumDay") } }
    static func url(_ id: String) -> URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("album-\(id).jpg") }
    static func add(_ im: UIImage) {
        let id = String(UUID().uuidString.prefix(8))
        guard list.count < most, let j = im.downsized(maxSide: 1000).jpegData(compressionQuality: 0.88), (try? j.write(to: url(id))) != nil else { return }
        list.append(Pic(id: id, name: ""))
    }
    static func remove(_ id: String) { try? FileManager.default.removeItem(at: url(id)); list.removeAll { $0.id == id } }
    static func next() { let n = list.count; if n > 1 { at = (at + 1) % n } }
    /// Vakti geldi mi: sabah 06:00'dan sonra, son değişim bugün (ya da bu hafta) değilse
    static func due(_ now: Date = Date()) -> Bool {
        guard every < 2, list.count > 1, Calendar.current.component(.hour, from: now) >= 6 else { return false }
        guard let d = ud.object(forKey: "albumDay") as? Date else { return false }
        return DayBell.left(now, d) >= (every == 0 ? 1 : 7)
    }
}

// MARK: - Özel günler
enum SpecialDays {
    struct Day: Codable, Equatable, Identifiable { var id = String(UUID().uuidString.prefix(8)), name = "", day = 1, month = 1, kind = 0 }
    struct Next: Identifiable { let id: String, name: String, date: Date, icon: String, sure: Bool; var left: Int { DayBell.left(date) } }
    static let kinds = [("Doğum günü", "birthday.cake.fill"), ("Yıl dönümü", "heart.fill"), ("Başka", "star.fill")]
    private static var ud: UserDefaults { .standard }
    static var list: [Day] {
        get { ud.data(forKey: "ozelGun").flatMap { try? JSONDecoder().decode([Day].self, from: $0) } ?? [] }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "ozelGun"); plan() }
    }
    static var feasts: Bool { get { ud.object(forKey: "ozelBayram") as? Bool ?? true } set { ud.set(newValue, forKey: "ozelBayram"); plan() } }
    static var before: Bool { get { ud.bool(forKey: "ozelOnce") } set { ud.set(newValue, forKey: "ozelOnce"); plan() } }
    static var morning: Bool { get { ud.bool(forKey: "ozelSabah") } set { ud.set(newValue, forKey: "ozelSabah"); plan() } }

    static func next(_ day: Int, _ month: Int, _ now: Date = Date()) -> Date? {
        let c = Calendar(identifier: .gregorian), z = c.startOfDay(for: now), y = c.component(.year, from: now)
        for k in 0...8 {   // 29 Şubat dört (yüzyılda sekiz) yılda bir gelir
            guard let d = c.date(from: DateComponents(year: y + k, month: month, day: day)), c.component(.day, from: d) == day, d >= z else { continue }
            return d
        }
        return nil
    }
    /// Diyanet takviminden doğrulanan günler; sonraki yıllar hesapla bulunur ve bir gün oynayabilir
    private static let known: [String: [(Int, Int, Int)]] = ["Ramazan": [(2027, 2, 8)], "Ramazan Bayramı": [(2027, 3, 9)], "Kurban Bayramı": [(2027, 5, 16)]]
    private static let hijri: [String: (Int, Int)] = ["Ramazan": (9, 1), "Ramazan Bayramı": (10, 1), "Kurban Bayramı": (12, 10)]
    static func religious(_ n: String, _ now: Date = Date()) -> (date: Date, sure: Bool)? {
        let g = Calendar(identifier: .gregorian), z = g.startOfDay(for: now)
        let k = (known[n] ?? []).compactMap { g.date(from: DateComponents(year: $0.0, month: $0.1, day: $0.2)) }
        if let d = k.first(where: { $0 >= z }) { return (d, true) }
        guard let h = hijri[n] else { return nil }
        let i = Calendar(identifier: .islamicUmmAlQura)
        var from = z.addingTimeInterval(-86400)
        for _ in 0..<4 {
            guard let d = i.nextDate(after: from, matching: DateComponents(month: h.0, day: h.1), matchingPolicy: .nextTime) else { return nil }
            // doğrulanan güne çok yakınsa aynı bayramdır, sonrakine geçilir
            if d >= z, !k.contains(where: { abs($0.timeIntervalSince(d)) < 40 * 86400 }) { return (d, false) }
            from = d.addingTimeInterval(86400)
        }
        return nil
    }
    static func all(_ now: Date = Date()) -> [Next] {
        var a: [Next] = []
        for d in list { if let x = next(d.day, d.month, now) { a.append(Next(id: d.id, name: d.name, date: x, icon: kinds[min(max(0, d.kind), 2)].1, sure: true)) } }
        if feasts {
            for (n, ic) in [("Ramazan", "moon.fill"), ("Ramazan Bayramı", "gift.fill"), ("Kurban Bayramı", "gift.fill")] { if let r = religious(n, now) { a.append(Next(id: n, name: n, date: r.date, icon: ic, sure: r.sure)) } }
            for (n, d, m) in [("Yılbaşı", 1, 1), ("23 Nisan", 23, 4), ("19 Mayıs", 19, 5), ("30 Ağustos", 30, 8), ("29 Ekim", 29, 10)] { if let x = next(d, m, now) { a.append(Next(id: n, name: n, date: x, icon: "flag.fill", sure: true)) } }
        }
        return a.sorted { $0.date < $1.date }
    }
    static func plan() {
        var o: [(id: String, at: Date, title: String, body: String)] = []
        let c = Calendar.current
        for n in all() {
            if before, let d = c.date(byAdding: .day, value: -1, to: n.date), let t = c.date(bySettingHour: 10, minute: 0, second: 0, of: d) { o.append((n.id + "-1", t, "Yarın: \(n.name)", DayBell.text(n.date))) }
            if morning, let t = c.date(bySettingHour: 9, minute: 0, second: 0, of: n.date) { o.append((n.id + "-0", t, "Bugün: \(n.name)", DayBell.text(n.date))) }
        }
        DayBell.plan("ozelgun-", o)
    }
}

// MARK: - Yakıt ve masraf (Araçlarım'dan)
/// Bu ayın yakıtı, yolu ve masrafı Araçlarım'dan iki 64 bitlik sayıyla telefonun içinde geçer (GunKopru gibi).
/// 1: işaret 7 bit, dolum 5, kalan km 11, ₺/km kuruş 11, yol km 14, sıra 16 · 2: işaret 7, öbür masraf 20, yakıt ₺ 20, sıra 16
enum YakitKopru {
    static let ad = ["com.alikiyak.aracyakit1", "com.alikiyak.aracyakit2"]
    private static let token: [Int32] = ad.map { var t: Int32 = -1; return nRegister($0, &t) == 0 ? t : -1 }
    struct Data: Codable, Equatable { var tl = 0, other = 0, km = 0, kurus = 0, left = 0, fills = 0, day = 0 }
    static func oku() -> Data? {
        var a: UInt64 = 0, b: UInt64 = 0
        guard token[0] >= 0, token[1] >= 0, nGet(token[0], &a) == 0, nGet(token[1], &b) == 0, a >> 57 == 92, b >> 57 == 93, a & 0xffff == b & 0xffff else { return nil }
        return Data(tl: Int(b >> 16 & 0xfffff), other: Int(b >> 36 & 0xfffff), km: Int(a >> 16 & 0x3fff), kurus: Int(a >> 30 & 0x7ff), left: Int(a >> 41 & 0x7ff), fills: Int(a >> 52 & 0x1f), day: Int(a & 0xffff))
    }
    static func deneme(_ d: Data) {
        var a = UInt64(92) << 57 | UInt64(d.day), b = UInt64(93) << 57 | UInt64(d.day)
        a |= UInt64(d.km) << 16 | UInt64(d.kurus) << 30
        a |= UInt64(d.left) << 41 | UInt64(d.fills) << 52
        b |= UInt64(d.tl) << 16 | UInt64(d.other) << 36
        _ = nSet(token[0], a); _ = nSet(token[1], b)
    }
}
/// Kadrana çizilen araç bilgisi
struct CarSnap: Codable {
    var data: YakitKopru.Data?
    var care: UInt64
    static func take() -> CarSnap { CarCare.pull(); return CarSnap(data: CarCost.data, care: CarCare.saved) }
    /// Saatteki kadranın bilgisi
    static var onFace: CarSnap? {
        get { UserDefaults.standard.data(forKey: "aracKadranda").flatMap { try? JSONDecoder().decode(CarSnap.self, from: $0) } }
        set { UserDefaults.standard.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: "aracKadranda") }
    }
}
enum CarCost {
    private static var ud: UserDefaults { .standard }
    static var data: YakitKopru.Data? { get { ud.data(forKey: "carCost").flatMap { try? JSONDecoder().decode(YakitKopru.Data.self, from: $0) } } set { ud.set(try? JSONEncoder().encode(newValue), forKey: "carCost") } }
    /// Ay değiştiyse aylık rakamlar sıfırdan başlar; kalan yol ve km başına ücret aya bağlı değildir, kalır.
    /// (Araçlarım yeni ayda ilk kayda kadar bilgi göndermez)
    static var now: YakitKopru.Data? {
        guard let d = FaceSame.drawnCar?.data ?? data, let at = CarDays.date(d.day) else { return nil }
        if Calendar.current.isDate(at, equalTo: Date(), toGranularity: .month) { return d }
        return YakitKopru.Data(tl: 0, other: 0, km: 0, kurus: d.kurus, left: d.left, fills: 0, day: d.day)
    }
    /// Kadranın yenilenmesi için: yakıt ya da masraf eklenince hemen, yalnız km değiştiyse park edince bir kez.
    /// Yolda km her dakika değişir, kadran o sırada yüklenmez. Park haberi gelmezse km 15 dakika aynı kalınca yenilenir
    private static func raw(_ d: YakitKopru.Data) -> String {
        let all: [Int] = [d.tl, d.other, d.fills, d.km, d.left, d.kurus]
        return all.map { String($0) }.joined(separator: "-")
    }
    /// Bekleyen km yok: kadran yeni bilgiyle çizilebilir
    static var settled: Bool { guard let d = now else { return true }; return raw(d) == calm() }
    static func calm(_ at: Date = Date()) -> String {
        guard let d = now else { return "" }
        let money = "\(d.tl)-\(d.other)-\(d.fills)", all = raw(d), old = ud.string(forKey: "yakitGosterilen") ?? ""
        if old == all { return old }
        if ud.string(forKey: "yakitGorulen") != all { ud.set(all, forKey: "yakitGorulen"); ud.set(at, forKey: "yakitGorulenAn") }
        if old.hasPrefix(money + "-") {
            let seen: Date = ud.object(forKey: "yakitGorulenAn") as? Date ?? at
            let park: Date = ud.object(forKey: "parkAn") as? Date ?? Date.distantPast
            let shown: Date = ud.object(forKey: "yakitGosterilenAn") as? Date ?? Date.distantPast
            let still: TimeInterval = at.timeIntervalSince(seen), since: TimeInterval = at.timeIntervalSince(park)
            var parked = false
            if still >= 60, since >= 60, since < 1800, park > shown { parked = true }
            guard parked || still >= 900 else { return old }
        }
        ud.set(all, forKey: "yakitGosterilen"); ud.set(at, forKey: "yakitGosterilenAn")
        return all
    }
    static func pull() {
        guard let d = YakitKopru.oku(), d != data else { return }
        data = d
        Model.shared.objectWillChange.send()
    }
    static func listen() {
        pull()
        for n in YakitKopru.ad { CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, _, _, _ in DispatchQueue.main.async { CarCost.pull() } }, n as CFString, nil, .deliverImmediately) }
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in pull() }
    }
    static func money(_ n: Int) -> String { let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = Locale(identifier: "tr_TR"); return (f.string(from: NSNumber(value: n)) ?? "\(n)") + " ₺" }
    static func per(_ k: Int) -> String { String(format: "%d,%02d ₺", k / 100, k % 100) }
}

// MARK: - Hızlı not
enum QuickNotes {
    struct Note: Codable, Equatable, Identifiable {
        var id = String(UUID().uuidString.prefix(8))
        var text: String
        var at = Date()
        /// Eşten geldiyse adı
        var from: String?
    }
    private static var ud: UserDefaults { .standard }
    static var list: [Note] { get { ud.data(forKey: "hizliNot").flatMap { try? JSONDecoder().decode([Note].self, from: $0) } ?? [] } set { ud.set(try? JSONEncoder().encode(newValue), forKey: "hizliNot"); PackFace.changed(PackFace.note) } }
    static var bell: Bool { get { ud.bool(forKey: "hizliNotZil") } set { ud.set(newValue, forKey: "hizliNotZil") } }
    static func clean(_ t: String) -> String { String(t.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ").prefix(90)) }
    /// from: eşten gelen not; onun titreşimini PartnerNote gönderir
    @discardableResult static func add(_ t: String, from: String? = nil) -> Bool {
        let one = clean(t)
        guard !one.isEmpty else { return false }
        list = Array(([Note(text: one, from: from)] + list).prefix(30))
        if bell, from == nil { Model.shared.sendNotice("Not", one, quiet: true) }
        return true
    }
    static func done(_ id: String) { list.removeAll { $0.id == id } }
}
struct QuickNoteIntent: AppIntent {
    static var title: LocalizedStringResource = "Saate not"
    static var description = IntentDescription("Söylediğin notu Hızlı not kadranına yazar.")
    static var openAppWhenRun = false
    @Parameter(title: "Not", requestValueDialog: "Ne yazayım?") var text: String
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        let ok = QuickNotes.add(text)
        return .result(dialog: IntentDialog(stringLiteral: ok ? "Not yazıldı." : "Not boş, yazılmadı."))
    }
}

// MARK: - Maaş günü
enum PayDay {
    private static var ud: UserDefaults { .standard }
    /// 0: seçilmedi
    static var day: Int { get { ud.integer(forKey: "maasGun") } set { ud.set(newValue, forKey: "maasGun"); plan(); PackFace.changed(PackFace.pay) } }
    static var bell: Bool { get { ud.bool(forKey: "maasZil") } set { ud.set(newValue, forKey: "maasZil"); plan() } }
    static var line: Bool { get { ud.bool(forKey: "maasSatir") } set { ud.set(newValue, forKey: "maasSatir") } }
    /// O ayın ödeme günü: ay kısaysa son gün, hafta sonuysa önceki cuma
    static func pay(_ y: Int, _ m: Int, _ day: Int) -> Date? {
        let c = Calendar(identifier: .gregorian)
        guard let f = c.date(from: DateComponents(year: y, month: m, day: 1)), let n = c.range(of: .day, in: .month, for: f)?.count,
              let d = c.date(byAdding: .day, value: min(day, n) - 1, to: f) else { return nil }
        let w = c.component(.weekday, from: d)
        return c.date(byAdding: .day, value: w == 7 ? -1 : w == 1 ? -2 : 0, to: d)
    }
    /// Son ve sonraki ödeme
    static func span(_ day: Int, _ now: Date = Date()) -> (last: Date, next: Date)? {
        guard day > 0 else { return nil }
        let c = Calendar(identifier: .gregorian), z = c.startOfDay(for: now), y = c.component(.year, from: now), m = c.component(.month, from: now)
        let a = (-1...2).compactMap { k -> Date? in let t = y * 12 + m - 1 + k; return pay(t / 12, t % 12 + 1, day) }
        guard let i = a.firstIndex(where: { $0 >= z }), i > 0 else { return nil }
        return (a[i - 1], a[i])
    }
    static var left: Int? { span(day).map { DayBell.left($0.next) } }
    static func plan() {
        guard bell, day > 0 else { DayBell.plan("maas-", []); return }
        let c = Calendar(identifier: .gregorian), y = c.component(.year, from: Date()), m = c.component(.month, from: Date())
        DayBell.plan("maas-", (0..<8).compactMap { k in
            let t = y * 12 + m - 1 + k
            guard let d = pay(t / 12, t % 12 + 1, day), let at = c.date(bySettingHour: 9, minute: 0, second: 0, of: d) else { return nil }
            return (id: "\(t)", at: at, title: "Bugün maaş günü", body: DayBell.text(d))
        })
    }
}

// MARK: - Ramazan
enum Ramadan {
    static let tag = "ramazan"
    private static var ud: UserDefaults { .standard }
    /// Ramazan dışında da (nafile oruç) sayaç çalışsın
    static var always: Bool { get { ud.bool(forKey: "ramHep") } set { ud.set(newValue, forKey: "ramHep"); PackFace.changed(PackFace.ram) } }
    static let bells = ["ramIftar15", "ramSahur30", "ramIftar"], bellNames = ["İftara 15 dakika kala", "Sahur bitmeden 30 dakika önce", "İftar vakti girince"]
    static func bell(_ i: Int) -> Bool { ud.bool(forKey: bells[i]) }
    static func setBell(_ i: Int, _ v: Bool) { ud.set(v, forKey: bells[i]); plan() }
    static var wanted: Bool { PackFace.on(PackFace.ram) || (0..<3).contains { bell($0) } }

    /// Bugün Ramazan'ın kaçıncı günü; değilse nil
    static func day(_ now: Date = Date()) -> Int? {
        let c = Calendar(identifier: .gregorian), z = c.startOfDay(for: now)
        guard let back = c.date(byAdding: .day, value: -30, to: z), let s = SpecialDays.religious("Ramazan", back)?.date, let e = SpecialDays.religious("Ramazan Bayramı", s)?.date, z >= s, z < e else { return nil }
        return DayBell.left(z, s) + 1
    }
    static var active: Bool { always || day() != nil }
    /// Sıradaki an: iftar mı sahur mu, ne zaman, bir önceki
    struct Phase { let iftar: Bool, end: Date }
    static func phase(_ now: Date = Date()) -> Phase? {
        guard let t = Prayer.times(now), t.count == 6, let a = Prayer.date(t[0], on: now), let b = Prayer.date(t[4], on: now) else { return nil }
        if now < a { return Phase(iftar: false, end: a) }
        if now < b { return Phase(iftar: true, end: b) }
        let d = now.addingTimeInterval(86400)
        let u = Prayer.times(d) ?? t   // yarının vakti henüz gelmediyse bugünkü (bir iki dakika fark)
        return Prayer.date(u[0], on: d).map { Phase(iftar: false, end: $0) }
    }
    /// Kadrandaki iki sayı: son yarım saatte her dakika, önce 5 dakikada bir
    static func value(_ now: Date = Date()) -> (Int, Int) {
        guard let p = phase(now) else { return (0, 0) }
        var n = max(0, Int(ceil(p.end.timeIntervalSince(now) / 60)))
        if n > 30 { n = (n + 4) / 5 * 5 }
        return (min(23, n / 60), n % 60)
    }
    private static var tried = Date.distantPast
    static func tick() {
        guard wanted else { return }
        let now = Date()
        // vakit yoksa ya da 25 km'den uzağa gidildiyse yeniden alınır
        let la = ud.double(forKey: "lat"), lo = ud.double(forKey: "lon")
        let far = abs(la - ud.double(forKey: "ramLat")) + abs(lo - ud.double(forKey: "ramLon")) > 0.25
        if Prayer.times(now) == nil || Prayer.times(now.addingTimeInterval(86400)) == nil || far, now.timeIntervalSince(tried) > 900 {
            tried = now
            if far { ud.removeObject(forKey: "prTimes"); ud.set(la, forKey: "ramLat"); ud.set(lo, forKey: "ramLon") }
            Prayer.fetch { plan(); PackFace.changed(PackFace.ram) }
        }
        guard LiveText.onFace.ram, phase(now) != nil else { return }
        let v = value(now), k = v.0 * 60 + v.1
        guard k != ud.integer(forKey: "ramSent") else { return }
        // gece 5 dakikada bir saate gitmesin: iftardan sonra çeyrek saatte bir, sahura bir saat kala yine sık
        if let p = phase(now), !p.iftar, k > 60, k % 15 != 0 { return }
        guard !Model.shared.busy else { return }
        ud.set(k, forKey: "ramSent")
        Model.shared.sendLive()
    }
    static func plan() {
        var o: [(id: String, at: Date, title: String, body: String)] = []
        for d in [Date(), Date().addingTimeInterval(86400)] where always || day(d) != nil {
            guard let t = Prayer.times(d), t.count == 6, let a = Prayer.date(t[0], on: d), let b = Prayer.date(t[4], on: d) else { continue }
            let k = Prayer.dayKey(d)
            if bell(0) { o.append((k + "-a", b.addingTimeInterval(-900), "İftara 15 dakika", "İftar \(t[4])")) }
            if bell(1) { o.append((k + "-b", a.addingTimeInterval(-1800), "Sahurun bitmesine 30 dakika", "İmsak \(t[0])")) }
            if bell(2) { o.append((k + "-c", b, "İftar vakti", "Hayırlı iftarlar.")) }
        }
        DayBell.plan("ramazan-", o)
    }
}

// MARK: - Kadranlar
enum PackFace {
    static let album = "Fotoğraf albümü", days = "Özel günler", fuel = "Yakıt ve masraf", note = "Hızlı not", pay = "Maaş günü", ram = "Ramazan"
    static let home = "Eve varış", saying = "Günün sözü", jobs = "İş programı"   // altıncı paket (Pack6.swift)
    static let water = "Su halkası", bill = "Fatura günü", week = "Hafta planı", year = "Yıl çubuğu", night = "İyi geceler", month = "Ay özeti", memory = "Geçen yıl bugün", exit = "Çıkış sayacı"   // yedinci paket (Pack7.swift)
    static let card = "Profil kartı", pulse = "Nabız günü", stress = "Stres günü", social = "Sosyal profil", blue = "Mavi profil"   // onuncu paket (Pack10.swift)
    static let lock = "Kilit ekranı", term = "Eski bilgisayar", desk = "Masaüstü", phone = "Telefon", plain = "Sade kilit"   // on ikinci paket (Pack12.swift)
    static let panel = "Araç panosu"   // on birinci paket (Pack11.swift)
    static let gauge = "Yakıt göstergesi", road = "Gece yolu", garage = "Garaj", pump = "Benzinlik", tomb = "Anıtkabir ve araba", fort = "Ankara Kalesi ve araba", wheel = "Direksiyon başı"   // on üçüncü paket (Pack13.swift)
    static let list = [album, days, fuel, note, pay, ram, home, saying, jobs, water, bill, week, year, night, month, memory, exit, card, pulse, stress, social, blue, panel, lock, term, desk, phone, plain, gauge, road, garage, pump, tomb, fort, wheel, orbit, stars, bigHour, turning] + whirl + late
    static let orbit = "Yörünge", stars = "Takımyıldız", bigHour = "Büyük saat", turning = "Dönen rakam"   // on dördüncü paket (Pack14.swift)
    static let rim = "Fiorino jantı", tour = "Fiorino dünya turu", radar = "Radar taraması", jet = "Uçak motoru", turtle = "Kaplumbağa"   // on altıncı paket (Pack16.swift)
    static let whirl = [rim, tour, radar, jet, turtle]
    static let trip = "Son yolculuk", walk = "Yürüyüş", sheet = "Kartlı hava", arc = "Güneş yayı", arcPhoto = "Fotoğraflı güneş yayı"   // on yedinci paket (Pack17.swift)
    static let agenda = "Büyük saat ve randevu"   // on sekizinci paket (Pack18.swift)
    static let beach = "Kumsal", fortNight = "Kale gecesi"   // on dokuzuncu paket (Pack19.swift): ortak temalar. Kumsal güneş yaylıydı, saati dondurdu
    static let palm = "Palmiye", flip = "Yaprak saat", tunnel = "Siyah beyaz tünel", carved = "Kündekâri", balloon = "Kapadokya", galata = "Galata", lake = "Yıldızlı göl", snow = "Karlı orman"   // yirminci paket (Pack20.swift)
    static let themes = [beach, palm, flip, tunnel, carved, balloon, galata, lake, snow]
    static let late = [trip, walk, sheet, arc, arcPhoto, agenda, beach, fortNight, palm, flip, tunnel, carved, balloon, galata, lake, snow]
    static let arcs: Set<String> = []   // zemini saatte değişen güneş yayı kalmadı: saati donduruyordu (2.1.2027)
    private static var ud: UserDefaults { .standard }
    static let white = UIColor.white
    /// Denetim: bu an çizilir
    static var testNow: Date?
    static var now: Date { testNow ?? Date() }

    /// Bu kadran şu an saatte mi
    static func on(_ n: String) -> Bool { let t = Model.shared.d.template; return Gallery.name(t) == n && ud.object(forKey: "faceTpl") as? Int == t }
    /// İçindeki bilgi değişti: kadran saatteyse bir kez yenilenir, değilse yalnız önizleme
    static func changed(_ n: String) {
        if on(n) { if !ud.bool(forKey: "facePending") { FaceSame.pend("\(n) değişti: kadran yenilenecek") } }
        if Gallery.name(Model.shared.d.template) == n { Model.shared.render() }
    }
    /// Çizilen bilginin özeti: gün, albüm resmi, yakıt, sıradaki vakit. Değişince kadran yenilenir
    static func key(_ n: String) -> String {
        let d = Prayer.dayKey(Date())
        switch n {
        case album: return "a\(Album.at)-\(Album.list.count)"
        case fuel: return d + CarCost.calm()
        case note: return "n" + (QuickNotes.list.first?.id ?? "")
        case ram: return d + (Ramadan.active ? "\(Ramadan.phase()?.iftar ?? false)" : "")
        case home: return HomeWay.key
        case saying: return Saying.today().text
        case jobs: return WorkPlan.key
        case water: return "su\(Water.goal)"
        case bill: return d + (Money.bills.map { Money.upcoming($0).prefix(2).map { $0.n + $0.due + "\($0.a)" }.joined() } ?? "")
        case week: return WeekPlan.key
        case night: return "g" + GoodNight.rows(Date()).map { $0.1 }.joined() + Prayer.dayKey(GoodNight.day(Date()))
        case month: return d + MonthSum.rows(Date())[2].1
        case memory: return "m" + (Memory.pick?.id ?? "")
        case exit: return ExitClock.key
        case card, social, blue, lock, term, desk, phone: return d + Profil.key
        case panel: return d + CarPanel.key
        case gauge, road, garage, pump, tomb, fort, wheel: return d + CarPanel.key + CarScene.key(n)
        case plain: return d + Profil.key + plainKey
        case orbit, stars, bigHour, turning: return "m\(Templates.now().month)"   // yazıların yeri ayın adına göre ortalanır
        case trip: return TripCard.trip?.id ?? "yok"
        case walk: return TripCard.walk?.id ?? "yok"
        case sheet: return CityPic.province
        case agenda: return AgendaFace.key
        case fortNight: return "sabit"
        case arc, arcPhoto: return d + "-\(SunArc.cells)"
        case rim, tour, radar, jet, turtle: return "sabit"   // her yazı saatte kendisi değişir, yükleme gerekmez
        case pulse, stress: return d + DayGraph.key(n == pulse)
        default: return themes.contains(n) ? ThemeFace.key(n) : d
        }
    }
    static func sent() { SunArc.loaded(); ud.set(key(Gallery.name(Model.shared.d.template) ?? ""), forKey: "paketGitti") }
    static func tick() {
        Ramadan.tick(); WorkPlan.tick(); Festive.tick(); tick7(); DayGraph.tick()
        guard let n = Gallery.name(Model.shared.d.template), list.contains(n), on(n), !ud.bool(forKey: "facePending") else { return }
        if n == album, Album.due() { Album.next(); Model.shared.render() }
        // gece saate bakılmaz; Ramazan'da sahur ile iftar arası geçişte hemen değişir
        guard n == ram || n == home || n == exit || Calendar.current.component(.hour, from: Date()) >= 6 else { return }
        let k = key(n)
        guard k != ud.string(forKey: "paketGitti") else { return }
        FaceSame.pend("\(n) değişti: kadran yenilenecek") { ud.set(k, forKey: "paketGitti") }
    }

    static func build(_ n: String) -> Renderer.Layout {
        switch n {
        case album: return albumFace()
        case days: return daysFace()
        case fuel: return fuelFace()
        case note: return noteFace()
        case pay: return payFace()
        case home: return homeFace()
        case saying: return sayingFace()
        case jobs: return jobsFace()
        case water: return waterFace()
        case bill: return billFace()
        case week: return weekFace()
        case year: return yearFace()
        case night: return nightFace()
        case month: return monthFace()
        case memory: return memoryFace()
        case exit: return exitFace()
        case card: return cardFace()
        case pulse: return graphFace(true)
        case stress: return graphFace(false)
        case social: return socialFace()
        case blue: return blueFace()
        case panel: return carFace()
        case lock: return lockFace()
        case term: return termFace()
        case desk: return deskFace()
        case phone: return phoneFace()
        case plain: return plainFace()
        case gauge, road, garage, pump, tomb, fort, wheel: return sceneFace(n)
        case orbit: return orbitFace()
        case stars: return starsFace()
        case bigHour: return bigHourFace()
        case turning: return turningFace()
        case rim, tour, radar, jet, turtle: return whirlFace(n)
        case trip: return routeFace(TripCard.trip, false)
        case walk: return routeFace(TripCard.walk, true)
        case sheet: return sheetFace()
        case arc: return SunArc.face()
        case arcPhoto: return SunArc.face(pics: "yayf_")
        case fortNight: return ThemePair.fortFace()
        case agenda: return AgendaFace.face()
        default: return themes.contains(n) ? ThemeFace.build(n) : ramFace()
        }
    }

    // MARK: ortak parçalar
    static func sys(_ z: CGFloat, _ w: UIFont.Weight) -> UIFont { FaceLook.sys(ofSize: z, weight: w) }
    static func mid(_ b: Bitmap, _ t: String, _ f: UIFont, _ x: CGFloat, _ base: CGFloat, _ c: UIColor) { Renderer.drawText(b, t, f, x - Renderer.advance(f, t) / 2, base, c) }
    static func right(_ b: Bitmap, _ t: String, _ f: UIFont, _ x: CGFloat, _ base: CGFloat, _ c: UIColor) { Renderer.drawText(b, t, f, x - Renderer.advance(f, t), base, c) }
    static func fit(_ t: String, _ z: CGFloat, _ w: UIFont.Weight, _ maxW: CGFloat, least: CGFloat = 13) -> (UIFont, String) {
        var s = z, x = t
        while s > least, Renderer.advance(sys(s, w), x) > maxW { s -= 0.5 }
        while x.count > 3, Renderer.advance(sys(s, w), x) > maxW { x = String(x.dropLast(x.hasSuffix("…") ? 2 : 1)) + "…" }
        return (sys(s, w), x)
    }
    static func ground(_ cols: [UIColor], _ at: [CGFloat]) -> Bitmap {
        if let g = FaceLook.ground() { return g }
        let b = Bitmap(Renderer.W, Renderer.H)
        Renderer.linear(b.ctx, cols, at, .zero, CGPoint(x: 0, y: CGFloat(Renderer.H)))
        return b
    }
    static func box(_ b: Bitmap, _ r: CGRect, _ rad: CGFloat, _ c: UIColor) { b.ctx.setFillColor(c.cgColor); b.ctx.fillPart(UIBezierPath(roundedRect: r, cornerRadius: rad)) }
    /// Ortada büyük saat
    static func clock(_ L: inout Renderer.Layout, _ z: CGFloat, _ base: Int) {
        let f = sys(z, .semibold), d = Draw.Digits(f, white), t = Templates.now(), gap = Int(z * 0.27), x0 = 205 - (4 * d.w + gap) / 2
        L.items.append(d.item(x0, base, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(d.item(x0 + 2 * d.w + gap, base, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.2, 0.74] as [CGFloat] { Draw.dot(L.bg.ctx, CGFloat(x0 + 2 * d.w) + CGFloat(gap) / 2, CGFloat(base) - f.capHeight * q, z * 0.062, z * 0.062, white) }
    }
    /// "PER 31 ARALIK", ortada; hepsi canlı
    static func date(_ L: inout Renderer.Layout, _ z: CGFloat, _ w: UIFont.Weight, _ base: Int, _ col: UIColor) {
        let f = sys(z, w), d = Draw.Digits(f, col), t = Templates.now(), sp = Int(ceil(Renderer.advance(f, " "))), up = Gallery.monthsTitle.map { $0.uppercased(with: Locale(identifier: "tr_TR")) }
        let wd = Draw.words(Renderer.days, f, col, align: 1), mo = Draw.words(up, f, col, align: -1), a = Int(Renderer.advance(f, Renderer.days[t.dow])), n = 2 * d.w, e = Int(Renderer.advance(f, up[t.month]))
        let x = 205 - (a + sp + n + sp + e) / 2
        L.items.append(Renderer.Item(5, wd.imgs, x + a - wd.w + 2, base - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(d.item(x + a + sp, base, DataType.day, Align.left, t.day))
        L.items.append(Renderer.Item(5, mo.imgs, x + a + sp + n + sp - 2, base - mo.up, type: DataType.month, sample: t.month))
    }

    // MARK: 1 · Fotoğraf albümü
    private static func albumFace() -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, bg = Bitmap(W, H), c = bg.ctx, l = Album.list, i = Album.at
        Renderer.linear(c, [Draw.rgb(48, 58, 84), Draw.rgb(18, 20, 30)], [0, 1], .zero, CGPoint(x: 0, y: H))
        let im = l.isEmpty ? nil : UIImage(contentsOfFile: Album.url(l[i].id).path)?.cgImage
        if let im = im {
            let k = max(CGFloat(W) / CGFloat(im.width), CGFloat(H) / CGFloat(im.height)), w = CGFloat(im.width) * k, h = CGFloat(im.height) * k
            bg.draw(im, CGRect(x: (CGFloat(W) - w) / 2, y: (CGFloat(H) - h) * 0.4, width: w, height: h))
            Renderer.linear(c, [UIColor(white: 0, alpha: 0.55), UIColor(white: 0, alpha: 0.28), UIColor(white: 0, alpha: 0), UIColor(white: 0, alpha: 0), UIColor(white: 0, alpha: 0.6)], [0, 0.32, 0.46, 0.8, 1], .zero, CGPoint(x: 0, y: H))
        } else {
            Gallery.symAny(bg, ["photo.on.rectangle.angled"], 74, UIColor(white: 1, alpha: 0.7), cx: 205, cy: 300)
            mid(bg, "Fotoğraflarını seç", sys(21, .medium), 205, 392, UIColor(white: 1, alpha: 0.8))
        }
        var L = Renderer.Layout(bg: bg)
        date(&L, 24, .semibold, 62, white)
        clock(&L, 104, 158)
        if im != nil, Album.named {
            let n = l[i].name.trimmingCharacters(in: .whitespaces)
            if !n.isEmpty { let f = fit(n, 21, .semibold, 250); mid(bg, f.1, f.0, 205, l.count > 1 ? 456 : 468, white) }
            if l.count > 1 { mid(bg, "\(i + 1) / \(l.count)", sys(15, .medium), 205, 478, UIColor(white: 1, alpha: 0.82)) }
        }
        return L
    }

    // MARK: 2 · Özel günler
    private static func daysFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(27, 16, 48), Draw.rgb(11, 11, 18), Draw.rgb(58, 18, 71)], [0, 0.6, 1]), pink = Draw.rgb(255, 176, 240)
        var L = Renderer.Layout(bg: bg)
        clock(&L, 88, 118)
        date(&L, 20, .regular, 166, Draw.rgb(200, 191, 224))
        let a = Array(SpecialDays.all(now).prefix(3))
        for (i, n) in a.enumerated() {
            let y = 194 + CGFloat(i) * 83
            box(bg, CGRect(x: 34, y: y, width: 342, height: 72), 22, UIColor(white: 1, alpha: 0.12))
            Gallery.symAny(bg, [n.icon, "star.fill"], 25, pink, cx: 66, cy: y + 36)
            let k = DayBell.word(DayBell.left(n.date, now)), kf = sys(20, .semibold), kw = Renderer.advance(kf, k)
            right(bg, k, kf, 358, y + 43, pink)
            let f = fit(n.name, 20, .semibold, 358 - kw - 12 - 94, least: 14)
            Renderer.drawText(bg, f.1, f.0, 94, y + 33, white)
            Renderer.drawText(bg, DayBell.text(n.date), sys(15, .regular), 94, y + 55, UIColor(white: 1, alpha: 0.76))
        }
        if a.isEmpty { mid(bg, "Özel günlerini ekle", sys(20, .medium), 205, 300, white) }
        return L
    }

    // MARK: 3 · Yakıt ve masraf
    private static func fuelFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(13, 20, 32), Draw.rgb(8, 10, 16), Draw.rgb(16, 35, 63)], [0, 0.55, 1]), blue = Draw.rgb(169, 188, 216), d = CarCost.now, tint = UIColor(white: 1, alpha: 0.09)
        var L = Renderer.Layout(bg: bg)
        clock(&L, 90, 122)
        date(&L, 20, .regular, 170, blue)
        box(bg, CGRect(x: 34, y: 194, width: 342, height: 104), 26, tint)
        Gallery.symAny(bg, ["fuelpump.fill"], 34, Draw.rgb(80, 160, 255), cx: 340, cy: 246)
        Renderer.drawText(bg, "Bu ay yakıt", sys(16, .regular), 56, 224, blue)
        let m = fit(d.map { CarCost.money($0.tl) } ?? "—", 42, .semibold, 250)
        Renderer.drawText(bg, m.1, m.0, 55, 274, white)
        let two: [(String, String)] = [("Km başına", d.flatMap { $0.kurus > 0 ? CarCost.per($0.kurus) : nil } ?? "—"), d.map { $0.left > 0 } == true ? ("Kalan yol", "\(d!.left) km") : ("Gidilen yol", d.flatMap { $0.km > 0 ? "\($0.km) km" : nil } ?? "—")]
        for (i, q) in two.enumerated() {
            let x = 34 + CGFloat(i) * 177
            box(bg, CGRect(x: x, y: 310, width: 165, height: 82), 22, tint)
            Renderer.drawText(bg, q.0, sys(15, .regular), x + 17, 337, blue)
            let f = fit(q.1, 25, .semibold, 134)
            Renderer.drawText(bg, f.1, f.0, x + 17, 372, white)
        }
        mid(bg, d == nil ? "Araçlarım'ı bir kez aç" : CarDays.short, sys(17, .medium), 205, 428, blue)
        return L
    }

    // MARK: 4 · Hızlı not
    private static func noteFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(27, 31, 43), Draw.rgb(11, 12, 17)], [0, 1]), grey = Draw.rgb(169, 179, 204), ink = Draw.rgb(58, 47, 5), l = QuickNotes.list
        var L = Renderer.Layout(bg: bg)
        clock(&L, 90, 120)
        date(&L, 20, .regular, 168, grey)
        box(bg, CGRect(x: 32, y: 192, width: 346, height: 200), 24, Draw.rgb(255, 229, 143))
        guard let n = l.first else {
            mid(bg, "Not yok", sys(25, .semibold), 205, 290, ink)
            mid(bg, "Uygulamadan ya da Siri ile ekle", sys(16, .regular), 205, 320, ink.withAlphaComponent(0.75))
            return L
        }
        Renderer.drawText(bg, String((n.from ?? "").prefix(14)) + (n.from == nil ? "" : " · ") + (Calendar.current.isDateInToday(n.at) ? (n.from == nil ? "Not · " : "") : DayBell.text(n.at, "d MMM") + " · ") + DayBell.text(n.at, "HH:mm"), sys(15, .regular), 54, 222, ink.withAlphaComponent(0.7))
        // sığan en büyük yazı, en çok 5 satır
        var z: CGFloat = 30, rows: [String] = []
        while true {
            rows = wrap(n.text, sys(z, .semibold), 302)
            if CGFloat(rows.count) * z * 1.2 <= 154 || z <= 16 { break }
            z -= 1
        }
        for (i, r) in rows.prefix(Int(154 / (z * 1.2))).enumerated() { Renderer.drawText(bg, r, sys(z, .semibold), 54, 230 + z + CGFloat(i) * z * 1.2, ink) }
        if l.count > 1 { let f = fit("Sonraki: " + l[1].text, 17, .regular, 270, least: 15); mid(bg, f.1, f.0, 205, 424, grey) }
        return L
    }
    static func wrap(_ t: String, _ f: UIFont, _ w: CGFloat) -> [String] {
        var o: [String] = [], cur = ""
        for word in t.split(separator: " ").map(String.init) {
            var rest = word
            let join = cur.isEmpty ? rest : cur + " " + rest
            if Renderer.advance(f, join) <= w { cur = join; continue }
            if !cur.isEmpty { o.append(cur); cur = "" }
            while Renderer.advance(f, rest) > w, rest.count > 1 {   // satırdan uzun sözcük bölünür
                var n = rest.count - 1
                while n > 1, Renderer.advance(f, String(rest.prefix(n))) > w { n -= 1 }
                o.append(String(rest.prefix(n))); rest = String(rest.dropFirst(n))
            }
            cur = rest
        }
        if !cur.isEmpty { o.append(cur) }
        return o
    }

    // MARK: 5 · Maaş günü
    private static func payFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(12, 42, 30), Draw.rgb(7, 16, 12), Draw.rgb(15, 61, 42)], [0, 0.6, 1]), soft = Draw.rgb(169, 216, 192), c = bg.ctx
        var L = Renderer.Layout(bg: bg)
        clock(&L, 90, 122)
        date(&L, 20, .regular, 170, soft)
        let p = CGPoint(x: 205, y: 304), s = PayDay.span(PayDay.day, now)
        c.setLineWidth(15); c.setLineCap(.round)
        c.setStrokeColor(UIColor(white: 1, alpha: 0.13).cgColor); c.addArc(center: p, radius: 86, startAngle: 0, endAngle: 2 * .pi, clockwise: false); c.strokePath()
        if let s = s {
            let left = DayBell.left(s.next, now), all = max(1, DayBell.left(s.next, s.last)), k = CGFloat(all - left) / CGFloat(all)
            c.setStrokeColor(Draw.rgb(70, 209, 138).cgColor)
            c.addArc(center: p, radius: 86, startAngle: -.pi / 2, endAngle: -.pi / 2 + 2 * .pi * (left == 0 ? 1 : max(0.02, k)), clockwise: false); c.strokePath()
            if left == 0 { mid(bg, "Bugün", sys(38, .bold), 205, 318, white) }
            else { mid(bg, "\(left)", sys(62, .bold), 205, 318, white); mid(bg, "gün kaldı", sys(18, .regular), 205, 346, soft) }
            mid(bg, "Maaş günü", sys(21, .semibold), 205, 430, white)
            mid(bg, DayBell.text(s.next, "d MMMM EEEE"), sys(16, .regular), 205, 454, soft)
        } else {
            mid(bg, "Gününü", sys(24, .semibold), 205, 302, white); mid(bg, "seç", sys(24, .semibold), 205, 330, white)
            mid(bg, "Maaş günü", sys(21, .semibold), 205, 430, white)
        }
        return L
    }

    // MARK: 6 · Ramazan
    private static func ramFace() -> Renderer.Layout {
        let W = CGFloat(Renderer.W), H = CGFloat(Renderer.H), gold = Draw.rgb(255, 217, 138), soft = Draw.rgb(207, 216, 245)
        let bg = ground([Draw.rgb(7, 18, 46), Draw.rgb(18, 39, 90), Draw.rgb(166, 101, 55)], [0, 0.6, 1]), c = bg.ctx, own = FaceLook.now?.look.bg != nil
        if !own {
            // cami: kubbe ve iki minare
            let p = CGMutablePath(), y0 = H
            p.addRect(CGRect(x: 0, y: y0 - 40, width: W, height: 40))
            p.move(to: CGPoint(x: 108, y: y0 - 38)); p.addCurve(to: CGPoint(x: 205, y: y0 - 112), control1: CGPoint(x: 108, y: y0 - 82), control2: CGPoint(x: 150, y: y0 - 106))
            p.addCurve(to: CGPoint(x: 302, y: y0 - 38), control1: CGPoint(x: 260, y: y0 - 106), control2: CGPoint(x: 302, y: y0 - 82)); p.closeSubpath()
            p.addRect(CGRect(x: 203.5, y: y0 - 124, width: 3, height: 14))
            for x in [74, 336] as [CGFloat] {
                p.addRect(CGRect(x: x - 4, y: y0 - 118, width: 8, height: 90)); p.addRect(CGRect(x: x - 7, y: y0 - 92, width: 14, height: 4))
                p.move(to: CGPoint(x: x - 4, y: y0 - 118)); p.addLine(to: CGPoint(x: x, y: y0 - 146)); p.addLine(to: CGPoint(x: x + 4, y: y0 - 118)); p.closeSubpath()
            }
            c.setFillColor(Draw.rgb(5, 10, 24).cgColor); c.addPath(p); c.fillPath()
            RainModular.symbol(bg, "moon.fill", [Draw.rgb(255, 224, 138)], 36, 326, 64)
        }
        var L = Renderer.Layout(bg: bg)
        let t = Prayer.times(now), d = Ramadan.day(now), city = fit(ud.string(forKey: "xIlce").flatMap { $0.isEmpty ? nil : $0 } ?? ud.string(forKey: "xCity") ?? "", 19, .regular, 190)
        Renderer.drawText(bg, city.1, city.0, 44, 60, soft)
        Renderer.drawText(bg, d.map { "\($0) Ramazan" } ?? DayBell.text(now), sys(20, .semibold), 44, 85, white)
        clock(&L, 90, 176)
        if d != nil || Ramadan.always, let p = Ramadan.phase(now) {
            mid(bg, p.iftar ? "İftara kalan" : "Sahura kalan", sys(18, .regular), 205, 214, soft)
            // "1 sa 55 dk": iki sayı canlı, birimler çizili; sayılar sağa dayalı durur
            let f = sys(44, .semibold), u = sys(24, .medium), n = Draw.Digits(f, gold), a = Int(Renderer.advance(u, "sa")), b = Int(Renderer.advance(u, "dk")), v = Ramadan.value(now)
            let hw = (v.0 > 9 ? 2 : 1) * n.w, all = hw + 6 + a + 14 + 2 * n.w + 6 + b, x = 205 - all / 2
            let h = n.item(x + hw, 258, LiveText.typeCity, Align.right, v.0), m = n.item(x + hw + 6 + a + 14 + 2 * n.w, 258, LiveText.typeMissed, Align.right, v.1)
            h.tag = Ramadan.tag; m.tag = Ramadan.tag
            L.items.append(h); L.items.append(m)
            Renderer.drawText(bg, "sa", u, CGFloat(x + hw + 6), 258, gold); Renderer.drawText(bg, "dk", u, CGFloat(x + all - b), 258, gold)
        } else if let r = SpecialDays.religious("Ramazan", now) {
            let n = DayBell.left(r.date, now)
            mid(bg, t == nil && Ramadan.active ? "Vakitler alınıyor" : "Ramazan'a", sys(18, .regular), 205, 214, soft)
            mid(bg, n == 1 ? "yarın" : "\(n) gün", sys(44, .semibold), 205, 258, gold)
        }
        Renderer.drawText(bg, d != nil || Ramadan.always ? "Sahur" : "İmsak", sys(18, .regular), 48, 300, soft); Renderer.drawText(bg, t?[0] ?? "--:--", sys(25, .semibold), 48, 328, white)
        right(bg, d != nil || Ramadan.always ? "İftar" : "Akşam", sys(18, .regular), 362, 300, soft); right(bg, t?[4] ?? "--:--", sys(25, .semibold), 362, 328, white)
        return L
    }
}
