import Foundation

/// Araçlarım › Vardiya Takvimi'nden gelen vardiya: "⌚ Saate" düğmesi
/// kadranatolyesi://vardiya?d=<base64 JSON> açar. JSON: {"g": {"2026-12-15": "Gece", ...}, "fm": ["2026-12-18", ...]}
/// Yönetici: Ali Kıyak
enum ShiftSync {
    static let key = "vrdData"

    static func handle(_ url: URL) -> String? {
        guard url.scheme == "kadranatolyesi", url.host == "vardiya",
              let q = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "d" })?.value,
              let data = Data(base64Encoded: q.replacingOccurrences(of: " ", with: "+")),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any], obj["g"] is [String: String] else { return nil }
        UserDefaults.standard.set(data, forKey: key)
        UserDefaults.standard.set(Date(), forKey: "vrdAt")
        return "Vardiya alındı: " + (text() ?? "") + ". Kadran saate gönderiliyor."
    }

    static func dayKey(_ d: Date) -> String {
        let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    /// "Bugün Sabah · Yarın Gece" (+ yaklaşan fazla mesai: "· FM 18 Ara"); veri yoksa ya da bugünü kapsamıyorsa nil
    static func text() -> String? {
        guard let data = UserDefaults.standard.data(forKey: key),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let g = obj["g"] as? [String: String] else { return nil }
        let cal = Calendar.current
        let today = Date(), tomorrow = cal.date(byAdding: .day, value: 1, to: today)!
        guard let a = g[dayKey(today)] else { return nil }
        var t = "Bugün \(a)"
        if let b = g[dayKey(tomorrow)] { t += " · Yarın \(b)" }
        // 7 gün içindeki ilk fazla mesai (bugün/yarın zaten yazıyorsa ekleme)
        let fm = (obj["fm"] as? [String]) ?? []
        let lastK = dayKey(cal.date(byAdding: .day, value: 7, to: today)!), tomK = dayKey(tomorrow)
        if let k = fm.sorted().first(where: { $0 > tomK && $0 <= lastK }) {
            let p = DateFormatter(); p.dateFormat = "yyyy-MM-dd"; p.locale = Locale(identifier: "en_US_POSIX")
            if let d = p.date(from: k) {
                let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMM"
                t += " · FM " + f.string(from: d)
            }
        }
        return t
    }
}
