import SwiftUI
import Charts
import UserNotifications
import AppIntents
import PhotosUI

// MARK: - Sağlık kayıtları (saatten okunan adım ve uyku verileri). Design: Ali Kıyak

struct StepRec: Codable, Identifiable { var t: Date; var steps: Int; var id: Date { t } }
struct SleepRec: Codable, Identifiable { var t: Date; var stage: Int; var id: Date { t } }

enum HealthLog {
    static func load<T: Decodable>(_ k: String) -> [T] {
        guard let d = UserDefaults.standard.data(forKey: k), let v = try? JSONDecoder().decode([T].self, from: d) else { return [] }
        return v
    }
    static func save<T: Encodable>(_ k: String, _ v: [T]) { if let d = try? JSONEncoder().encode(v) { UserDefaults.standard.set(d, forKey: k) } }

    static var steps: [StepRec] { load("hSteps") }
    static var sleep: [SleepRec] { load("hSleep") }

    static func le32(_ b: [UInt8], _ i: Int) -> Int { i + 3 < b.count ? Int(b[i]) | Int(b[i + 1]) << 8 | Int(b[i + 2]) << 16 | Int(b[i + 3]) << 24 : 0 }

    /// 0x54: [sıra 2][zaman 4][adım 4]…  0x56: [sıra 2][zaman 4][evre 1]…
    static func merge(_ rawSteps: [[UInt8]], _ rawSleep: [[UInt8]]) {
        let cut = Date().addingTimeInterval(-60 * 86400)
        var st = Dictionary(steps.map { ($0.t, $0) }, uniquingKeysWith: { a, _ in a })
        for r in rawSteps where r.count >= 10 {
            let t = Date(timeIntervalSince1970: TimeInterval(le32(r, 2)))
            st[t] = StepRec(t: t, steps: le32(r, 6))
        }
        save("hSteps", st.values.filter { $0.t > cut }.sorted { $0.t < $1.t })
        var sl = Dictionary(sleep.map { ($0.t, $0) }, uniquingKeysWith: { a, _ in a })
        for r in rawSleep where r.count >= 7 {
            let t = Date(timeIntervalSince1970: TimeInterval(le32(r, 2)))
            sl[t] = SleepRec(t: t, stage: Int(r[6]))
        }
        save("hSleep", sl.values.filter { $0.t > cut }.sorted { $0.t < $1.t })
        UserDefaults.standard.set(Date(), forKey: "hAt")
    }

    static func stageName(_ s: Int) -> String {
        switch s { case 0: return "Derin"; case 1: return "Hafif"; case 2: return "Uyanık"; case 5: return "REM"; default: return "Evre \(s)" }
    }
    static func stageColor(_ s: Int) -> Color {
        switch s { case 0: return Color(red: 0.3, green: 0.3, blue: 0.85); case 1: return Color(red: 0.4, green: 0.6, blue: 1); case 2: return Color(red: 1, green: 0.6, blue: 0.3); case 5: return Color(red: 0.6, green: 0.4, blue: 1); default: return .gray }
    }

    /// Son gecenin uyku evreleri (dün 18:00 – bugün 14:00)
    static func lastNight() -> [(start: Date, end: Date, stage: Int)] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let from = today.addingTimeInterval(-6 * 3600), to = today.addingTimeInterval(14 * 3600)
        let r = sleep.filter { $0.t >= from && $0.t <= to }
        var out: [(Date, Date, Int)] = []
        // saatle karşılaştırıldı: 0 derin, 1 hafif, 2 uyanık, 5 REM; başka bir kod uykunun bittiği an (uyanma zamanı)
        for (i, s) in r.enumerated() where [0, 1, 2, 5].contains(s.stage) {
            let e = i + 1 < r.count ? r[i + 1].t : s.t.addingTimeInterval(600)
            out.append((s.t, e, s.stage))
        }
        return out.map { (start: $0.0, end: $0.1, stage: $0.2) }
    }
}

struct HealthView: View {
    @ObservedObject var m: Model
    @State var range = 0
    @State var goal: Int = UserDefaults.standard.object(forKey: "stepGoal") as? Int ?? 8000
    @State var editGoal = false
    let acc = Color(red: 0.49, green: 0.4, blue: 1)
    let coral = Color(red: 1, green: 0.42, blue: 0.38), amber = Color(red: 1, green: 0.66, blue: 0.25)
    let teal = Color(red: 0.25, green: 0.85, blue: 0.8), violet = Color(red: 0.58, green: 0.48, blue: 1)

