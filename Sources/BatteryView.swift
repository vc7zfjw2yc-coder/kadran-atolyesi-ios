import SwiftUI
import Charts

/// Saatin pil geçmişi: her okumada (bağlantı, gönderim, otomatik yenileme) kaydedilir. Design: Ali Kıyak
struct BatterySample: Codable, Identifiable {
    var t: Date
    var v: Int
    var id: Date { t }
}

/// Bir şarjdan sonraki şarja kadar olan kullanım (pil sağlığı tahmini için kalıcı saklanır)
struct BatteryCycle: Codable {
    var s: Date, e: Date, from: Int, to: Int
    /// günde yüzde kaç düştü
    var perDay: Double { Double(from - to) / max(e.timeIntervalSince(s) / 86400, 0.01) }
    /// bu hızla %100 kaç gün dayanır
    var fullDays: Double { 100 / max(perDay, 0.1) }
}

/// Pil sağlığı tahmini: saat pil sağlığını bildirmiyor; tam şarjın kaç gün dayandığının zamanla değişiminden çıkarılır
enum BatteryHealth {
    private static let key = "batteryCycles"
    static func all() -> [BatteryCycle] {
        guard let d = UserDefaults.standard.data(forKey: key), let a = try? JSONDecoder().decode([BatteryCycle].self, from: d) else { return [] }
        return a
    }
    /// Şarj dizileri: en az %10 artan, araları 3 saatten kısa okumalar (başlangıç ve bitiş dizinleri)
    static func charges(_ a: [BatterySample]) -> [(Int, Int)] {
        var runs: [(Int, Int)] = []
        var i = 1
        while i < a.count {
            if a[i].v > a[i - 1].v {
                var j = i
                while j + 1 < a.count && a[j + 1].v >= a[j].v && a[j + 1].t.timeIntervalSince(a[j].t) < 3 * 3600 { j += 1 }
                if a[j].v - a[i - 1].v >= 10 { runs.append((i - 1, j)) }
                i = j + 1
            } else { i += 1 }
        }
        return runs
    }
    /// 30 günlük okumalardaki tamamlanmış kullanımları kalıcı listeye ekler (eskiler silinmez)
    static func update() {
        let a = BatteryLog.all()
        let runs = charges(a)
        guard runs.count >= 2 else { return }
        var list = all()
        for k in 0..<(runs.count - 1) {
            let p = a[runs[k].1], q = a[runs[k + 1].0]
            guard p.v - q.v >= 15, q.t.timeIntervalSince(p.t) >= 6 * 3600 else { continue }
            if list.contains(where: { abs($0.s.timeIntervalSince(p.t)) < 1800 }) { continue }
            list.append(BatteryCycle(s: p.t, e: q.t, from: p.v, to: q.v))
        }
        list.sort { $0.s < $1.s }
        if list.count > 400 { list.removeFirst(list.count - 400) }
        if let d = try? JSONEncoder().encode(list) { UserDefaults.standard.set(d, forKey: key) }
    }
    /// Saate gidecek kısa özet
    static func summary() -> String? {
        let cyc = all()
        guard let last = cyc.last else { return nil }
        func days(_ d: Double) -> String { d >= 10 ? String(format: "%.0f", d) : String(format: "%.1f", d).replacingOccurrences(of: ".", with: ",") }
        var body = "Son şarj \(days(last.e.timeIntervalSince(last.s) / 86400)) gün kullanıldı, tam şarj ~\(days(last.fullDays)) gün."
        if cyc.count >= 6, let f = avgDays(cyc.prefix(3)), let l = avgDays(cyc.suffix(3)) {
            let ch = (l - f) / f * 100
            body += ch <= -10 ? String(format: " İlk kayıtlara göre %%%.0f kısa: pil zayıflıyor olabilir.", -ch) : " Pil iyi durumda."
        } else {
            body += " Karşılaştırma için \(6 - cyc.count) şarj daha gerekiyor."
        }
        return body
    }
    static func avgDays(_ c: ArraySlice<BatteryCycle>) -> Double? {
        c.isEmpty ? nil : c.map { $0.fullDays }.reduce(0, +) / Double(c.count)
    }
}

/// Hangi kadran ne zaman saate gönderildi: pil harcamasını kadranlara paylaştırmak için
struct FaceMark: Codable { var t: Date; var n: String }

