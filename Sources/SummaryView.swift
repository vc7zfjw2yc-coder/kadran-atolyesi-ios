import Charts
import SwiftUI

/// Bir günün toplamı. Ham ölçümler 30-60 gün sonra silinir, bunlar kalır: ay ve yıl özeti buradan çıkar. Yönetici: Ali Kıyak
struct DayRec: Codable, Equatable {
    var day: Date
    var steps = 0, km = 0.0, kcal = 0.0, mins = 0.0
    /// Uyku (dakika), nabız, SpO2 ve stres: 0 ölçüm yok
    var sleep = 0, bpm = 0, bpmLow = 0, bpmTop = 0, oxygen = 0, stress = 0
    /// Saat saat adım ve metre (24'er sayı)
    var hours: [Int]?, meters: [Int]?
    /// Dinlenme nabzı
    var rest: Int?
}

enum DayLog {
    private static var file: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("ozet-gunler.json") }
    static var all: [DayRec] {
        get { (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode([DayRec].self, from: $0) } ?? [] }
        set { if let d = try? JSONEncoder().encode(newValue) { try? d.write(to: file, options: .atomic) } }
    }
    private static func mean(_ a: [Int]) -> Int { a.isEmpty ? 0 : Int((Double(a.reduce(0, +)) / Double(a.count)).rounded()) }
    /// Eldeki ham ölçümlerden günleri yeniden hesaplar; eskiler (25 günden önce) bir kez yazılır, sonra değişmez
    static func refresh(now: Date = Date()) {
        let cal = Calendar.current, today = cal.startOfDay(for: now), fresh = today.addingTimeInterval(-25 * 86400)
        let st = Dictionary(grouping: HealthLog.steps) { cal.startOfDay(for: $0.t) }, h = Dictionary(grouping: HealthLog.heart) { cal.startOfDay(for: $0.t) }
        let b = Dictionary(grouping: HealthLog.body) { cal.startOfDay(for: $0.t) }, sl = Set(HealthLog.sleep.map { cal.startOfDay(for: $0.t) })
        var out = Dictionary(all.map { ($0.day, $0) }, uniquingKeysWith: { a, _ in a })
        for d in Set(st.keys).union(h.keys).union(b.keys).union(sl) where d <= today && (d >= fresh || out[d] == nil) {
            var r = DayRec(day: d)
            let s = st[d] ?? [], hb = (h[d] ?? []).map { $0.bpm }, bo = b[d] ?? []
            r.steps = s.reduce(0) { $0 + $1.steps }; r.km = s.reduce(0) { $0 + $1.km }
            r.kcal = s.reduce(0) { $0 + $1.kcal }; r.mins = s.reduce(0) { $0 + $1.minutes }
            var hs = [Int](repeating: 0, count: 24), hm = hs
            for x in s { let k = cal.component(.hour, from: x.t); hs[k] += x.steps; hm[k] += Int((x.km * 1000).rounded()) }
            if r.steps > 0 { r.hours = hs; r.meters = hm }
            r.rest = RestHeart.of(hb)
            r.bpm = mean(hb); r.bpmLow = hb.min() ?? 0; r.bpmTop = hb.max() ?? 0
            r.oxygen = mean(bo.map { $0.spo2 }.filter { $0 > 0 }); r.stress = mean(bo.map { $0.stress }.filter { $0 > 0 })
            let n = HealthLog.night(endingOn: d).filter { $0.stage != 2 }
            r.sleep = Int(n.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) } / 60)
            out[d] = r
        }
        all = out.values.sorted { $0.day < $1.day }
    }
}

