import SwiftUI

/// Saatin parlaklığı hangi değerdeyken pil ne hızla indi. Yönetici: Ali Kıyak
/// app: değişikliği uygulama yaptı; yoksa saatten okundu (saatin menüsünden ya da saatin kendisi)
struct LightMark: Codable { var t: Date; var n: Int; var app: Bool? = nil }

enum LightUse {
    private static let key = "lightMarks"
    static let need = 12.0
    struct Row: Identifiable {
        var light: Int, hours: Double, drop: Double
        var id: Int { light }
        var perHour: Double { hours > 0 ? drop / hours : 0 }
        var days: Double { perHour > 0 ? 100 / (perHour * 24) : 0 }
        var ready: Bool { hours >= LightUse.need && drop >= 1 }
    }
    static func all() -> [LightMark] {
        guard let d = UserDefaults.standard.data(forKey: key), let a = try? JSONDecoder().decode([LightMark].self, from: d) else { return [] }
        return a
    }
    /// Kimin değiştirdiği bu andan beri yazılıyor
    static var since: Date {
        if let d = UserDefaults.standard.object(forKey: "lightSince") as? Date { return d }
        let d = Date(); UserDefaults.standard.set(d, forKey: "lightSince"); return d
    }
    static func save(_ a: [LightMark]) { if let d = try? JSONEncoder().encode(a) { UserDefaults.standard.set(d, forKey: key) } }
    /// Saat bu parlaklıkta: yalnız değişince yazılır
    static func seen(_ n: Int, app: Bool = false) {
        guard (1...100).contains(n) else { return }
        _ = since
        var a = all()
        if a.last?.n == n { return }
        a.append(LightMark(t: Date(), n: n, app: app ? true : nil))
        if a.count > 600 { a.removeFirst(a.count - 600) }
        save(a)
    }
    /// Pil okumalarını 5 dakikalık parçalara böler; her parça o anki parlaklığa yazılır
    static func rows(_ s: [BatterySample], _ marks: [LightMark], _ skip: [(Date, Date)], night: Bool, from: Int, to: Int) -> [Row] {
        guard let first = marks.first, s.count > 1 else { return [] }
        let zone = TimeZone.current
        var h: [Int: Double] = [:], dr: [Int: Double] = [:]
        for i in 1..<s.count {
            let a = s[i - 1], b = s[i]
            let total = b.t.timeIntervalSince(a.t)
            // yükselen pil ve %100'de bekleme şarjdır, uzun boşlukta ne olduğu bilinmez
            guard b.t > first.t, total > 0, total <= 7200, b.v <= a.v, b.v < 100 else { continue }
            if skip.contains(where: { $0.0 < b.t && $0.1 > a.t }) { continue }
            var t = a.t
            while t < b.t {
                let e = min(t.addingTimeInterval(300), b.t), len = e.timeIntervalSince(t)
                if let m = marks.last(where: { $0.t <= t }) {
                    let sec = Int(t.timeIntervalSince1970) + zone.secondsFromGMT(for: t)
                    if NightSwitch.night(sec / 60 % 1440, from, to) == night {
                        h[m.n, default: 0] += len / 3600
                        dr[m.n, default: 0] += Double(a.v - b.v) * len / total
                    }
                }
                t = e
            }
        }
        return h.keys.sorted().map { Row(light: $0, hours: h[$0] ?? 0, drop: dr[$0] ?? 0) }.filter { $0.hours >= 0.5 }
    }
    static func rows(night: Bool) -> [Row] {
        let sport: [(Date, Date)] = WorkoutLog.all.map { ($0.start, $0.end ?? Date()) }
        return rows(BatteryLog.all(), all(), sport, night: night, from: WatchLight.from, to: WatchLight.to)
    }
    static func text(_ v: Double) -> String { String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",") }
    /// En kısık ile en parlak karşılaştırılır
    static func result(_ r: [Row], night: Bool) -> String {
        let ok = r.filter { $0.ready }
        guard ok.count >= 2, let low = ok.first, let high = ok.last else {
            return "Bir parlaklığın sonucu \(Int(need)) saat kullanınca çıkar. Karşılaştırma için saati en az iki ayrı parlaklıkta kullan."
        }
        let diff = high.perHour - low.perHour
        if diff < -0.15 { return "Kısık ekranda daha çok pil gitmiş. Fark kadrandan ya da bildirimlerden geliyor olabilir, biraz daha kullan." }
        if diff < 0.15 { return night ? "Gece ekran az açıldığı için parlaklık pili az etkiliyor." : "Parlaklık pili az etkiliyor." }
        return "%\(high.light) yerine %\(low.light) kullanınca dolu pil yaklaşık \(text(low.days - high.days)) gün daha uzun gider."
    }
    /// Denetim için örnek kayıt: dört gün, iki parlaklık
    static func sample() {
        let start = Calendar.current.startOfDay(for: Date()).addingTimeInterval(-4 * 86400)
        save([LightMark(t: start, n: 60), LightMark(t: start.addingTimeInterval(2 * 86400), n: 100)])
        var s: [BatterySample] = [], v = 99.0
        for k in 0..<192 {
            let hour = k / 2 % 24, night = hour >= 22 || hour < 7
            s.append(BatterySample(t: start.addingTimeInterval(Double(k) * 1800), v: Int(v)))
            v -= (night ? 0.4 : k < 96 ? 1.0 : 1.4) / 2 * (v > 45 && v <= 60 ? 3 : v > 38 && v <= 45 ? 0.5 : 1)
            if v < 20 { v = 99 }
        }
        if let d = try? JSONEncoder().encode(s) { UserDefaults.standard.set(d, forKey: "batteryLog") }
    }
}

