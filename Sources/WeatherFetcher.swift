import Foundation
import CoreLocation

/// Konuma göre hava durumunu Open-Meteo'dan (ücretsiz, anahtarsız) alır ve saatin hava komutu (0x78)
/// için veri paketini hazırlar. Paket biçimi KIE OS Bluetooth kaydından çıkarıldı. Yönetici: Ali Kıyak
final class WeatherFetcher: NSObject, CLLocationManagerDelegate {
    /// Simge testi: hava kodu = n, sıcaklık = n (saatte hangi kodun hangi simge olduğunu görmek için)
    static func codeTest(_ n: Int) -> [UInt8] {
        func tlv(_ t: UInt8, _ v: [UInt8]) -> [UInt8] { [t, UInt8(v.count)] + v }
        var o: [UInt8] = []
        o += tlv(0x02, Array("Kod \(n)".utf8))
        o += tlv(0x03, [UInt8(n & 0xff)])
        o += tlv(0x04, [UInt8(n & 0xff)])
        o += tlv(0x08, [0]); o += tlv(0x09, [UInt8(n & 0xff)])
        o += tlv(0x05, [50]); o += tlv(0x0a, [UInt8(n & 0xff)]); o += tlv(0x0b, [0])
        o += tlv(0x11, [0xc0, 0x5d, 0, 0]); o += tlv(0x0c, [0xfa, 0x03, 0, 0]); o += tlv(0x1f, [2])
        for d in 1...3 { o += tlv(0x1d, [UInt8(d), UInt8(n & 0xff), 0, 0, UInt8(n & 0xff)]) }
        return o
    }

    /// Veri testi için ayırt edilebilir sahte değerler: sıcaklık 21, en düşük -9, en yüksek 12, nem 77, hissedilen -7, UV 5, rüzgâr 6
    static func probePayload() -> [UInt8] {
        func tlv(_ t: UInt8, _ v: [UInt8]) -> [UInt8] { [t, UInt8(v.count)] + v }
        func s8(_ v: Int) -> UInt8 { UInt8(bitPattern: Int8(v)) }
        var o: [UInt8] = []
        o += tlv(0x02, Array("Test".utf8))
        o += tlv(0x03, [30]); o += tlv(0x04, [s8(21)])
        o += tlv(0x08, [s8(-9)]); o += tlv(0x09, [s8(12)])
        o += tlv(0x05, [77]); o += tlv(0x0a, [s8(-7)]); o += tlv(0x0b, [5])
        o += tlv(0x11, [0x40, 0x1f, 0, 0]); o += tlv(0x0c, [0xfe, 0x03, 0, 0]); o += tlv(0x1f, [6])
        for (d, mn, mx) in [(1, -8, 13), (2, -6, 14), (3, -5, 15)] { o += tlv(0x1d, [UInt8(d), 30, 0, s8(mn), s8(mx)]) }
        return o
    }

    struct Result { let payload: [UInt8]; let summary: String }

    private let lm = CLLocationManager()
    private var done: ((Result?, String?) -> Void)?
    private var loading = false