    func dayTotal(_ d: Date) -> Int {
        let cal = Calendar.current
        return HealthLog.steps.filter { cal.isDate($0.t, inSameDayAs: d) }.reduce(0) { $0 + $1.steps }
    }
    func dur(_ s: TimeInterval) -> String { let m = Int(s / 60); return "\(m / 60) sa \(m % 60) dk" }
    func hm(_ d: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "HH:mm"; return f.string(from: d) }
    func fmt(_ n: Int) -> String { let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = Locale(identifier: "tr_TR"); return f.string(from: NSNumber(value: n)) ?? "\(n)" }
    func card<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 12, content: v).padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 24).fill(Color(white: 0.1)))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.06)))
    }
    func stat(_ icon: String, _ color: Color, _ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundColor(color)
                .frame(width: 30, height: 30).background(Circle().fill(color.opacity(0.18)))
            Text(value).font(.system(size: 20, weight: .bold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.caption).foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var body: some View {
        let cal = Calendar.current
        let today = dayTotal(Date())
        let pct = min(1.0, Double(today) / Double(max(1, goal)))
        let km = Double(today) * 0.72 / 1000, kcal = Int(Double(today) * 0.04)
        let activeMin = HealthLog.steps.filter { cal.isDateInToday($0.t) && $0.steps > 60 }.count * 30
        let night = HealthLog.lastNight()
        let asleep = night.filter { $0.stage != 2 }.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }
        let week: [(Date, Int)] = (0..<7).reversed().map { i in
            let d = cal.date(byAdding: .day, value: -i, to: cal.startOfDay(for: Date()))!
            return (d, dayTotal(d))
        }
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // ÜST: halka + özet
                    card {
                        HStack(spacing: 18) {
                            ZStack {
                                Circle().stroke(coral.opacity(0.18), lineWidth: 16)
                                Circle().trim(from: 0, to: pct)
                                    .stroke(AngularGradient(colors: [coral, amber, coral], center: .center), style: StrokeStyle(lineWidth: 16, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                VStack(spacing: 0) {
                                    Image(systemName: "figure.walk").font(.system(size: 18, weight: .bold)).foregroundColor(coral)
                                    Text(fmt(today)).font(.system(size: 28, weight: .heavy, design: .rounded)).minimumScaleFactor(0.6).lineLimit(1)
                                    Text("adım").font(.caption).foregroundColor(.gray)
                                }
                                .padding(16)
                            }
                            .frame(width: 140, height: 140)
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Bugün").font(.title3.weight(.bold))
                                Text("Hedef \(fmt(goal)) · %\(Int(pct * 100))").font(.subheadline).foregroundColor(.gray)
                                Button { editGoal = true } label: {
                                    Label("Hedefi değiştir", systemImage: "target").font(.footnote.weight(.semibold))
                                        .padding(.horizontal, 12).padding(.vertical, 7)
                                        .background(Capsule().fill(coral.opacity(0.18))).foregroundColor(coral)
                                }
                                if pct >= 1 { Label("Hedef tamam!", systemImage: "checkmark.seal.fill").font(.footnote.weight(.bold)).foregroundColor(.green) }
                            }
                        }
                        HStack(spacing: 10) {
                            stat("location.fill", teal, String(format: "%.1f km", km), "Mesafe")
                            stat("flame.fill", amber, "\(kcal) kcal", "Kalori")
                            stat("timer", violet, "\(activeMin) dk", "Hareketli")
                        }
                        Text("Mesafe ve kalori adım sayısından tahmindir.").font(.caption2).foregroundColor(.gray)
                    }

                    // GRAFİK
                    card {
                        HStack {
                            Label("Adım geçmişi", systemImage: "chart.bar.fill").font(.headline).foregroundColor(coral)
                            Spacer()
                        }
                        Picker("", selection: $range) { Text("Bugün").tag(0); Text("7 gün").tag(1); Text("30 gün").tag(2) }.pickerStyle(.segmented)
                        if range == 0 {
                            let start = cal.startOfDay(for: Date())
                            let nowH = cal.component(.hour, from: Date())
                            let hours: [(Int, Int)] = (0..<24).map { h in
                                let a = start.addingTimeInterval(Double(h) * 3600), b = a.addingTimeInterval(3600)
                                return (h, HealthLog.steps.filter { $0.t >= a && $0.t < b }.reduce(0) { $0 + $1.steps })
                            }
                            Chart(hours, id: \.0) { e in
                                BarMark(x: .value("Saat", e.0), y: .value("Adım", e.1), width: 8)
                                    .foregroundStyle(LinearGradient(colors: [amber, coral], startPoint: .top, endPoint: .bottom))
                                    .cornerRadius(4)
                                    .opacity(e.0 == nowH ? 1 : 0.85)
                            }
                            .chartXScale(domain: 0...23)
                            .chartXAxis { AxisMarks(values: [0, 6, 12, 18, 23]) { v in AxisValueLabel { if let h = v.as(Int.self) { Text(h == 23 ? "24" : "\(h):00") } } } }
                            .chartYAxis { AxisMarks(position: .trailing) { _ in AxisGridLine().foregroundStyle(Color.white.opacity(0.08)); AxisValueLabel() } }
                            .frame(height: 180)
                            if let best = hours.max(by: { $0.1 < $1.1 }), best.1 > 0 {
                                Text("En hareketli saat: \(best.0):00–\(best.0 + 1):00 · \(fmt(best.1)) adım").font(.footnote).foregroundColor(.gray)
                            }
                        } else {
                            let n = range == 1 ? 7 : 30
                            let days: [(Date, Int)] = (0..<n).reversed().map { i in
                                let d = cal.date(byAdding: .day, value: -i, to: cal.startOfDay(for: Date()))!
                                return (d, dayTotal(d))
                            }
                            Chart {
                                ForEach(days, id: \.0) { e in
                                    BarMark(x: .value("Gün", e.0, unit: .day), y: .value("Adım", e.1))
                                        .foregroundStyle(e.1 >= goal ? AnyShapeStyle(LinearGradient(colors: [.green, teal], startPoint: .top, endPoint: .bottom))
                                                                     : AnyShapeStyle(LinearGradient(colors: [amber, coral], startPoint: .top, endPoint: .bottom)))
                                        .cornerRadius(5)
                                }
                                RuleMark(y: .value("Hedef", goal)).foregroundStyle(Color.white.opacity(0.5)).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                    .annotation(position: .top, alignment: .leading) { Text("Hedef").font(.caption2).foregroundColor(.gray) }
                            }
                            .chartXAxis {
                                AxisMarks(values: .stride(by: .day, count: n == 7 ? 1 : 7)) { _ in
                                    AxisValueLabel(format: n == 7 ? .dateTime.weekday(.abbreviated) : .dateTime.day().month(.abbreviated))
                                }
                            }
                            .chartYAxis { AxisMarks(position: .trailing) { _ in AxisGridLine().foregroundStyle(Color.white.opacity(0.08)); AxisValueLabel() } }
                            .environment(\.locale, Locale(identifier: "tr_TR"))
                            .frame(height: 190)
                            let avg = days.map { $0.1 }.reduce(0, +) / max(1, days.count)
                            let hit = days.filter { $0.1 >= goal }.count
                            HStack(spacing: 10) {
                                stat("sum", coral, fmt(days.map { $0.1 }.reduce(0, +)), "Toplam")
                                stat("divide", amber, fmt(avg), "Ortalama")
                                stat("checkmark.circle.fill", .green, "\(hit)/\(n)", "Hedef günü")
                            }
                        }
                    }

                    // UYKU
                    card {
                        Label("Uyku", systemImage: "moon.stars.fill").font(.headline).foregroundColor(violet)
                        if night.isEmpty {
                            HStack(spacing: 14) {
                                Image(systemName: "bed.double.fill").font(.system(size: 30)).foregroundColor(violet.opacity(0.7))
                                Text("Son gece kayıt yok. Saati takıp uyursan sabah burada görünür.").font(.subheadline).foregroundColor(.gray)
                            }
                        } else {
                            HStack(alignment: .firstTextBaseline) {
                                Text(dur(asleep)).font(.system(size: 34, weight: .heavy, design: .rounded))
                                Spacer()
                                Text("\(hm(night.first!.start)) – \(hm(night.last!.end))").font(.subheadline).foregroundColor(.gray)
                            }
                            // evre çubuğu
                            GeometryReader { g in
                                let total = max(1, night.last!.end.timeIntervalSince(night.first!.start))
                                HStack(spacing: 1) {
                                    ForEach(Array(night.enumerated()), id: \.offset) { e in
                                        Rectangle().fill(HealthLog.stageColor(e.element.stage))
                                            .frame(width: max(1, g.size.width * e.element.end.timeIntervalSince(e.element.start) / total))
                                    }
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            .frame(height: 26)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                ForEach([2, 1, 5, 0], id: \.self) { st in
                                    let t = night.filter { $0.stage == st }.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }
                                    HStack(spacing: 8) {
                                        RoundedRectangle(cornerRadius: 3).fill(HealthLog.stageColor(st)).frame(width: 6, height: 30)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(HealthLog.stageName(st)).font(.caption).foregroundColor(.gray)
                                            Text(dur(t)).font(.subheadline.weight(.semibold))
                                        }
                                        Spacer()
                                    }
                                }
                            }
                            Text("Evre adları tahminidir.").font(.caption2).foregroundColor(.gray)
                        }
                    }

                    // HAFTA ÖZETİ: 7 küçük çubuk
                    card {
                        Label("Bu hafta", systemImage: "calendar").font(.headline).foregroundColor(acc)
                        HStack(alignment: .bottom, spacing: 8) {
                            let mx = max(goal, week.map { $0.1 }.max() ?? 1)
                            ForEach(week, id: \.0) { e in
                                VStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(e.1 >= goal ? AnyShapeStyle(Color.green) : AnyShapeStyle(LinearGradient(colors: [violet, acc], startPoint: .top, endPoint: .bottom)))
                                        .frame(height: max(4, 80 * CGFloat(e.1) / CGFloat(mx)))
                                    Text({ let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "EEEEE"; return f.string(from: e.0) }())
                                        .font(.caption2.weight(cal.isDateInToday(e.0) ? .bold : .regular))
                                        .foregroundColor(cal.isDateInToday(e.0) ? .white : .gray)
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                        .frame(height: 104)
                        Text(Smart.weeklyText()).font(.footnote).foregroundColor(.gray)
                    }

                    Button { m.readHealth() } label: {
                        Label(m.busy ? "Alınıyor…" : "Saatten verileri al", systemImage: "arrow.triangle.2.circlepath")
                            .font(.headline).frame(maxWidth: .infinity).frame(height: 52)
                            .background(Capsule().fill(LinearGradient(colors: [acc, violet], startPoint: .leading, endPoint: .trailing))).foregroundColor(.white)
                    }.disabled(m.busy)
                    if let at = UserDefaults.standard.object(forKey: "hAt") as? Date {
                        Text("Son alım: " + { let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM HH:mm"; return f.string(from: at) }())
                            .font(.footnote).foregroundColor(.gray).frame(maxWidth: .infinity)
                    }
                }
                .padding(16)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Sağlık").navigationBarTitleDisplayMode(.inline)
            .alert("Günlük adım hedefi", isPresented: $editGoal) {
                Button("6.000") { setGoal(6000) }; Button("8.000") { setGoal(8000) }
                Button("10.000") { setGoal(10000) }; Button("12.000") { setGoal(12000) }
                Button("Vazgeç", role: .cancel) {}
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { m.readHealth() }
    }
    func setGoal(_ g: Int) { goal = g; UserDefaults.standard.set(g, forKey: "stepGoal") }
}

// MARK: - Akıllı uyarılar, otomatik kadran, günün fotoğrafı

enum Smart {
    static var ud: UserDefaults { .standard }
    // ayarlar
    static var morningOn: Bool { get { ud.bool(forKey: "sMorning") } set { ud.set(newValue, forKey: "sMorning") } }
    static var morningMin: Int { get { ud.object(forKey: "sMorningMin") as? Int ?? 7 * 60 + 30 } set { ud.set(newValue, forKey: "sMorningMin") } }
    static var rainOn: Bool { get { ud.bool(forKey: "sRain") } set { ud.set(newValue, forKey: "sRain") } }
    static var phoneBatOn: Bool { get { ud.bool(forKey: "sPhoneBat") } set { ud.set(newValue, forKey: "sPhoneBat") } }
    static var phoneBatLevel: Int { get { ud.object(forKey: "sPhoneBatLv") as? Int ?? 20 } set { ud.set(newValue, forKey: "sPhoneBatLv") } }
    static var lostOn: Bool { get { ud.bool(forKey: "sLost") } set { ud.set(newValue, forKey: "sLost") } }
    static var autoFaceOn: Bool { get { ud.bool(forKey: "sAutoFace") } set { ud.set(newValue, forKey: "sAutoFace") } }
    static var dayFace: Int { get { ud.object(forKey: "sDayFace") as? Int ?? 117 } set { ud.set(newValue, forKey: "sDayFace") } }
    static var nightFace: Int { get { ud.object(forKey: "sNightFace") as? Int ?? 117 } set { ud.set(newValue, forKey: "sNightFace") } }
    static var dayStart: Int { get { ud.object(forKey: "sDayStart") as? Int ?? 7 } set { ud.set(newValue, forKey: "sDayStart") } }
    static var nightStart: Int { get { ud.object(forKey: "sNightStart") as? Int ?? 19 } set { ud.set(newValue, forKey: "sNightStart") } }
    static var rotateOn: Bool { get { ud.bool(forKey: "sRotate") } set { ud.set(newValue, forKey: "sRotate") } }

    static func ask() { UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in } }

    static func notify(_ id: String, _ title: String, _ body: String, at: Date?) {
        let c = UNUserNotificationCenter.current()
        c.removePendingNotificationRequests(withIdentifiers: [id])
        let n = UNMutableNotificationContent(); n.title = title; n.body = body; n.sound = .default
        let trig: UNNotificationTrigger
        if let at = at {
            trig = UNCalendarNotificationTrigger(dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: at), repeats: false)
        } else { trig = UNTimeIntervalNotificationTrigger(timeInterval: 60, repeats: false) }
        c.add(UNNotificationRequest(identifier: id, content: n, trigger: trig))
    }

    /// Sabah özeti metni (son alınan hava durumundan)
    static func morningText() -> String {
        let city = ud.string(forKey: "xCity") ?? ""
        let code = ud.integer(forKey: "cCode")
        let cond = Weather.names[Weather.iconFor(code, true)]
        var t = "\(city.isEmpty ? "" : city + ": ")\(cond), \(ud.integer(forKey: "dLo"))° / \(ud.integer(forKey: "dHi"))°"
        let pop = ud.integer(forKey: "xPop")
        if pop >= 50 { t += ". Yağış olasılığı %\(pop), şemsiyeni al." } else if pop > 0 { t += ". Yağış olasılığı %\(pop)." }
        return t
    }

    /// Hava her yenilendiğinde: sabah özetini ve yağmur uyarısını yeniden kur
    static func reschedule() {
        let c = UNUserNotificationCenter.current()
        if morningOn {
            let cal = Calendar.current
            var next = cal.date(bySettingHour: morningMin / 60, minute: morningMin % 60, second: 0, of: Date())!
            if next <= Date() { next = cal.date(byAdding: .day, value: 1, to: next)! }
            notify("sabah", "Günaydın", morningText(), at: next)
        } else { c.removePendingNotificationRequests(withIdentifiers: ["sabah"]) }
        if rainOn, let codes = ud.array(forKey: "hCodes") as? [Int] {
            let start = ud.integer(forKey: "hStart")
            let cal = Calendar.current
            var base = cal.date(bySettingHour: start, minute: 0, second: 0, of: Date())!
            if base > Date().addingTimeInterval(3600) { base = cal.date(byAdding: .day, value: -1, to: base)! }
            for (i, w) in codes.enumerated() where (51...67).contains(w) || (80...82).contains(w) || (95...99).contains(w) || (71...77).contains(w) || w == 85 || w == 86 {
                let when = base.addingTimeInterval(Double(i) * 3600)
                guard when > Date() else { continue }
                if ud.double(forKey: "sRainFor") == when.timeIntervalSince1970 { break }   // bu yağmur için zaten kuruldu
                let snow = (71...77).contains(w) || w == 85 || w == 86
                let f = DateFormatter(); f.dateFormat = "HH:mm"
                let fire = max(Date().addingTimeInterval(60), when.addingTimeInterval(-30 * 60))
                notify("yagmur", snow ? "Kar bekleniyor" : "Yağmur bekleniyor", "Saat \(f.string(from: when)) civarı \(snow ? "kar" : "yağmur") başlayabilir\(snow ? "." : ", şemsiyeni al.")", at: fire)
                ud.set(when.timeIntervalSince1970, forKey: "sRainFor")
                break
            }
        } else if !rainOn { c.removePendingNotificationRequests(withIdentifiers: ["yagmur"]) }
    }
}

extension Model {
    static let shared = Model()

    func readHealth(tries: Int = 4) {
        guard let id = deviceId else { return }
        // başka bir iş (pil okuma, hava gönderme) sürüyorsa bekleyip yeniden dene
        if busy {
            if tries > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 4) { self.readHealth(tries: tries - 1) } }
            return
        }
        busy = true; statusColor = Color(white: 0.6); status = "Sağlık verileri alınıyor…"
        up.upload(id: id, file: nil, faceId: 0, health: true) { ok, m in
            self.busy = false
            self.status = m
            self.statusColor = ok ? Color(red: 0.49, green: 0.88, blue: 0.65) : Color(red: 1, green: 0.54, blue: 0.5)
            self.objectWillChange.send()
        }
    }

    func sendProfile(male: Bool, age: Int, height: Int, weightKg: Double) {
        guard let id = deviceId else { status = "Önce saati seç."; return }
        let w = Int((weightKg * 10).rounded())
        busy = true; statusColor = Color(white: 0.6); status = "Profil gönderiliyor…"
        up.upload(id: id, file: nil, faceId: 0, profile: [male ? 0 : 1, UInt8(max(5, min(120, age))), UInt8(max(80, min(250, height))), UInt8(w & 0xff), UInt8(w >> 8)]) { ok, m in
            self.busy = false; self.status = m
            self.statusColor = ok ? Color(red: 0.49, green: 0.88, blue: 0.65) : Color(red: 1, green: 0.54, blue: 0.5)
        }
    }

    /// Uyandığı her an (açılış, bağlantı, zamanlayıcı): kadran planı, günün fotoğrafı, telefon pili
    func smartTick() {
        // telefon pili
        if Smart.phoneBatOn {
            UIDevice.current.isBatteryMonitoringEnabled = true
            let lv = Int((UIDevice.current.batteryLevel * 100).rounded())
            let st = UIDevice.current.batteryState
            let ud = UserDefaults.standard
            if st == .charging || st == .full { ud.set(false, forKey: "sPhoneBatSent") }
            else if lv >= 0 && lv <= Smart.phoneBatLevel && !ud.bool(forKey: "sPhoneBatSent") && !busy {
                ud.set(true, forKey: "sPhoneBatSent")
                sendNotice("Telefon", "Telefonun şarjı %\(lv). Şarja takmayı unutma.", quiet: true)
                return
            }
        }
        guard !busy, deviceId != nil else { return }
        // günün fotoğrafı
        if Smart.rotateOn {
            let n = Model.rotationCount()
            let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
            if n > 0 && UserDefaults.standard.integer(forKey: "sRotDay") != day {
                UserDefaults.standard.set(day, forKey: "sRotDay")
                if let img = UIImage(contentsOfFile: Model.rotationURL(day % n).path) {
                    photo = img
                    if d.style == Renderer.stylePhoto || Gallery.name(d.template) == "Fotoğraflı hava" { send(); return }
                }
            }
        }
        // gündüz / gece kadranı
        if Smart.autoFaceOn {
            let h = Calendar.current.component(.hour, from: Date())
            let dayTime = Smart.dayStart <= Smart.nightStart ? (h >= Smart.dayStart && h < Smart.nightStart) : !(h >= Smart.nightStart && h < Smart.dayStart)
            let want = dayTime ? Smart.dayFace : Smart.nightFace
            if d.template != want { d.template = want; send() }
        }
    }

    static func rotationURL(_ i: Int) -> URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("gunun-\(i).jpg") }
    static func rotationCount() -> Int { UserDefaults.standard.integer(forKey: "sRotCount") }
}

