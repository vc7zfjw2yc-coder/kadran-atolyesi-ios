import SwiftUI

/// Pazartesiden pazara hafta özeti ve önceki haftayla farkı. Yönetici: Ali Kıyak
struct WeekSum {
    var start: Date, steps: [Int], walk = 0, sleep = 0, rest = 0, nights = 0, counted = 0
    static let short = ["Pt", "Sa", "Ça", "Pe", "Cu", "Ct", "Pa"], long = ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"]
    static func monday(_ d: Date) -> Date { var c = Calendar(identifier: .gregorian); c.firstWeekday = 2; c.timeZone = .current; return c.dateInterval(of: .weekOfYear, for: d)?.start ?? d }
    /// back: 0 bu hafta, 1 geçen hafta. Ortalamalar yalnız kaydı olan günlerden; süren haftada bugün de sayılır
    init(_ all: [DayRec], back: Int, now: Date = Date()) {
        let cal = Calendar.current, m = WeekSum.monday(now)
        start = cal.date(byAdding: .day, value: -7 * back, to: m) ?? m
        let s = start, days = (0..<7).map { cal.date(byAdding: .day, value: $0, to: s)! }
        let r = days.map { d in all.first { cal.isDate($0.day, inSameDayAs: d) } }
        steps = r.map { $0?.steps ?? 0 }
        func mean(_ a: [Int]) -> Int { a.isEmpty ? 0 : Int((Double(a.reduce(0, +)) / Double(a.count)).rounded()) }
        let w = steps.filter { $0 > 0 }, z = r.compactMap { $0?.sleep }.filter { $0 > 60 }
        walk = mean(w); counted = w.count; sleep = mean(z); nights = z.count
        rest = mean(r.compactMap { $0?.rest }.filter { $0 > 0 })
    }
    static func n(_ v: Int) -> String { let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = Locale(identifier: "tr_TR"); return f.string(from: NSNumber(value: v)) ?? "\(v)" }
    static func hm(_ m: Int) -> String { m >= 60 ? "\(m / 60) sa \(m % 60) dk" : "\(m) dk" }
    var best: Int? { steps.max().flatMap { m in m > 0 ? steps.firstIndex(of: m) : nil } }
    var line: String {
        var a: [String] = []
        if walk > 0 { a.append("Günde \(WeekSum.n(walk)) adım") }
        if sleep > 0 { a.append(WeekSum.hm(sleep) + " uyku") }
        if rest > 0 { a.append("dinlenme nabzı \(rest)") }
        return a.isEmpty ? "Bu hafta kayıt yok." : a.joined(separator: ", ") + "."
    }
    var range: String {
        let e = Calendar.current.date(byAdding: .day, value: 6, to: start) ?? start, f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM"
        return f.string(from: start) + " – " + f.string(from: e)
    }
}