    override init() {
        super.init()
        lm.delegate = self
        lm.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func fetch(_ cb: @escaping (Result?, String?) -> Void) {
        done = cb
        loading = false
        // Önce tam konumu iste (semt adı doğru çıksın). Arka planda 20 sn'de yanıt gelmezse
        // "Arka planda canlı tut"un bildiği konumla devam et (o konum daha kaba ama hava için yeterli).
        if KeepAwake.on, let l = KeepAwake.lastLoc, Date().timeIntervalSince(l.timestamp) < 20 * 60 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 20) { [weak self] in
                guard let self = self, self.done != nil, !self.loading else { return }
                self.load(l)
            }
        }
        switch lm.authorizationStatus {
        case .notDetermined: lm.requestWhenInUseAuthorization()
        case .denied, .restricted: finish(nil, "konum izni kapalı (Ayarlar > Kadran Atölyesi > Konum)")
        default: lm.requestLocation()
        }
    }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        guard done != nil else { return }
        switch m.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: m.requestLocation()
        case .denied, .restricted: finish(nil, "konum izni verilmedi")
        default: break
        }
    }

    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {
        if done != nil, !loading, KeepAwake.on, let l = KeepAwake.lastLoc, Date().timeIntervalSince(l.timestamp) < 20 * 60 { load(l); return }
        if !loading { finish(nil, "konum alınamadı") }
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        guard let l = locs.last, done != nil else { return }
        load(l)
    }

    private func finish(_ r: Result?, _ e: String?) {
        let cb = done; done = nil
        DispatchQueue.main.async { cb?(r, e) }
    }

    /// Open-Meteo (WMO) kodunu saatin kullandığı Yahoo hava koduna çevirir (saatte simge testiyle doğrulandı)
    /// Şu an gündüz mü: son alınan güneş doğuş/batış saatine göre (hava geç alınsa da sabah olunca gündüze döner)
    /// Açık havada güneş parlıyor mu (doğrudan ışık 120 W/m² üstü; bilinmiyorsa evet)
    static var sunnyNow: Bool {
        let r = UserDefaults.standard.object(forKey: "cSun") as? Double ?? -1
        return r < 0 || r >= 120
    }
    /// Gün batımından sonraki ya da gün doğumundan önceki bir saat (alacakaranlık)
    static var twilightNow: Bool {
        let d = UserDefaults.standard
        func mins(_ k: String) -> Int? {
            guard let t = (d.stringArray(forKey: k) ?? []).first else { return nil }
            let p = t.split(separator: ":").compactMap { Int($0) }
            return p.count == 2 ? p[0] * 60 + p[1] : nil
        }
        guard let r = mins("xRise"), let s = mins("xSet") else { return false }
        let c = Calendar.current, now = Date()
        let m = c.component(.hour, from: now) * 60 + c.component(.minute, from: now)
        return (m >= s && m < s + 60) || (m >= r - 60 && m < r)
    }
    static var dayNow: Bool {
        let d = UserDefaults.standard
        func mins(_ k: String) -> Int? {
            guard let t = (d.stringArray(forKey: k) ?? []).first else { return nil }
            let p = t.split(separator: ":").compactMap { Int($0) }
            return p.count == 2 ? p[0] * 60 + p[1] : nil
        }
        guard let r = mins("xRise"), let s = mins("xSet") else { return d.object(forKey: "cDay") as? Bool ?? true }
        let c = Calendar.current, now = Date()
        let m = c.component(.hour, from: now) * 60 + c.component(.minute, from: now)
        return m >= r && m < s
    }

    static func toWatch(_ wmo: Int, day: Bool = true) -> Int {
        switch wmo {
        case 0: return day ? 32 : 31          // açık
        case 1: return day ? 30 : 29          // çoğunlukla açık (33/34 saatte bulut resmini seçiyor)
        case 2: return day ? 30 : 29          // parçalı bulutlu
        case 3: return 26                     // kapalı
        case 45, 48: return 20                // sis
        case 51, 53, 55: return 9             // çisenti
        case 56, 57: return 8                 // donan çisenti
        case 61: return 11                    // hafif yağmur
        case 63, 65: return 12                // yağmur
        case 66, 67: return 10                // donan yağmur
        case 71: return 14                    // hafif kar
        case 73: return 16                    // kar
        case 75: return 41                    // yoğun kar
        case 77: return 13                    // kar taneleri
        case 80, 81: return 40                // sağanak
        case 82: return 12                    // kuvvetli sağanak
        case 85: return 46                    // kar sağanağı
        case 86: return 43                    // yoğun kar sağanağı
        case 95: return 4                     // gök gürültülü fırtına
        case 96, 99: return 3                 // şiddetli fırtına / dolu
        default: return 26
        }
    }

    /// Saatin canlı yazısıyla aynı: gündüz "Güneşli", gece "Açık"
    static func name(_ w: Int, day: Bool? = nil) -> String {
        if w == 0 { return day ?? dayNow ? "Güneşli" : "Açık" }
        if w == 1 { return "Az bulutlu" }
        if w == 2 { return "Parçalı bulutlu" }
        if w == 3 { return "Çok bulutlu" }
        if w == 45 || w == 48 { return "Sisli" }
        if (51...67).contains(w) { return "Yağmurlu" }
        if (71...77).contains(w) { return "Karlı" }
        if (80...82).contains(w) { return "Sağanak" }
        if w == 85 || w == 86 { return "Kar sağanağı" }
        return "Fırtına"
    }

    static func beaufort(_ kmh: Double) -> Int {
        let lim: [Double] = [1, 6, 12, 20, 29, 39, 50, 62, 75, 89, 103, 118]
        var b = 0
        while b < lim.count && kmh >= lim[b] { b += 1 }
        return b
    }

    /// Saatlik dereceler; boş değer görülünce liste orada kesilir (0° diye yazılmasın)
    static func hourTemps(_ h: [String: Any]) -> [Int] {
        var o: [Int] = []
        for v in h["temperature_2m"] as? [Any] ?? [] {
            guard let n = v as? NSNumber else { break }
            o.append(Int(n.doubleValue.rounded()))
        }
        return o
    }
    /// Kadrana çizilen 6 saatin derecesi var mı
    static var hoursReady: Bool { (UserDefaults.standard.array(forKey: "hTemp") as? [Int] ?? []).count >= 7 }

    private func json(_ url: String) async throws -> [String: Any] {
        let (data, _) = try await URLSession.shared.data(from: URL(string: url)!)
        return (try JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
    }

    /// Sıcaklık: altı hava modelinin ortalaması (tek model sabahları Apple'dan 2–3° soğuk kalıyordu). Olmazsa ilk yanıt kalır.
    static let blendModels = ["ecmwf_ifs025", "icon_seamless", "gfs_seamless", "meteofrance_seamless", "ukmo_seamless", "jma_seamless"]
    static func blend(_ j: [String: Any], _ lat: Double, _ lon: Double) async -> [String: Any] {
        let url = String(format: "https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&minutely_15=temperature_2m,apparent_temperature&past_minutely_15=1&forecast_minutely_15=1&hourly=temperature_2m&forecast_hours=12&daily=temperature_2m_max,temperature_2m_min&forecast_days=5&timezone=auto&models=", lat, lon) + blendModels.joined(separator: ",")
        guard let u = URL(string: url), let (data, _) = try? await URLSession.shared.data(from: u),
              let b = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return j }
        var out = j
        func avg(_ vals: [Double?]) -> Double? { let v = vals.compactMap { $0 }; return v.count >= 2 ? v.reduce(0, +) / Double(v.count) : nil }
        // çok modelli istekte "current" tek değer döndürüyor; modellerin ayrı değerleri 15 dakikalıkta (son eleman = şimdiki çeyrek)
        if var cur = out["current"] as? [String: Any], let bc = b["minutely_15"] as? [String: Any] {
            for k in ["temperature_2m", "apparent_temperature"] {
                if let a = avg(blendModels.map { (bc["\(k)_\($0)"] as? [Any])?.last as? Double }) { cur[k] = a }
            }
            out["current"] = cur
        }
        if var d = out["daily"] as? [String: Any], let bd = b["daily"] as? [String: Any] {
            for k in ["temperature_2m_max", "temperature_2m_min"] {
                let arrs = blendModels.map { bd["\(k)_\($0)"] as? [Any] ?? [] }
                guard let base = d[k] as? [Double] else { continue }
                d[k] = base.indices.map { i in avg(arrs.map { i < $0.count ? $0[i] as? Double : nil }) ?? base[i] }
            }
            out["daily"] = d
        }
        // saatlik dereceler de aynı ortalamadan (tek modelden gelince saatlikte 15°, günün en yükseğinde 13° yazıyordu)
        if var h = out["hourly"] as? [String: Any], let bh = b["hourly"] as? [String: Any], let t = h["time"] as? [String], bh["time"] as? [String] == t {
            let base = h["temperature_2m"] as? [Any] ?? []
            let arrs = blendModels.map { bh["temperature_2m_\($0)"] as? [Any] ?? [] }
            var mixed: [Any] = []
            for i in t.indices {
                if let a = avg(arrs.map { i < $0.count ? $0[i] as? Double : nil }) { mixed.append(a) }
                else if i < base.count { mixed.append(base[i]) }
                else { break }
            }
            h["temperature_2m"] = mixed
            out["hourly"] = h
        }
        return out
    }

    /// Arka planda konum istenemez: son bilinen konumla hava durumunu alır (yoksa normal yoldan)
    func fetchSaved(_ cb: @escaping (Result?, String?) -> Void) {
        let d = UserDefaults.standard
        if d.object(forKey: "lat") != nil {
            done = cb
            loading = false
            load(CLLocation(latitude: d.double(forKey: "lat"), longitude: d.double(forKey: "lon")))
        } else { fetch(cb) }
    }

    private func load(_ l: CLLocation) {
        if loading { return }
        loading = true
        let lat = l.coordinate.latitude, lon = l.coordinate.longitude
        UserDefaults.standard.set(lat, forKey: "lat"); UserDefaults.standard.set(lon, forKey: "lon")
        Task {
            do {
                let url = String(format: "https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&current=temperature_2m,apparent_temperature,is_day,relative_humidity_2m,weather_code,pressure_msl,wind_speed_10m,wind_direction_10m,visibility,uv_index,direct_radiation&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_probability_max,uv_index_max&hourly=weather_code,is_day,precipitation_probability,temperature_2m&forecast_hours=12&forecast_days=5&timezone=auto", lat, lon)
                let j = AppleWx.adjust(await WeatherFetcher.blend(try await json(url), lat, lon))
                guard let cur = j["current"] as? [String: Any], let daily = j["daily"] as? [String: Any],
                      let dc = daily["weather_code"] as? [Int], let mx = daily["temperature_2m_max"] as? [Double],
                      let mn = daily["temperature_2m_min"] as? [Double] else { finish(nil, "hava verisi okunamadı"); return }
                // adres servisi yanıt vermezse son bilinen yer kalsın ("Konum" yazıp kadranı boşuna yükletmesin)
                var city = UserDefaults.standard.string(forKey: "xCity") ?? "Konum"
                if let p = try? await CLGeocoder().reverseGeocodeLocation(l, preferredLocale: Locale(identifier: "tr_TR")).first {
                    let found = await SemtFinder.place(p, l)
                    // ikinci harita yanıt vermediyse aynı ilçedeki son ad kalsın
                    if found.sure || LiveText.district(city) != found.city { city = found.city }
                    UserDefaults.standard.set(p.subAdministrativeArea ?? p.locality ?? "", forKey: "xIlce")
                    CityPic.note(p.administrativeArea)
                    if found.sure { UserDefaults.standard.set(found.semt, forKey: "xSemt") }
                }
                let code = cur["weather_code"] as? Int ?? 1
                let temp = Int(((cur["temperature_2m"] as? Double) ?? 0).rounded())
                let hum = Int(((cur["relative_humidity_2m"] as? Double) ?? 50).rounded())
                let press = Int(((cur["pressure_msl"] as? Double) ?? 1013).rounded())
                let wind = (cur["wind_speed_10m"] as? Double) ?? 0
                let vis = Int(((cur["visibility"] as? Double) ?? 10000).rounded())
                let uv = Int(((cur["uv_index"] as? Double) ?? 0).rounded())
                func s8(_ v: Double) -> UInt8 { UInt8(bitPattern: Int8(max(-128, min(127, Int(v.rounded()))))) }
                func le32(_ v: Int) -> [UInt8] { [UInt8(v & 0xff), UInt8((v >> 8) & 0xff), UInt8((v >> 16) & 0xff), UInt8((v >> 24) & 0xff)] }
                var o: [UInt8] = []   // paket doğrudan TLV ile başlar
                func tlv(_ t: UInt8, _ v: [UInt8]) { o.append(t); o.append(UInt8(v.count)); o += v }
                var cb = Array(city.utf8)
                if cb.count > 24 { cb = Array(String(city.prefix(10)).utf8) }
                let feels = Int(((cur["apparent_temperature"] as? Double) ?? Double(temp)).rounded())
                UserDefaults.standard.set(feels, forKey: "xFeel"); UserDefaults.standard.set(press, forKey: "xPress")
                // Saatte denenerek bulunan alanlar: 03 hava kodu, 04 şimdiki sıcaklık, 05 nem, 08 en düşük, 09 en yüksek, 0a hissedilen
                tlv(0x02, cb)
                let isDay = ((cur["is_day"] as? Int) ?? 1) == 1
                tlv(0x03, [UInt8(WeatherFetcher.toWatch(code, day: isDay))])
                tlv(0x04, [s8(Double(temp))])
                tlv(0x08, [s8(mn.first ?? 0)])
                tlv(0x09, [s8(mx.first ?? 0)])
                tlv(0x05, [UInt8(max(0, min(100, hum)))])
                tlv(0x0a, [s8(Double(feels))])
                tlv(0x0b, [UInt8(max(0, min(20, uv)))])
                tlv(0x11, le32(max(0, min(vis, 50000))))
                tlv(0x0c, le32(press))
                tlv(0x1f, [UInt8(WeatherFetcher.beaufort(wind))])
                for d in 0..<min(3, dc.count, mn.count, mx.count) {
                    let wc = WeatherFetcher.toWatch(dc[d])
                    tlv(0x1d, [UInt8(d + 1), UInt8(wc & 0xff), UInt8((wc >> 8) & 0xff), s8(mn[d]), s8(mx[d])])
                }
                // "Hava kadranı" için: önümüzdeki 12 saatin tahmini ve bugünün en düşük/en yüksek değeri
                if let hr = j["hourly"] as? [String: Any], let hc = hr["weather_code"] as? [Int], let ht = hr["time"] as? [String], let first = ht.first {
                    let d = UserDefaults.standard
                    d.set(hc, forKey: "hCodes")
                    d.set(hr["is_day"] as? [Int] ?? [], forKey: "hDay")
                    // sunucu bazen saatlik dereceyi göndermiyor (25.12.2026 00:03: kadranda "--" kaldı): ayrıca istenir, o da olmazsa eldeki tahmin kaydırılır
                    var temps = WeatherFetcher.hourTemps(hr)
                    if temps.count < hc.count {
                        let note = "Saatlik derece eksik geldi (\(temps.count)/\(hc.count)), yeniden istendi"
                        await MainActor.run { Model.keepLog(note) }
                        let again = String(format: "https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&hourly=temperature_2m&forecast_hours=12&timezone=auto", lat, lon)
                        if let j2 = try? await json(again), let h2 = j2["hourly"] as? [String: Any], (h2["time"] as? [String])?.first == first { temps = WeatherFetcher.hourTemps(h2) }
                    }
                    let hour0 = floor(Date().timeIntervalSince1970 / 3600)
                    if temps.count < hc.count, let old = d.array(forKey: "hTemp") as? [Int], let at = d.object(forKey: "hTempAt") as? Double, hour0 >= at {
                        let rest = Array(old.dropFirst(Int(min(hour0 - at, 1000))))
                        if rest.count > temps.count { temps = rest }
                    }
                    d.set(temps, forKey: "hTemp"); d.set(hour0, forKey: "hTempAt")
                    d.set((hr["precipitation_probability"] as? [Any] ?? []).map { ($0 as? Int) ?? Int(($0 as? Double) ?? 0) }, forKey: "hPop")
                    d.set(Int(first.dropFirst(11).prefix(2)) ?? 0, forKey: "hStart")
                    d.set(Int((mn.first ?? 0).rounded()), forKey: "dLo"); d.set(Int((mx.first ?? 0).rounded()), forKey: "dHi")
                    d.set(code, forKey: "cCode"); d.set(((cur["is_day"] as? Int) ?? 1) == 1, forKey: "cDay")
                    // güneş gerçekten parlıyor mu (doğrudan güneş ışığı, W/m²): Gökyüzü hava'da "güneşli" ile "açık" ayrımı
                    d.set((cur["direct_radiation"] as? Double) ?? Double((cur["direct_radiation"] as? Int) ?? -1), forKey: "cSun")
                }
                // Sabit çizilen ayrıntılar (Hava paneli, Çayır kadranları)
                do {
                    let d = UserDefaults.standard
                    d.set(city, forKey: "xCity")
                    d.set(temp, forKey: "cTemp")
                    LiveText.visit(city)
                    d.set(hum, forKey: "xHum")
                    d.set(Int(wind.rounded()), forKey: "xWind")
                    let dirs = ["K", "KD", "D", "GD", "G", "GB", "B", "KB"]
                    let wd = (cur["wind_direction_10m"] as? Double) ?? 0
                    d.set(dirs[Int(((wd + 22.5).truncatingRemainder(dividingBy: 360)) / 45) % 8], forKey: "xWdir")
                    func hm(_ k: String) -> [String] { ((daily[k] as? [String]) ?? []).map { String($0.suffix(5)) } }
                    d.set(hm("sunrise"), forKey: "xRise"); d.set(hm("sunset"), forKey: "xSet")
                    func nums(_ k: String) -> [Int] { ((daily[k] as? [Any]) ?? []).map { (($0 as? NSNumber)?.doubleValue ?? 0).rounded() }.map { Int($0) } }
                    d.set(nums("precipitation_probability_max").first ?? 0, forKey: "xPop")
                    d.set(nums("uv_index_max").first ?? uv, forKey: "xUV")
                    d.set(nums("uv_index_max"), forKey: "dUV"); d.set(Date(), forKey: "dUVat")   // 7 günlük UV (Kırmızı gece)
                    d.set(uv, forKey: "cUV")   // şu anki UV (Gökyüzü hava: günün en yükseği değil, o anki değer)
                    let times = (daily["time"] as? [String]) ?? []
                    let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
                    var fc: [[Int]] = []
                    for i in 0..<min(dc.count, mx.count, mn.count, times.count) {
                        let wdIdx = f.date(from: times[i]).map { (Calendar(identifier: .gregorian).component(.weekday, from: $0) + 5) % 7 } ?? 0
                        fc.append([dc[i], Int(mx[i].rounded()), Int(mn[i].rounded()), wdIdx])
                    }
                    d.set(fc, forKey: "xFc")
                    d.set(nums("precipitation_probability_max"), forKey: "xFcPop")   // Hava ekranı: günlük yağış ihtimali
                    d.set(Date(), forKey: "xAt")
                    WxHistory.note(hi: Int((mx.first ?? 0).rounded()), lo: Int((mn.first ?? 0).rounded()), now: temp, code: dc.first ?? code, place: city)
                    Task.detached { await WxHistory.fill(lat, lon) }
                    DispatchQueue.main.async { NotificationCenter.default.post(name: Notification.Name("wxSaved"), object: nil) }
                }
                let sum = "\(city): \(temp)°C, \(WeatherFetcher.name(code)) (\(Int((mn.first ?? 0).rounded()))° / \(Int((mx.first ?? 0).rounded()))°)"
                UserDefaults.standard.set(Data(o), forKey: "lastWx")
                finish(Result(payload: o, summary: sum), nil)
            } catch {
                finish(nil, "internet bağlantısı yok ya da hava servisi yanıt vermedi")
            }
        }
    }
}

extension WeatherFetcher {
    /// Kadranda yazacak yer adı. Ayar (cityMode): 0 ilçe (Mamak), 1 semt/mahalle (Kayaş), 2 ilçe ve semt (Mamak, Kayaş)
    /// Semt/mahalle adı ("Mahallesi" eki olmadan); yoksa boş
    static func semtName(_ p: CLPlacemark) -> String {
        var semt = p.subLocality ?? ""
        for suf in [" Mahallesi", " Mah.", " Mh."] where semt.hasSuffix(suf) { semt = String(semt.dropLast(suf.count)) }
        return semt
    }

    static func placeName(_ p: CLPlacemark) -> String {
        let ilce = p.subAdministrativeArea ?? p.locality ?? p.administrativeArea ?? "Konum"
        var semt = p.subLocality ?? ""
        for suf in [" Mahallesi", " Mah.", " Mh."] where semt.hasSuffix(suf) { semt = String(semt.dropLast(suf.count)) }
        switch UserDefaults.standard.integer(forKey: "cityMode") {
        case 1: return semt.isEmpty ? ilce : semt
        case 2: return semt.isEmpty || semt == ilce ? ilce : "\(ilce), \(semt)"
        default: return ilce
        }
    }
}