// MARK: - Ayar sayfaları

struct SmartView: View {
    @ObservedObject var m: Model
    @State var morningOn = Smart.morningOn
    @State var morningTime = Calendar.current.date(bySettingHour: Smart.morningMin / 60, minute: Smart.morningMin % 60, second: 0, of: Date())!
    @State var rainOn = Smart.rainOn
    @State var batOn = Smart.phoneBatOn
    @State var batLv = Double(Smart.phoneBatLevel)
    @State var lostOn = Smart.lostOn
    @State var autoFace = Smart.autoFaceOn
    @State var dayFace = Smart.dayFace
    @State var nightFace = Smart.nightFace
    @State var dayStart = Smart.dayStart
    @State var nightStart = Smart.nightStart
    @State var rotate = Smart.rotateOn
    @State var watchLow = Smart.watchLowOn
    @State var chargeMsg = Smart.chargeMsgOn
    @State var inact = Smart.inactOn
    @State var water = Smart.waterOn
    @State var waterEvery = Smart.waterEvery
    @State var sleepSum = Smart.sleepSumOn
    @State var weekly = Smart.weeklyOn
    @State var picks: [PhotosPickerItem] = []
    @State var rotCount = Model.rotationCount()
    let acc = Color(red: 0.49, green: 0.4, blue: 1)

