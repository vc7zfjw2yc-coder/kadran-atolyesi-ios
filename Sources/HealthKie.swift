import SwiftUI

/// Sağlık: KIE OS'taki Aktivite sayfası gibi. Turuncu üst bölüm (adım göstergesi, hedef, kalori/km/dakika),
/// altında Nabız, Uyku, SpO2 ve Stres kartları. Uyku kartı ayrıntılı uyku sayfasını açar. Design: Ali Kıyak
enum HealthUI {
    // Üst bölüm turuncu, her kart kendi renginde
    static let orange = Color(red: 0.93, green: 0.42, blue: 0.04)      // ana vurgu
    static let ember = Color(red: 0.84, green: 0.3, blue: 0.02), amber = Color(red: 0.98, green: 0.55, blue: 0.12)
    static let red = Color(red: 1, green: 0.27, blue: 0.2), blue = Color(red: 0.2, green: 0.47, blue: 0.96)
    static let teal = Color(red: 0.05, green: 0.67, blue: 0.76), green = Color(red: 0.2, green: 0.72, blue: 0.36)
    static let bgGray = Color.uiPage
    static let cardBg = Color.tone(0.1)
    static let ink = Color.uiInk
    static let sub = Color.tone(0.6)
    static let rem = Color(red: 0.99, green: 0.47, blue: 0.47)
    static let light = Color(red: 0.4, green: 0.7, blue: 1)
    static let deep = Color(red: 0.13, green: 0.35, blue: 0.86)
    static let awake = Color(red: 1, green: 0.73, blue: 0.2)
    static func stageColor(_ s: Int) -> Color { s == 0 ? deep : s == 1 ? light : s == 5 ? rem : awake }
    /// grafikte satır: 0 uyanık (üst), 1 REM, 2 hafif, 3 derin (alt)
    static func level(_ s: Int) -> Int { s == 2 ? 0 : s == 5 ? 1 : s == 1 ? 2 : 3 }
    static func fmt(_ n: Int) -> String { let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = Locale(identifier: "en_US"); return f.string(from: NSNumber(value: n)) ?? "\(n)" }
    static func hm(_ d: Date) -> String { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: d) }
    static func ymd(_ d: Date) -> String { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f.string(from: d) }
}

struct HealthView: View {
    @ObservedObject var m: Model
    @State var goal: Int = UserDefaults.standard.object(forKey: "stepGoal") as? Int ?? 7000
    @State var editGoal = false
    @State var showSleep = false
    @State var showMoves = false
    @State var showSum = false
    @State var extra: ExtraPage?
    @State var measure: MeasureView.Kind?

    func dayTotal(_ d: Date) -> Int {
        let cal = Calendar.current
        return HealthLog.steps.filter { cal.isDate($0.t, inSameDayAs: d) }.reduce(0) { $0 + $1.steps }
    }
    func setGoal(_ g: Int) { goal = g; UserDefaults.standard.set(g, forKey: "stepGoal") }

