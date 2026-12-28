import Charts
import SwiftUI

/// Nabız, SpO2 ve stres ayrıntısı: gün ölçüm ölçüm, hafta ve ay gün gün. Design: Ali Kıyak
struct MeasureView: View {
    enum Kind: Int, Identifiable {
        case heart, oxygen, stress
        var id: Int { rawValue }
        var name: String { ["Nabız", "SpO2", "Stres"][rawValue] }
        var color: Color { [Color(red: 1, green: 0.27, blue: 0.2), HealthUI.pink, Color(red: 0.2, green: 0.8, blue: 0.4)][rawValue] }
        func text(_ v: Int) -> String { self == .heart ? "\(v) bpm" : self == .oxygen ? "%\(v)" : "\(v)" }
        var points: [Point] {
            if CommandLine.arguments.contains("-sayfa") { return demo }
            let all: [Point]
            switch self {
            case .heart: all = HealthLog.heart.map { Point(t: $0.t, v: $0.bpm) }
            case .oxygen: all = HealthLog.body.map { Point(t: $0.t, v: $0.spo2) }
            case .stress: all = HealthLog.body.map { Point(t: $0.t, v: $0.stress) }
            }
            return all.filter { $0.v > 0 }.sorted { $0.t < $1.t }
        }
        /// Yalnız ekran görüntüsü denetimi için örnek ölçümler
        private var demo: [Point] {
            let day = Calendar.current.startOfDay(for: Date())
            let base = [72, 97, 34][rawValue], wide = [22.0, 1.6, 18.0][rawValue]
            return (0..<240).map { i in
                Point(t: day.addingTimeInterval(20 * 3600 - Double(i) * 2.6 * 3600), v: base + Int((sin(Double(i) * 1.7) * wide).rounded()))
            }.sorted { $0.t < $1.t }
        }
    }
    struct Point: Identifiable { let t: Date; let v: Int; var id: Date { t } }
    struct Day: Identifiable { let id: Date; let low: Int; let top: Int; let mean: Int; let count: Int }

    let kind: Kind
    @Environment(\.dismiss) private var dismiss
    @State private var span = 0
    @State private var back = 0
    init(kind: Kind, span: Int = 0) { self.kind = kind; _span = State(initialValue: span) }