    func head(_ t: String) -> some View { Text(t).font(.system(size: 15, weight: .semibold)).padding(.top, 10) }
    func note(_ t: String) -> some View { Text(t).font(.footnote).foregroundColor(.gray) }

    var faces: [(Int, String)] { Gallery.all.map { ($0.template, $0.name) } }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    head("Bildirimler (saate de düşer)")
                    Toggle("Sabah hava özeti", isOn: $morningOn).tint(acc)
                    if morningOn { DatePicker("Saat", selection: $morningTime, displayedComponents: .hourAndMinute) }
                    note("Her sabah \"Mamak: Parçalı bulutlu, -3° / 4°. Yağış olasılığı %60, şemsiyeni al.\" gibi.")
                    Toggle("Yağmur / kar uyarısı", isOn: $rainOn).tint(acc)
                    note("Önümüzdeki 12 saatte yağış başlayacaksa yarım saat önce haber verir.")
                    Toggle("Saatle bağlantı koptu uyarısı", isOn: $lostOn).tint(acc)
                    note("Saatle telefonun bağlantısı 1 dakikadan uzun koparsa telefona bildirim gelir (telefonu ya da saati bir yerde unuttuysan).")
                    Toggle("Telefon pili azaldı uyarısı", isOn: $batOn).tint(acc)
                    if batOn {
                        HStack { Text("Sınır %\(Int(batLv))"); Slider(value: $batLv, in: 5...50, step: 5).tint(acc) }
                    }
                    note("Telefonun pili bu sınırın altına düşünce saate mesaj gönderir.")
                    Toggle("Saatin pili azaldı uyarısı", isOn: $watchLow).tint(acc)
                    note("Saatin pili %20'nin altına düşünce telefona bildirim gelir.")
                    Toggle("Şarj durumunu saate yaz", isOn: $chargeMsg).tint(acc)
                    note("Saat şarjdayken saate mesaj gelir: başlayınca, %50 ve %80'de kaçta dolacağı, dolunca \"Saat doldu\". Uygulama arka planda açık olmalı.")
                    Toggle("Su içme hatırlatıcısı", isOn: $water).tint(acc)
                    if water { Stepper("Her \(waterEvery) dakikada bir (09:00–21:00)", value: $waterEvery, in: 30...240, step: 15) }
                    note("Uygulama kapalıyken de çalışır; bildirim saate düşer.")
                    head("Sağlık uyarıları (saate mesaj)")
                    Toggle("Hareketsizlik uyarısı", isOn: $inact).tint(acc)
                    note("09:00–21:00 arası son bir saatte 100 adımdan az attıysan \"Biraz kalk, yürü\" der.")
                    Toggle("Sabah uyku özeti", isOn: $sleepSum).tint(acc)
                    note("Sabah ilk fırsatta \"Dün gece 7 sa 12 dk uyudun\" gibi bir mesaj.")
                    Toggle("Haftalık rapor (pazar akşamı)", isOn: $weekly).tint(acc)
                    note("Haftanın adım toplamı ve ortalama uykusu. Bu üçü uygulama arka planda saate bağlıyken çalışır.")
                    note("Takvim hatırlatmaları için ayrıca bir şey gerekmiyor: iPhone Takvim bildirimleri artık saate düşüyor.")