    func card<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 10, content: v).padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18).fill(HealthUI.cardBg))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.uiInk.opacity(0.06)))
    }
    func num(_ v: Int?) -> String { v.map { "\($0)" } ?? "--" }
    /// En yüksek, en düşük ve son ölçümün zamanı
    func marks(_ c: HealthLog.Card) -> [String] {
        var o = ["Maks.: " + num(c.top), "Min.: " + num(c.low)]
        if let d = c.at {
            let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR")
            f.dateFormat = Calendar.current.isDateInToday(d) ? "HH:mm" : "d MMM HH:mm"
            o.append(f.string(from: d))
        }
        return o
    }
    private func menuRow(_ icon: String, _ c: Color, _ t: String, _ sub: String, _ go: @escaping () -> Void) -> some View {
        Button(action: go) {
            HStack(spacing: 14) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundColor(c).frame(width: 28)
                VStack(alignment: .leading, spacing: 2) { Text(t).font(.headline).foregroundColor(HealthUI.ink); Text(sub).font(.subheadline).foregroundColor(HealthUI.sub) }
                Spacer(minLength: 6); Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(HealthUI.sub)
            }.padding(.horizontal, 14).padding(.vertical, 12).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    func title(_ icon: String, _ t: String, _ c: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 20, weight: .bold)).foregroundColor(c)
            Text(t).font(.system(size: 22, weight: .heavy)).foregroundColor(c)
        }
    }
    func gaugeCard(_ icon: String, _ t: String, _ c: Color, part: Double?, value: String, unit: String, full: Bool, lines: [String]) -> some View {
        card {
            title(icon, t, c)
            HStack(spacing: 10) {
                ZStack {
                    Circle().trim(from: full ? 0 : 0.12, to: full ? 1 : 0.88).stroke(c.opacity(0.2), style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(90))
                    if let q = part {
                        Circle().trim(from: full ? 0 : 0.12, to: full ? max(0.02, min(1, q)) : 0.12 + 0.76 * max(0.02, min(1, q))).stroke(c, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                            .rotationEffect(.degrees(full ? -90 : 90))
                    }
                    VStack(spacing: 2) {
                        Image(systemName: icon).font(.system(size: 13)).foregroundColor(c)
                        Text(value).font(.system(size: 20, weight: .heavy)).foregroundColor(HealthUI.ink)
                        if !unit.isEmpty { Text(unit).font(.caption).foregroundColor(HealthUI.sub) }
                    }
                }
                .frame(width: 84, height: 84)
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(lines, id: \.self) { Text($0).font(.footnote).foregroundColor(HealthUI.sub).lineLimit(2).minimumScaleFactor(0.8) }
                }
            }
        }
    }

    var body: some View {
        let cal = Calendar.current
        let today = dayTotal(Date())
        let yesterday = dayTotal(cal.date(byAdding: .day, value: -1, to: Date())!)
        let pct = min(1.0, Double(today) / Double(max(1, goal)))
        let moves = HealthLog.steps.filter { cal.isDateInToday($0.t) }
        let kcal = Int(moves.reduce(0.0) { $0 + $1.kcal })
        let km = moves.reduce(0.0) { $0 + $1.km }
        let mins = Int(moves.reduce(0.0) { $0 + $1.minutes }.rounded())
        let night = HealthLog.lastNight()
        let asleep = night.filter { $0.stage != 2 }.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }
        let prevNight = HealthLog.night(endingOn: cal.date(byAdding: .day, value: -1, to: Date())!)
        let prevAsleep = prevNight.filter { $0.stage != 2 }.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }
        let sm = Int(asleep / 60)
        let heart = HealthLog.heartCard, oxygen = HealthLog.oxygenCard, stress = HealthLog.stressCard
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    // ÜST: turuncu bölüm
                    VStack(spacing: 18) {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle().trim(from: 0.12, to: 0.88).stroke(Color.white.opacity(0.3), style: StrokeStyle(lineWidth: 14, lineCap: .round))
                                    .rotationEffect(.degrees(90))
                                Circle().trim(from: 0.12, to: 0.12 + 0.76 * pct).stroke(Color.white, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                                    .rotationEffect(.degrees(90))
                                Circle().stroke(Color.white.opacity(0.35), lineWidth: 2).padding(24)
                                VStack(spacing: 4) {
                                    Text("ADIMLAR").font(.system(size: 17)).foregroundColor(.white.opacity(0.95))
                                    Text(HealthUI.fmt(today)).font(.system(size: 26, weight: .heavy)).foregroundColor(.white).minimumScaleFactor(0.6).lineLimit(1)
                                }
                            }
                            .frame(width: 150, height: 150)
                            VStack(alignment: .leading, spacing: 12) {
                                Button { editGoal = true } label: {
                                    (Text("Hedef/adımlar:").font(.subheadline) + Text(HealthUI.fmt(goal)).font(.headline.weight(.heavy))).foregroundColor(.white)
                                }
                                (Text("Geriye kalan/adımlar:").font(.subheadline) + Text("\(max(0, goal - today))").font(.headline.weight(.heavy))).foregroundColor(.white)
                                (Text(HealthUI.fmt(abs(today - yesterday))).font(.title3.weight(.heavy)) + Text(today >= yesterday ? " bugün dünden daha fazla adım" : " bugün dünden daha az adım").font(.subheadline))
                                    .foregroundColor(.white)
                            }
                        }
                        HStack(spacing: 0) {
                            ForEach(Array([("\(kcal)", "Kalori"), (String(format: "%.2f", km), "Kilometre"), ("\(mins)", "Dakika")].enumerated()), id: \.offset) { i, e in
                                if i > 0 { Rectangle().fill(Color.white.opacity(0.2)).frame(width: 1, height: 40) }
                                VStack(spacing: 6) {
                                    Text(e.0).font(.system(size: 22, weight: .heavy)).foregroundColor(.white)
                                    Text(e.1).font(.subheadline).foregroundColor(Color(white: 0.75))
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.25)))
                        .contentShape(Rectangle()).onTapGesture { showMoves = true }
                        Text("Saat saat ve gün gün görmek için dokun").font(.caption).foregroundColor(.white.opacity(0.8))
                    }
                    .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 22)
                    .background(LinearGradient(colors: [HealthUI.ember, HealthUI.orange, HealthUI.amber], startPoint: .topLeading, endPoint: .bottomTrailing))

                    // özet: gün, ay, yıl
                    VStack(spacing: 0) {
                        menuRow("calendar", HealthUI.orange, "Özet", "Günün, ayın ve yılın toplamı") { showSum = true }
                        Divider().padding(.leading, 56)
                        menuRow("figure.walk.motion", HealthUI.red, "Egzersiz", WorkoutTracker.shared.on ? "Kaydediliyor" : "Rota, mesafe ve kayıtlar") { extra = .workout }
                        Divider().padding(.leading, 56)
                        menuRow("figure.run", HealthUI.green, "Koşu programı", Coach.active && Coach.plan?.kind == .run ? "Çalışıyor" : "Haftalık yürü ve koş") { extra = .run }
                    }
                    .background(RoundedRectangle(cornerRadius: 18).fill(HealthUI.cardBg)).padding(.horizontal, 16).padding(.top, 16)

                    // KARTLAR
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        Button { measure = .heart } label: {
                            gaugeCard("heart.fill", "Nabız", HealthUI.red, part: heart.last.map { (Double($0) - 40) / 140 }, value: num(heart.last), unit: "bpm", full: false, lines: marks(heart))
                        }
                        .buttonStyle(.plain)
                        Button { showSleep = true } label: {
                            gaugeCard("moon.fill", "Uyumak", HealthUI.blue, part: night.isEmpty ? nil : asleep / 28800, value: night.isEmpty ? "--" : "\(sm / 60):\(String(format: "%02d", sm % 60))", unit: "Saat", full: true,
                                      lines: night.isEmpty ? ["Kayıt yok"] : [prevAsleep > 0 ? (asleep >= prevAsleep ? "dünden daha fazla" : "dünden daha az") : "Dün gece",
                                                                               "\(sm / 60)saat\(sm % 60)dakika"])
                        }
                        .buttonStyle(.plain)
                        Button { measure = .oxygen } label: {
                            gaugeCard("drop.fill", "SpO2", HealthUI.teal, part: oxygen.last.map { Double($0) / 100 }, value: oxygen.last.map { "%\($0)" } ?? "--", unit: "", full: true, lines: marks(oxygen))
                        }
                        .buttonStyle(.plain)
                        Button { measure = .stress } label: {
                            gaugeCard("gauge.medium", "Stres", HealthUI.green, part: stress.last.map { Double($0) / 100 }, value: num(stress.last), unit: "", full: false, lines: marks(stress))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(16)
                    Text("Ayrıntı için karta dokun. Saatte yapılan ölçümler buraya gelir. SpO2 ve stres için önce saatte ölçüm yap, sonra aşağıdaki düğmeye bas. Tıbbi ölçüm değildir.")
                        .font(.caption).foregroundColor(HealthUI.sub).padding(.horizontal, 20)

                    Button { m.readHealth() } label: {
                        Label(m.busy ? "Alınıyor…" : "Saatten verileri al", systemImage: "arrow.triangle.2.circlepath")
                            .font(.headline).frame(maxWidth: .infinity).frame(height: 48)
                            .background(Capsule().fill(HealthUI.orange)).foregroundColor(.white)
                    }
                    .disabled(m.busy).padding(16)
                    if let at = UserDefaults.standard.object(forKey: "hAt") as? Date {
                        Text("Son alım: " + { let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM HH:mm"; return f.string(from: at) }())
                            .font(.footnote).foregroundColor(HealthUI.sub)
                    }
                    Spacer(minLength: 30)
                }
            }
            .background(HealthUI.bgGray.ignoresSafeArea())
            .navigationTitle("Sağlık").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { m.readHealth() } label: { Image(systemName: "arrow.triangle.2.circlepath") }
                }
            }
            .sheet(isPresented: $showSleep) { SleepDetailView() }
            .sheet(isPresented: $showMoves) { MoveView() }
            .sheet(isPresented: $showSum) { SummaryView() }
            .sheet(item: $extra) { p in ExtraPageView(page: p, m: m) }
            .sheet(item: $measure) { k in MeasureView(kind: k) }
            .alert("Günlük adım hedefi", isPresented: $editGoal) {
                Button("6.000") { setGoal(6000) }; Button("7.000") { setGoal(7000) }; Button("8.000") { setGoal(8000) }
                Button("10.000") { setGoal(10000) }; Button("12.000") { setGoal(12000) }
                Button("Vazgeç", role: .cancel) {}
            }
        }
        .onAppear { if Date().timeIntervalSince(UserDefaults.standard.object(forKey: "hAt") as? Date ?? .distantPast) > 600 { m.readHealth() } }
    }
}

