import PhotosUI
import SwiftUI

private var violet: Color { ContentView.violet }

/// Fotoğraf albümü: fotoğraflar, ne zaman değişeceği, altındaki ad. Yönetici: Ali Kıyak
struct AlbumPage: View {
    @ObservedObject var m: Model
    @State private var list = Album.list
    @State private var every = Album.every
    @State private var named = Album.named
    @State private var picks: [PhotosPickerItem] = []
    @State private var loading = false
    @State private var rev = 0
    init(m: Model) { self.m = m }
    private func sync() { list = Album.list; rev += 1; PackFace.changed(PackFace.album) }
    var body: some View {
        Form {
            Section {
                ForEach(Array(list.enumerated()), id: \.element.id) { i, p in
                    HStack(spacing: 12) {
                        if let u = UIImage(contentsOfFile: Album.url(p.id).path)?.preparingThumbnail(of: CGSize(width: 120, height: 150)) { Image(uiImage: u).resizable().scaledToFill().frame(width: 48, height: 58).clipShape(RoundedRectangle(cornerRadius: 11)) }
                        TextField("Adını yaz (istersen)", text: Binding(get: { i < list.count ? list[i].name : "" }, set: { v in if i < list.count { list[i].name = String(v.prefix(24)); Album.list = list } }))
                            .submitLabel(.done).onSubmit { sync() }
                        if Album.at == i, rev >= 0 { Text("Şimdi").font(.footnote.weight(.semibold)).foregroundColor(violet) }
                        else { Button("Göster") { Album.at = i; sync() }.font(.footnote.weight(.medium)).buttonStyle(.borderless).tint(violet) }
                    }
                }.onDelete { x in for i in x { Album.remove(list[i].id) }; sync() }
                PhotosPicker(selection: $picks, maxSelectionCount: max(1, Album.most - list.count), matching: .images) { Label(loading ? "Ekleniyor…" : "Fotoğraf ekle", systemImage: "plus.circle.fill") }
                    .tint(violet).disabled(loading || list.count >= Album.most)
            } header: { Text("Fotoğraflar") } footer: { Text(list.isEmpty ? "En fazla \(Album.most) fotoğraf seç." : "Silmek için sola kaydır.") }
            Section("Ne zaman değişsin") {
                Picker("", selection: Binding(get: { every }, set: { every = $0; Album.every = $0 })) { Text("Her sabah").tag(0); Text("Haftada bir").tag(1); Text("Yalnız ben değiştireyim").tag(2) }.pickerStyle(.inline).labelsHidden()
            }
            Section {
                Toggle("Altta adı yazsın", isOn: Binding(get: { named }, set: { named = $0; Album.named = $0; sync() })).tint(violet)
            } footer: { Text("Fotoğraf değişince kadran saate bir kez yüklenir.") }
        }
        .onChange(of: picks) { p in
            guard !p.isEmpty else { return }
            loading = true
            Task {
                for it in p { if let d = try? await it.loadTransferable(type: Data.self), let im = UIImage(data: d) { await MainActor.run { let first = Album.list.isEmpty; Album.add(im); if first { Album.at = 0 } } } }
                await MainActor.run { picks = []; loading = false; sync() }
            }
        }
        .onDisappear { PackFace.changed(PackFace.album) }
    }
}