                    head("Otomatik kadran")
                    Toggle("Gündüz ve gece farklı kadran", isOn: $autoFace).tint(acc)
                    if autoFace {
                        Picker("Gündüz", selection: $dayFace) { ForEach(faces, id: \.0) { Text($0.1).tag($0.0) } }
                        Stepper("Gündüz başlar: \(dayStart):00", value: $dayStart, in: 0...23)
                        Picker("Gece", selection: $nightFace) { ForEach(faces, id: \.0) { Text($0.1).tag($0.0) } }
                        Stepper("Gece başlar: \(nightStart):00", value: $nightStart, in: 0...23)
                        note("Uygulama arka planda saate bağlıyken saat gelince kadranı kendisi değiştirir.")
                    }

                    head("Günün fotoğrafı")
                    Toggle("Her gün başka fotoğraf", isOn: $rotate).tint(acc)
                    if rotate {
                        PhotosPicker(selection: $picks, maxSelectionCount: 30, matching: .images) {
                            Label(rotCount == 0 ? "Fotoğrafları seç (en fazla 30)" : "\(rotCount) fotoğraf seçili, değiştir", systemImage: "photo.on.rectangle")
                        }
                        .onChange(of: picks) { items in
                            Task {
                                var n = 0
                                for it in items {
                                    if let data = try? await it.loadTransferable(type: Data.self), let img = UIImage(data: data),
                                       let jpg = img.downsized(maxSide: 1200).jpegData(compressionQuality: 0.85) {
                                        try? jpg.write(to: Model.rotationURL(n)); n += 1
                                    }
                                }
                                await MainActor.run { UserDefaults.standard.set(n, forKey: "sRotCount"); rotCount = n; UserDefaults.standard.set(0, forKey: "sRotDay") }
                            }
                        }
                        note("\"Fotoğraflı hava\" kadranında ya da arka plan \"Fotoğrafım\" iken her gün sıradaki fotoğraf kullanılır.")
                    }
                }
                .padding(18)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Akıllı özellikler").navigationBarTitleDisplayMode(.inline)
            .onDisappear { saveAll() }
        }
        .preferredColorScheme(.dark)
        .onChange(of: morningOn) { _ in saveAll() }
        .onChange(of: rainOn) { _ in saveAll() }
        .onChange(of: autoFace) { _ in saveAll() }
        .onChange(of: rotate) { _ in saveAll() }
        .onChange(of: batOn) { _ in saveAll() }
        .onChange(of: lostOn) { _ in saveAll() }
        .onChange(of: water) { _ in saveAll() }
        .onChange(of: waterEvery) { _ in saveAll() }
        .onChange(of: inact) { _ in saveAll() }
        .onChange(of: sleepSum) { _ in saveAll() }
        .onChange(of: weekly) { _ in saveAll() }
        .onChange(of: watchLow) { _ in saveAll() }
        .onChange(of: chargeMsg) { _ in Smart.chargeMsgOn = chargeMsg }
    }

    func saveAll() {
        Smart.morningOn = morningOn
        let c = Calendar.current.dateComponents([.hour, .minute], from: morningTime)
        Smart.morningMin = (c.hour ?? 7) * 60 + (c.minute ?? 30)
        Smart.rainOn = rainOn; Smart.phoneBatOn = batOn; Smart.phoneBatLevel = Int(batLv); Smart.lostOn = lostOn
        Smart.autoFaceOn = autoFace; Smart.dayFace = dayFace; Smart.nightFace = nightFace; Smart.dayStart = dayStart; Smart.nightStart = nightStart
        Smart.rotateOn = rotate
        Smart.watchLowOn = watchLow; Smart.inactOn = inact; Smart.waterOn = water; Smart.waterEvery = waterEvery
        Smart.sleepSumOn = sleepSum; Smart.weeklyOn = weekly
        if morningOn || rainOn || lostOn || water || watchLow { Smart.ask() }
        Smart.scheduleWater()
        UserDefaults.standard.removeObject(forKey: "sRainFor")
        Smart.reschedule()
        m.smartTick()
    }
}