/// Gün, ay ya da yıl
struct Digest {
    let days: [DayRec], sports: [Workout], goal: Int
    var walked: [DayRec] { days.filter { $0.steps > 0 } }
    var steps: Int { days.reduce(0) { $0 + $1.steps } }
    var km: Double { days.reduce(0) { $0 + $1.km } }
    var kcal: Double { days.reduce(0) { $0 + $1.kcal } }
    var mins: Double { days.reduce(0) { $0 + $1.mins } }
    var average: Int { walked.isEmpty ? 0 : steps / walked.count }
    var best: DayRec? { walked.max { $0.steps < $1.steps } }
    var reached: Int { walked.filter { $0.steps >= goal }.count }
    struct Hour: Identifiable, Equatable { let id: Int; let steps: Int; let km: Double }
    /// Saat saat yürüyüş; ay ve yılda kaydı olan günlerin ortalaması
    var hours: [Hour] {
        let a = days.filter { $0.hours?.count == 24 }
        guard !a.isEmpty else { return [] }
        return (0..<24).map { h in
            let n = a.reduce(0) { $0 + ($1.hours?[h] ?? 0) }, m = a.reduce(0) { t, x in t + (x.meters?.count == 24 ? x.meters![h] : 0) }
            return Hour(id: h, steps: Int((Double(n) / Double(a.count)).rounded()), km: Double(m) / 1000 / Double(a.count))
        }
    }
    private func mean(_ v: (DayRec) -> Int) -> Int { let a = days.map(v).filter { $0 > 0 }; return a.isEmpty ? 0 : Int((Double(a.reduce(0, +)) / Double(a.count)).rounded()) }
    var sleep: Int { mean { $0.sleep } }
    var bpm: Int { mean { $0.bpm } }
    var oxygen: Int { mean { $0.oxygen } }
    var stress: Int { mean { $0.stress } }
    var low: Int { days.map { $0.bpmLow }.filter { $0 > 0 }.min() ?? 0 }
    var top: Int { days.map { $0.bpmTop }.max() ?? 0 }
    var sportSeconds: Int { sports.reduce(0) { $0 + $1.seconds() } }
    var sportKm: Double { sports.reduce(0) { $0 + $1.meters } / 1000 }
    var empty: Bool { walked.isEmpty && sports.isEmpty && sleep == 0 && bpm == 0 && oxygen == 0 && stress == 0 }

    static func range(_ span: Int, _ back: Int, now: Date = Date()) -> (from: Date, to: Date) {
        let cal = Calendar.current, unit: Calendar.Component = [.day, .month, .year][span]
        let base = cal.dateInterval(of: unit, for: now)?.start ?? now
        let from = cal.date(byAdding: unit, value: -back, to: base) ?? base
        return (from, cal.date(byAdding: unit, value: 1, to: from) ?? from)
    }
    static func make(_ span: Int, _ back: Int, _ all: [DayRec], _ sports: [Workout], goal: Int, now: Date = Date()) -> Digest {
        let r = range(span, back, now: now)
        return Digest(days: all.filter { $0.day >= r.from && $0.day < r.to }, sports: sports.filter { $0.start >= r.from && $0.start < r.to }.sorted { $0.start < $1.start }, goal: goal)
    }
}