struct SpecialDaysPage: View {
    @State private var list = SpecialDays.list
    @State private var feasts = SpecialDays.feasts
    @State private var before = SpecialDays.before
    @State private var morning = SpecialDays.morning
    @State private var edit: SpecialDays.Day?
    init() {}
    private func save() { SpecialDays.list = list; PackFace.changed(PackFace.days) }
    private func row(_ icon: String, _ n: String, _ note: String, _ left: Int) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundColor(violet).frame(width: 26)
            VStack(alignment: .leading, spacing: 2) { Text(n).foregroundColor(.uiInk); Text(note).font(.subheadline).foregroundColor(.gray) }
            Spacer(); Text(DayBell.word(left)).fontWeight(.semibold).foregroundColor(violet)
        }
    }
    var body: some View {
        let mine = Set(list.map(\.id)), all = SpecialDays.all()
        Form {
            Section {
                ForEach(list) { d in
                    if let x = SpecialDays.next(d.day, d.month) { Button { edit = d } label: { row(SpecialDays.kinds[min(max(0, d.kind), 2)].1, d.name, DayBell.text(x) + " · her yıl", DayBell.left(x)) } }
                }.onDelete { list.remove(atOffsets: $0); save() }
                Button { edit = SpecialDays.Day() } label: { Label("Gün ekle", systemImage: "plus.circle.fill") }.tint(violet)
            } header: { Text("Senin günlerin") } footer: { Text(list.isEmpty ? "Doğum günü, evlilik yıl dönümü gibi." : "Değiştirmek için dokun, silmek için sola kaydır.") }
            Section {
                Toggle("Bayramlar da görünsün", isOn: Binding(get: { feasts }, set: { feasts = $0; SpecialDays.feasts = $0; PackFace.changed(PackFace.days) })).tint(violet)
                if feasts { ForEach(all.filter { !mine.contains($0.id) }) { n in row(n.icon, n.name, DayBell.text(n.date, "d MMMM yyyy") + (n.sure ? "" : " (yaklaşık)"), n.left) } }
            } header: { Text("Bayramlar") }
            Section {
                Toggle("1 gün önce", isOn: Binding(get: { before }, set: { before = $0; SpecialDays.before = $0 })).tint(violet)
                Toggle("O sabah 09:00", isOn: Binding(get: { morning }, set: { morning = $0; SpecialDays.morning = $0 })).tint(violet)
            } header: { Text("Haber versin") } footer: { Text("Kadranda en yakın üç gün yazar.") }
        }
        .sheet(item: $edit) { d in
            SpecialDayEdit(d: d) { x in if let i = list.firstIndex(where: { $0.id == x.id }) { list[i] = x } else { list.append(x) }; save() }
        }
    }
}
private struct SpecialDayEdit: View {
    @State var d: SpecialDays.Day
    let done: (SpecialDays.Day) -> Void
    @Environment(\.dismiss) private var dismiss
    private var date: Binding<Date> {
        Binding(get: { Calendar.current.date(from: DateComponents(year: 2028, month: d.month, day: d.day)) ?? Date() }, set: { let c = Calendar.current.dateComponents([.day, .month], from: $0); d.day = c.day ?? 1; d.month = c.month ?? 1 })
    }
    private static let months = Gallery.monthsTitle
    var body: some View {
        NavigationView {
            Form {
                TextField("Kimin ya da neyin günü", text: $d.name)
                Picker("Tür", selection: $d.kind) { ForEach(0..<3, id: \.self) { Text(SpecialDays.kinds[$0].0).tag($0) } }
                Picker("Ay", selection: $d.month) { ForEach(1...12, id: \.self) { Text(Self.months[$0 - 1]).tag($0) } }
                Picker("Gün", selection: $d.day) { ForEach(1...(d.month == 2 ? 29 : [4, 6, 9, 11].contains(d.month) ? 30 : 31), id: \.self) { Text("\($0)").tag($0) } }
            }
            .onChange(of: d.month) { m in d.day = min(d.day, m == 2 ? 29 : [4, 6, 9, 11].contains(m) ? 30 : 31) }
            .navigationTitle("Özel gün").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Kaydet") { d.name = d.name.trimmingCharacters(in: .whitespaces); done(d); dismiss() }.disabled(d.name.trimmingCharacters(in: .whitespaces).isEmpty) }
            }
        }.navigationViewStyle(.stack)
    }
}

