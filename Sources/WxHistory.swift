import SwiftUI
import Charts

/// Hava geçmişi (gün gün) ve işlem kayıtları (ay ay dosya). İkisi de süresiz kalır; yalnız uygulama silinirse gider.
/// Yönetici: Ali Kıyak
enum WxHistory {
    struct Day: Codable, Identifiable {
        var d: String            // 2026-12-27
        var hi: Int, lo: Int, code: Int
        var mm: Double? = nil    // yağış, mm
        var cm: Double? = nil    // kar, cm
        var place: String? = nil // o gün bulunduğun yer (uygulama kaydettiyse)
        var done: Bool? = nil    // gün bitti, kesin değer
        var id: String { d }
        var wet: Bool { code >= 51 && !snow }
        var snow: Bool { (71...77).contains(code) || code == 85 || code == 86 }
    }
    private static let q = DispatchQueue(label: "wxhistory")
    private static var mem: [String: Day]?
    static let changed = Notification.Name("wxHistory")
    static var url: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("hava-gecmisi.json") }
    static let key: DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.calendar = Calendar(identifier: .gregorian); f.dateFormat = "yyyy-MM-dd"; return f }()

    private static func load() -> [String: Day] {
        if let m = mem { return m }
        var m: [String: Day] = [:]
        if let data = try? Data(contentsOf: url) {
            if let a = try? JSONDecoder().decode([Day].self, from: data) { for x in a { m[x.d] = x } }
            // okunamayan dosyanın üstüne yazılmasın
            else { try? FileManager.default.copyItem(at: url, to: url.deletingPathExtension().appendingPathExtension("bozuk.json")) }
        }
        mem = m
        return m
    }
    private static func save(_ m: [String: Day]) {
        mem = m
        if let data = try? JSONEncoder().encode(m.values.sorted { $0.d < $1.d }) { try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]) }
        DispatchQueue.main.async { NotificationCenter.default.post(name: changed, object: nil) }
    }
    static var all: [Day] { q.sync { load().values.sorted { $0.d < $1.d } } }

    /// Her hava güncellemesinde bugünün kaydı yenilenir
    static func note(hi: Int, lo: Int, now: Int, code: Int, place: String) {
        let d = key.string(from: Date())
        q.async {
            var m = load()
            var x = m[d] ?? Day(d: d, hi: max(hi, now), lo: min(lo, now), code: code)
            x.hi = max(hi, now); x.lo = min(lo, now); x.code = code
            if place != "Konum", !place.isEmpty { x.place = place }
            m[d] = x
            save(m)
        }
    }

    /// Eksik ve bitmemiş günleri tamamlar; ilk seferde son 1 yılı da indirir. Günde bir kez çalışır.
    static func fill(_ lat: Double, _ lon: Double, force: Bool = false) async {
        let ud = UserDefaults.standard, today = key.string(from: Date())
        guard force || ud.string(forKey: "wxHistFill") != today else { return }
        let cal = Calendar.current, now = Date(), old = q.sync { load() }
        guard let year = cal.date(byAdding: .day, value: -365, to: now), let near = cal.date(byAdding: .day, value: -8, to: now) else { return }
        // son günler tahmin servisinden (arşiv birkaç gün geriden gelir)
        let vars = "daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum,snowfall_sum&timezone=auto"
        var got = await days(String(format: "https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&past_days=8&forecast_days=1&", lat, lon) + vars)
        guard !got.isEmpty else { return }
        var ok = true, from = year
        while from < near, old[key.string(from: from)]?.done == true { from = cal.date(byAdding: .day, value: 1, to: from) ?? near }
        if from < near {
            let a = await days(String(format: "https://archive-api.open-meteo.com/v1/archive?latitude=%.4f&longitude=%.4f&", lat, lon) + "start_date=\(key.string(from: from))&end_date=\(key.string(from: near))&" + vars)
            if a.isEmpty { ok = false }
            got = a + got
        }
        let list = got
        q.sync {
            var m = load()
            for var x in list {
                if x.d >= today {
                    if var t = m[x.d] { t.mm = x.mm; t.cm = x.cm; m[x.d] = t } else { m[x.d] = x }
                    continue
                }
                if m[x.d]?.done == true { continue }
                x.place = m[x.d]?.place; x.done = true
                // uygulamanın o gün gördüğü değerler başka semtteyse kalsın, yalnız yağış eklenir
                if let mine = m[x.d], mine.place != nil { x.hi = mine.hi; x.lo = mine.lo; x.code = mine.code }
                m[x.d] = x
            }
            save(m)
        }
        if ok { ud.set(today, forKey: "wxHistFill") }
    }
    private static func days(_ s: String) async -> [Day] {
        guard let u = URL(string: s), let (data, _) = try? await URLSession.shared.data(from: u),
              let j = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any], let d = j["daily"] as? [String: Any], let t = d["time"] as? [String] else { return [] }
        func num(_ k: String, _ i: Int) -> Double? { let a = d[k] as? [Any] ?? []; return i < a.count ? (a[i] as? NSNumber)?.doubleValue : nil }
        var o: [Day] = []
        for i in t.indices {
            guard let h = num("temperature_2m_max", i), let l = num("temperature_2m_min", i), let c = num("weather_code", i) else { continue }
            o.append(Day(d: t[i], hi: Int(h.rounded()), lo: Int(l.rounded()), code: Int(c), mm: num("precipitation_sum", i), cm: num("snowfall_sum", i)))
        }
        return o
    }

    // MARK: ay ay
    struct Month: Identifiable {
        let id: String; let days: [Day]
        var hi: Day { days.max { $0.hi < $1.hi } ?? days[0] }
        var lo: Day { days.min { $0.lo < $1.lo } ?? days[0] }
        var avg: Int { Int((Double(days.reduce(0) { $0 + $1.hi + $1.lo }) / Double(2 * days.count)).rounded()) }
        var wet: Int { days.filter { $0.wet }.count }
        var snow: Int { days.filter { $0.snow }.count }
        var clear: Int { days.filter { $0.code <= 1 }.count }
        var mm: Double { days.reduce(0) { $0 + ($1.mm ?? 0) } }
    }
    static func months(_ a: [Day]) -> [Month] {
        Dictionary(grouping: a) { String($0.d.prefix(7)) }.map { Month(id: $0.key, days: $0.value.sorted { $0.d < $1.d }) }.sorted { $0.id > $1.id }
    }
    static let names = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
    static func title(_ ym: String, year: Bool = true) -> String {
        let p = ym.split(separator: "-").compactMap { Int($0) }
        guard p.count >= 2, (1...12).contains(p[1]) else { return ym }
        return names[p[1] - 1] + (year ? " \(p[0])" : "")
    }
    static func icon(_ c: Int) -> (String, Color) {
        switch c {
        case 0, 1: return ("sun.max.fill", .orange)
        case 2: return ("cloud.sun.fill", .orange)
        case 3: return ("cloud.fill", .gray)
        case 45, 48: return ("cloud.fog.fill", .gray)
        case 71...77, 85, 86: return ("snowflake", Color(red: 0.3, green: 0.68, blue: 0.95))
        case 51...67, 80...82: return ("cloud.rain.fill", .blue)
        default: return ("cloud.bolt.rain.fill", .purple)
        }
    }
}

