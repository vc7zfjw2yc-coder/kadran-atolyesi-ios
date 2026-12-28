import Charts
import SwiftUI

/// Aktif zaman: adım, mesafe, kalori ve dakika; gün saat saat, hafta ve ay gün gün. Design: Ali Kıyak
struct MoveView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var span = 0
    @State private var what = 0
    @State private var back = 0
    init() {}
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
    private func chart(_ b: [Bar]) -> some View {
        Chart(b) { x in
            BarMark(x: .value("Zaman", x.id), y: .value(MoveView.names[what], x.value), width: .ratio(0.6)).foregroundStyle(MoveView.tints[what]).cornerRadius(3)
        }
        .chartXScale(domain: -0.6...(Double(b.count) - 0.4))
        .chartXAxis {
            AxisMarks(values: b.map { $0.id }.filter { span == 1 || $0 % (span == 0 ? 6 : 5) == 0 }) { v in
                AxisValueLabel { if let i = v.as(Int.self), i < b.count { Text(b[i].label) } }
            }
        }
        .frame(height: 210)
    }
    var body: some View {
        let r = range, all = HealthLog.steps.filter { $0.t >= r.from && $0.t < r.to }, b = bars(all)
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
                        Text(top.map { $0.value > 0 ? "En çok: " + text($0.value) + (span == 0 ? ", saat " + $0.label : ", " + $0.label) : "Bu aralıkta kayıt yok" } ?? "").font(.subheadline).foregroundColor(.gray)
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
                }.padding(16)
            }
            .background(HealthUI.bgGray.ignoresSafeArea())
            .navigationTitle("Aktif zaman").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
            .onChange(of: span) { _ in back = 0 }
        }.navigationViewStyle(.stack)
    }
}
