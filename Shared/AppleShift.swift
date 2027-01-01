import Foundation

/// Apple'ın derecesiyle bizim hava kaynağımızın farkı. Üç saat tam uygulanır, sekizinci saatte sıfırlanır. Yönetici: Ali Kıyak
enum AppleShift {
    static func factor(_ at: Date, _ t: Date) -> Double {
        let h = t.timeIntervalSince(at) / 3600
        return h < -0.2 || h >= 8 ? 0 : h <= 3 ? 1 : (8 - h) / 5
    }
    /// Çoğunlukla güneşli (kod 1) Apple'da güneşle gösterilir, saatin kendisinde ise ayrı resmi yoktur ve "Parçalı bulutlu" çıkar.
    /// Simge ve yazılar her yerde aynı olsun diye açık hava (kod 0) sayılır
    static func plain(_ j0: [String: Any]) -> [String: Any] {
        var j = j0
        if var c = j["current"] as? [String: Any], (c["weather_code"] as? NSNumber)?.intValue == 1 { c["weather_code"] = 0; j["current"] = c }
        for k in ["hourly", "daily"] {
            guard var h = j[k] as? [String: Any], let a = h["weather_code"] as? [Int], a.contains(1) else { continue }
            h["weather_code"] = a.map { $0 == 1 ? 0 : $0 }; j[k] = h
        }
        return j
    }
    /// Şimdiki derece, saatlik tahmin ve günün en düşük/en yükseği birlikte kayar ki birbirini tutsun
    /// code: Apple'ın hava durumu (yoksa -1), was: o anda bizim kaynağın kodu. Kaynak başka bir havaya geçince Apple'ınki bırakılır
    static func apply(_ j0: [String: Any], _ diff: Double, _ at: Date, _ code0: Int = -1, _ was: Int = -1, now: Date = Date()) -> [String: Any] {
        let code = code0 == 1 ? 0 : code0
        let f = factor(at, now)
        var j = j0
        if f == 1, code >= 0, var cur = j["current"] as? [String: Any], let w = (cur["weather_code"] as? NSNumber)?.intValue, group(w) == group(was) {
            cur["weather_code"] = code
            j["current"] = cur
            if var h = j["hourly"] as? [String: Any], var a = h["weather_code"] as? [Int], !a.isEmpty { a[0] = code; h["weather_code"] = a; j["hourly"] = h }
        }
        guard f > 0, abs(diff) >= 0.05, var cur = j["current"] as? [String: Any], let raw = (cur["temperature_2m"] as? NSNumber)?.doubleValue else { return j }
        var out = j
        let t = raw + diff * f
        cur["temperature_2m"] = t
        if let a = (cur["apparent_temperature"] as? NSNumber)?.doubleValue { cur["apparent_temperature"] = a + diff * f }
        out["current"] = cur
        if var h = out["hourly"] as? [String: Any], let a = h["temperature_2m"] as? [Any] {
            h["temperature_2m"] = a.enumerated().map { (i: Int, v: Any) -> Any in
                guard let n = v as? NSNumber else { return v }
                return n.doubleValue + diff * factor(at, now.addingTimeInterval(Double(i) * 3600))
            }
            out["hourly"] = h
        }
        if var d = out["daily"] as? [String: Any], var hi = d["temperature_2m_max"] as? [Double], var lo = d["temperature_2m_min"] as? [Double], !hi.isEmpty, !lo.isEmpty {
            hi[0] = max(hi[0], t); lo[0] = min(lo[0], t)
            d["temperature_2m_max"] = hi; d["temperature_2m_min"] = lo
            out["daily"] = d
        }
        return out
    }
    private static func group(_ w: Int) -> Int { w <= 1 ? 0 : w <= 3 ? 1 : w < 50 ? 2 : (71...77).contains(w) || w == 85 || w == 86 ? 4 : w < 95 ? 3 : 5 }
    /// Apple'ın yazısından hava kodu: "1°C ve Çok Bulutlu"
    static func code(_ s: String) -> Int? {
        let t = s.lowercased(with: Locale(identifier: "tr_TR")), e = s.lowercased()
        func has(_ a: String...) -> Bool { a.contains { t.contains($0) || e.contains($0) } }
        if has("gök gür", "fırtına", "thunder", "storm") { return 95 }
        if has("karla karışık", "sulu kar", "sulusepken", "sleet", "wintry", "donan", "freezing") { return 66 }
        if has("kar sağanağı", "snow shower") { return 85 }
        if has("yoğun kar", "tipi", "heavy snow", "blizzard") { return 75 }
        if has("hafif kar", "flurr") { return 71 }
        if t.range(of: "(^|[^a-zçğıöşü])kar([^a-zçğıöşü]|$)|karlı|kar yağış", options: .regularExpression) != nil || has("snow") { return 73 }
        if has("çise", "drizzle") { return 53 }
        if has("sağanak", "shower") { return 80 }
        if has("şiddetli yağ", "kuvvetli yağ", "yoğun yağ", "heavy rain") { return 65 }
        if has("hafif yağ", "light rain") { return 61 }
        if has("yağmur", "yağış", "rain") { return 63 }
        if has("sis", "pus", "duman", "fog", "haze", "smok") { return 45 }
        if has("parçalı", "az bulut", "partly") { return 2 }
        if has("çoğunlukla açık", "çoğunlukla güneş", "mostly clear", "mostly sunny") { return 0 }
        if has("bulut", "kapalı", "cloud", "overcast") { return 3 }
        if has("açık", "güneş", "clear", "sunny") { return 0 }
        return nil
    }
    static func pack(_ diff: Double, _ at: Date, _ code: Int, _ was: Int) -> String { "\(diff)|\(Int(at.timeIntervalSince1970))|\(code)|\(was)" }
    static func unpack(_ s: String) -> (diff: Double, at: Date, code: Int, was: Int)? {
        let p = s.components(separatedBy: "|")
        guard p.count >= 2, let d = Double(p[0]), let t = Double(p[1]) else { return nil }
        return (d, Date(timeIntervalSince1970: t), p.count > 3 ? Int(p[2]) ?? -1 : -1, p.count > 3 ? Int(p[3]) ?? -1 : -1)
    }
}
