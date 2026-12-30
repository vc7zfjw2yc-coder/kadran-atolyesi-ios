import SwiftUI

/// "Pil nereye gitti?": son 24 saat günün bölümleri halinde, düz cümleyle (Ali'nin onayladığı sade hal, 28.12.2026).
/// Satıra basınca saat saat açılır. Yönetici: Ali Kıyak
struct DrainCard: View {
    let samples: [BatterySample]
    @State private var open: Date?
    private let acc = Color(red: 0.49, green: 0.4, blue: 1), hot = Color(red: 1, green: 0.46, blue: 0.4)

    /// Bir satır: bir saat ya da pilin okunamadığı saatlerin tamamı
    struct Slot: Identifiable { let id: Date, end: Date, drop: Int, blind: Bool }
    struct Part: Identifiable { let id: Date, name: String, range: String, sum: Int, slots: [Slot], levels: (Int, Int)? }

    /// Denetim: örnek okumalar şu ana kaydırılır
    static func recent() -> [BatterySample] {
        var a = BatteryLog.all(); guard let z = a.last?.t else { return a }
        let d = Date().addingTimeInterval(-600).timeIntervalSince(z)
        for i in a.indices { a[i].t = a[i].t.addingTimeInterval(d) }
        return a
    }
    static func pct(_ v: Int) -> String { "%\(v)" }
    private static func hm(_ d: Date) -> String { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: d) }

    /// O andaki pil: iki okuma arasında düz çizgi, tam sayı. Böylece saatlerin toplamı bölümün, bölümlerin toplamı günün düşüşüne eşit çıkar
    static func level(_ s: [BatterySample], _ t: Date) -> Int? {
        guard let a = s.first, let z = s.last else { return nil }
        if t <= a.t { return a.v }
        if t >= z.t { return z.v }
        guard let i = s.firstIndex(where: { $0.t >= t }), i > 0 else { return nil }
        let p = s[i - 1], q = s[i], w = q.t.timeIntervalSince(p.t)
        guard w > 0 else { return q.v }
        return Int((Double(p.v) + Double(q.v - p.v) * t.timeIntervalSince(p.t) / w).rounded())
    }
    /// Aralıkta şarj ya da çok uzun boşluk varsa düz fark alınmaz
    static func plain(_ s: [BatterySample], _ a: Date, _ b: Date) -> Bool {
        guard s.count > 1 else { return false }
        for i in 1..<s.count where s[i].t > a && s[i - 1].t < b { if s[i].v > s[i - 1].v || s[i].t.timeIntervalSince(s[i - 1].t) > gap { return false } }
        return true
    }

    /// Günün altışar saatlik bölümleri, eskiden yeniye
    static func parts(_ s: [BatterySample], _ b: [Date: Double], _ blind: Set<Date>, since: Date, now: Date = Date()) -> [Part] {
        let cal = Calendar.current, today = cal.startOfDay(for: now)
        var by: [Date: [Slot]] = [:], h = since
        while h < now {
            let end = min(now, h.addingTimeInterval(3600)), drop = plain(s, h, end) ? max(0, (level(s, h) ?? 0) - (level(s, end) ?? 0)) : Int((b[h] ?? 0).rounded())
            let k = cal.date(byAdding: .hour, value: cal.component(.hour, from: h) / 6 * 6, to: cal.startOfDay(for: h)) ?? h, no = blind.contains(h)
            if no, let l = by[k]?.last, l.blind, l.end == h { by[k]![by[k]!.count - 1] = Slot(id: l.id, end: end, drop: l.drop + drop, blind: true) }
            else { by[k, default: []].append(Slot(id: h, end: end, drop: drop, blind: no)) }
            h = h.addingTimeInterval(3600)
        }
        return by.keys.sorted().compactMap { (k: Date) -> Part? in
            let n = cal.component(.hour, from: k) / 6, old = k < today, all = by[k] ?? [], sum = all.reduce(0) { $0 + $1.drop }
            guard sum > 0, let a = all.first?.id, let z = all.last?.end else { return nil }
            let name = old ? ["Dün gece", "Dün sabah", "Dün öğleden sonra", "Dün akşam"][n] : ["Bu gece", "Bu sabah", "Bugün öğleden sonra", "Bu akşam"][n]
            let ends: (Int, Int)? = plain(s, a, z) ? level(s, a).flatMap { x in level(s, z).map { (x, $0) } } : nil
            return Part(id: k, name: name, range: hm(a) + " - " + (z >= now ? "şimdi" : hm(z)), sum: sum, slots: all.filter { $0.drop > 0 }, levels: ends)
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
        if blind { return "Telefon pili bu arada okuyamadı." }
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
        let b = HourDrain.buckets(samples, since: start, gap: DrainCard.gap), list = DrainCard.parts(samples, b, blind, since: start), total = b.values.reduce(0, +), top = list.map { $0.sum }.max() ?? 1, all = list.reduce(0) { $0 + $1.sum }
        let hrs = DrainCard.measured(samples, since: start), days: Double = total >= 3 && hrs >= 6 ? 100 / (total / hrs * 24) : 0
        FoldCard("battery.50", "Pil nereye gitti?", list.isEmpty ? "Kayıt az" : "Son 24 saatte %\(all) düştü", key: "nereye") { VStack(alignment: .leading, spacing: 0) {
            if list.isEmpty {
                Text("Henüz yeterli kayıt yok. Pil 15 dakikada bir okunur, birkaç saat sonra burada görünür.").font(.footnote).foregroundColor(.gray).padding(.top, 10)
            } else {
                if days > 0 { Text("Bu hızla dolu pil yaklaşık " + String(format: "%.1f", days).replacingOccurrences(of: ".", with: ",") + " gün gider.").font(.subheadline).foregroundColor(.gray).padding(.top, 2) }
                VStack(spacing: 0) { ForEach(list) { p in row(p, top, ev) } }.padding(.top, 8)
                if let h = list.flatMap({ $0.slots }).filter({ !$0.blind }).max(by: { $0.drop < $1.drop }), h.drop > 1 { most(h, list, ev) }
                Text("Satıra bas: her saatin sebebi içinde yazar.").font(.caption).foregroundColor(.gray).padding(.top, 10)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 14).padding(.bottom, 14) }
        .onAppear { if CommandLine.arguments.contains("parlaklik") { open = list.last?.id } }   // denetim resmi
    }
    private func row(_ p: Part, _ top: Int, _ ev: [WatchWork.Event]) -> some View {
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
                        ZStack(alignment: .leading) { Capsule().fill(Color.tone(0.2)); Capsule().fill(big ? hot : acc).frame(width: max(10, g.size.width * CGFloat(p.sum) / CGFloat(max(top, 1)))) }
                    }.frame(height: 10)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            if on {
                if let l = p.levels { Text("Pil %\(l.0) idi, %\(l.1) oldu.").font(.subheadline).foregroundColor(.uiInk) }
                ForEach(p.slots) { h in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack { Text(DrainCard.hm(h.id) + " - " + DrainCard.hm(h.end)); Spacer(); Text((h.blind ? "yaklaşık " : "") + DrainCard.pct(h.drop)) }.font(.subheadline.weight(.medium)).foregroundColor(.uiInk)
                        Text(DrainCard.reason(h.id, ev, blind: h.blind)).font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 9).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 11).fill(Color.tone(0.16)))
                }
                Text("Yazmayan saatlerde pil düşmedi.").font(.caption).foregroundColor(.gray)
            }
        }.padding(.vertical, 9)
    }
    private func most(_ h: Slot, _ list: [Part], _ ev: [WatchWork.Event]) -> some View {
        let part = list.last { $0.id <= h.id }?.name.lowercased(with: Locale(identifier: "tr_TR")) ?? ""
        return VStack(alignment: .leading, spacing: 4) {
            Text("En çok: \(part) \(DrainCard.hm(h.id)) - \(DrainCard.hm(h.end))").font(.subheadline.weight(.semibold))
            Text("Bir saatte \(DrainCard.pct(h.drop)) gitti. " + DrainCard.reason(h.id, ev)).font(.subheadline)
        }
        .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading).padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(hot.opacity(0.16))).padding(.top, 6)
    }
}