enum FaceUse {
    private static let key = "faceMarks"
    static func all() -> [FaceMark] {
        guard let d = UserDefaults.standard.data(forKey: key), let a = try? JSONDecoder().decode([FaceMark].self, from: d) else { return [] }
        return a
    }
    static func mark(_ n: String) {
        var a = all()
        if a.last?.n == n { return }
        a.append(FaceMark(t: Date(), n: n))
        let cut = Date().addingTimeInterval(-60 * 86400)
        a.removeAll { $0.t < cut }
        if a.count > 500 { a.removeFirst(a.count - 500) }
        if let d = try? JSONEncoder().encode(a) { UserDefaults.standard.set(d, forKey: key) }
    }
    /// Her kadran için: kaç saat saatte durdu, pil yüzde kaç düştü, saatte yüzde kaç
    static func stats(_ s: [BatterySample]) -> [(name: String, hours: Double, drop: Int, perHour: Double)] {
        let marks = all()
        guard !marks.isEmpty, s.count > 1 else { return [] }
        var h: [String: Double] = [:], dr: [String: Int] = [:]
        for i in 1..<s.count {
            let a = s[i - 1], b = s[i]
            let dt = b.t.timeIntervalSince(a.t) / 3600
            // yalnız boşalma aralıkları (şarj ve uzun boşluklar sayılmaz)
            guard dt > 0, dt <= 2, b.v <= a.v else { continue }
            guard let m = marks.last(where: { $0.t <= a.t }) else { continue }
            h[m.n, default: 0] += dt; dr[m.n, default: 0] += a.v - b.v
        }
        return h.keys.filter { h[$0]! >= 1 }.map { (name: $0, hours: h[$0]!, drop: dr[$0] ?? 0, perHour: Double(dr[$0] ?? 0) / h[$0]!) }
            .sorted { $0.perHour > $1.perHour }
    }
}

/// Saat saat pil düşüşü (son 24 saat ve günün saatlerine göre ortalama)
enum HourDrain {
    /// boşalma aralıklarını saat dilimlerine paylaştırır: [saat başlangıcı: düşen yüzde]
    static func buckets(_ s: [BatterySample], since: Date) -> [Date: Double] {
        var out: [Date: Double] = [:]
        let cal = Calendar.current
        guard s.count > 1 else { return out }
        for i in 1..<s.count {
            let a = s[i - 1], b = s[i]
            let dt = b.t.timeIntervalSince(a.t)
            guard b.t > since, dt > 0, dt <= 2 * 3600, b.v <= a.v else { continue }
            let drop = Double(a.v - b.v)
            // aralığı saat sınırlarında böl, düşüşü süreyle orantılı dağıt
            var t = max(a.t, since)
            let total = b.t.timeIntervalSince(t)
            guard total > 0 else { continue }
            while t < b.t {
                let h = cal.dateInterval(of: .hour, for: t)!
                let e = min(h.end, b.t)
                out[h.start, default: 0] += drop * e.timeIntervalSince(t) / total
                t = e
            }
        }
        return out
    }
    /// günün her saati için ortalama düşüş (son 7 gün)
    static func byHourOfDay(_ s: [BatterySample]) -> [Int: Double] {
        let b = buckets(s, since: Date().addingTimeInterval(-7 * 86400))
        var sum: [Int: Double] = [:], n: [Int: Int] = [:]
        for (k, v) in b { let h = Calendar.current.component(.hour, from: k); sum[h, default: 0] += v; n[h, default: 0] += 1 }
        var out: [Int: Double] = [:]
        for (h, v) in sum { out[h] = v / Double(n[h]!) }
        return out
    }
}

