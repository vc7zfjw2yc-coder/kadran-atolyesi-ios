import SwiftUI
import Charts

/// Saatin pil geçmişi: her okumada (bağlantı, gönderim, otomatik yenileme) kaydedilir. Design: Ali Kıyak
struct BatterySample: Codable, Identifiable {
    var t: Date
    var v: Int
    var id: Date { t }
}

enum BatteryLog {
    private static let key = "batteryLog"

    static func all() -> [BatterySample] {
        guard let d = UserDefaults.standard.data(forKey: key), let a = try? JSONDecoder().decode([BatterySample].self, from: d) else { return [] }
        return a
    }

    static func add(_ v: Int) {
        var a = all()
        // aynı değer 10 dakikadan kısa sürede tekrar geldiyse sadece son zamanı güncelle
        if let last = a.last, last.v == v, Date().timeIntervalSince(last.t) < 600 { return }
        a.append(BatterySample(t: Date(), v: v))
        let cutoff = Date().addingTimeInterval(-30 * 86400)
        a = a.filter { $0.t > cutoff }
        if a.count > 2000 { a.removeFirst(a.count - 2000) }
        if let d = try? JSONEncoder().encode(a) { UserDefaults.standard.set(d, forKey: key) }
    }

    /// Şarj oluyor mu: son iki okuma artıyorsa ve son okuma yeniyse
    static func charging(_ a: [BatterySample]) -> Bool {
        guard a.count >= 2 else { return false }
        let x = a[a.count - 2], y = a[a.count - 1]
        return y.v > x.v && Date().timeIntervalSince(y.t) < 3600
    }

    /// Son şarjın bittiği an: değerin arttığı son dizinin sonu
    static func lastCharge(_ a: [BatterySample]) -> BatterySample? {
        guard a.count >= 2 else { return nil }
        for i in stride(from: a.count - 1, to: 0, by: -1) where a[i].v > a[i - 1].v {
            var j = i
            while j + 1 < a.count && a[j + 1].v >= a[j].v { j += 1 }
            return a[j]
        }
        return nil
    }

    /// Şu anki şarjda saatte yüzde kaç doluyor: artan son dizinin başından sona (en az 4 dk ve %2 artış).
    /// Hesaplanınca saklanır; yeni şarjın başında ilk ölçüm gelene kadar önceki şarjın hızı kullanılır.
    static func chargePerHour(_ a: [BatterySample]) -> Double? {
        guard a.count >= 2 else { return UserDefaults.standard.object(forKey: "chargeRate") as? Double }
        var i = a.count - 1
        while i > 0 && a[i - 1].v <= a[i].v && a[i].t.timeIntervalSince(a[i - 1].t) < 3 * 3600 { i -= 1 }
        let f = a[i], l = a[a.count - 1]
        let hrs = l.t.timeIntervalSince(f.t) / 3600
        if hrs >= 4.0 / 60, l.v - f.v >= 2 {
            let r = Double(l.v - f.v) / hrs
            UserDefaults.standard.set(r, forKey: "chargeRate")
            return r
        }
        return UserDefaults.standard.object(forKey: "chargeRate") as? Double
    }

    /// Son şarjdan bu yana saatte yüzde kaç azalıyor (en az 2 saatlik veri gerekir)
    static func drainPerHour(_ a: [BatterySample]) -> Double? {
        let start = lastCharge(a)?.t ?? a.first?.t ?? Date()
        let seg = a.filter { $0.t >= start }
        guard let f = seg.first, let l = seg.last else { return nil }
        let hrs = l.t.timeIntervalSince(f.t) / 3600
        guard hrs >= 2, f.v > l.v else { return nil }
        return Double(f.v - l.v) / hrs
    }
}

struct BatteryView: View {
    @ObservedObject var m: Model
    @State var range = 0   // 0: 24 saat, 1: 7 gün, 2: 30 gün
    let acc = Color(red: 0.49, green: 0.4, blue: 1)

    var samples: [BatterySample] { BatteryLog.all() }

    func color(_ v: Int) -> Color {
        v < 20 ? Color(red: 1, green: 0.35, blue: 0.35) : (v <= 35 ? Color(red: 1, green: 0.75, blue: 0.2) : Color(red: 0.3, green: 0.85, blue: 0.45))
    }

    func fmtDuration(_ h: Double) -> String {
        if h >= 48 { return String(format: "%.1f gün", h / 24) }
        let hh = Int(h), mm = Int((h - Double(hh)) * 60)
        return hh > 0 ? "\(hh) sa \(mm) dk" : "\(mm) dk"
    }

    func ago(_ d: Date) -> String {
        let f = RelativeDateTimeFormatter(); f.locale = Locale(identifier: "tr_TR"); f.unitsStyle = .full
        return f.localizedString(for: d, relativeTo: Date())
    }

    func stamp(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMM HH:mm"; return f.string(from: d)
    }