struct SummaryView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var span = 0
    @State private var back = 0
    @State private var all: [DayRec] = []
    init(span: Int = 0) { _span = State(initialValue: span) }
    private var goal: Int { UserDefaults.standard.object(forKey: "stepGoal") as? Int ?? 7000 }

    private static func date(_ d: Date, _ f: String) -> String {
        let o = DateFormatter(); o.locale = Locale(identifier: "tr_TR"); o.dateFormat = f
        return o.string(from: d)
    }
    private static func km(_ v: Double) -> String { String(format: v < 100 ? "%.1f km" : "%.0f km", v).replacingOccurrences(of: ".", with: ",") }
    private static func dur(_ m: Int) -> String { m < 60 ? "\(m) dk" : "\(m / 60) sa \(m % 60) dk" }

    private func box<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 10, content: v).padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18).fill(HealthUI.cardBg))
    }
    private func row(_ icon: String, _ c: Color, _ t: String, _ v: String, _ sub: String = "") -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: icon).foregroundColor(c).frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(t).foregroundColor(.uiInk)
                if !sub.isEmpty { Text(sub).font(.subheadline).foregroundColor(.gray) }
            }
            Spacer(minLength: 8)
            Text(v).font(.body.weight(.semibold)).foregroundColor(.uiInk).multilineTextAlignment(.trailing)
        }.padding(.vertical, 3)
    }
    /// Önceki dönemle karşılaştırma: ay ve yılda günlük ortalamalar karşılaştırılır
    private func compare(_ d: Digest, _ p: Digest) -> String {
        guard !p.walked.isEmpty, !d.walked.isEmpty else { return "" }
        let a = d.average, b = p.average, n = abs(a - b), old = ["Önceki güne", "Önceki aya", "Önceki yıla"][span]
        if n < 50 { return old + " çok yakın." }
        let per: String = span == 0 ? "" : "günde ortalama ", more: String = a > b ? "fazla" : "az"
        return "\(old) göre \(per)\(HealthUI.fmt(n)) adım \(more)."
    }
    private func left(_ n: Int) -> String { n >= goal ? "Hedefini geçtin: \(HealthUI.fmt(goal)) adım." : "Hedefe \(HealthUI.fmt(goal - n)) adım kaldı." }
    private func head(_ d: Digest, _ p: Digest) -> some View {
        box {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(HealthUI.fmt(d.steps)).font(.system(size: 40, weight: .bold)).foregroundColor(HealthUI.orange).lineLimit(1).minimumScaleFactor(0.6)
                Text("adım").font(.title3).foregroundColor(.gray)
            }
            if span == 0 {
                ProgressView(value: min(1, Double(d.steps) / Double(max(1, goal)))).tint(HealthUI.orange)
                Text(left(d.steps)).font(.subheadline).foregroundColor(.gray)
            } else {
                Text("Günde ortalama " + HealthUI.fmt(d.average) + " adım. Hedefe ulaştığın gün: \(d.reached).").font(.subheadline).foregroundColor(.gray)
            }
            let c = compare(d, p)
            if !c.isEmpty { Text(c).font(.subheadline).foregroundColor(.gray) }
        }
    }
    private struct Bar: Identifiable { let id: Int; let value: Int }
    /// Ayda günler, yılda aylar
    private func bars(_ d: Digest) -> [Bar] {
        let cal = Calendar.current
        let g = Dictionary(grouping: d.days) { cal.component(span == 1 ? .day : .month, from: $0.day) }
        let n = span == 1 ? cal.range(of: .day, in: .month, for: Digest.range(1, back).from)?.count ?? 31 : 12
        return (1...n).map { i in Bar(id: i, value: (g[i] ?? []).reduce(0) { $0 + $1.steps }) }
    }
    private func chart(_ b: [Bar]) -> some View {
        let names = ["", "Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]
        return Chart(b) { x in
            BarMark(x: .value("Zaman", x.id), y: .value("Adım", x.value), width: .fixed(span == 1 ? 6 : 14)).foregroundStyle(HealthUI.orange).cornerRadius(3)
        }
        .chartXScale(domain: 0.4...(Double(b.count) + 0.6))
        .chartXAxis {
            AxisMarks(values: b.map { $0.id }.filter { span == 1 ? $0 == 1 || $0 % 5 == 0 : $0 % 2 == 1 }) { v in
                AxisValueLabel { if let i = v.as(Int.self), i > 0 { Text(span == 1 ? "\(i)" : names[min(12, i)]) } }
            }
        }
        .frame(height: 190)
    }
    private func hourly(_ x: [Digest.Hour]) -> some View {
        let some = x.filter { $0.steps > 0 }, top = some.max { $0.steps < $1.steps }
        return box {
            Text(span == 0 ? "Hangi saatte ne kadar yürüdün" : "Hangi saatlerde yürüyorsun").font(.headline)
            if let t = top { Text("\(span == 0 ? "" : "Günlük ortalama. ")En çok \(MoveView.hour(t.id)) arası.").font(.subheadline).foregroundColor(.gray) }
            Chart(x) { h in
                BarMark(x: .value("Saat", h.id), y: .value("Adım", h.steps), width: .fixed(8)).foregroundStyle(h.id == top?.id ? HealthUI.orange : HealthUI.orange.opacity(0.5)).cornerRadius(3)
            }
            .chartXScale(domain: -0.6...23.6)
            .chartXAxis {
                AxisMarks(values: [0, 3, 6, 9, 12, 15, 18, 21]) { v in AxisValueLabel { if let i = v.as(Int.self) { Text(String(format: "%02d", i)) } } }
            }
            .frame(height: 160)
            ForEach(some) { h in
                Divider()
                HStack {
                    Text(MoveView.hour(h.id)).foregroundColor(.uiInk)
                    Spacer(minLength: 8)
                    Text(String(format: "%.2f km", h.km).replacingOccurrences(of: ".", with: ",")).font(.subheadline).foregroundColor(.gray)
                    Text(HealthUI.fmt(h.steps) + " adım").font(.body.weight(.semibold)).foregroundColor(.uiInk).frame(minWidth: 104, alignment: .trailing)
                }
            }
        }
    }
    private func rows(_ d: Digest) -> some View {
        box {
            row("figure.walk", HealthUI.blue, "Mesafe", SummaryView.km(d.km))
            row("flame.fill", HealthUI.red, "Kalori", HealthUI.fmt(Int(d.kcal)) + " kcal", "Hareket ederken")
            row("clock.fill", HealthUI.green, "Hareketli süre", SummaryView.dur(Int(d.mins.rounded())))
            if span > 0, let b = d.best { row("trophy.fill", HealthUI.orange, "En çok yürüdüğün gün", HealthUI.fmt(b.steps), SummaryView.date(b.day, "d MMMM EEEE")) }
            if d.sleep > 0 { row("moon.fill", HealthUI.blue, span == 0 ? "Gece uykusu" : "Ortalama uyku", SummaryView.dur(d.sleep)) }
            if d.bpm > 0 { row("heart.fill", HealthUI.red, "Ortalama nabız", "\(d.bpm)", "En düşük \(d.low), en yüksek \(d.top)") }
            if d.oxygen > 0 { row("drop.fill", HealthUI.teal, "Ortalama SpO2", "%\(d.oxygen)") }
            if d.stress > 0 { row("gauge.medium", HealthUI.green, "Ortalama stres", "\(d.stress)") }
        }
    }
    private func sports(_ d: Digest) -> some View {
        box {
            Text("Egzersizler").font(.headline)
            if span == 0 {
                ForEach(d.sports) { w in row(w.icon, HealthUI.green, w.name, w.sum, HealthUI.hm(w.start)) }
            } else {
                let g = Dictionary(grouping: d.sports) { $0.type }
                ForEach(g.keys.sorted { g[$0]!.count > g[$1]!.count }, id: \.self) { k in
                    let a = g[k] ?? [], w = a[0], sec = a.reduce(0) { $0 + $1.seconds() }, m = a.reduce(0) { $0 + $1.meters }
                    row(w.icon, HealthUI.green, w.name, "\(a.count) kez", Workout.clock(sec) + (w.moving ? ", " + SummaryView.km(m / 1000) : ""))
                }
            }
        }
    }
    private func title(_ r: (from: Date, to: Date)) -> String {
        if span == 0 { return back == 0 ? "Bugün" : back == 1 ? "Dün" : SummaryView.date(r.from, "d MMMM") }
        return SummaryView.date(r.from, span == 1 ? "MMMM yyyy" : "yyyy")
    }
    var body: some View {
        let w = WorkoutLog.all, d = Digest.make(span, back, all, w, goal: goal), p = Digest.make(span, back + 1, all, w, goal: goal)
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("Dönem", selection: $span) { Text("Gün").tag(0); Text("Ay").tag(1); Text("Yıl").tag(2) }.pickerStyle(.segmented)
                    HStack {
                        Button { back += 1 } label: { Image(systemName: "chevron.left").frame(width: 44, height: 36) }.accessibilityLabel("Önceki")
                        Spacer(); Text(title(Digest.range(span, back))).font(.headline); Spacer()
                        Button { back -= 1 } label: { Image(systemName: "chevron.right").frame(width: 44, height: 36) }.disabled(back == 0).accessibilityLabel("Sonraki")
                    }.tint(HealthUI.orange)
                    if d.empty {
                        box { Text("Bu dönemde kayıt yok.").foregroundColor(.gray).frame(maxWidth: .infinity).padding(.vertical, 24) }
                    } else {
                        AnyView(head(d, p))
                        if span > 0 { AnyView(box { Text(span == 1 ? "Gün gün adım" : "Ay ay adım").font(.headline); chart(bars(d)) }) }
                        AnyView(rows(d))
                        if d.hours.contains(where: { $0.steps > 0 }) { AnyView(hourly(d.hours)) }
                        if !d.sports.isEmpty { AnyView(sports(d)) }
                    }
                    if span > 0, let f = all.first { Text("Kayıtlar \(SummaryView.date(f.day, "d MMMM yyyy")) gününden başlıyor. Ortalamalar yalnız kayıt olan günlerden hesaplanır.").font(.footnote).foregroundColor(.gray).frame(maxWidth: .infinity, alignment: .leading) }
                }.padding(16)
            }
            .background(HealthUI.bgGray.ignoresSafeArea())
            .navigationTitle("Özet").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
            .onChange(of: span) { _ in back = 0 }
        }.navigationViewStyle(.stack)
        .onAppear { DayLog.refresh(); all = DayLog.all }
    }
}
