import Charts
import SwiftUI

/// Aktif zaman: adım, mesafe, kalori ve dakika; gün saat saat, hafta ve ay gün gün. Yönetici: Ali Kıyak
struct MoveView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var span = 0
    @State private var what = 0
    @State private var back = 0
    init(span: Int = 0) { _span = State(initialValue: span) }
    /// Yalnız ekran görüntüsü denetimi için örnek adımlar
    static func sample(_ days: Int = 7) {
        let day = Calendar.current.startOfDay(for: Date())
        let base: [(h: Int, n: Int)] = [(7, 120), (8, 414), (9, 230), (10, 65), (11, 150)]
        var recs: [StepRec] = []
        for d in 0..<days {
            for x in base {
                let sec: Int = x.h * 3600 + 600 - d * 86400, n: Int = x.n + (d * 397) % 900
                recs.append(StepRec(t: day.addingTimeInterval(Double(sec)), steps: n, cal: n * 36, meters: n * 7 / 10, mins: n / 110))
            }
        }
        HealthLog.save("hSteps", recs)
        var w = Workout(type: 0); w.start = day.addingTimeInterval(11 * 3600 + 1080); w.end = w.start.addingTimeInterval(62); w.meters = 52
        WorkoutLog.all = [w]
    }
    /// Her ölçünün kendi rengi
    static let tints = [HealthUI.orange, HealthUI.blue, HealthUI.red, HealthUI.green]
    static let names = ["Adım", "Mesafe", "Kalori", "Süre"]
    private struct Bar: Identifiable { let id: Int; let label: String; let value: Double }

    private func value(_ r: StepRec) -> Double {
        switch what { case 0: return Double(r.steps); case 1: return r.km; case 2: return r.kcal; default: return r.minutes }
    }
    private func text(_ v: Double) -> String {
        switch what {
        case 0: return HealthUI.fmt(Int(v))
        case 1: return String(format: "%.2f km", v).replacingOccurrences(of: ".", with: ",")
        case 2: return "\(Int(v)) kcal"
        default: return "\(Int(v.rounded())) dk"
        }
    }
    /// Gösterilen aralık: gün, 7 gün ya da 30 gün
    private var range: (from: Date, to: Date) {
        let cal = Calendar.current, today = cal.startOfDay(for: Date()), n = [1, 7, 30][span]
        let end = cal.date(byAdding: .day, value: 1 - back * n, to: today) ?? today
        return (cal.date(byAdding: .day, value: -n, to: end) ?? today, end)
    }
    private func bars(_ all: [StepRec]) -> [Bar] {
        let cal = Calendar.current, r = range, f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR"); f.dateFormat = span == 1 ? "EEE" : "d"
        if span == 0 {
            var h = [Double](repeating: 0, count: 24)
            for x in all { h[cal.component(.hour, from: x.t)] += value(x) }
            return h.indices.map { Bar(id: $0, label: String(format: "%02d", $0), value: h[$0]) }
        }
        let n = [1, 7, 30][span]
        var d = [Double](repeating: 0, count: n)
        for x in all {
            let k = cal.dateComponents([.day], from: r.from, to: x.t).day ?? 0
            if k >= 0, k < n { d[k] += value(x) }
        }
        return d.indices.map { i in Bar(id: i, label: f.string(from: cal.date(byAdding: .day, value: i, to: r.from) ?? r.from), value: d[i]) }
    }
    private var title: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM"
        let r = range
        return span == 0 ? f.string(from: r.from) : f.string(from: r.from) + " - " + f.string(from: r.to.addingTimeInterval(-3600))
    }
    private func total(_ i: Int, _ all: [StepRec]) -> String {
        switch i {
        case 0: return HealthUI.fmt(all.reduce(0) { $0 + $1.steps })
        case 1: return String(format: "%.2f km", all.reduce(0.0) { $0 + $1.km }).replacingOccurrences(of: ".", with: ",")
        case 2: return "\(Int(all.reduce(0.0) { $0 + $1.kcal })) kcal"
        default: return "\(Int(all.reduce(0.0) { $0 + $1.minutes }.rounded())) dk"
        }
    }
    /// "08:00 - 09:00"
    static func hour(_ h: Int) -> String { String(format: "%02d:00 - %02d:00", h, (h + 1) % 24) }
    private func dayName(_ i: Int, _ from: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM EEEE"
        return f.string(from: Calendar.current.date(byAdding: .day, value: i, to: from) ?? from)
    }
    private func best(_ b: Bar?, _ from: Date) -> String {
        guard let x = b, x.value > 0 else { return "Bu aralıkta kayıt yok" }
        let v: String = text(x.value) + (what == 0 ? " adım" : ""), w: String = span == 0 ? MoveView.hour(x.id) : dayName(x.id, from)
        return "En çok: " + v + ", " + w
    }
    private struct Line: Identifiable { let id: Int; let title: String; let steps: Int; let detail: String; let sports: [Workout] }
    /// Saat saat ya da gün gün yapılanlar; en yenisi üstte, boş olanlar yazılmaz
    private func lines(_ all: [StepRec], _ r: (from: Date, to: Date)) -> [Line] {
        let cal = Calendar.current
        func slot(_ d: Date) -> Int { span == 0 ? cal.component(.hour, from: d) : cal.dateComponents([.day], from: r.from, to: d).day ?? 0 }
        let g = Dictionary(grouping: all) { slot($0.t) }
        let w = Dictionary(grouping: WorkoutLog.all.filter { $0.start >= r.from && $0.start < r.to }) { slot($0.start) }
        return Set(g.keys).union(w.keys).sorted(by: >).compactMap { k in
            let a = g[k] ?? [], n = a.reduce(0) { $0 + $1.steps }, sp = (w[k] ?? []).sorted { $0.start < $1.start }
            guard n > 0 || !sp.isEmpty else { return nil }
            return Line(id: k, title: span == 0 ? MoveView.hour(k) : dayName(k, r.from), steps: n, detail: [total(1, a), total(2, a), total(3, a)].joined(separator: " · "), sports: sp)
        }
    }
    private func list(_ x: [Line]) -> some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            Text(span == 0 ? "Saat saat" : "Gün gün").font(.headline).padding(.bottom, 6)
            ForEach(x) { l in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(l.title).foregroundColor(.uiInk)
                        Spacer(minLength: 8)
                        if l.steps > 0 { Text(HealthUI.fmt(l.steps) + " adım").font(.body.weight(.semibold)).foregroundColor(MoveView.tints[0]) }
                    }
                    if l.steps > 0 { Text(l.detail).font(.subheadline).foregroundColor(.gray) }
                    ForEach(l.sports) { w in
                        Label(w.name + ", " + HealthUI.hm(w.start) + ", " + w.sum, systemImage: w.icon).font(.subheadline.weight(.medium)).foregroundColor(MoveView.tints[3])
                    }
                }.padding(.vertical, 10)
                if l.id != x.last?.id { Divider() }
            }
        }.padding(16).background(RoundedRectangle(cornerRadius: 18).fill(HealthUI.cardBg))
    }
    private func chart(_ b: [Bar]) -> some View {
        Chart(b) { x in
            BarMark(x: .value("Zaman", x.id), y: .value(MoveView.names[what], x.value), width: .fixed(span == 0 ? 8 : span == 1 ? 26 : 6)).foregroundStyle(MoveView.tints[what]).cornerRadius(3)
        }
        .chartXScale(domain: -0.6...(Double(b.count) - 0.4))
        .chartXAxis {
            AxisMarks(values: b.map { $0.id }.filter { span == 1 || $0 % (span == 0 ? 3 : 5) == 0 }) { v in
                AxisValueLabel { if let i = v.as(Int.self), i < b.count { Text(b[i].label) } }
            }
        }
        .frame(height: 210)
    }
    var body: some View {
        let r = range, all = HealthLog.steps.filter { $0.t >= r.from && $0.t < r.to }, b = bars(all), hours = lines(all, r)
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("Aralık", selection: $span) { Text("Gün").tag(0); Text("Hafta").tag(1); Text("Ay").tag(2) }.pickerStyle(.segmented)
                    HStack {
                        Button { back += 1 } label: { Image(systemName: "chevron.left").frame(width: 44, height: 36) }
                        Spacer(); Text(title).font(.headline); Spacer()
                        Button { back -= 1 } label: { Image(systemName: "chevron.right").frame(width: 44, height: 36) }.disabled(back == 0)
                    }.tint(MoveView.tints[what])
                    VStack(alignment: .leading, spacing: 10) {
                        let top = b.max { $0.value < $1.value }
                        Text(best(top, r.from)).font(.subheadline).foregroundColor(.gray)
                        chart(b)
                    }.padding(16).background(RoundedRectangle(cornerRadius: 18).fill(HealthUI.cardBg))
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(0..<4, id: \.self) { i in
                            Button { what = i } label: {
                                VStack(spacing: 4) {
                                    Text(total(i, all)).font(.system(size: 22, weight: .semibold)).foregroundColor(what == i ? .white : MoveView.tints[i])
                                    Text(MoveView.names[i]).font(.subheadline).foregroundColor(what == i ? .white : .gray)
                                }.frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(RoundedRectangle(cornerRadius: 16).fill(what == i ? MoveView.tints[i] : HealthUI.cardBg))
                            }.buttonStyle(.plain)
                        }
                    }
                    if !hours.isEmpty { AnyView(list(hours)) }
                }.padding(16)
            }
            .background(HealthUI.bgGray.ignoresSafeArea())
            .navigationTitle("Aktif zaman").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
            .onChange(of: span) { _ in back = 0 }
        }.navigationViewStyle(.stack)
    }
}