struct ProfileView: View {
    @ObservedObject var m: Model
    @AppStorage("pMale") var male = true
    @AppStorage("pAge") var age = 26
    @AppStorage("pHeight") var height = 180
    @AppStorage("pWeight") var weight = 65.0
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("", selection: $male) { Text("Erkek").tag(true); Text("Kadın").tag(false) }.pickerStyle(.segmented)
            Stepper("Yaş: \(age)", value: $age, in: 5...110)
            Stepper("Boy: \(height) cm", value: $height, in: 100...230)
            Stepper("Kilo: \(String(format: "%.1f", weight)) kg", value: $weight, in: 30...200, step: 0.5)
            Button("Profili saate gönder") { m.sendProfile(male: male, age: age, height: height, weightKg: weight) }
                .buttonStyle(Pill(fill: Color(red: 0.48, green: 0.36, blue: 1))).disabled(m.busy)
            Text("Saat adım uzunluğunu ve kaloriyi bunlara göre hesaplar.").font(.footnote).foregroundColor(.gray)
        }
    }
}

// MARK: - Kestirme: saate mesaj gönder

struct SendWatchMessageIntent: AppIntent {
    static var title: LocalizedStringResource = "Saate mesaj gönder"
    static var description = IntentDescription("Kieslect saate başlık ve metinle bir mesaj gönderir; saat titrer ve ekranda gösterir.")
    static var openAppWhenRun = false

    @Parameter(title: "Başlık", default: "Kadran Atölyesi") var title: String
    @Parameter(title: "Mesaj") var body: String

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let ok: Bool = await withCheckedContinuation { cont in
            DispatchQueue.main.async {
                let m = Model.shared
                guard let id = m.deviceId else { cont.resume(returning: false); return }
                m.up.keep(id: id)
                m.up.upload(id: id, file: nil, faceId: 0, notice: (title, body)) { ok, _ in cont.resume(returning: ok) }
            }
        }
        let msg = ok ? "Mesaj saate gönderildi." : "Mesaj gönderilemedi; saat yakında ve Bluetooth açık mı?"
        return .result(dialog: IntentDialog(stringLiteral: msg))
    }
}
