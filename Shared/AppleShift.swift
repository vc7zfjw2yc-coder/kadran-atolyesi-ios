import Foundation

/// Apple'ın derecesiyle bizim hava kaynağımızın farkı. Üç saat tam uygulanır, sekizinci saatte sıfırlanır. Yönetici: Ali Kıyak
enum AppleShift {
    static func factor(_ at: Date, _ t: Date) -> Double {
        let h = t.timeIntervalSince(at) / 3600
        return h < -0.2 || h >= 8 ? 0 : h <= 3 ? 1 : (8 - h) / 5
    }
    /// Şimdiki derece, saatlik tahmin ve günün en düşük/en yükseği birlikte kayar ki birbirini tutsun
    static func apply(_ j: [String: Any], _ diff: Double, _ at: Date, now: Date = Date()) -> [String: Any] {
        let f = factor(at, now)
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
    static func pack(_ diff: Double, _ at: Date) -> String { "\(diff)|\(Int(at.timeIntervalSince1970))" }
    static func unpack(_ s: String) -> (Double, Date)? {
        let p = s.components(separatedBy: "|")
        guard p.count == 2, let d = Double(p[0]), let t = Double(p[1]) else { return nil }
        return (d, Date(timeIntervalSince1970: t))
    }
}
