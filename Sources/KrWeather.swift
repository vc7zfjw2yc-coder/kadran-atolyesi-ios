import UIKit

/// Kr'ye hava gönderme: 33F1'e CB 01 (bugün), CB 02 (2–5. gün), CB 03 (6–7. gün); saat aynı ilk iki baytla yanıt verir.
/// Uygulamanın kaydettiği havayı kullanır, KS Pro'nun gönderdiği pakete dokunmaz. Yönetici: Ali Kıyak
enum KrWeather {
    struct Day: Equatable { let code: Int, hi: Int, lo: Int }

    /// WMO hava kodu → saatin 12 durumu: 1 güneşli, 2 bulutlu, 3 kapalı, 4 sağanak, 5 fırtına, 6 karla karışık, 7 hafif yağmur, 8 kuvvetli yağmur, 9 kar, 10 kum, 11 pus, 12 rüzgâr
    static func kind(_ wmo: Int) -> UInt8 {
        switch wmo {
        case 0: return 1
        case 1, 2: return 2
        case 3: return 3
        case 45, 48: return 11
        case 51, 53, 55, 61, 63: return 7
        case 56, 57, 66, 67: return 6
        case 65, 82: return 8
        case 80, 81: return 4
        case 71...77, 85, 86: return 9
        case 95...99: return 5
        default: return 3
        }
    }
    /// Eksi derece: mutlak değer + 0x80
    static func deg(_ t: Int) -> UInt8 { let v = UInt8(min(99, abs(t))); return t < 0 ? v | 0x80 : v }

    /// days: bugünden başlar. 5 günden azsa CB 02, 7 günden azsa CB 03 gönderilmez
    static func packets(code: Int, now: Int, days: [Day]) -> [[UInt8]] {
        guard let t = days.first else { return [] }
        // hava kirliliği (iki u16) ve Çince şehir adı (8 bayt) boş bırakılır
        var out: [[UInt8]] = [[0xCB, 0x01, kind(code), 0, deg(now), deg(max(t.hi, now)), deg(min(t.lo, now))] + [UInt8](repeating: 0, count: 12)]
        func part(_ n: UInt8, _ r: Range<Int>) {
            guard days.count >= r.upperBound else { return }
            var p: [UInt8] = [0xCB, n]
            for d in days[r] { p += [kind(d.code), 0, deg(d.hi), deg(d.lo)] }
            out.append(p)
        }
        part(2, 1..<5); part(3, 5..<7)
        return out
    }

    struct Now { let packets: [[UInt8]], text: String, key: String }

    /// Uygulamanın son kaydettiği hava; 3 saatten eskiyse nil. Ana iş parçacığında çağrılmaz (6. ve 7. gün internetten istenir)
    static func current() -> Now? {
        let d = UserDefaults.standard
        guard let at = d.object(forKey: "xAt") as? Date, Date().timeIntervalSince(at) < 3 * 3600,
              let t = d.object(forKey: "cTemp") as? Int, let code = d.object(forKey: "cCode") as? Int,
              let fc = d.array(forKey: "xFc") as? [[Int]] else { return nil }
        var days: [Day] = fc.filter { $0.count >= 3 }.map { Day(code: $0[0], hi: $0[1], lo: $0[2]) }
        guard !days.isEmpty else { return nil }
        if days.count == 5 { days += later() }
        return Now(packets: packets(code: code, now: t, days: days), text: "\(t)°, \(WeatherFetcher.name(code))", key: "\(t)|\(kind(code))|\(days[0].hi)|\(days[0].lo)")
    }

    private static func later() -> [Day] {
        let d = UserDefaults.standard
        guard d.object(forKey: "lat") != nil,
              let u = URL(string: String(format: "https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=7&timezone=auto", d.double(forKey: "lat"), d.double(forKey: "lon"))) else { return [] }
        var got: Data?
        let s = DispatchSemaphore(value: 0)
        URLSession.shared.dataTask(with: URLRequest(url: u, timeoutInterval: 6)) { data, _, _ in got = data; s.signal() }.resume()
        guard s.wait(timeout: .now() + 7) == .success, let g = got, let j = try? JSONSerialization.jsonObject(with: g) as? [String: Any], let k = j["daily"] as? [String: Any],
              let c = k["weather_code"] as? [NSNumber], let hi = k["temperature_2m_max"] as? [NSNumber], let lo = k["temperature_2m_min"] as? [NSNumber],
              c.count >= 7, hi.count >= 7, lo.count >= 7 else { return [] }
        return (5..<7).map { Day(code: c[$0].intValue, hi: Int(hi[$0].doubleValue.rounded()), lo: Int(lo[$0].doubleValue.rounded())) }
    }

