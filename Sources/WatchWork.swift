import SwiftUI

/// Uygulamanın saate yaptırdığı işler: hangi saatte pilin neden çok düştüğünü anlamak için saklanır (8 gün).
/// Yalnız kayıt tutar, gönderimi etkilemez. Yönetici: Ali Kıyak
enum WatchWork {
    enum Kind: Int { case face = 0, weather, notice, health, other, lost }
    struct Event { let t: Date; let k: Kind }
    private static let key = "watchWork", q = DispatchQueue(label: "watch.work")

    static func add(_ k: Kind) {
        let now = Date().timeIntervalSince1970
        q.async {
            var a = UserDefaults.standard.array(forKey: key) as? [[Double]] ?? []
            a.append([now, Double(k.rawValue)])
            a.removeAll { ($0.first ?? 0) < now - 8 * 86400 }
            if a.count > 4000 { a.removeFirst(a.count - 4000) }
            UserDefaults.standard.set(a, forKey: key)
        }
    }
    static func all() -> [Event] {
        (UserDefaults.standard.array(forKey: key) as? [[Double]] ?? []).compactMap { v in
            guard v.count == 2, let k = Kind(rawValue: Int(v[1])) else { return nil }
            return Event(t: Date(timeIntervalSince1970: v[0]), k: k)
        }
    }

    /// Bir saatin özeti. nil: o saatte kayıt henüz başlamamıştı
    static func text(_ h: Date, _ ev: [Event]) -> (what: String, why: String)? {
        let end = h.addingTimeInterval(3600)
        guard let first = ev.first?.t, first < end else { return nil }
        let e = ev.filter { $0.t >= h && $0.t < end }
        func n(_ k: Kind) -> Int { e.filter { $0.k == k }.count }
        var p: [String] = []
        if n(.face) > 0 { p.append("\(n(.face)) kadran yükleme") }
        if n(.weather) > 0 { p.append("\(n(.weather)) hava") }
        if n(.notice) > 0 { p.append("\(n(.notice)) uygulama bildirimi") }
        if n(.health) > 0 { p.append("\(n(.health)) sağlık okuma") }
        if n(.lost) > 0 { p.append("\(n(.lost)) bağlantı kopması") }
        let marks = FaceUse.all(), at = marks.last { $0.t < end }?.n
        let what = [at.map { "Kadran: \($0)" }, p.isEmpty ? "saate bir şey gönderilmedi" : p.joined(separator: ", ")].compactMap { $0 }.joined(separator: " · ")
        let why = n(.face) >= 2 ? "Olası neden: kadran yüklemeleri"
            : n(.lost) >= 4 ? "Olası neden: bağlantının sık kopması"
            : n(.face) == 1 ? "Olası neden: kadran yükleme ve ekran kullanımı"
            : "Uygulamadan fazla iş yok. Olası neden: bildirimler, ekrana bakma ya da antrenman"
        return (what, why)
    }

    /// Son 7 günde kadran yüklenen ve yüklenmeyen saatlerin ortalama düşüşü (07–24 arası; gece ekran kapalıdır)
    static func compare(_ s: [BatterySample], _ ev: [Event]) -> (with: Double, without: Double)? {
        guard let first = ev.first?.t else { return nil }
        let cal = Calendar.current, faces = Set(ev.filter { $0.k == .face }.compactMap { cal.dateInterval(of: .hour, for: $0.t)?.start })
        let nowHour = cal.dateInterval(of: .hour, for: Date())?.start
        var a: [Double] = [], b: [Double] = []
        for (h, v) in HourDrain.buckets(s, since: max(first, Date().addingTimeInterval(-7 * 86400))) where h >= first && h != nowHour && cal.component(.hour, from: h) >= 7 {
            if faces.contains(h) { a.append(v) } else { b.append(v) }
        }
        guard a.count >= 3, b.count >= 3 else { return nil }
        return (a.reduce(0, +) / Double(a.count), b.reduce(0, +) / Double(b.count))
    }
}