/// İşlem kayıtları: her ay ayrı dosya, satır başı "27 14:05 …"
enum OpLog {
    private static let q = DispatchQueue(label: "oplog")
    static var dir: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("kayitlar", isDirectory: true) }
    private static func file(_ ym: String) -> URL { dir.appendingPathComponent("islem-\(ym).txt") }
    static func add(_ t: String) {
        let k = WxHistory.key.string(from: Date()), c = Calendar.current.dateComponents([.hour, .minute], from: Date())
        let day = String(k.suffix(2)), at = String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
        let line: String = "\(day) \(at) \(t.replacingOccurrences(of: "\n", with: " "))\n"
        q.async {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let u = file(String(k.prefix(7))), data = Data(line.utf8)
            if let h = try? FileHandle(forWritingTo: u) { _ = try? h.seekToEnd(); try? h.write(contentsOf: data); try? h.close() }
            else if !FileManager.default.fileExists(atPath: u.path) { try? data.write(to: u, options: .completeFileProtectionUntilFirstUserAuthentication) }
        }
    }
    static var months: [String] {
        let a = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
        return a.filter { $0.hasPrefix("islem-") && $0.hasSuffix(".txt") }.map { String($0.dropFirst(6).dropLast(4)) }.sorted(by: >)
    }
    struct Group: Identifiable { let id: String; let lines: [String] }
    /// Günlere bölünmüş, en yeni üstte
    static func days(_ ym: String) -> [Group] {
        let s = q.sync { (try? String(contentsOf: file(ym), encoding: .utf8)) ?? "" }
        let rows = s.split(separator: "\n").map(String.init).filter { $0.count > 3 }
        return Dictionary(grouping: rows) { String($0.prefix(2)) }.map { Group(id: $0.key, lines: $0.value.reversed().map { String($0.dropFirst(3)) }) }.sorted { $0.id > $1.id }
    }
}