struct WeekPage: View {
    @State private var back = 0
    @State private var on = Smart.weeklyOn
    private let all: [DayRec]
    init(all: [DayRec]? = nil) { self.all = all ?? { DayLog.refresh(); return DayLog.all }() }
    private func box(_ t: String, _ v: String, _ sub: String, _ c: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(t).font(.system(size: 14)).foregroundColor(.gray)
            Text(v).font(.system(size: 22, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.6)
            Text(sub).font(.system(size: 13)).foregroundColor(c).lineLimit(1).minimumScaleFactor(0.7)
        }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 18).fill(ContentView.cardFill))
    }
    /// up: artması iyi mi
    private func diff(_ a: Int, _ b: Int, _ f: (Int) -> String, up: Bool, least: Int) -> (String, Color) {
        guard a > 0, b > 0 else { return (a > 0 ? "Önceki hafta kayıt yok" : "Kayıt yok", .gray) }
        let d = a - b
        if abs(d) < least { return ("Önceki haftayla aynı", .gray) }
        return ((d > 0 ? "▲ " : "▼ ") + f(abs(d)) + (d > 0 ? " fazla" : " az"), (d > 0) == up ? .green : .orange)
    }
    var body: some View {
        let w = WeekSum(all, back: back), p = WeekSum(all, back: back + 1), top = max(1, w.steps.max() ?? 1)
        let s = diff(w.walk, p.walk, WeekSum.n, up: true, least: 50), z = diff(w.sleep, p.sleep, WeekSum.hm, up: true, least: 5), r = diff(w.rest, p.rest, { "\($0)" }, up: false, least: 1)
        VStack(alignment: .leading, spacing: 14) {
            Picker("", selection: $back) { Text("Bu hafta").tag(0); Text("Geçen hafta").tag(1) }.pickerStyle(.segmented)
            Text(w.range).font(.system(size: 15, weight: .semibold)).foregroundColor(.gray)
            HStack(spacing: 12) { box("Adım (günlük)", w.walk > 0 ? WeekSum.n(w.walk) : "–", s.0, s.1); box("Uyku (gecelik)", w.sleep > 0 ? WeekSum.hm(w.sleep) : "–", z.0, z.1) }
            HStack(spacing: 12) {
                box("Dinlenirken nabız", w.rest > 0 ? "\(w.rest)" : "–", r.0, r.1)
                box("En çok yürüdüğün", w.best.map { WeekSum.long[$0] } ?? "–", w.best.map { WeekSum.n(w.steps[$0]) + " adım" } ?? "Kayıt yok", .gray)
            }
            HStack(alignment: .bottom, spacing: 12) {
                ForEach(0..<7, id: \.self) { i in
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 6).fill(i == w.best ? ContentView.violet : ContentView.violet.opacity(0.35)).frame(height: max(4, 110 * CGFloat(w.steps[i]) / CGFloat(top)))
                        Text(WeekSum.short[i]).font(.system(size: 13)).foregroundColor(.gray)
                    }.frame(maxWidth: .infinity)
                }
            }.frame(height: 134, alignment: .bottom).padding(14).background(RoundedRectangle(cornerRadius: 18).fill(ContentView.cardFill))
            VStack(alignment: .leading, spacing: 8) {
                Toggle("Pazar akşamı haber versin", isOn: $on).tint(ContentView.violet).onChange(of: on) { Smart.weeklyOn = $0 }
                Text("20:00'den sonra saat yakındayken gelir. Ortalamaya yalnız kaydı olan günler girer.").font(.footnote).foregroundColor(.gray)
            }.padding(14).background(RoundedRectangle(cornerRadius: 18).fill(ContentView.cardFill))
        }
    }
}

/// Denetim (-sayfa ayar-arac, ayar-yer, ayar-yeni, ayar-hafta): örnek bilgilerle
struct PackThreeShot: View {
    let name: String
    init(name: String) {
        self.name = name
        let z = Calendar.current.dateComponents([.day], from: CarDays.date(1)!, to: Date()).day! + 1
        if name == "ayar-arac" { GunKopru.yaz([z + 5, z + 42, 0]); CarDays.days = [0, 0, 0]; CarDays.pull() }
        if name == "ayar-yer" { PlaceNotes.list = [.init(place: "Ev", text: "İlacı al", lat: 39.9, lon: 32.9), .init(place: "İş", text: "Kartı okut", lat: 39.8, lon: 32.8, once: true, on: false)] }
    }
    var body: some View {
        if name == "ayar-arac" { CarDaysPage(m: Model.shared) }
        else if name == "ayar-yer" { PlaceNotesPage() }
        else if name == "ayar-yeni" { PlaceNoteEdit { _ in } }
        else { ScrollView { WeekPage(all: Self.sample).padding(18) } }
    }
    private static var sample: [DayRec] {
        (0..<21).map { i in
            var r = DayRec(day: Calendar.current.startOfDay(for: Date().addingTimeInterval(-86400 * Double(i))))
            r.steps = 5200 + (i * 1379) % 4700; r.sleep = 380 + (i * 37) % 70; r.rest = 61 + (i * 5) % 7; return r
        }
    }
}