struct QuickNotesPage: View {
    @State private var list = QuickNotes.list
    @State private var text = ""
    @State private var bell = QuickNotes.bell
    init() {}
    var body: some View {
        Form {
            Section {
                TextField("Örneğin: Ekmek ve süt al", text: $text, axis: .vertical).lineLimit(1...4)
                Button("Saate yaz") { QuickNotes.add(text); text = ""; list = QuickNotes.list; UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
                    .tint(violet).disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
            } footer: { Text("Siri ile: Kestirmeler'de \"Saate not\" eylemini bir kez ekle, sonra \"Hey Siri, Saate not\" de.") }
            if !list.isEmpty {
                Section("Notların") {
                    ForEach(list) { n in
                        HStack(alignment: .top, spacing: 12) {
                            Circle().fill(n.id == list.first?.id ? Color(red: 0.95, green: 0.72, blue: 0.02) : Color.gray.opacity(0.4)).frame(width: 12, height: 12).padding(.top, 5)
                            VStack(alignment: .leading, spacing: 2) { Text(n.text); Text((n.from.map { $0 + " · " } ?? "") + DayBell.text(n.at, "d MMMM HH:mm")).font(.footnote).foregroundColor(.gray) }
                            Spacer(minLength: 6)
                            ShareLink(item: n.text) { Image(systemName: "square.and.arrow.up") }.buttonStyle(.borderless).tint(violet).accessibilityLabel("Notu paylaş")
                            Button("Bitti") { QuickNotes.done(n.id); list = QuickNotes.list }.buttonStyle(.borderless).tint(violet)
                        }
                    }
                }
            }
            Section { NavigationLink("Eşinden not") { PartnerPage().navigationTitle("Eşinden not").navigationBarTitleDisplayMode(.inline) } } footer: { Text("Eşinin SMS ile yazdığı not saatine gelir. Paylaş düğmesiyle sen de ona not gönderirsin.") }
            Section {
                Toggle("Bildirim olarak da gelsin", isOn: Binding(get: { bell }, set: { bell = $0; QuickNotes.bell = $0 })).tint(violet)
            } footer: { Text("Not, Hızlı not kadranında durur. Başka kadran kullanıyorsan bunu aç, not saate bildirim olarak düşer.") }
        }
    }
}

struct PayDayPage: View {
    @State private var day = PayDay.day
    @State private var bell = PayDay.bell
    @State private var line = PayDay.line
    init() {}
    var body: some View {
        Form {
            Section {
                Picker("Her ayın kaçında", selection: Binding(get: { day }, set: { day = $0; PayDay.day = $0 })) { Text("Seç").tag(0); ForEach(1...31, id: \.self) { Text("\($0)").tag($0) } }
                if let s = PayDay.span(day) { HStack { Text("Sıradaki"); Spacer(); Text(DayBell.text(s.next, "d MMMM EEEE") + " · " + DayBell.word(DayBell.left(s.next))).foregroundColor(.gray) } }
            } footer: { Text("Hafta sonuna gelirse önceki cuma sayılır. Tutar sorulmaz.") }
            Section {
                Toggle("O sabah haber versin", isOn: Binding(get: { bell }, set: { bell = $0; PayDay.bell = $0 })).tint(violet)
                Toggle("Öbür kadranlarda da yazsın", isOn: Binding(get: { line }, set: { line = $0; PayDay.line = $0; Model.shared.render() })).tint(violet)
            } footer: { Text("İkincisi, yeri olan kadranlarda \"Hava güncellendi\" yazısının yerine \"Maaşa 8 gün\" yazar. Günde bir yükleme olur.") }
        }
    }
}

struct RamadanPage: View {
    @State private var on = (0..<3).map { Ramadan.bell($0) }
    @State private var always = Ramadan.always
    @State private var rev = 0
    init() {}
    var body: some View {
        let t = Prayer.times(Date()), d = Ramadan.day(), r = SpecialDays.religious("Ramazan")
        Form {
            Section {
                if let d = d { HStack { Text("Bugün"); Spacer(); Text("\(d) Ramazan").foregroundColor(.gray) } }
                else if let r = r { HStack { Text("Ramazan"); Spacer(); Text(DayBell.text(r.date, "d MMMM yyyy") + (r.sure ? "" : " (yaklaşık)") + " · " + DayBell.word(DayBell.left(r.date))).foregroundColor(.gray) } }
                HStack { Text("İmsak"); Spacer(); Text(t?[0] ?? "--:--").foregroundColor(.gray) }
                HStack { Text("İftar (akşam)"); Spacer(); Text(t?[4] ?? "--:--").foregroundColor(.gray) }
            } header: { Text("Bugünün vakitleri") } footer: { Text("Bulunduğun yere göre, Diyanet hesabıyla. Birkaç dakika farklı olabilir, ezanı esas al.") }.id(rev)
            Section("Haber versin") {
                ForEach(0..<3, id: \.self) { i in Toggle(Ramadan.bellNames[i], isOn: Binding(get: { on[i] }, set: { on[i] = $0; Ramadan.setBell(i, $0) })).tint(violet) }
            }
            Section {
                Toggle("Ramazan dışında da sayaç çalışsın", isOn: Binding(get: { always }, set: { always = $0; Ramadan.always = $0; Ramadan.plan() })).tint(violet)
            } footer: { Text("Kadranda Ramazan'da iftara ve sahura kalan süre, dışında Ramazan'a kalan gün yazar. Kalan süre 5 dakikada bir, son yarım saatte her dakika yenilenir.") }
        }
        .onAppear { if Prayer.times(Date()) == nil { Prayer.fetch { rev += 1 } } }
    }
}

/// Kadranın ayarlarında: kendi sayfasını açan düğme
struct PackFields: View {
    @ObservedObject var m: Model
    let accent: Color
    @State private var open = false
    var body: some View {
        let n = Gallery.name(m.d.template) ?? ""
        VStack(alignment: .leading, spacing: 8) {
            Button { open = true } label: {
                Label(n == PackFace.album ? "Fotoğraflarını seç" : n == PackFace.bill ? "Faturaları gör" : n + " ayarları", systemImage: n == PackFace.album ? "photo.on.rectangle" : "slider.horizontal.3").font(.system(size: 17, weight: .semibold)).frame(maxWidth: .infinity).frame(height: 48)
                    .background(RoundedRectangle(cornerRadius: 14).fill(accent)).foregroundColor(.white)
            }.buttonStyle(.plain)
        }
        .sheet(isPresented: $open) { PackSheet(name: n, m: m) }
    }
}
struct PackSheet: View {
    let name: String
    @ObservedObject var m: Model
    @Environment(\.dismiss) private var dismiss
    init(name: String, m: Model) { self.name = name; self.m = m }
    var body: some View { if name == PackFace.bill { MoneyView(m: m) } else { paged } }
    private var paged: some View {
        NavigationView {
            Group {
                switch name {
                case PackFace.album: AlbumPage(m: m)
                case PackFace.walk: WalkPage()
                case PackFace.trip: TripPage()
                case PackFace.days: SpecialDaysPage()
                case PackFace.fuel: CarDaysPage(m: m)
                case PackFace.note: QuickNotesPage()
                case PackFace.pay: PayDayPage()
                case PackFace.home: HomeWayPage()
                case PackFace.saying: SayingPage()
                case PackFace.jobs: WorkPlanPage()
                case PackFace.water: WaterPage()
                case PackFace.week: WeekPlanPage()
                case PackFace.year: Form { Text("Yılın ne kadarının geçtiğini gösterir. Günde bir kez yenilenir, ayarı yoktur.") }
                case PackFace.night: GoodNightPage()
                case PackFace.month: MonthPage()
                case PackFace.memory: MemoryPage()
                case PackFace.exit: ExitPage()
                case PackFace.agenda: AgendaPage(m: m)
                case PackFace.card: ProfilPage(.card)
                case PackFace.social: ProfilPage(.social)
                case PackFace.lock, PackFace.plain: ProfilPage(.lock)
                case PackFace.term: ProfilPage(.term)
                case PackFace.desk: ProfilPage(.desk)
                case PackFace.phone: ProfilPage(.phone)
                case PackFace.panel: CarPanelPage()
                case PackFace.gauge, PackFace.road, PackFace.garage, PackFace.pump, PackFace.tomb, PackFace.fort, PackFace.wheel: CarScenePage(name)
                case PackFace.blue: ProfilPage(.blue)
                case PackFace.pulse: GraphPage(pulse: true)
                case PackFace.stress: GraphPage(pulse: false)
                default: RamadanPage()
                }
            }
            .navigationTitle(name == PackFace.fuel ? "Araç günleri" : name).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
        }.navigationViewStyle(.stack)
    }
}
/// Araç günleri sayfasının üstünde: bu ayın yakıtı ve masrafı
struct CarCostSection: View {
    var body: some View {
        Section {
            if let d = CarCost.now {
                row("fuelpump.fill", "Yakıt", d.fills > 0 ? "\(d.fills) dolum" : "", CarCost.money(d.tl))
                row("road.lanes", "Gidilen yol", d.kurus > 0 ? "Km başına \(CarCost.per(d.kurus))" : "", d.km > 0 ? "\(d.km) km" : "—")
                if d.left > 0 { row("gauge", "Kalan yol", "LPG, tahmini", "\(d.left) km") }
                row("wrench.fill", "Öbür masraf", "", CarCost.money(d.other))
            } else { Text("Araçlarım'ın yeni sürümünü kurup Fatura Takip'i bir kez aç, rakamlar buraya gelir.").font(.subheadline).foregroundColor(.gray) }
        } header: { Text("Bu ay") } footer: { Text("Kayıtlar Araçlarım'dan gelir, orada değiştirilir.") }
    }
    private func row(_ icon: String, _ n: String, _ note: String, _ v: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundColor(violet).frame(width: 26)
            VStack(alignment: .leading, spacing: 2) { Text(n); if !note.isEmpty { Text(note).font(.subheadline).foregroundColor(.gray) } }
            Spacer(); Text(v).fontWeight(.medium)
        }
    }
}