extension OpLog {
    enum Kind { case ok, info, bad }
    struct Plain: Identifiable {
        let id: Int; let time: String, title: String, note: String, icon: String, kind: Kind, raw: String
        var count = 1
        var color: Color { kind == .ok ? .green : kind == .bad ? .red : .blue }
    }
    /// Teknik satırı herkesin anlayacağı cümleye çevirir. nil: gösterilmeye değmez (yalnız teknik ayrıntıda)
    static func plain(_ t: String) -> (String, String, String, Kind)? {
        func has(_ s: String) -> Bool { t.contains(s) }
        // işe yaramayan ara satırlar
        if has("Gönderim başladı") || has("Atlandı") || has("Simge denemesi") || has("aynısı az önce") || has("Güncelleme saatleri bitiyor") { return nil }
        // sorunlar (düzeltmesiyle birlikte)
        if has("Bluetooth izni yok") { return ("Bluetooth izni kapalı", "iPhone Ayarlar › Kadran Atölyesi › Bluetooth'u aç.", "exclamationmark.triangle.fill", .bad) }
        if has("Bluetooth kapalı") { return ("Telefonun Bluetooth'u kapalıydı", "Açınca kendiliğinden devam eder.", "exclamationmark.triangle.fill", .bad) }
        if has("Hava alınamadı") || has("hava verisi okunamadı") { return ("Hava bilgisi alınamadı", "İnternet ya da konum yanıt vermedi. Yeniden denenir.", "icloud.slash.fill", .bad) }
        if has("Sinyal zayıf") { return ("Hava saate gitti, kadran bekliyor", "Telefon uzaktaydı. Yaklaşınca kadran da yenilenir.", "wifi.exclamationmark", .info) }
        if has("sığmıyor") { return ("Kadran saate sığmadı", "Daha sade bir fotoğraf seç ya da birkaç öğe kaldır.", "exclamationmark.triangle.fill", .bad) }
        if has("bağlantı kurulamadı") || has("saat bulunamadı") { return ("Saate ulaşılamadı", "Saat uzakta, kapalı ya da şarjı bitmiş olabilir. Yeniden denenir.", "applewatch.slash", .bad) }
        if has("bağlantı koptu") || has("zaman aşımı") || has("yanıtsız") || has("yanıt vermedi (") || has("onaylamadı") || has("reddetti") { return ("Gönderim yarıda kaldı", "Saat bağlantısı koptu. Yeniden denenir.", "exclamationmark.triangle.fill", .bad) }
        if has("Önceki iş takıldı") { return ("Uygulama takılmıştı, kendini düzeltti", "Bir şey yapman gerekmez.", "arrow.clockwise", .info) }
        if has("Saatlik derece eksik") { return ("Saatlik tahmin eksik geldi", "Yeniden istendi.", "icloud", .info) }
        // cevapsız ve uyarılar
        if has("Cevapsız") && has("gitmedi") { return ("Cevapsız arama saate gidemedi", "", "phone.down.fill", .bad) }
        if has("Cevapsız sıfırlandı") { return ("Cevapsız arama sayısı sıfırlandı", "", "phone.fill", .info) }
        if has("canlı cevapsıza yer yok") { return ("Bu kadranda cevapsız yazısına yer yok", "", "phone.fill", .info) }
        if has("Cevapsız") { return ("Cevapsız arama saate yazıldı", "", "phone.fill", .ok) }
        if has("Pil uyarısı") { return has("gitmedi") ? ("Pil uyarısı saate gidemedi", "", "battery.25", .bad) : has("kapatma") || has("bitti") ? ("Pil uyarısı saatten kaldırıldı", "", "battery.75", .ok) : ("Pil uyarısı saate gönderildi", "", "battery.25", .ok) }
        if has("Simgeli bildirim") { return has("gönderildi") ? ("Bildirim saate gitti", "", "bell.fill", .ok) : ("Bildirim saate gidemedi", "", "bell.slash.fill", .bad) }
        if has("Saat titretme") { return has("gönderildi") ? ("Saatimi bul çalıştı", "", "applewatch.radiowaves.left.and.right", .ok) : ("Saatimi bul saate ulaşamadı", "", "applewatch.slash", .bad) }
        // şarj ve ekran
        if has("Saat şarja takıldı") { return ("Saat şarja takıldı", pct(t), "bolt.fill", .info) }
        if has("Saat şarjdan alındı") { return ("Saat şarjdan alındı", pct(t), "bolt.slash.fill", .info) }
        if has("Telefon şarja takıldı") { return ("Telefon şarja takıldı", "", "bolt.fill", .info) }
        if has("Telefon şarjdan") { return ("Telefon şarjdan çıkarıldı", "", "bolt.slash.fill", .info) }
        if has("Telefon pili") { return ("Telefonun pili azaldı", "", "battery.25", .info) }
        if has("Daima açık ekran") { return (has("açıldı") ? "Daima açık ekran açıldı" : "Daima açık ekran kapandı", "Ayarladığın saate göre.", "sun.max.fill", .info) }
        if has("Gece kadranına") { return ("Gece kadranına geçildi", tail(t), "moon.fill", .info) }
        if has("Gündüz kadranına") { return ("Gündüz kadranına dönüldü", tail(t), "sun.max.fill", .info) }
        // yer
        if has("Çevredeki yerler") || has("Yeni semtler") { return ("Yakındaki semtler öğrenildi", tail(t), "mappin.and.ellipse", .info) }
        if has("Meşhur yer:") { return ("Meşhur yer resmi değişti", tail(t), "photo", .info) }
        if has("Semt: ") { return ("Semt adı bulunamadı", "İlçe adı yazılır.", "mappin.slash", .info) }
        if has("Semt OpenStreetMap") { return ("Semt bulundu", tail(t), "mappin", .info) }
        if has("3 dk aynı semtte") || has("Durdun (") || has("kadranda hazır") || has("listede yok") || has("hava gidiyor") || has("hava gönderiliyor") {
            return ("Yer değişti, hava yenileniyor", place(t), "location.fill", .info)
        }
        // kadranın yenilenme nedeni
        if has("Hava değişti") || has("Gökyüzü değişti") || has("tahmin eskidi") { return ("Hava değişti, kadran yenilenecek", "", "cloud.sun.fill", .info) }
        if has("Gün değişti") { return ("Yeni gün, kadran yenilenecek", "", "calendar", .info) }
        if has("yenilenecek") || has("kadran gönderiliyor") { return ("Kadran yenilenecek", "", "arrow.clockwise", .info) }
        // başarı
        if t.hasPrefix("Tamam") {
            if has("Saat ayarlandı") { return ("Saatin saati ayarlandı", "", "clock.fill", .ok) }
            return has(" KB") || has("Kadran") || has("kadran") ? ("Kadran saate yüklendi", "", "checkmark.circle.fill", .ok) : ("Hava saate gönderildi", "", "cloud.sun.fill", .ok)
        }
        return nil
    }
    private static func pct(_ t: String) -> String { t.range(of: "%[0-9]+", options: .regularExpression).map { "Pil " + t[$0] } ?? "" }
    private static func clean(_ s: String) -> String { s.replacingOccurrences(of: " ·arka plan", with: "").replacingOccurrences(of: " · arka plan", with: "").trimmingCharacters(in: .whitespaces) }
    private static func tail(_ t: String) -> String { t.range(of: ": ").map { clean(String(t[$0.upperBound...])) } ?? "" }
    private static func place(_ t: String) -> String {
        if let a = t.firstIndex(of: "("), let b = t.firstIndex(of: ")"), a < b, t.hasPrefix("Durdun") || t.hasPrefix("3 dk") { return String(t[t.index(after: a)..<b]) }
        for k in [": ", " kadranda", " listede"] { if let r = t.range(of: k) { return clean(String(t[..<r.lowerBound])) } }
        return ""
    }
    /// Bir günün satırları (en yeni üstte); art arda aynı olanlar tek satırda toplanır
    static func plainDay(_ lines: [String]) -> [Plain] {
        var o: [Plain] = []
        for (i, l) in lines.enumerated() {
            let body = String(l.dropFirst(6))
            guard let p = plain(body) else { continue }
            if let last = o.last, last.title == p.0, last.note == p.1 { o[o.count - 1].count += 1; continue }
            o.append(Plain(id: i, time: String(l.prefix(5)), title: p.0, note: p.1, icon: p.2, kind: p.3, raw: body))
        }
        return o
    }
    static func summary(_ a: [Plain]) -> String {
        func n(_ t: String) -> Int { a.filter { $0.title == t }.reduce(0) { $0 + $1.count } }
        var o: [String] = []
        let wx = n("Hava saate gönderildi"), f = n("Kadran saate yüklendi"), bad = a.filter { $0.kind == .bad }.reduce(0) { $0 + $1.count }
        if wx > 0 { o.append("Hava \(wx) kez") }
        if f > 0 { o.append("kadran \(f) kez gitti") } else if wx > 0 { o[0] += " gitti" }
        o.append(bad == 0 ? "sorun yok" : "\(bad) sorun")
        return o.joined(separator: ", ")
    }
}

