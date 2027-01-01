import Photos
import SwiftUI

private var violet: Color { ContentView.violet }

struct WaterPage: View {
    @State private var s = Water.state
    @State private var goal = Water.goal
    @State private var sizes = Water.sizes.map(String.init)
    @FocusState private var typing: Bool
    init() {}
    private func save() {
        let a = sizes.map { min(3000, max(10, Int($0) ?? 250)) }
        sizes = a.map(String.init); Water.sizes = a; s = Water.state
    }
    var body: some View {
        Form {
            Section {
                VStack(spacing: 14) {
                    WaterRing(s: s, size: 150, line: 20)
                    Text("\(WaterCardState.liter(s.ml)) / \(WaterCardState.liter(s.goal)) L").font(.system(size: 20, weight: .semibold)).foregroundColor(.white)
                    HStack(spacing: 8) {
                        ForEach(Array(s.sizes.enumerated()), id: \.offset) { _, n in
                            Button { typing = false; Water.add(n); s = Water.state } label: { Text("+" + WaterCardState.short(n) + (n < 1000 ? " ml" : "")).font(.system(size: 16, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7).foregroundColor(Color(red: 0.08, green: 0.34, blue: 0.77)).frame(maxWidth: .infinity).frame(height: 44).background(Capsule().fill(.white)) }.buttonStyle(.plain)
                        }
                    }
                    Button("Sonuncuyu geri al") { Water.undo(); s = Water.state }.buttonStyle(.plain).font(.system(size: 15, weight: .medium)).foregroundColor(.white.opacity(s.ml > 0 ? 0.9 : 0.4)).disabled(s.ml == 0)
                }.padding(.vertical, 8).frame(maxWidth: .infinity)
            }.listRowBackground(LinearGradient(colors: [Color(red: 0.11, green: 0.41, blue: 0.88), Color(red: 0.06, green: 0.28, blue: 0.66)], startPoint: .top, endPoint: .bottom))
            Section {
                Stepper("Günlük hedef: \(WaterCardState.liter(goal)) L", value: Binding(get: { goal }, set: { goal = $0; Water.goal = $0; s = Water.state }), in: 500...6000, step: 100)
                HStack { Text("Miktarlar (ml)"); Spacer(); ForEach(0..<3, id: \.self) { i in TextField("", text: $sizes[i]).keyboardType(.numberPad).multilineTextAlignment(.center).focused($typing).frame(width: 56, height: 34).background(RoundedRectangle(cornerRadius: 9).fill(Color.gray.opacity(0.15))) } }
                if typing { Button("Miktarları kaydet") { typing = false; save() }.tint(violet) }
            } footer: { Text("Saatte halka ve yüzde yüklemesiz değişir. Ana ekrana \"Su halkası\" widget'ını ekleyip oradan da basabilirsin.") }
        }
        .onChange(of: typing) { t in if !t { save() } }
        .onAppear { s = Water.state }
        .onReceive(Model.shared.objectWillChange) { _ in DispatchQueue.main.async { let n = Water.state; if n != s { s = n } } }
    }
}

struct WeekPlanPage: View {
    init() {}
    var body: some View {
        Form {
            Section("Yedi günün") {
                ForEach(Array(WeekPlan.rows(Date()).enumerated()), id: \.offset) { _, r in
                    HStack { Text(r.day).fontWeight(.semibold).frame(width: 48, alignment: .leading); Text(r.shift).foregroundColor(r.off ? .gray : .uiInk); Spacer(); if r.jobs > 0 { Text("\(r.jobs) iş").foregroundColor(.gray) }; Text(r.temp).frame(width: 46, alignment: .trailing) }
                }
            }
            Section {} footer: { Text("Vardiyalar Vardiya Takvimi'nden, işler İş programı'ndan gelir. Sıcaklık günün en yükseğidir. Kadran günde bir kez yenilenir.") }
        }.onAppear { WeekPlan.fetch() }
    }
}

private func clock(_ get: @escaping () -> Int, _ set: @escaping (Int) -> Void) -> Binding<Date> {
    Binding(get: { Calendar.current.date(bySettingHour: get() / 60, minute: get() % 60, second: 0, of: Date()) ?? Date() }, set: { let c = Calendar.current.dateComponents([.hour, .minute], from: $0); set((c.hour ?? 0) * 60 + (c.minute ?? 0)) })
}

struct GoodNightPage: View {
    @State private var auto = GoodNight.auto
    @State private var from = GoodNight.from
    @State private var to = GoodNight.to
    init() {}
    var body: some View {
        Form {
            Section {
                Toggle("Her akşam kendiliğinden gelsin", isOn: Binding(get: { auto }, set: { auto = $0; GoodNight.auto = $0 })).tint(violet)
                if auto {
                    DatePicker("Gelsin", selection: clock({ from }, { from = $0; GoodNight.from = $0 }), displayedComponents: .hourAndMinute)
                    DatePicker("Eski kadran dönsün", selection: clock({ to }, { to = $0; GoodNight.to = $0 }), displayedComponents: .hourAndMinute)
                }
            } footer: { Text(auto && Smart.autoFaceOn ? "Gece kadranın da açık. Onun saati gelince gece kadranın gelir." : "Gelirken ve dönerken birer yükleme olur.") }
            Section("Kadranda yazan") { ForEach(GoodNight.rows(Date()), id: \.0) { r in HStack { Text(r.0); Spacer(); Text(r.1).foregroundColor(.gray) } } }
            Section {} footer: { Text("Alarm, saatin her gün çalan ilk alarmıdır. iPhone'un alarmı okunamaz.") }
        }
    }
}

struct MonthPage: View {
    @State private var auto = MonthSum.auto
    init() {}
    var body: some View {
        Form {
            Section(MonthSum.at[Calendar.current.component(.month, from: MonthSum.month()) - 1]) { ForEach(MonthSum.rows(Date()), id: \.0) { r in HStack { Text(r.0); Spacer(); Text(r.1).foregroundColor(.gray) } } }
            Section {
                Toggle("Ayın ilk günü kendiliğinden gelsin", isOn: Binding(get: { auto }, set: { auto = $0; MonthSum.auto = $0 })).tint(violet)
            } footer: { Text("Ayın ilk haftasında geçen ayı, sonra içinde olduğun ayı gösterir. Uyku gecelik ortalamadır. Yakıt Araçlarım'dan gelir.") }
        }.onAppear { DayLog.refresh() }
    }
}

struct ExitPage: View {
    @State private var auto = ExitClock.auto
    init() {}
    var body: some View {
        Form {
            Section {
                if let n = ExitClock.left, let s = ShiftClock.active() { HStack { Text("Çıkışa"); Spacer(); Text(WeekSum.hm(n)).foregroundColor(.gray) }; HStack { Text("Bitiş"); Spacer(); Text(DayBell.text(s.end, "HH:mm")).foregroundColor(.gray) } }
                else { Text(ShiftClock.hours.isEmpty ? "Vardiya saatlerini Ayarlar › Widget ve modlar'da yaz." : "Şu an vardiya yok.").foregroundColor(.gray) }
            }
            Section {
                Toggle("İşe girince kendiliğinden gelsin", isOn: Binding(get: { auto }, set: { auto = $0; ExitClock.auto = $0 })).tint(violet)
            } footer: { Text("Vardiya başlayınca gelir, bitince eski kadranın döner. Süre saatte yüklemesiz azalır: son bir saatte her dakika, önce iki dakikada bir.") }
        }
    }
}

struct MemoryPage: View {
    @State private var ok = Memory.allowed
    @State private var pic = UIImage(contentsOfFile: Memory.file.path)
    @State private var pick = Memory.pick
    @State private var busy = false
    @State private var note = ""
    init() {}
    private func get(other: Bool) {
        busy = true; note = ""
        Memory.choose(other: other) { good in busy = false; pick = Memory.pick; pic = UIImage(contentsOfFile: Memory.file.path); if !good { note = "Önceki yılların bu günlerinde fotoğraf bulunamadı." } }
    }
    var body: some View {
        Form {
            if !ok {
                Section {
                    if Memory.asked { Button("Fotoğraf iznini aç") { if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) } }.tint(violet) }
                    else { Button("Fotoğraflarıma bak") { Memory.ask { g in ok = g; if g { get(other: false) } } }.tint(violet) }
                } footer: { Text("\"Tüm fotoğraflara izin ver\"i seç. Fotoğraflar telefonundan çıkmaz, yalnız saatine gider.") }
            } else {
                Section {
                    if let p = pick, let im = pic {
                        HStack { Spacer(); Image(uiImage: im).resizable().scaledToFill().frame(width: 180, height: 220).clipShape(RoundedRectangle(cornerRadius: 38)); Spacer() }
                        HStack { Text(Memory.text(p, Date())); Spacer(); Text(DayBell.text(p.date, "d MMMM yyyy")).foregroundColor(.gray) }
                    }
                    Button(busy ? "Aranıyor…" : pick == nil ? "Fotoğraf bul" : "Başka göster") { get(other: pick != nil) }.disabled(busy).tint(violet)
                    if pick != nil { Button("Bu bir daha çıkmasın", role: .destructive) { Memory.ban(); get(other: false) }.disabled(busy) }
                    if !note.isEmpty { Text(note).font(.footnote).foregroundColor(.orange) }
                } footer: { Text("Her sabah önceki yılların aynı gününden bir fotoğraf gelir. O gün yoksa üç gün yakınına bakar. Ekran görüntüleri ve videolar alınmaz. Günde bir yükleme olur.") }
            }
        }
        .onAppear { if ok, pick?.day != Prayer.dayKey(Date()) { get(other: false) } }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in if !ok, Memory.allowed { ok = true; get(other: false) } }
    }
}