/// Saat pili sayfasındaki kart
struct LightUseCard: View {
    @State private var night = false
    @State private var rows: [LightUse.Row] = []
    private let acc = Color(red: 0.49, green: 0.4, blue: 1)

    private func line(_ r: LightUse.Row, _ top: Double) -> some View {
        let part: Double = r.ready ? (top > 0 ? r.perHour / top : 0) : min(1, r.hours / LightUse.need)
        let hours = "\(min(Int(r.hours), Int(LightUse.need))) / \(Int(LightUse.need)) saat"
        let value = "saatte %" + LightUse.text(r.perHour) + " · " + LightUse.text(r.days) + " gün"
        return VStack(spacing: 6) {
            HStack {
                Text("%\(r.light) parlaklık")
                Spacer()
                Text(r.ready ? value : hours).foregroundColor(.gray)
            }.font(.subheadline)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.tone(0.18))
                    Capsule().fill(r.ready ? acc : Color.gray).frame(width: max(8, g.size.width * CGFloat(part)))
                }
            }.frame(height: 8)
        }
    }
    var body: some View {
        let top = rows.filter { $0.ready }.map { $0.perHour }.max() ?? 0
        let now = LightUse.all().last?.n
        FoldCard("sun.max", "Parlaklığa göre pil", now.map { "Saat şu an %\($0) parlaklıkta" } ?? "Parlaklık pili ne kadar etkiliyor", key: "parlaklik") { VStack(alignment: .leading, spacing: 14) {
            Picker("", selection: $night) { Text("Gündüz").tag(false); Text("Gece").tag(true) }.pickerStyle(.segmented)
            HStack { Text("Şu an saatte"); Spacer(); Text(now.map { "%\($0)" } ?? "Henüz okunmadı").foregroundColor(.gray) }.font(.subheadline)
            ForEach(rows) { line($0, top) }
            Text(LightUse.result(rows, night: night)).font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12).padding(.vertical, 10).background(RoundedRectangle(cornerRadius: 12).fill(acc.opacity(0.18)))
            Text("Sayılar tahmindir. Gün, pil hep bu hızla inse ne kadar gideceğidir. Egzersiz ve şarj saatleri sayılmaz.").font(.caption).foregroundColor(.gray)
        }
        .padding(.horizontal, 14).padding(.bottom, 14) }
        .onAppear { rows = LightUse.rows(night: night) }
        .onChange(of: night) { v in rows = LightUse.rows(night: v) }
    }
}

/// Parlaklık ne zaman, kim tarafından değişti. Yalnız gösterir, saate bir şey göndermez. Yönetici: Ali Kıyak
struct LightHistoryRow: View {
    @State private var open = false
    private var list: [(id: Int, from: Int, mark: LightMark)] {
        let a = LightUse.all()
        guard a.count > 1 else { return [] }
        return (max(1, a.count - 12)..<a.count).reversed().map { ($0, a[$0 - 1].n, a[$0]) }
    }
    var body: some View {
        Section {
            DisclosureGroup("Parlaklık ne zaman değişti", isExpanded: $open) {
                let l = list
                if l.isEmpty { Text("Henüz değişiklik görülmedi.").foregroundColor(.gray) }
                ForEach(l, id: \.id) { x in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("%\(x.from) → %\(x.mark.n)").font(.system(size: 16, weight: .medium))
                            Text(x.mark.app == true ? "Uygulama yaptı" : x.mark.t < LightUse.since ? "Eski kayıt" : "Saatte değişmiş").font(.subheadline).foregroundColor(.gray)
                        }
                        Spacer()
                        Text(FullBackup.day(x.mark.t)).font(.subheadline).foregroundColor(.gray)
                    }
                }
            }
        } footer: { if open { Text("Saatte değişmiş: saatin menüsünden ya da saatin kendisi değiştirmiş. Yazan saat, uygulamanın baktığı andır; değişme biraz önce olmuş olabilir. Eski kayıtlarda kimin yaptığı belli değildir.") } }
    }
}