    static func range(_ span: Int, _ back: Int) -> (from: Date, to: Date) {
        let cal = Calendar.current, today = cal.startOfDay(for: Date()), n = [1, 7, 30][span]
        let end = cal.date(byAdding: .day, value: 1 - back * n, to: today) ?? today
        return (cal.date(byAdding: .day, value: -n, to: end) ?? today, end)
    }
    static func mean(_ p: [Point]) -> Int { p.isEmpty ? 0 : Int((Double(p.reduce(0) { $0 + $1.v }) / Double(p.count)).rounded()) }
    static func days(_ p: [Point]) -> [Day] {
        let cal = Calendar.current
        return Dictionary(grouping: p) { cal.startOfDay(for: $0.t) }.map { d, x in
            Day(id: d, low: x.map { $0.v }.min() ?? 0, top: x.map { $0.v }.max() ?? 0, mean: mean(x), count: x.count)
        }.sorted { $0.id < $1.id }
    }
    private static func date(_ d: Date, _ f: String) -> String {
        let o = DateFormatter(); o.locale = Locale(identifier: "tr_TR"); o.dateFormat = f
        return o.string(from: d)
    }
    /// Dikey eksen: ölçümlerin çevresi, düz çizgi de görünsün diye biraz pay
    private func scale(_ p: [Point]) -> ClosedRange<Int> {
        let lo = p.map { $0.v }.min() ?? 0, hi = p.map { $0.v }.max() ?? 100
        switch kind {
        case .heart: return max(0, lo - 10)...(hi + 10)
        case .oxygen: return max(0, min(90, lo - 2))...100
        case .stress: return 0...max(100, hi)
        }
    }
    private func dayChart(_ p: [Point], _ r: (from: Date, to: Date)) -> some View {
        Chart(p) { x in
            LineMark(x: .value("Saat", x.t), y: .value(kind.name, x.v)).foregroundStyle(kind.color.opacity(0.55)).lineStyle(StrokeStyle(lineWidth: 2))
            PointMark(x: .value("Saat", x.t), y: .value(kind.name, x.v)).foregroundStyle(kind.color).symbolSize(34)
        }
        .chartXScale(domain: r.from...r.to).chartYScale(domain: scale(p))
        .chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: 6)) { v in
                AxisGridLine()
                AxisValueLabel { if let d = v.as(Date.self) { Text(MeasureView.date(d, "HH")) } }
            }
        }
        .frame(height: 210)
    }
    private func rangeChart(_ p: [Point], _ r: (from: Date, to: Date)) -> some View {
        Chart(MeasureView.days(p)) { d in
            BarMark(x: .value("Gün", d.id, unit: .day), yStart: .value("En düşük", d.low), yEnd: .value("En yüksek", d.top), width: .ratio(0.45))
                .foregroundStyle(kind.color.opacity(0.35)).cornerRadius(4)
            PointMark(x: .value("Gün", d.id, unit: .day), y: .value("Ortalama", d.mean)).foregroundStyle(kind.color).symbolSize(span == 1 ? 60 : 24)
        }
        .chartXScale(domain: r.from...r.to).chartYScale(domain: scale(p))
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: span == 1 ? 1 : 5)) { v in
                AxisValueLabel(centered: span == 1) { if let d = v.as(Date.self), d < r.to { Text(MeasureView.date(d, span == 1 ? "EEE" : "d")) } }
            }
        }
        .frame(height: 210)
    }
    private func tile(_ name: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 20, weight: .semibold)).foregroundColor(.uiInk).lineLimit(1).minimumScaleFactor(0.7)
            Text(name).font(.subheadline).foregroundColor(.gray)
        }.frame(maxWidth: .infinity).padding(.vertical, 14).background(RoundedRectangle(cornerRadius: 16).fill(HealthUI.cardBg))
    }
    private func line(_ a: String, _ note: String, _ b: String, last: Bool) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(a).foregroundColor(.uiInk)
                Spacer()
                if !note.isEmpty { Text(note).font(.subheadline).foregroundColor(.gray) }
                Text(b).font(.body.weight(.semibold)).foregroundColor(.uiInk).frame(minWidth: 76, alignment: .trailing)
            }.padding(.vertical, 11)
            if !last { Divider() }
        }
    }
    @ViewBuilder private func list(_ p: [Point]) -> some View {
        if span == 0 {
            let x = Array(p.reversed())
            LazyVStack(spacing: 0) {
                ForEach(x) { e in line(MeasureView.date(e.t, "HH:mm"), "", kind.text(e.v), last: e.id == x.last?.id) }
            }
        } else {
            let x = Array(MeasureView.days(p).reversed())
            LazyVStack(spacing: 0) {
                ForEach(x) { d in line(MeasureView.date(d.id, "d MMMM EEE"), "\(d.low) ile \(d.top) arası", kind.text(d.mean), last: d.id == x.last?.id) }
            }
        }
    }
    var body: some View {
        let r = MeasureView.range(span, back), p = kind.points.filter { $0.t >= r.from && $0.t < r.to }
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("Aralık", selection: $span) { Text("Gün").tag(0); Text("Hafta").tag(1); Text("Ay").tag(2) }.pickerStyle(.segmented)
                    HStack {
                        Button { back += 1 } label: { Image(systemName: "chevron.left").frame(width: 44, height: 36) }
                        Spacer()
                        Text(span == 0 ? MeasureView.date(r.from, "d MMMM") : MeasureView.date(r.from, "d MMMM") + " - " + MeasureView.date(r.to.addingTimeInterval(-3600), "d MMMM")).font(.headline)
                        Spacer()
                        Button { back -= 1 } label: { Image(systemName: "chevron.right").frame(width: 44, height: 36) }.disabled(back == 0)
                    }.tint(HealthUI.orange)
                    if p.isEmpty {
                        Text("Bu aralıkta ölçüm yok.").foregroundColor(.gray).frame(maxWidth: .infinity).padding(.vertical, 40)
                            .background(RoundedRectangle(cornerRadius: 18).fill(HealthUI.cardBg))
                    } else {
                        AnyView(Group { if span == 0 { dayChart(p, r) } else { rangeChart(p, r) } })
                            .padding(16).background(RoundedRectangle(cornerRadius: 18).fill(HealthUI.cardBg))
                        HStack(spacing: 10) {
                            tile("En düşük", kind.text(p.map { $0.v }.min() ?? 0))
                            tile("Ortalama", kind.text(MeasureView.mean(p)))
                            tile("En yüksek", kind.text(p.map { $0.v }.max() ?? 0))
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(span == 0 ? "Ölçümler (\(p.count))" : "Günler, ortalama").font(.headline)
                            AnyView(list(p))
                        }.padding(16).background(RoundedRectangle(cornerRadius: 18).fill(HealthUI.cardBg))
                    }
                    Text("Daha sık ölçüm için: Saatim › Saat ayarları › Ekran ve ölçümler. Tıbbi ölçüm değildir.")
                        .font(.footnote).foregroundColor(.gray).frame(maxWidth: .infinity, alignment: .leading)
                }.padding(16)
            }
            .background(HealthUI.bgGray.ignoresSafeArea())
            .navigationTitle(kind.name).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
            .onChange(of: span) { _ in back = 0 }
        }.navigationViewStyle(.stack)
    }
}