/// Bildirim deneyi: kullanıcı bildirimleri açtığı/kapattığı anı işaretler; iki dönemin pil harcaması karşılaştırılır
struct NotifMark: Codable { var t: Date; var off: Bool }
enum NotifTest {
    private static let key = "notifMarks"
    static func all() -> [NotifMark] {
        guard let d = UserDefaults.standard.data(forKey: key), let a = try? JSONDecoder().decode([NotifMark].self, from: d) else { return [] }
        return a
    }
    static var offNow: Bool { all().last?.off ?? false }
    static func set(off: Bool) {
        var a = all()
        guard a.last?.off != off || a.isEmpty else { return }
        a.append(NotifMark(t: Date(), off: off))
        a = a.filter { $0.t > Date().addingTimeInterval(-60 * 86400) }
        if let d = try? JSONEncoder().encode(a) { UserDefaults.standard.set(d, forKey: key) }
    }
    static func clear() { UserDefaults.standard.removeObject(forKey: key) }
    /// (açıkken saat, düşüş) ve (kapalıyken saat, düşüş); işaretten önceki süre "açık" sayılmaz
    static func stats(_ s: [BatterySample]) -> (onH: Double, onDrop: Int, offH: Double, offDrop: Int)? {
        let marks = all()
        guard let first = marks.first, s.count > 1 else { return nil }
        var onH = 0.0, offH = 0.0, onD = 0, offD = 0
        for i in 1..<s.count {
            let a = s[i - 1], b = s[i]
            let dt = b.t.timeIntervalSince(a.t) / 3600
            guard a.t >= first.t, dt > 0, dt <= 2, b.v <= a.v else { continue }
            guard let m = marks.last(where: { $0.t <= a.t }) else { continue }
            if m.off { offH += dt; offD += a.v - b.v } else { onH += dt; onD += a.v - b.v }
        }
        return (onH, onD, offH, offD)
    }
}

enum BatteryLog {
    private static let key = "batteryLog"

    static func all() -> [BatterySample] {
        guard let d = UserDefaults.standard.data(forKey: key), let a = try? JSONDecoder().decode([BatterySample].self, from: d) else { return [] }
        return a
    }

