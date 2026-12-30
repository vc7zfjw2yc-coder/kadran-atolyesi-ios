import SwiftUI

/// Otomatik nabız, stres ve oksijen ölçümü açıkken ve kapalıyken pil ne hızla indi. Saat ölçümlerin payını bildirmez:
/// yalnız bir ölçümü farklı olan dönemler karşılaştırılır, böylece ötekilerin payı karışmaz. Yönetici: Ali Kıyak
struct MeasureMark: Codable, Equatable { var t: Date; var heart: Bool; var stress: Bool; var oxygen: Bool
    var key: Int { (heart ? 1 : 0) | (stress ? 2 : 0) | (oxygen ? 4 : 0) }
}
enum MeasureUse {
    static let need = 12.0, names = [(1, "Nabız", "heart.fill"), (4, "Oksijen", "lungs.fill"), (2, "Stres", "waveform.path.ecg")]
    static func all() -> [MeasureMark] { UserDefaults.standard.data(forKey: "measureMarks").flatMap { try? JSONDecoder().decode([MeasureMark].self, from: $0) } ?? [] }
    static func save(_ a: [MeasureMark]) { if let d = try? JSONEncoder().encode(a) { UserDefaults.standard.set(d, forKey: "measureMarks") } }
    static func seen(_ v: WatchPrefs.Values) {
        var a = all()
        let m = MeasureMark(t: Date(), heart: v.every > 0, stress: v.stress, oxygen: v.oxygen)
        if a.last?.key == m.key { return }
        a.append(m); if a.count > 400 { a.removeFirst(a.count - 400) }
        save(a)
    }
    /// Açık ölçümlere göre süre (saat) ve düşüş
    static func use(_ s: [BatterySample], _ marks: [MeasureMark], _ skip: [(Date, Date)]) -> [Int: (h: Double, d: Double)] {
        guard let first = marks.first, s.count > 1 else { return [:] }
        var o: [Int: (h: Double, d: Double)] = [:]
        for i in 1..<s.count {
            let a = s[i - 1], b = s[i], total = b.t.timeIntervalSince(a.t)
            guard b.t > first.t, total > 0, total <= 7200, b.v <= a.v, b.v < 100, !skip.contains(where: { $0.0 < b.t && $0.1 > a.t }) else { continue }
            var t = max(a.t, first.t)
            while t < b.t {
                let next = marks.first { $0.t > t }?.t ?? b.t, e = min(next, b.t)
                if let m = marks.last(where: { $0.t <= t }) {
                    let len = e.timeIntervalSince(t), was = o[m.key] ?? (0, 0)
                    o[m.key] = (was.h + len / 3600, was.d + Double(a.v - b.v) * len / total)
                }
                t = e
            }
        }
        return o
    }
    struct Row { var on: Double, off: Double, cost: Double? }   // saat, saat, saatte yüzde
    static func row(_ bit: Int, _ u: [Int: (h: Double, d: Double)]) -> Row {
        var on = 0.0, off = 0.0, sum = 0.0, w = 0.0
        for (k, v) in u { if k & bit != 0 { on += v.h } else { off += v.h } }
        for (k, v) in u where k & bit != 0 {
            guard let z = u[k & ~bit], v.h >= need, z.h >= need, v.d + z.d >= 2 else { continue }
            let q = min(v.h, z.h); sum += (v.d / v.h - z.d / z.h) * q; w += q
        }
        return Row(on: on, off: off, cost: w > 0 ? sum / w : nil)
    }
    static func text(_ r: Row, _ u: [Int: (h: Double, d: Double)]) -> String {
        guard let c = r.cost else {
            if r.off < need { return "Karşılaştırma için bunu kapatıp \(Int(need)) saat kullan (şu an \(Int(r.off)) saat)." }
            if r.on < need { return "Karşılaştırma için bunu açıp \(Int(need)) saat kullan (şu an \(Int(r.on)) saat)." }
            return "Yalnız bunu değiştirip \(Int(need)) saat daha kullan: öbür ölçümler de değişince ayırt edilemiyor."
        }
        let h = u.values.reduce(0) { $0 + $1.h }, d = u.values.reduce(0) { $0 + $1.d }, mean = h > 0 ? d / h : 0
        if c < 0.05 { return "Pili belirgin etkilemiyor." }
        let less = mean > 0 ? 100 / (mean * 24) - 100 / ((mean + c) * 24) : 0
        return "Günde yaklaşık %\(max(1, Int((c * 24).rounded()))) pil harcıyor" + (less >= 0.1 ? ", dolu pil \(LightUse.text(less)) gün daha az gidiyor." : ".")
    }
    /// Denetim: ilk iki gün hepsi açık, sonra oksijen kapalı
    static func sample() {
        let start = Calendar.current.startOfDay(for: Date()).addingTimeInterval(-4 * 86400)
        save([MeasureMark(t: start, heart: true, stress: true, oxygen: false), MeasureMark(t: start.addingTimeInterval(2 * 86400), heart: true, stress: true, oxygen: true)])
    }
}

struct MeasureUseCard: View {
    @StateObject private var p = WatchPrefs()
    @State private var use: [Int: (h: Double, d: Double)] = [:]
    @State private var marks: [MeasureMark] = []
    private func load() {
        marks = MeasureUse.all()
        use = MeasureUse.use(BatteryLog.all(), marks, WorkoutLog.all.map { ($0.start, $0.end ?? Date()) })
    }
    var body: some View {
        let now = marks.last
        FoldCard("heart.text.square", "Ölçümlere göre pil", "Otomatik nabız, oksijen ve stres ne kadar harcıyor", key: "olcum") {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(MeasureUse.names, id: \.0) { n in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: n.2).foregroundColor(Color(red: 0.49, green: 0.4, blue: 1)).frame(width: 24)
                        VStack(alignment: .leading, spacing: 3) {
                            HStack { Text(n.1).font(.subheadline.weight(.semibold)); Spacer(); Text(now.map { $0.key & n.0 != 0 ? "açık" : "kapalı" } ?? "").font(.subheadline).foregroundColor(.gray) }
                            Text(marks.isEmpty ? "Kayıt bugün başlıyor." : MeasureUse.text(MeasureUse.row(n.0, use), use)).font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                Text("Ölçümleri Ayarlar › Ekran ve ölçümler'den açıp kapat. Her seferinde yalnız birini değiştir. Sonuç tahmindir, bildirim ve ekran kullanımı da etkiler.").font(.caption).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
            }.padding(.horizontal, 14).padding(.bottom, 14)
        }
        .onAppear { load(); if marks.isEmpty, !CommandLine.arguments.contains("-sayfa") { p.read() } }
        .onChange(of: p.known) { _ in load() }
    }
}