/// Denetim görüntüleri: ayar-p7-<sayfa>
struct Pack7Shot: View {
    let name: String
    init(name: String) { self.name = name; FaceCheck.sample7() }
    var body: some View {
        switch name {
        case "ayar-p7su": WaterPage()
        case "ayar-p7yuru": WalkPage()
        case "ayar-p7hafta": WeekPlanPage()
        case "ayar-p7gece": GoodNightPage()
        case "ayar-p7cikis": ExitPage()
        case "ayar-p7foto": MemoryPage()
        case "ayar-p7yon": WayFull(sample: (50, 120, false))
        case "ayar-p7yon1": WayFull(sample: (4, 60, false))
        case "ayar-p7yon2": WayFull(sample: (nil, 10, true))
        case "ayar-p7widget": if #available(iOS 17.0, *) { WaterHomeView(s: Water.state).padding(16).frame(width: 165, height: 165).background(Color(red: 0.09, green: 0.36, blue: 0.8)).clipShape(RoundedRectangle(cornerRadius: 24)) }
        default: MonthPage()
        }
    }
}

extension FaceCheck {
    static func water7(_ n: [Int]) { UserDefaults.standard.set([String(WaterCardState.dayNo()): n], forKey: "suLog") }
    static func bills7(_ a: [(String, Double, Int)]) {
        let b = Money.Bills(month: String(Prayer.dayKey(Date()).prefix(7)), monthTotal: 2000, bills: a.map { .init(n: $0.0, a: $0.1, due: DayBell.text(Calendar.current.date(byAdding: .day, value: $0.2, to: Date())!, "yyyy-MM-dd")) })
        UserDefaults.standard.set(try? JSONEncoder().encode(b), forKey: Money.kBills)
    }
    static func sample7() {
        let ud = UserDefaults.standard, c = Calendar.current
        water7([500, 250, 250, 500])
        bills7([("Doğalgaz", 1240, 6), ("Elektrik", 860, 12)])
        ud.set(["Gündüz": [480, 1080], "Gece": [1200, 480]], forKey: "shiftHours")
        let g = Dictionary(uniqueKeysWithValues: (-1..<8).map { (ShiftSync.dayKey(c.date(byAdding: .day, value: $0, to: Date())!), $0 < 2 ? "Gündüz" : $0 < 4 ? "İzin" : "Gece") })
        ud.set(try? JSONSerialization.data(withJSONObject: ["g": g]), forKey: ShiftSync.key)
        ud.set(["gun": Prayer.dayKey(Date()), "derece": [4, 6, 8, 9, 8, -7, -12]], forKey: "haftaHava")
        ud.set([[3, 4, -3, 3], [3, 6, -2, 4], [3, 8, 0, 5]], forKey: "xFc"); ud.set(Date(), forKey: "xAt")
        GoodNight.alarm = 420
        WorkPlan.list = [.init(name: "Spor", minute: 540, days: [1, 2, 3, 4, 5, 6, 7]), .init(name: "Toplantı", minute: 600, days: [2, 5])]
        DayLog.all = (0..<31).map { DayRec(day: c.startOfDay(for: c.date(byAdding: .day, value: -$0, to: Date())!), steps: 6013, sleep: 410) }
        ud.set([String(Prayer.dayKey(MonthSum.month()).prefix(7)): 2450], forKey: "ayYakit")
        if let u = Bundle.main.url(forResource: "sehir_kale", withExtension: "jpg"), let d = try? Data(contentsOf: u) { try? d.write(to: Memory.file); Memory.pick = .init(id: "x", date: c.date(byAdding: .year, value: -2, to: Date())!, day: Prayer.dayKey(Date())) }
    }
    static func pack7(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        let ud = UserDefaults.standard, c = Calendar.current, all = Array(PackFace.list.dropFirst(9).prefix(8))
        for k in ["suLog", "suHedef", Money.kBills, "shiftHours", ShiftSync.key, "haftaHava", "geceAlarm", "ayYakit", "gecenYil"] { ud.removeObject(forKey: k) }
        WorkPlan.list = []; DayLog.all = []
        for n in all { one(n, "bos", nil, Look1()) }
        sample7(); ExitClock.test = 151
        for n in all { one(n, "a", nil, Look1()) }
        ExitClock.test = 9; one(PackFace.exit, "az", nil, Look1(font: 6)); ExitClock.test = 723; one(PackFace.exit, "cok", nil, Look1(bg: 2)); ExitClock.test = nil; one(PackFace.exit, "yok", nil, Look1())
        water7([100]); one(PackFace.water, "az", nil, Look1()); water7([1000, 1500]); one(PackFace.water, "tamam", nil, Look1())
        bills7([("Çok uzun adlı internet ve televizyon faturası", 12_345, 0)]); one(PackFace.bill, "uzun", nil, Look1(font: 7))
        ud.set(["Çok uzun vardiya adı": [480, 1080]], forKey: "shiftHours")
        ud.set(try? JSONSerialization.data(withJSONObject: ["g": Dictionary(uniqueKeysWithValues: (0..<8).map { (ShiftSync.dayKey(c.date(byAdding: .day, value: $0, to: Date())!), "Çok uzun vardiya adı") })]), forKey: ShiftSync.key)
        one(PackFace.week, "uzun", nil, Look1())
        ud.set("Mamak, Misket", forKey: "xCity"); ud.set(0, forKey: "cCode"); ud.set(4, forKey: "cTemp"); ud.removeObject(forKey: "cityIl")
        CityFace.testNight = true; for n in [CityFace.castle, CityFace.tomb] { one(n, "gece", nil, Look1()) }; CityFace.testNight = nil
        for (n, s) in [(0, 2500), (100, 2500), (1500, 2500), (2490, 2500), (2500, 2500), (4000, 2500)] { var w = WaterCardState(); w.ml = n; w.goal = s; lines.append("SU|\(n)|\(Water.value(w))|%\(w.percent)|\(WaterCardState(packed: w.packed) == w)") }
        func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date { c.date(from: DateComponents(year: y, month: m, day: d, hour: h))! }
        for d in [at(2026, 12, 31), at(2027, 1, 1), at(2027, 7, 2), at(2028, 12, 30)] { let v = PackFace.yearNumbers(d); lines.append("YIL|\(DayBell.text(d, "d MMM yyyy"))|%\(v.percent)|kalan \(v.left)") }
        for d in [at(2027, 1, 1), at(2027, 1, 7), at(2027, 1, 8), at(2027, 3, 1)] { lines.append("AY|\(DayBell.text(d, "d MMM"))|\(MonthSum.at[c.component(.month, from: MonthSum.month(d)) - 1])") }
        for (d, t) in [(at(2026, 12, 31, 23), "23"), (at(2027, 1, 1, 2), "02"), (at(2027, 1, 1, 8), "08")] { lines.append("GECE|\(t)|\(GoodNight.inside(d))|\(DayBell.text(GoodNight.day(d), "d MMM"))") }
        lines.append("ANI|\(Memory.text(.init(id: "", date: at(2024, 12, 31), day: ""), at(2026, 12, 31)))|\(Memory.text(.init(id: "", date: at(2023, 12, 29), day: ""), at(2026, 12, 31)))")
        for (n, l) in [(151, true), (60, true), (0, true)] where l { lines.append("CIKIS|\(n)|\(ExitClock.value(n))") }
    }
}
