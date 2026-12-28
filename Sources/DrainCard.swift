import SwiftUI

/// "Pil nereye gitti?": son 24 saat günün bölümleri halinde, düz cümleyle (Ali'nin onayladığı sade hal, 28.12.2026).
/// Satıra basınca saat saat açılır. Design: Ali Kıyak
struct DrainCard: View {
    let samples: [BatterySample]
    @State private var open: Date?
    private let acc = Color(red: 0.49, green: 0.4, blue: 1), hot = Color(red: 1, green: 0.46, blue: 0.4)

    struct Part: Identifiable { let id: Date, name: String, range: String, sum: Double, hours: [(Date, Double)] }

    static func pct(_ v: Double) -> String {
        let r = (v * 10).rounded() / 10
        return "%" + (r == r.rounded() ? "\(Int(r))" : String(format: "%.1f", r).replacingOccurrences(of: ".", with: ","))
    }
    private static func hm(_ d: Date) -> String { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: d) }

    /// Günün altışar saatlik bölümleri, eskiden yeniye
    static func parts(_ b: [Date: Double], now: Date = Date()) -> [Part] {
        let cal = Calendar.current, today = cal.startOfDay(for: now)
        var by: [Date: [(Date, Double)]] = [:]
        for (h, v) in b where v > 0.04 {
            let day = cal.startOfDay(for: h), n = cal.component(.hour, from: h) / 6
            by[cal.date(byAdding: .hour, value: n * 6, to: day) ?? h, default: []].append((h, v))
        }
        return by.keys.sorted().map { (k: Date) -> Part in
            let n = cal.component(.hour, from: k) / 6, old = k < today, list = (by[k] ?? []).sorted { $0.0 < $1.0 }
            let name = old ? ["Dün gece", "Dün sabah", "Dün öğleden sonra", "Dün akşam"][n] : ["Bu gece", "Bu sabah", "Bugün öğleden sonra", "Bu akşam"][n]
            return Part(id: k, name: name, range: ["00:00 - 06:00", "06:00 - 12:00", "12:00 - 18:00", "18:00 - 24:00"][n], sum: list.reduce(0) { $0 + $1.1 }, hours: list)
        }
    }
    /// Pilin ölçülebildiği süre (şarj ve uzun boşluklar sayılmaz), saat
    static func measured(_ s: [BatterySample], since: Date) -> Double {
        guard s.count > 1 else { return 0 }
        var h = 0.0
        for i in 1..<s.count {
            let a = s[i - 1], b = s[i], dt = b.t.timeIntervalSince(max(a.t, since))
            if b.t > since, dt > 0, b.t.timeIntervalSince(a.t) <= gap, b.v <= a.v { h += dt / 3600 }
        }
        return h
    }
    /// Pil okunamayan aralık bu kadar uzunsa bile düşüş sayılır (gece saat uzaktayken gibi)
    static let gap: Double = 14 * 3600
    /// O saatin sebebi, kısa. blind: pil o saatte okunamadı
    static func reason(_ h: Date, _ ev: [WatchWork.Event], blind: Bool = false) -> String {
        if blind { return "Pil bu saatte okunamadı, düşüş saatlere eşit paylaştırıldı." }
        let end = h.addingTimeInterval(3600)
        guard let first = ev.first?.t, first < end else { return "Bu saatin kaydı yok." }
        let e = ev.filter { $0.t >= h && $0.t < end }
        func n(_ k: WatchWork.Kind) -> Int { e.filter { $0.k == k }.count }
        var a: [String] = []
        if n(.face) > 0 { a.append("\(n(.face)) kadran yükledin") }
        if n(.lost) >= 3 { a.append("bağlantı \(n(.lost)) kez koptu") }
        if n(.weather) > 0 { a.append("hava \(n(.weather)) kez gitti") }
        if n(.notice) > 0 { a.append("\(n(.notice)) uyarı gitti") }
        if n(.health) > 0 { a.append("sağlık \(n(.health)) kez okundu") }
        guard !a.isEmpty else { return "Uygulama iş yapmadı: ekran, bildirim ya da saatin kendi ölçümü." }
        let t = a.joined(separator: ", ")
        return t.prefix(1).uppercased(with: Locale(identifier: "tr_TR")) + t.dropFirst() + "."
    }

    var body: some View {
        let cal = Calendar.current, start = cal.dateInterval(of: .hour, for: Date().addingTimeInterval(-23 * 3600))?.start ?? Date()
        let ev = WatchWork.all(), blind = HourDrain.blind(samples, since: start, gap: DrainCard.gap)
        let b = HourDrain.buckets(samples, since: start, gap: DrainCard.gap), list = DrainCard.parts(b), total = b.values.reduce(0, +), top = list.map { $0.sum }.max() ?? 1
        let hrs = DrainCard.measured(samples, since: start), days: Double = total >= 3 && hrs >= 6 ? 100 / (total / hrs * 24) : 0
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) { Image(systemName: "battery.50").foregroundColor(acc); Text("Pil nereye gitti?").font(.headline) }
            if list.isEmpty {
                Text("Henüz yeterli kayıt yok. Pil 15 dakikada bir okunur, birkaç saat sonra burada görünür.").font(.footnote).foregroundColor(.gray).padding(.top, 10)
            } else {
                Text("Son 24 saatte \(DrainCard.pct(total)) düştü").font(.title3.weight(.semibold)).padding(.top, 12)
                if days > 0 { Text("Bu hızla dolu pil yaklaşık " + String(format: "%.1f", days).replacingOccurrences(of: ".", with: ",") + " gün gider.").font(.subheadline).foregroundColor(.gray).padding(.top, 2) }
                VStack(spacing: 0) { ForEach(list) { p in row(p, top, ev, blind) } }.padding(.top, 8)
                if let h = b.filter({ !blind.contains($0.key) }).max(by: { $0.value < $1.value }), h.value >= 0.5 { most(h.key, h.value, list, ev) }
                Text("Satıra bas: her saatin sebebi içinde yazar.").font(.caption).foregroundColor(.gray).padding(.top, 10)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(14).background(RoundedRectangle(cornerRadius: 18).fill(Color.tone(0.11)))
        .onAppear { if CommandLine.arguments.contains("parlaklik") { open = list.dropLast().last?.id } }   // denetim resmi
    }
    private func row(_ p: Part, _ top: Double, _ ev: [WatchWork.Event], _ blind: Set<Date>) -> some View {
        let on = open == p.id, big = p.sum >= top
        return VStack(alignment: .leading, spacing: 6) {
            Button { withAnimation(.easeOut(duration: 0.15)) { open = on ? nil : p.id } } label: {
                VStack(spacing: 7) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(p.name).font(.body).foregroundColor(.uiInk).lineLimit(1).minimumScaleFactor(0.8)
                        Text(p.range).font(.caption).foregroundColor(.gray).lineLimit(1)
                        Spacer(minLength: 4)
                        Text(DrainCard.pct(p.sum)).font(.body.weight(.semibold)).foregroundColor(.uiInk)
                        Image(systemName: on ? "chevron.up" : "chevron.down").font(.caption).foregroundColor(.gray)
                    }
                    GeometryReader { g in
                        ZStack(alignment: .leading) { Capsule().fill(Color.tone(0.2)); Capsule().fill(big ? hot : acc).frame(width: max(10, g.size.width * CGFloat(p.sum / max(top, 0.1)))) }
                    }.frame(height: 10)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            if on {
                ForEach(p.hours, id: \.0) { h in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack { Text(DrainCard.hm(h.0) + " - " + DrainCard.hm(h.0.addingTimeInterval(3600))); Spacer(); Text(DrainCard.pct(h.1)) }.font(.subheadline.weight(.medium)).foregroundColor(.uiInk)
                        Text(DrainCard.reason(h.0, ev, blind: blind.contains(h.0))).font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 9).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 11).fill(p.hours.count > 1 && h.1 >= (p.hours.map { $0.1 }.max() ?? 0) ? hot.opacity(0.16) : Color.tone(0.16)))
                }
            }
        }.padding(.vertical, 9)
    }
    private func most(_ h: Date, _ v: Double, _ list: [Part], _ ev: [WatchWork.Event]) -> some View {
        let part = list.last { $0.id <= h }?.name.lowercased(with: Locale(identifier: "tr_TR")) ?? ""
        return VStack(alignment: .leading, spacing: 4) {
            Text("En çok: \(part) \(DrainCard.hm(h)) - \(DrainCard.hm(h.addingTimeInterval(3600)))").font(.subheadline.weight(.semibold))
            Text("Bir saatte \(DrainCard.pct(v)) gitti. " + DrainCard.reason(h, ev)).font(.subheadline)
        }
        .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading).padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(hot.opacity(0.16))).padding(.top, 6)
    }
}