    var body: some View {
        let a = samples
        let last = a.last
        let level = last?.v ?? m.battery ?? 0
        let chg = BatteryLog.charging(a)
        let drain = BatteryLog.drainPerHour(a)
        let lastFull = BatteryLog.lastCharge(a)
        NavigationView {
            ScrollView {
                VStack(spacing: 18) {
                    // büyük halka
                    ZStack {
                        Circle().stroke(Color(white: 0.18), lineWidth: 18)
                        Circle().trim(from: 0, to: CGFloat(level) / 100)
                            .stroke(color(level), style: StrokeStyle(lineWidth: 18, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 4) {
                            Image(systemName: chg ? "battery.100.bolt" : (level > 75 ? "battery.100" : level > 50 ? "battery.75" : level > 25 ? "battery.50" : level > 10 ? "battery.25" : "battery.0"))
                                .font(.title).foregroundColor(color(level))
                            Text(last == nil && m.battery == nil ? "—" : "%\(level)").font(.system(size: 54, weight: .bold, design: .rounded))
                            Text(chg ? "Şarj oluyor" : "Kullanımda").font(.subheadline).foregroundColor(.gray)
                        }
                    }
                    .frame(width: 220, height: 220).padding(.top, 10)

                    // ayrıntılar
                    VStack(spacing: 0) {
                        row("clock", "Son okuma", last.map { "\(stamp($0.t)) (\(ago($0.t)))" } ?? "Henüz okunmadı")
                        row("hourglass", chg ? "Dolmasına kalan" : "Tahmini kalan süre", {
                            if chg {
                                if level >= 100 { return "Dolu" }
                                guard let r = BatteryLog.chargePerHour(a), r > 0 else { return "Hesaplanıyor… (birkaç dakika)" }
                                // son %10 genelde yavaşlar: o kısmı yarı hızla say
                                let fast = Double(max(0, 90 - level)) / r, slow = Double(min(100 - level, 10)) / (r / 2)
                                let h = fast + slow
                                let end = Date().addingTimeInterval(h * 3600)
                                let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "HH:mm"
                                return "yaklaşık " + fmtDuration(h) + " (" + f.string(from: end) + "'de dolu)"
                            }
                            guard let d = drain, d > 0 else { return "Biraz daha veri gerekiyor" }
                            return "yaklaşık " + fmtDuration(Double(level) / d)
                        }())
                        row("chart.line.downtrend.xyaxis", "Tüketim", drain.map { String(format: "saatte %%%.1f · günde %%%.0f", $0, $0 * 24) } ?? "Biraz daha veri gerekiyor")
                        row("bolt.fill", "Son şarj", lastFull.map { "%\($0.v) · \(stamp($0.t))" } ?? "Kayıt yok")
                        row("calendar", "Son şarjdan beri", lastFull.map { fmtDuration(Date().timeIntervalSince($0.t) / 3600) } ?? "—")
                        row("exclamationmark.triangle", "Durum", level < 20 ? "Pil düşük, şarj et" : (level <= 35 ? "Yakında şarj gerekebilir" : "İyi"))
                    }
                    .background(RoundedRectangle(cornerRadius: 18).fill(Color(white: 0.11)))

                    // grafik
                    VStack(alignment: .leading, spacing: 10) {
                        Picker("", selection: $range) {
                            Text("24 saat").tag(0); Text("7 gün").tag(1); Text("30 gün").tag(2)
                        }.pickerStyle(.segmented)
                        let span: Double = [1, 7, 30][range] * 86400
                        let pts = a.filter { Date().timeIntervalSince($0.t) <= span }
                        if pts.count < 2 {
                            Text("Grafik için en az iki okuma gerekiyor. Uygulama saate her bağlandığında ve 15 dakikada bir pil okunur.")
                                .font(.footnote).foregroundColor(.gray).frame(maxWidth: .infinity, minHeight: 160)
                        } else {
                            Chart(pts) { p in
                                AreaMark(x: .value("Zaman", p.t), y: .value("Pil", p.v))
                                    .foregroundStyle(LinearGradient(colors: [color(level).opacity(0.45), color(level).opacity(0.02)], startPoint: .top, endPoint: .bottom))
                                LineMark(x: .value("Zaman", p.t), y: .value("Pil", p.v)).foregroundStyle(color(level))
                            }
                            .chartYScale(domain: 0...100)
                            .frame(height: 200)
                        }
                    }
                    .padding(14).background(RoundedRectangle(cornerRadius: 18).fill(Color(white: 0.11)))

                    Button { m.readBattery() } label: {
                        Text(m.busy ? "Okunuyor…" : "Şimdi yenile").font(.headline).frame(maxWidth: .infinity).frame(height: 50)
                            .background(Capsule().fill(acc)).foregroundColor(.white)
                    }.disabled(m.busy)
                    Text("Okumalar telefonda saklanır (son 30 gün). Tahminler son şarjdan bu yana olan okumalardan hesaplanır.")
                        .font(.footnote).foregroundColor(.gray)
                }
                .padding(18)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Saat pili")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
        .onAppear { m.readBattery() }
        // şarj olurken ekran açıkken dakikada bir oku: dolum hızı ve kalan süre güncel kalsın
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { _ in
            if BatteryLog.charging(BatteryLog.all()) { m.readBattery() }
        }
    }

    func row(_ icon: String, _ t: String, _ v: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).frame(width: 24).foregroundColor(acc)
            Text(t).font(.subheadline)
            Spacer()
            Text(v).font(.subheadline).foregroundColor(.gray).multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
    }
}