    static func add(_ v: Int) {
        var a = all()
        // aynı değer 25 dakikadan kısa sürede tekrar geldiyse yazma (şarj takibi pili sık okur, geçmiş dolmasın)
        if let last = a.last, last.v == v, Date().timeIntervalSince(last.t) < 1500 { return }
        a.append(BatterySample(t: Date(), v: v))
        let cutoff = Date().addingTimeInterval(-30 * 86400)
        a = a.filter { $0.t > cutoff }
        if a.count > 3500 { a.removeFirst(a.count - 3500) }
        if let d = try? JSONEncoder().encode(a) { UserDefaults.standard.set(d, forKey: key) }
        BatteryHealth.update()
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
    @State var notifOff = NotifTest.offNow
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
                        Circle().stroke(Color.tone(0.18), lineWidth: 18)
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
                    .background(RoundedRectangle(cornerRadius: 18).fill(Color.tone(0.11)))

                    // pil sağlığı tahmini
                    healthCard(a, drain: drain)
                    faceCard(a)
                    LightUseCard()
                    hourCard(a)
                    notifCard(a)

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
                    .padding(14).background(RoundedRectangle(cornerRadius: 18).fill(Color.tone(0.11)))

                    Button { m.readBattery() } label: {
                        Text(m.busy ? "Okunuyor…" : "Şimdi yenile").font(.headline).frame(maxWidth: .infinity).frame(height: 50)
                            .background(Capsule().fill(acc)).foregroundColor(.white)
                    }.disabled(m.busy)
                    Text("Okumalar telefonda saklanır (son 30 gün). Tahminler son şarjdan bu yana olan okumalardan hesaplanır.")
                        .font(.footnote).foregroundColor(.gray)
                }
                .padding(18)
            }
            .background(Color.uiPage.ignoresSafeArea())
            .navigationTitle("Saat pili")
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear { BatteryHealth.update(); m.readBattery() }
        // şarj olurken ekran açıkken dakikada bir oku: dolum hızı ve kalan süre güncel kalsın
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { _ in
            if BatteryLog.charging(BatteryLog.all()) { m.readBattery() }
        }
    }

    func days(_ d: Double) -> String { d >= 10 ? String(format: "%.0f gün", d) : String(format: "%.1f gün", d).replacingOccurrences(of: ".", with: ",") }

    @ViewBuilder func healthCard(_ a: [BatterySample], drain: Double?) -> some View {
        let cyc = BatteryHealth.all()
        let now: Double? = BatteryHealth.avgDays(cyc.suffix(3)) ?? drain.flatMap { $0 > 0 ? 100 / ($0 * 24) : nil }
        let month = BatteryHealth.charges(a.filter { Date().timeIntervalSince($0.t) <= 30 * 86400 }).count
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Image(systemName: "heart.text.square").foregroundColor(acc)
                Text("Pil sağlığı tahmini").font(.headline)
                Spacer()
            }.padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 4)
            row("battery.100", "Tam şarj şu an", now.map { "yaklaşık " + days($0) } ?? "Biraz daha veri gerekiyor")
            row("bolt.circle", "Son 30 günde şarj", "\(month) kez")
            row("arrow.left.arrow.right", "İlk kayıtlara göre", {
                guard cyc.count >= 6, let f = BatteryHealth.avgDays(cyc.prefix(3)), let l = BatteryHealth.avgDays(cyc.suffix(3)) else {
                    return "Karşılaştırma için en az 6 şarj gerekiyor (şu an \(cyc.count))"
                }
                let ch = (l - f) / f * 100
                if ch <= -10 { return String(format: "Tam şarj %%%.0f daha kısa sürüyor: pil zayıflıyor olabilir", -ch) }
                if ch >= 10 { return String(format: "Tam şarj %%%.0f daha uzun sürüyor", ch) }
                return "Belirgin değişim yok: pil iyi durumda"
            }())
            if let first = cyc.first {
                row("calendar.badge.clock", "Karşılaştırma başlangıcı", stamp(first.s))
            }
            if let s = BatteryHealth.summary() {
                Button { m.sendNotice("Saat pili", s) } label: {
                    Label("Saate gönder", systemImage: "applewatch").font(.subheadline.bold()).frame(maxWidth: .infinity).frame(height: 40)
                        .background(Capsule().fill(acc.opacity(0.25))).foregroundColor(.uiInk)
                }.padding(.horizontal, 14).padding(.top, 8).disabled(m.busy)
            }
            Text("Saat pil sağlığını bildirmiyor; bu, kayıtlı şarjların kaç gün dayandığından yapılan bir tahmindir. Kullanım (bildirim, ekran, nabız ölçümü) arttıkça da süre kısalır. Şarj kayıtları silinmeden saklanır, zamanla daha doğru olur. Saat her şarja takıldığında önceki şarjın özeti saate mesaj olarak da gelir.")
                .font(.caption).foregroundColor(.gray).padding(14)
        }
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.tone(0.11)))
    }

    @ViewBuilder func faceCard(_ a: [BatterySample]) -> some View {
        let st = FaceUse.stats(a)
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Image(systemName: "applewatch.watchface").foregroundColor(acc)
                Text("Kadranlara göre pil").font(.headline)
                Spacer()
            }.padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 4)
            if st.isEmpty {
                Text("Henüz yeterli kayıt yok. Bir kadran en az 1 saat saatte durunca burada görünür.")
                    .font(.footnote).foregroundColor(.gray).padding(14)
            } else {
                ForEach(st, id: \.name) { r in
                    let pd = String(format: "%.1f", r.perHour).replacingOccurrences(of: ".", with: ",")
                    let full = r.perHour > 0 ? 100 / (r.perHour * 24) : 0
                    row("circle.grid.2x2", r.name, "%\(pd)/saat · \(Int(r.hours.rounded())) saat" + (full > 0 ? " · tam şarj ~" + days(full) : ""))
                }
            }
            Text("Saatte hangi kadran durduysa o sürede düşen pil ona yazılır. Saatin kendi kadranlarına geçtiğinde uygulama bunu bilemez; o süre son gönderilen kadrana sayılır. Hareketli ve fotoğraflı kadranlar genelde daha çok harcar, ama kullanım (bildirim, ekran açma) da etkiler: ne kadar uzun kullanılırsa sonuç o kadar doğru.")
                .font(.caption).foregroundColor(.gray).padding(14)
        }
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.tone(0.11)))
    }

    @ViewBuilder func hourCard(_ a: [BatterySample]) -> some View {
        let cal = Calendar.current
        let start = cal.dateInterval(of: .hour, for: Date().addingTimeInterval(-23 * 3600))!.start
        let b = HourDrain.buckets(a, since: start)
        let hours = (0..<24).map { start.addingTimeInterval(Double($0) * 3600) }
        let mx = b.values.max() ?? 0
        let byH = HourDrain.byHourOfDay(a)
        let top = byH.sorted { $0.value > $1.value }.prefix(3).filter { $0.value > 0 }
        let f: DateFormatter = { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f }()
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Image(systemName: "chart.bar.xaxis").foregroundColor(acc)
                Text("Saat saat pil harcaması").font(.headline)
                Spacer()
            }.padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 8)
            if b.isEmpty {
                Text("Henüz yeterli kayıt yok. Pil 15 dakikada bir okunur; birkaç saat sonra burada çubuklar görünür.")
                    .font(.footnote).foregroundColor(.gray).padding(14)
            } else {
                Chart(hours, id: \.self) { h in
                    let v = b[h] ?? 0
                    BarMark(x: .value("Saat", h, unit: .hour), y: .value("Düşüş", v))
                        .foregroundStyle(v >= mx * 0.75 && v >= 2 ? Color(red: 1, green: 0.45, blue: 0.4) : acc)
                }
                .chartXAxis { AxisMarks(values: .stride(by: .hour, count: 6)) { _ in
                    AxisValueLabel(format: .dateTime.hour())
                    AxisGridLine()
                } }
                .chartYAxis { AxisMarks { v in
                    AxisValueLabel { if let d = v.as(Double.self) { Text("%\(Int(d))") } }
                    AxisGridLine()
                } }
                .frame(height: 150).padding(.horizontal, 14)
                if let peak = b.max(by: { $0.value < $1.value }), peak.value > 0 {
                    row("flame", "Son 24 saatte en çok", "\(f.string(from: peak.key))–\(f.string(from: peak.key.addingTimeInterval(3600))) · %" + String(format: "%.1f", peak.value).replacingOccurrences(of: ".", with: ","))
                }
                if !top.isEmpty {
                    row("clock.arrow.circlepath", "7 günde çok harcayan saatler", top.map { String(format: "%02d:00", $0.key) }.joined(separator: ", "))
                }
                DrainWhy(samples: a, buckets: b, peak: mx)
            }
            Text("Her çubuk o saatte düşen pil yüzdesidir; turuncular en çok harcanan saatler. Mesajların yoğun geldiği, ekrana sık baktığın ya da antrenman yaptığın saatlerde çubuklar uzar. iPhone, bildirimlerin sayısını uygulamalara göstermediği için bildirimler ayrıca sayılamaz.")
                .font(.caption).foregroundColor(.gray).padding(14)
        }
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.tone(0.11)))
    }

    @ViewBuilder func notifCard(_ a: [BatterySample]) -> some View {
        let st = NotifTest.stats(a)
        let off = notifOff
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Image(systemName: "bell.badge").foregroundColor(acc)
                Text("Bildirim deneyi").font(.headline)
                Spacer()
            }.padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 8)
            Text("Saatte bildirimler şu an:").font(.subheadline).padding(.horizontal, 14)
            Picker("", selection: Binding(get: { off ? 1 : 0 }, set: { NotifTest.set(off: $0 == 1); notifOff = $0 == 1 })) {
                Text("Açık").tag(0); Text("Kapalı").tag(1)
            }.pickerStyle(.segmented).padding(.horizontal, 14).padding(.vertical, 8)
            if let st = st {
                let on = st.onH >= 3 ? Double(st.onDrop) / st.onH : nil
                let of = st.offH >= 3 ? Double(st.offDrop) / st.offH : nil
                let pct: (Double) -> String = { String(format: "%.1f", $0).replacingOccurrences(of: ".", with: ",") }
                row("bell", "Bildirimler açıkken", on.map { "%\(pct($0))/saat · \(Int(st.onH.rounded())) saat" } ?? "En az 3 saat gerekiyor (\(Int(st.onH.rounded())) saat)")
                row("bell.slash", "Bildirimler kapalıyken", of.map { "%\(pct($0))/saat · \(Int(st.offH.rounded())) saat" } ?? "En az 3 saat gerekiyor (\(Int(st.offH.rounded())) saat)")
                if let on = on, let of = of {
                    let diff = on - of
                    row("equal.circle", "Bildirimlerin payı", diff > 0.05
                        ? "saatte %\(pct(diff)) · günde ~%\(Int((diff * 24).rounded()))" + (on > 0 ? " (harcamanın %\(Int((diff / on * 100).rounded()))'i)" : "")
                        : "Belirgin fark yok")
                }
                Button { NotifTest.clear(); notifOff = false } label: {
                    Text("Deneyi sıfırla").font(.footnote).foregroundColor(.gray)
                }.padding(.horizontal, 14).padding(.top, 6)
            }
            Text("Kieslect uygulamasından saatin bildirimlerini kapattığında burayı da Kapalı yap, açınca Açık yap. Uygulama iki dönemde saatte ne kadar pil düştüğünü karşılaştırır; aradaki fark kabaca bildirimlerin payıdır. En doğru sonuç için her iki durumu da benzer bir günde (ör. birer tam gün) dene; antrenman ve uzun ekran kullanımı sonucu etkiler.")
                .font(.caption).foregroundColor(.gray).padding(14)
        }
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.tone(0.11)))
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