/// Denetim görüntüleri: ayar-p5-<sayfa>
struct PackShot: View {
    let name: String
    init(name: String) {
        self.name = name
        FaceCheck.packSample()
    }
    var body: some View {
        switch name {
        case "ayar-p5album": AlbumPage(m: Model.shared)
        case "ayar-p5gun": SpecialDaysPage()
        case "ayar-p5arac": CarDaysPage(m: Model.shared)
        case "ayar-p5not": QuickNotesPage()
        case "ayar-p5maas": PayDayPage()
        default: RamadanPage()
        }
    }
}

extension FaceCheck {
    static func packSample() {
        let ud = UserDefaults.standard, today = DayBell.left(Date(), CarDays.date(0 + 1)!) + 1
        for p in Album.list { Album.remove(p.id) }
        for (f, n) in [("sehir_kale", "Ankara gezisi"), ("sehir_anit", ""), ("sehir_aksam", "Akşam")] {
            if let u = Bundle.main.url(forResource: f, withExtension: "jpg"), let im = UIImage(contentsOfFile: u.path) { Album.add(im); var l = Album.list; l[l.count - 1].name = n; Album.list = l }
        }
        Album.at = 0
        SpecialDays.list = [.init(name: "Örnek kişi", day: 12, month: 1, kind: 0), .init(name: "Çok uzun adlı evlilik yıl dönümümüz", day: 20, month: 1, kind: 1)]
        YakitKopru.deneme(.init(tl: 2450, other: 600, km: 1160, kurus: 211, left: 310, fills: 3, day: today)); CarCost.pull()
        QuickNotes.list = [.init(text: "Ekmek ve süt al, ustayı ara"), .init(text: "Kargoyu ver", at: Date().addingTimeInterval(-90000))]
        PayDay.day = 15
        ud.set("Mamak", forKey: "xIlce")
        ud.set([Prayer.dayKey(Date()): ["06:34", "08:05", "12:56", "15:14", "17:36", "19:02"], Prayer.dayKey(Date().addingTimeInterval(86400)): ["06:34", "08:05", "12:56", "15:15", "17:37", "19:03"]], forKey: "prTimes")
    }
    static func pack5(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        let ud = UserDefaults.standard
        for p in Album.list { Album.remove(p.id) }
        SpecialDays.list = []; QuickNotes.list = []; PayDay.day = 0; CarCost.data = nil; ud.removeObject(forKey: "prTimes")
        for n in PackFace.list.prefix(6) { one(n, "bos", nil, Look1()) }
        packSample()
        for n in PackFace.list.prefix(6) { one(n, "a", nil, Look1()) }
        one(PackFace.days, "yazi", nil, Look1(font: 6)); one(PackFace.ram, "zemin", nil, Look1(bg: 2))
        QuickNotes.list = [.init(text: "Yarın sabah erkenden servise git, yağ filtresini de sor, dönüşte eczaneden ilacı ve marketten ekmeği al")]
        one(PackFace.note, "uzun", nil, Look1())
        CarCost.data = .init(tl: 104_857, other: 9000, km: 12_345, kurus: 1234, left: 0, fills: 31, day: CarCost.data?.day ?? 0)
        one(PackFace.fuel, "buyuk", nil, Look1())
        // Ramazan: gündüz iftara, akşam sahura
        let c = Calendar.current
        func at(_ d: Int, _ h: Int, _ m: Int) -> Date { c.date(from: DateComponents(year: 2027, month: 2, day: d, hour: h, minute: m))! }
        for (tag, t) in [("iftar", at(19, 16, 9)), ("sahur", at(19, 22, 40)), ("son", at(19, 17, 58))] {
            ud.set([Prayer.dayKey(t): ["06:03", "07:30", "13:10", "16:00", "18:06", "19:30"], Prayer.dayKey(t.addingTimeInterval(86400)): ["06:02", "07:29", "13:10", "16:01", "18:07", "19:31"]], forKey: "prTimes")
            PackFace.testNow = t; one(PackFace.ram, tag, nil, Look1())
            let v = Ramadan.value(t); lines.append("RAMAZAN|\(tag)|gün \(Ramadan.day(t) ?? 0)|\(v.0) sa \(v.1) dk")
        }
        PackFace.testNow = nil
        lines.append("RAMAZAN|7 Şub: \(Ramadan.day(at(7, 12, 0)) ?? 0)|8 Şub: \(Ramadan.day(at(8, 12, 0)) ?? 0)|8 Mar: \(Ramadan.day(at(8 + 28, 12, 0)) ?? 0)|9 Mar: \(Ramadan.day(at(9 + 28, 12, 0)) ?? 0)")
        for n in ["Ramazan", "Ramazan Bayramı", "Kurban Bayramı"] { let a = SpecialDays.religious(n, at(1, 0, 0)), b = SpecialDays.religious(n, at(200, 0, 0)); lines.append("DİNİ|\(n)|\(a.map { DayBell.text($0.date, "d MMM yyyy") } ?? "-")|\(b.map { DayBell.text($0.date, "d MMM yyyy") + ($0.sure ? "" : "?") } ?? "-")") }
        for (d, day) in [(1, 15), (15, 15), (16, 15), (27, 31), (28, 1)] { let s = PayDay.span(day, at(d, 12, 0)); lines.append("MAAŞ|\(d) Şub, gün \(day)|son \(s.map { DayBell.text($0.last, "d MMM EEE") } ?? "-")|sonraki \(s.map { DayBell.text($0.next, "d MMM EEE") } ?? "-")") }
    }
}