/// Uyku ayrıntısı: KIE OS'taki Uyumak sayfası gibi (Gün / Hafta / Ay)
struct SleepDetailView: View {
    @State var tab = 0
    @State var dayOffset = 0   // 0: dün gece, 1: önceki gece…
    @Environment(\.dismiss) var dismiss

    struct Night {
        let segs: [(start: Date, end: Date, stage: Int)]
        func total(_ st: Int) -> TimeInterval { segs.filter { $0.stage == st }.reduce(0) { $0 + $1.end.timeIntervalSince($1.start) } }
        var asleep: TimeInterval { segs.filter { $0.stage != 2 }.reduce(0) { $0 + $1.end.timeIntervalSince($1.start) } }
        var awakeCount: Int { segs.filter { $0.stage == 2 }.count }
        func pct(_ st: Int) -> Double { asleep > 0 ? total(st) / asleep * 100 : 0 }
        /// tahmini puan: süre (8 saate göre), derin, REM ve uyanma sayısı
        var score: Int {
            guard asleep > 0 else { return 0 }
            let d = min(1, asleep / (8 * 3600)) * 50
            let dp = min(1, pct(0) / 20) * 20, rp = min(1, pct(5) / 20) * 15
            let aw = awakeCount <= 2 ? 15.0 : max(0, 15 - Double(awakeCount - 2) * 5)
            return Int((d + dp + rp + aw).rounded())
        }
    }
    func night(_ off: Int) -> Night {
        Night(segs: HealthLog.night(endingOn: Calendar.current.date(byAdding: .day, value: -off, to: Date())!))
    }
    func hs(_ t: TimeInterval) -> Text {
        let m = Int(t / 60)
        return Text("\(m / 60)").font(.title3.weight(.heavy)) + Text("saat").font(.subheadline) + Text("\(m % 60)").font(.title3.weight(.heavy)) + Text("dakika").font(.subheadline)
    }
    func card<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 12, content: v).padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18).fill(HealthUI.cardBg))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.uiInk.opacity(0.06)))
    }
    func legend(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 5) { RoundedRectangle(cornerRadius: 2).fill(c).frame(width: 6, height: 14); Text(t).font(.subheadline).foregroundColor(HealthUI.ink) }
    }
    func row(_ name: String, _ value: String, _ vColor: Color, _ ref: String, _ verdict: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(name).font(.title3).foregroundColor(HealthUI.ink)
                Text(value).font(.title3).foregroundColor(vColor)
            }
            HStack {
                Text("Referanslar: " + ref).font(.subheadline).foregroundColor(HealthUI.ink)
                Spacer()
                Text(verdict).font(.title3).foregroundColor(vColor)
            }
            Divider()
        }
    }
    let lowC = Color.dyn(UIColor(red: 0.6, green: 0.55, blue: 1, alpha: 1), UIColor(red: 0.4, green: 0.3, blue: 0.9, alpha: 1)), highC = Color(red: 1, green: 0.4, blue: 0.4), okC = Color.okText
    func judge(_ v: Double, _ lo: Double, _ hi: Double) -> (String, Color) { v < lo ? ("Düşük", lowC) : v > hi ? ("Yüksek", highC) : ("Normal", okC) }

    var hypnogram: some View {
        let n = night(dayOffset)
        return GeometryReader { g in
            let s0 = n.segs.first!.start, total = max(1, n.segs.last!.end.timeIntervalSince(s0))
            let rowH = g.size.height / 4
            ZStack(alignment: .topLeading) {
                ForEach(Array(n.segs.enumerated()), id: \.offset) { _, s in
                    let x = g.size.width * s.start.timeIntervalSince(s0) / total
                    let w = max(3, g.size.width * s.end.timeIntervalSince(s.start) / total - 1.5)
                    RoundedRectangle(cornerRadius: 5).fill(HealthUI.stageColor(s.stage))
                        .frame(width: w, height: rowH).offset(x: x, y: rowH * CGFloat(HealthUI.level(s.stage)))
                }
            }
        }
        .frame(height: 170)
    }

    var dayTab: some View {
        let n = night(dayOffset)
        let deepP = n.pct(0), lightP = n.pct(1), remP = n.pct(5), hrs = n.asleep / 3600
        return VStack(spacing: 14) {
            HStack {
                Button { dayOffset += 1 } label: { Image(systemName: "chevron.left") }
                Spacer()
                Text(HealthUI.ymd(Calendar.current.date(byAdding: .day, value: -dayOffset - 1, to: Date())!)).font(.title3).foregroundColor(HealthUI.ink)
                Spacer()
                Button { dayOffset = max(0, dayOffset - 1) } label: { Image(systemName: "chevron.right") }.opacity(dayOffset == 0 ? 0.3 : 1)
            }
            .foregroundColor(HealthUI.sub).padding(.horizontal, 8)
            if n.segs.isEmpty {
                card { Text("Bu gece için kayıt yok.").foregroundColor(HealthUI.sub).frame(maxWidth: .infinity) }
            } else {
                card {
                    HStack { Spacer(); (Text("Gece uykusu:").font(.subheadline) + hs(n.asleep)).foregroundColor(HealthUI.ink); Spacer() }
                    hypnogram
                    HStack {
                        VStack(alignment: .leading) { Text("Yatak zamanı"); Text(HealthUI.hm(n.segs.first!.start)) }
                        Spacer()
                        VStack(alignment: .trailing) { Text("Kalkış zamanı"); Text(HealthUI.hm(n.segs.last!.end)) }
                    }
                    .font(.subheadline).foregroundColor(HealthUI.ink)
                    HStack(spacing: 14) { legend(HealthUI.awake, "Uyanık"); legend(HealthUI.rem, "REM"); legend(HealthUI.light, "Hafif"); legend(HealthUI.deep, "Derin") }
                        .frame(maxWidth: .infinity)
                }
                card {
                    HStack { Spacer(); (Text("Puan").font(.title3) + Text("\(n.score)").font(.system(size: 40, weight: .heavy)) + Text("Puan").font(.title3)).foregroundColor(HealthUI.ink); Spacer() }
                    Text("Toplam uyku süren \(Int(n.asleep / 3600))saat\(Int(n.asleep / 60) % 60)dakika. " + (hrs < 6 ? "Dün gece yeterince uyumadın. Düzenli uyumak seni gün içinde daha dinç yapar." : hrs > 10 ? "Uyku süren normalden uzun." : "Uyku süren iyi aralıkta."))
                        .font(.body).foregroundColor(HealthUI.ink)
                    HStack(spacing: 18) {
                        ZStack {
                            let parts: [(Int, Double)] = [(5, n.total(5)), (1, n.total(1)), (0, n.total(0)), (2, n.total(2))]
                            let sum = max(1, parts.map { $0.1 }.reduce(0, +))
                            ForEach(Array(parts.enumerated()), id: \.offset) { i, p in
                                let from = parts.prefix(i).map { $0.1 }.reduce(0, +) / sum
                                Circle().trim(from: from, to: from + p.1 / sum).stroke(HealthUI.stageColor(p.0), lineWidth: 22).rotationEffect(.degrees(-90))
                            }
                            Text("UYKU\nORANI").font(.headline).multilineTextAlignment(.center).foregroundColor(HealthUI.ink)
                        }
                        .frame(width: 130, height: 130)
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach([(2, "Uyanık"), (5, "REM"), (1, "Hafif"), (0, "Derin")], id: \.0) { st, nm in
                                HStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 2).fill(HealthUI.stageColor(st)).frame(width: 6, height: 16)
                                    Text(nm).font(.subheadline).foregroundColor(HealthUI.ink).frame(width: 56, alignment: .leading)
                                    let mm = Int(n.total(st) / 60)
                                    Text(mm == 0 ? "--dk" : mm >= 60 ? "\(mm / 60)sa \(mm % 60)dk" : "\(mm)dk").font(.subheadline.weight(.bold)).foregroundColor(HealthUI.ink)
                                }
                            }
                        }
                    }
                }
                card {
                    let d = judge(hrs, 6, 10), dp = judge(deepP, 20, 60), lp = judge(lightP, 0, 55), rp = judge(remP, 10, 30), aw = judge(Double(n.awakeCount), 0, 2)
                    let mm = Int(n.asleep / 60)
                    row("Gece uykusu", "\(mm / 60)saat\(mm % 60)dakika", d.1, "6-10 saat", d.0)
                    row("Derin uyku", String(format: "%.1f%%", deepP), dp.1, "%20-60", dp.0)
                    row("Hafif uyku", String(format: "%.1f%%", lightP), lp.1, "< %55", lp.0)
                    row("REM uykusu", String(format: "%.1f%%", remP), rp.1, "%10-30", rp.0)
                    row("Uyanık zamanlar", "\(n.awakeCount)", aw.1, "0-2 kez", aw.0)
                    HStack {
                        Text("Gece uykusu").font(.title3).foregroundColor(HealthUI.ink)
                        Spacer()
                        VStack(alignment: .trailing) { hs(n.asleep).foregroundColor(HealthUI.ink); Text("\(HealthUI.hm(n.segs.first!.start)) - \(HealthUI.hm(n.segs.last!.end))").foregroundColor(HealthUI.sub) }
                    }
                    Text("Puan ve evre adları tahminidir.").font(.caption2).foregroundColor(HealthUI.sub)
                }
            }
        }
    }

    func rangeTab(_ days: Int) -> some View {
        let nights = (0..<days).reversed().map { (off: $0, n: night($0)) }
        let mx = max(8 * 3600, nights.map { $0.n.asleep }.max() ?? 1)
        let withData = nights.filter { $0.n.asleep > 0 }
        let avg = withData.isEmpty ? 0 : withData.map { $0.n.asleep }.reduce(0, +) / Double(withData.count)
        return VStack(spacing: 14) {
            card {
                HStack { Spacer(); (Text("Ortalama:").font(.subheadline) + hs(avg)).foregroundColor(HealthUI.ink); Spacer() }
                HStack(alignment: .bottom, spacing: days > 10 ? 2 : 8) {
                    ForEach(nights, id: \.off) { e in
                        VStack(spacing: 4) {
                            VStack(spacing: 0) {
                                ForEach([5, 1, 0], id: \.self) { st in
                                    Rectangle().fill(HealthUI.stageColor(st)).frame(height: 150 * CGFloat(e.n.total(st) / mx))
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                            if days <= 10 {
                                Text({ let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "EEEEE"; return f.string(from: Calendar.current.date(byAdding: .day, value: -e.off - 1, to: Date())!) }())
                                    .font(.caption2).foregroundColor(HealthUI.sub)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 170, alignment: .bottom)
                HStack(spacing: 14) { legend(HealthUI.rem, "REM"); legend(HealthUI.light, "Hafif"); legend(HealthUI.deep, "Derin") }.frame(maxWidth: .infinity)
            }
        }
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("", selection: $tab) { Text("Gün").tag(0); Text("Hafta").tag(1); Text("Ay").tag(2) }
                        .pickerStyle(.segmented)
                    if tab == 0 { dayTab } else { rangeTab(tab == 1 ? 7 : 30) }
                    AnyView(SleepSettings())
                }
                .padding(16)
            }
            .background(HealthUI.bgGray.ignoresSafeArea())
            .navigationTitle("Uyumak").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
        }
    }
}