struct PlainRow: View {
    let p: OpLog.Plain
    var body: some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: p.icon).foregroundColor(p.color).frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(p.title + (p.count > 1 ? " (\(p.count) kez)" : "")).font(.subheadline)
                if !p.note.isEmpty { Text(p.note).font(.footnote).foregroundColor(.gray) }
            }
            Spacer(minLength: 6)
            Text(p.time).font(.footnote.monospacedDigit()).foregroundColor(.gray)
        }
    }
}

// MARK: - sayfalar

struct WxHistoryPage: View {
    @State private var months: [WxHistory.Month] = []
    @State private var loading = false
    var body: some View {
        Form {
            if months.isEmpty {
                Section { HStack { if loading { ProgressView().padding(.trailing, 6) }; Text(loading ? "Kayıtlar getiriliyor…" : "Henüz kayıt yok. Hava bir kez güncellenince dolar.").foregroundColor(.gray) } }
            }
            ForEach(years, id: \.0) { y in
                Section(y.0) { ForEach(y.1) { m in NavigationLink { WxMonthPage(month: m) } label: { row(m) } } }
            }
            if !months.isEmpty {
                Section {
                    ShareLink(item: WxHistory.url) { Label("Dosya olarak kaydet", systemImage: "square.and.arrow.up") }
                } footer: { Text("Kayıtlar silinmez. Uygulamayı silersen gider, önce dosya olarak kaydet. Yer adı yazmayan günler, şu anki konumunun geçmiş havasıdır (Open-Meteo).") }
            }
        }
        .task { await refresh() }
        .onReceive(NotificationCenter.default.publisher(for: WxHistory.changed)) { _ in months = WxHistory.months(WxHistory.all) }
    }
    private var years: [(String, [WxHistory.Month])] {
        Dictionary(grouping: months) { String($0.id.prefix(4)) }.map { ($0.key, $0.value) }.sorted { $0.0 > $1.0 }
    }
    private func refresh() async {
        months = WxHistory.months(WxHistory.all)
        let ud = UserDefaults.standard
        guard ud.object(forKey: "lat") != nil else { return }
        loading = true
        await WxHistory.fill(ud.double(forKey: "lat"), ud.double(forKey: "lon"))
        months = WxHistory.months(WxHistory.all); loading = false
    }
    private func row(_ m: WxHistory.Month) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(WxHistory.title(m.id, year: false)).font(.system(size: 17, weight: .semibold))
                HStack(spacing: 10) {
                    if m.clear > 0 { tag("sun.max.fill", .orange, m.clear) }
                    if m.wet > 0 { tag("cloud.rain.fill", .blue, m.wet) }
                    if m.snow > 0 { tag("snowflake", Color(red: 0.3, green: 0.68, blue: 0.95), m.snow) }
                }
            }
            Spacer()
            Text("\(m.hi.hi)°").foregroundColor(.orange).font(.system(size: 17, weight: .semibold))
            Text("\(m.lo.lo)°").foregroundColor(.blue).font(.system(size: 17, weight: .semibold)).frame(minWidth: 38, alignment: .trailing)
        }.padding(.vertical, 3)
    }
    private func tag(_ s: String, _ c: Color, _ n: Int) -> some View {
        HStack(spacing: 3) { Image(systemName: s).foregroundColor(c); Text("\(n) gün").foregroundColor(.gray) }.font(.system(size: 12))
    }
}