    // MARK: kendiliğinden gönderme

    static func auto(_ m: KrModel) -> Bool { UserDefaults.standard.object(forKey: m.key("WxAuto")) as? Bool ?? true }
    private static var watching = false

    /// Uygulama havayı her yenilediğinde (arka planda da) Kr'ye ve QCY'ye gönderir. Elle bir kez başarılı olmadan başlamaz
    static func start() {
        guard !watching else { return }
        watching = true
        NotificationCenter.default.addObserver(forName: Notification.Name("wxSaved"), object: nil, queue: .main) { _ in tick() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 12) { tick() }   // uygulama kapalıyken değişenler
    }
    private static func tick() {
        let d = UserDefaults.standard
        for m in [KrModel.kr, KrModel.qcy] where d.string(forKey: m.key("Dev")) != nil {
            if let f = dialDue(m) { KrLink.of(m).send(f, quiet: true); continue }
            guard auto(m), let last = d.object(forKey: m.key("WxAt")) as? Date, Date().timeIntervalSince(last) > 600 else { continue }
            KrLink.of(m).sendWeather(quiet: true)
        }
    }

    // MARK: kadranı kendiliğinden yenileme (Android'deki WxJob ile aynı kural)

    static func autoDial(_ m: KrModel) -> Bool { UserDefaults.standard.object(forKey: m.key("DialAuto")) as? Bool ?? true }
    /// Saatteki kadranın neyle çizildiğini saklar
    static func dialSent(_ f: KrFace, city: String, look: String) {
        let d = UserDefaults.standard, m = f.model
        d.set(f.rawValue, forKey: m.key("DialFace")); d.set(city, forKey: m.key("DialCity")); d.set(look, forKey: m.key("DialLook")); d.set(Date(), forKey: m.key("DialAt"))
        d.removeObject(forKey: m.key("NewCity")); d.removeObject(forKey: m.key("NewAt"))
    }
    /// Yenilenecek kadran: içindeki bilgi değişti ya da yeni semtte en az 20 dakikadır duruluyor. En fazla saatte bir; hava eskiyse yenilenmez
    static func dialDue(_ m: KrModel) -> KrFace? {
        let d = UserDefaults.standard, now = Date()
        guard autoDial(m), let f = KrFace(rawValue: d.integer(forKey: m.key("DialFace"))), f.model == m, let at = d.object(forKey: m.key("DialAt")) as? Date,
              let wx = d.object(forKey: "xAt") as? Date, now.timeIntervalSince(wx) < 3 * 3600 else { return nil }
        var stay = false
        let city = KrFace.city
        if !f.showsCity || city == d.string(forKey: m.key("DialCity")) { d.removeObject(forKey: m.key("NewCity")); d.removeObject(forKey: m.key("NewAt")) }
        else if d.string(forKey: m.key("NewCity")) == city, let since = d.object(forKey: m.key("NewAt")) as? Date { stay = now.timeIntervalSince(since) >= 20 * 60 }
        else { d.set(city, forKey: m.key("NewCity")); d.set(now, forKey: m.key("NewAt")) }
        guard stay || f.look != d.string(forKey: m.key("DialLook")) else { return nil }
        let tried = d.object(forKey: m.key("DialTry")) as? Date ?? .distantPast
        return now.timeIntervalSince(at) >= 3600 && now.timeIntervalSince(tried) >= 3600 ? f : nil
    }

    static func sent(_ n: Now, _ m: KrModel) {
        let d = UserDefaults.standard
        d.set(Date(), forKey: m.key("WxAt")); d.set(n.text, forKey: m.key("WxText")); d.set(n.key, forKey: m.key("WxKey"))
    }
    /// Aynı hava bir saatten yeni gönderildiyse saat boşuna uyandırılmaz
    static func same(_ n: Now, _ m: KrModel) -> Bool {
        let d = UserDefaults.standard
        guard let at = d.object(forKey: m.key("WxAt")) as? Date else { return false }
        return d.string(forKey: m.key("WxKey")) == n.key && Date().timeIntervalSince(at) < 3600
    }
}