struct WxMonthPage: View {
    let month: WxHistory.Month
    var body: some View {
        Form {
            Section { Text(story).font(.system(size: 16)).fixedSize(horizontal: false, vertical: true) } header: { Text("Bu ay ne oldu") }
            Section {
                HStack(spacing: 14) { legend(.orange, "Gündüz"); legend(.blue, "Gece") }.font(.footnote)
                chart.frame(height: 170).padding(.vertical, 6)
                info("En sıcak", "\(month.hi.hi)° · \(day(month.hi.d))")
                info("En soğuk", "\(month.lo.lo)° · \(day(month.lo.d))")
                info("Ortalama sıcaklık", "\(month.avg)°")
                info("Yağmurlu / karlı", "\(month.wet) / \(month.snow) gün")
                info("Toplam yağış", String(format: "%.0f mm", month.mm))
            }
            Section("Gün gün") { ForEach(month.days.reversed()) { row($0) } }
        }
        .navigationTitle(WxHistory.title(month.id)).navigationBarTitleDisplayMode(.inline)
    }
    private func legend(_ c: Color, _ t: String) -> some View { HStack(spacing: 5) { Circle().fill(c).frame(width: 8, height: 8); Text(t).foregroundColor(.gray) } }
    /// Ayın özeti, düz cümlelerle
    private var story: String {
        let n = month.days.count
        var o: [String] = []
        var kinds: [String] = []
        if month.clear > 0 { kinds.append("\(month.clear) günü açık") }
        if month.wet > 0 { kinds.append("\(month.wet) günü yağmurlu") }
        if month.snow > 0 { kinds.append("\(month.snow) günü karlı") }
        let rest = n - month.clear - month.wet - month.snow
        if rest > 0 { kinds.append("\(rest) günü bulutlu") }
        o.append("Kayıtlı \(n) günün " + kinds.joined(separator: ", ") + " geçti.")
        o.append("En sıcak gün \(month.hi.hi)° ile \(day(month.hi.d)), en soğuk gece \(month.lo.lo)° ile \(day(month.lo.d)).")
        // önceki ayla karşılaştır (ikisinde de en az 20 gün varsa)
        let all = WxHistory.months(WxHistory.all)
        if n >= 20, let i = all.firstIndex(where: { $0.id == month.id }), i + 1 < all.count, all[i + 1].days.count >= 20 {
            let d = month.avg - all[i + 1].avg, name = WxHistory.title(all[i + 1].id, year: false)
            o.append(d == 0 ? "\(name) ayıyla aynı sıcaklıktaydı." : "\(name) ayından ortalama \(abs(d))° daha \(d > 0 ? "sıcaktı" : "soğuktu").")
        }
        return o.joined(separator: " ")
    }
    private var chart: some View {
        Chart {
            ForEach(month.days) { x in
                LineMark(x: .value("Gün", num(x.d)), y: .value("Derece", x.hi), series: .value("Tür", "hi")).foregroundStyle(Color.orange)
                LineMark(x: .value("Gün", num(x.d)), y: .value("Derece", x.lo), series: .value("Tür", "lo")).foregroundStyle(Color.blue)
            }
        }
        .chartXScale(domain: 1...31)
        .chartXAxis { AxisMarks(values: [1, 5, 10, 15, 20, 25, 30]) }
    }
    private func num(_ d: String) -> Int { Int(d.suffix(2)) ?? 1 }
    private func day(_ d: String) -> String {
        "\(num(d)) \(WxHistory.title(d, year: false))"
    }
    private func info(_ a: String, _ b: String) -> some View { HStack { Text(a); Spacer(); Text(b).foregroundColor(.gray) }.font(.subheadline) }
    private func row(_ x: WxHistory.Day) -> some View {
        let ic = WxHistory.icon(x.code), rain = x.snow ? ((x.cm ?? 0) > 0 ? String(format: " · %.1f cm", x.cm ?? 0) : "") : ((x.mm ?? 0) >= 0.5 ? String(format: " · %.0f mm", x.mm ?? 0) : "")
        return HStack(spacing: 12) {
            Text("\(num(x.d))").font(.system(size: 17, weight: .semibold)).frame(width: 28, alignment: .leading)
            Image(systemName: ic.0).foregroundColor(ic.1).frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(WeatherFetcher.name(x.code, day: true) + rain).font(.subheadline).lineLimit(1).minimumScaleFactor(0.8)
                if let p = x.place { Text(p).font(.footnote).foregroundColor(.gray).lineLimit(1) }
            }
            Spacer()
            Text("\(x.hi)°").foregroundColor(.orange)
            Text("\(x.lo)°").foregroundColor(.blue).frame(minWidth: 36, alignment: .trailing)
        }
    }
}

struct OpMonthPage: View {
    let ym: String
    @State private var days: [OpLog.Group] = []
    @State private var tech = false
    var body: some View {
        Form {
            ForEach(days) { g in
                let a = OpLog.plainDay(g.lines)
                Section {
                    DisclosureGroup {
                        if tech { ForEach(Array(g.lines.enumerated()), id: \.offset) { x in Text(x.element).font(.footnote.monospacedDigit()) } }
                        else { ForEach(a) { PlainRow(p: $0) } }
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(Int(g.id) ?? 0) \(WxHistory.title(ym, year: false))").font(.system(size: 17, weight: .semibold))
                            Text(OpLog.summary(a)).font(.footnote).foregroundColor(.gray)
                        }
                    }
                }
            }
            Section { Toggle("Teknik ayrıntıyı göster", isOn: $tech) } footer: { Text("Sorun olursa bunu açıp ekran görüntüsünü Claude'a gönder.") }
        }
        .navigationTitle(WxHistory.title(ym)).navigationBarTitleDisplayMode(.inline)
        .onAppear { days = OpLog.days(ym) }
    }
}
