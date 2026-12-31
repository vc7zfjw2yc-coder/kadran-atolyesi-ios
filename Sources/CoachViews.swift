import PhotosUI
import SwiftUI

/// Pomodoro, Koşu programı ve Yapay zekâ kadranı sayfaları. Yönetici: Ali Kıyak
enum ExtraPage: String, Identifiable { case pomodoro, run, ai, timers, workout, cardays, place, week, days, note, pay, ramadan, homeway, saying, jobs, festive, water, memory, exit, night, forget, partner; var id: String { rawValue } }

struct ExtraPageView: View {
    let page: ExtraPage
    @ObservedObject var m: Model
    @Environment(\.dismiss) private var dismiss
    init(page: ExtraPage, m: Model) { self.page = page; self.m = m }
    var body: some View {
        if let n = pack { PackSheet(name: n, m: m) }
        else if page == .cardays || page == .place || page == .festive || page == .forget || page == .partner {
            NavigationView {
                Group { if page == .cardays { CarDaysPage(m: m) } else if page == .festive { FestivePage(m: m) } else if page == .forget { PhoneLeftPage() } else if page == .partner { PartnerPage() } else { PlaceNotesPage() } }
                    .navigationTitle(page == .cardays ? "Araç günleri" : page == .festive ? "Özel gün süsü" : page == .forget ? "Telefonu unutma" : page == .partner ? "Eşinden not" : "Yer hatırlatma").navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
            }.navigationViewStyle(.stack)
        } else { scroll }
    }
    private var pack: String? {
        switch page { case .days: return PackFace.days; case .note: return PackFace.note; case .pay: return PackFace.pay; case .ramadan: return PackFace.ram; case .homeway: return PackFace.home; case .saying: return PackFace.saying; case .jobs: return PackFace.jobs; case .water: return PackFace.water; case .memory: return PackFace.memory; case .exit: return PackFace.exit; case .night: return PackFace.night; default: return nil }
    }
    private var scroll: some View {
        NavigationView {
            ScrollView {
                Group {
                    switch page {
                    case .pomodoro: PomodoroPage()
                    case .run: RunPage()
                    case .timers: TimersPage()
                    case .workout: WorkoutPage()
                    case .week: WeekPage()
                    case .cardays, .place, .days, .note, .pay, .ramadan, .homeway, .saying, .jobs, .festive, .water, .memory, .exit, .night, .forget, .partner: EmptyView()   // Form: kendi sayfasında
                    case .ai: AIFacePage(m: m, close: { dismiss() })
                    }
                }
                .padding(18)
            }
            .background(Color.uiPage.ignoresSafeArea())
            .navigationTitle(page == .pomodoro ? "Pomodoro" : page == .run ? "Koşu programı" : page == .timers ? "Sayaçlarım" : page == .week ? "Hafta özeti" : page == .workout ? "Egzersiz" : "Yapay zekâ kadranı").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
        }
    }
}

private struct Box<V: View>: View {
    @ViewBuilder var content: () -> V
    var body: some View {
        VStack(alignment: .leading, spacing: 10, content: content).padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
    }
}
private struct WatchPic: View {
    let image: UIImage?, w: CGFloat
    var body: some View {
        ZStack { Color.black; if let i = image { Image(uiImage: i).resizable() } else { ProgressView() } }
            .frame(width: w, height: w * 502 / 410).clipShape(RoundedRectangle(cornerRadius: w * 0.21))
    }
}

/// Başlat, durdur, dene ve titreşim: iki sayfada da aynı
private struct CoachControls: View {
    let kind: Coach.Kind
    let make: () -> Coach.Plan
    @ObservedObject private var track = CoachTracker.shared
    @AppStorage("coachBuzz") private var buzz = true
    @AppStorage("coachOn") private var on = false
    @State private var msg = ""
    @State private var working = false
    init(kind: Coach.Kind, make: @escaping () -> Coach.Plan) { self.kind = kind; self.make = make }

    private func go(_ p: @escaping () -> Coach.Plan) {
        working = true; msg = "Ekranlar saate yükleniyor, telefon saate yakın dursun."
        Coach.begin(p) { _, t in working = false; msg = t }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Box {
                Toggle("Geçişlerde saat titresin", isOn: $buzz).tint(ContentView.violet)
                Text("Saatte titreşim kapalıyken de titrer, öbür bildirimlerin sessiz kalır. Titrerken saatin kendi \"Buradayım\" ekranı açılır, Dur'a basınca bizim ekran görünür.").font(.footnote).foregroundColor(.gray)
            }
            if on, Coach.fixed {
                Button("Durdur") { Coach.stop(); msg = "Durduruldu, kadranın geri yükleniyor." }.buttonStyle(Pill(fill: Color(red: 0.75, green: 0.22, blue: 0.25)))
            } else {
                Button(working ? "Yükleniyor…" : "Başlat") { go(make) }.buttonStyle(Pill(fill: ContentView.violet)).disabled(working)
                Button(kind == .pomodoro ? "Saatte dene" : "Dene: ekranlar 15 saniyede bir geçsin") { go { kind == .pomodoro && Coach.countPomo ? Coach.countTrial(kind) : Coach.trial(kind) } }.buttonStyle(Pill()).disabled(working)
            }
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
            Text("Başlarken ve bitince saatte birer kez \"Yükseltiliyor\" çıkar, aradaki geçişlerde çıkmaz. Telefon saate yakın olmalı. Uygulamayı yukarı kaydırıp kapatırsan geçişler saate gitmez, telefon bildirimi gelir.").font(.footnote).foregroundColor(.gray)
        }
    }
}

struct PomodoroPage: View {
    @ObservedObject private var track = CoachTracker.shared
    @AppStorage("pomoWork") private var work = 25
    @AppStorage("pomoRest") private var rest = 5
    @AppStorage("pomoLong") private var long = 15
    @AppStorage("pomoRounds") private var rounds = 4
    init() {}

    private var state: (text: String, sub: String, part: Double) {
        guard Coach.active, let p = Coach.plan, p.kind == .pomodoro, let i = p.index(track.now) else { return (String(format: "%d:00", work), "Çalışma 1 / \(rounds)", 1) }
        let q = Coach.span(p, i), left = max(0, Int(q.to.timeIntervalSince(track.now).rounded(.down)))
        return (String(format: "%d:%02d", left / 60, left % 60), p.steps[i].spoken, Double(left) / max(1, q.to.timeIntervalSince(q.from)))
    }
    var body: some View {
        let s = state
        VStack(spacing: 12) {
            ZStack {
                Circle().stroke(Color.tone(0.2), lineWidth: 13)
                Circle().trim(from: 0, to: min(1, max(0, s.part))).stroke(ContentView.violet, style: StrokeStyle(lineWidth: 13, lineCap: .round)).rotationEffect(.degrees(-90))
                VStack(spacing: 2) {
                    Text(s.text).font(.system(size: 46, weight: .semibold)).monospacedDigit()
                    Text(s.sub).font(.system(size: 16)).foregroundColor(.gray)
                }
            }
            .frame(width: 200, height: 200).padding(.vertical, 10)
            if !Coach.fixed {
                Box {
                    Stepper("Çalışma: \(work) dk", value: $work, in: 5...90, step: 5)
                    Stepper("Kısa mola: \(rest) dk", value: $rest, in: 1...30)
                    Stepper("Uzun mola: \(long) dk", value: $long, in: 5...60, step: 5)
                    Stepper("Tur sayısı: \(rounds)", value: $rounds, in: 1...4)
                }
            }
            if !Coach.fixed { Box { HideTimerRow() }; Box { CountPicker(key: "pomoView") } }
            CoachControls(kind: .pomodoro) { Coach.countPomo && work <= 85 ? Coach.phase(Coach.phases(Coach.pomo), 0) : Coach.pomodoro(Coach.pomo) }
        }
    }
}

private struct RunPage: View {
    @ObservedObject private var track = CoachTracker.shared
    @AppStorage("runLevel") private var level = 0
    @AppStorage("runRoute") private var route = true
    init() {}

    private func bar() -> some View {
        let m = Coach.minutes(level), gray = Color.tone(0.45), run = Color(red: 1, green: 0.54, blue: 0.3), walk = Color(red: 0.31, green: 0.76, blue: 0.63)
        var parts: [(Int, Color, CGFloat)] = [(Coach.edge, gray, 20)]
        for _ in 0..<Coach.laps { parts.append((m.run, run, 30)); parts.append((m.walk, walk, 20)) }
        parts.append((Coach.edge, gray, 20))
        let total = CGFloat(Coach.total(level))
        return GeometryReader { g in
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(parts.indices, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 3).fill(parts[i].1).frame(width: max(2, (g.size.width - 2 * CGFloat(parts.count - 1)) * CGFloat(parts[i].0) / total), height: parts[i].2)
                }
            }
        }
        .frame(height: 30)
    }
    private func line(_ a: String, _ b: String) -> some View { HStack { Text(a); Spacer(); Text(b).foregroundColor(.gray) } }
    private func km(_ v: Double) -> String { String(format: "%.2f km", v / 1000).replacingOccurrences(of: ".", with: ",") }

    var body: some View {
        VStack(spacing: 12) {
            if Coach.active, let p = Coach.plan, p.kind == .run, let i = p.index(track.now) {
                let left = max(0, Int(p.steps[i].end.timeIntervalSince(track.now).rounded(.up)))
                Box {
                    Text(p.steps[i].spoken).font(.system(size: 19, weight: .semibold))
                    Text(String(format: "%d:%02d", left / 60, left % 60)).font(.system(size: 50, weight: .semibold)).monospacedDigit()
                    if route, !p.test { line("Mesafe", km(track.meters)) }
                }
            } else {
                Picker("Seviye", selection: $level) { ForEach(Coach.levels.indices, id: \.self) { Text(Coach.levels[$0]).tag($0) } }.pickerStyle(.segmented)
                Box {
                    let n = Coach.doneCount(level), m = Coach.minutes(level)
                    Text("\(Coach.week(level) + 1). hafta, \(Coach.total(level)) dakika").font(.system(size: 19, weight: .semibold))
                    Text(n >= 12 ? "Program bitti, son haftayı sürdürebilirsin" : "Bu hafta \(n % 3) / 3 antrenman yapıldı").foregroundColor(.gray)
                    bar()
                    line("Isınma yürüyüşü", "\(Coach.edge) dk")
                    line("Koş \(m.run) dk, yürü \(m.walk) dk", "\(Coach.laps) tur")
                    line("Soğuma yürüyüşü", "\(Coach.edge) dk")
                    if UserDefaults.standard.double(forKey: "runLastMeters") > 0 { line("Son koşu", km(UserDefaults.standard.double(forKey: "runLastMeters"))) }
                }
                Box { Toggle("Mesafeyi ve rotayı telefon kaydetsin", isOn: $route).tint(ContentView.violet) }
            }
            CoachControls(kind: .run) { Coach.running(level) }
            Text("Kalp, tansiyon ya da eklem rahatsızlığın varsa programa başlamadan doktoruna sor. Göğüs ağrısı ya da baş dönmesi olursa dur.").font(.footnote).foregroundColor(.gray)
        }
    }
}

private struct AIFacePage: View {
    @ObservedObject var m: Model
    let close: () -> Void
    @AppStorage("aiText") private var text = "Gece, karlı dağlar, göl kenarında sarı çadır"
    @AppStorage("aiStyle") private var style = 0
    @AppStorage("aiPlaceLast") private var place = 2
    @AppStorage("aiNight") private var night = false
    @AppStorage("aiNightFrom") private var from = 22 * 60
    @AppStorage("aiNightTo") private var to = 7 * 60
    @State private var dark: UIImage?
    @State private var item: PhotosPickerItem?
    @State private var pic: UIImage?
    @State private var msg = ""
    @FocusState private var typing: Bool
    init(m: Model, close: @escaping () -> Void) { self.m = m; self.close = close }

    private func chips(_ names: [String], _ on: Int, _ tap: @escaping (Int) -> Void) -> some View {
        HStack(spacing: 7) {
            ForEach(names.indices, id: \.self) { i in
                Button { tap(i) } label: {
                    Text(names[i]).font(.system(size: 14, weight: on == i ? .semibold : .regular)).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity).frame(height: 36)
                        .background(RoundedRectangle(cornerRadius: 11).fill(on == i ? ContentView.violet : Color.tone(0.22))).foregroundColor(on == i ? .white : .uiInk)
                }.buttonStyle(.plain)
            }
        }
    }
    private func draw() {
        var d = Design(); d.aiPlace = place
        DispatchQueue.global(qos: .userInitiated).async {
            let im = UIImage(cgImage: Renderer.compose(AIFace.layout(d)).cgImage), dk = UIImage(cgImage: Renderer.compose(AIFace.layout(d, dark: true)).cgImage)
            DispatchQueue.main.async { pic = im; dark = dk }
        }
    }
    private var ready: Bool { AIFace.photo != nil }
    private func clock(_ m: Binding<Int>) -> Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: m.wrappedValue / 60, minute: m.wrappedValue % 60, second: 0, of: Date()) ?? Date() }, set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
            m.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Box {
                Text("1. Ne istiyorsun?").foregroundColor(.gray)
                TextField("Örnek: yağmurlu şehir, neon ışıklar", text: $text, axis: .vertical).lineLimit(2...5).font(.system(size: 18)).focused($typing)
            }
            Box { Text("2. Tarz").foregroundColor(.gray); chips(AIFace.styles, style) { style = $0 } }
            Box { Text("3. Saatin yeri").foregroundColor(.gray); chips(AIFace.places, place) { place = $0; draw() } }
            Button("Tarifi kopyala, Gemini'yi aç") {
                typing = false
                UIPasteboard.general.string = AIFace.prompt(text.trimmingCharacters(in: .whitespacesAndNewlines), style, place)
                msg = "Tarif kopyalandı. Gemini'ye yapıştır, çıkan resmi Fotoğraflar'a kaydet, sonra buraya dönüp seç."
                ChatApp.open()
            }
            .buttonStyle(Pill()).disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            PhotosPicker(selection: $item, matching: .images) {
                Label(ready ? "4. Resmi değiştir" : "4. Resmi seç", systemImage: "photo").font(.callout).frame(maxWidth: .infinity).frame(height: 46)
                    .background(Capsule().fill(Color.tone(0.16))).foregroundColor(.uiInk)
            }
            Box {
                Toggle("Gece siyah zemine geçsin", isOn: $night).tint(ContentView.violet)
                if night {
                    DatePicker("Gece başlasın", selection: clock($from), displayedComponents: .hourAndMinute)
                    DatePicker("Gündüze dönsün", selection: clock($to), displayedComponents: .hourAndMinute)
                    Text("Bir kez yüklenir, sonra bu saatlerde yükleme olmadan değişir. Telefon saate yakın olmalı, uzaktaysa yaklaşınca değişir.").font(.footnote).foregroundColor(.gray)
                }
            }
            if night {
                HStack(spacing: 14) {
                    VStack(spacing: 6) { WatchPic(image: pic, w: 140); Text("Gündüz").font(.footnote).foregroundColor(.gray) }
                    VStack(spacing: 6) { WatchPic(image: dark, w: 140); Text("Gece").font(.footnote).foregroundColor(.gray) }
                }.frame(maxWidth: .infinity).padding(.vertical, 4)
            } else { WatchPic(image: pic, w: 190).frame(maxWidth: .infinity).padding(.vertical, 4) }
            Button("Saate gönder") {
                let face = night ? AIFace.dual : AIFace.name
                guard let t = Gallery.all.first(where: { $0.name == face })?.template else { return }
                m.d.aiPlace = place; m.d.aiRev = (m.d.aiRev ?? 0) + 1; m.d.template = t
                m.send(); close()
            }
            .buttonStyle(Pill(fill: ContentView.violet)).disabled(!ready || m.busy).opacity(ready ? 1 : 0.5)
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
            Text("Resmi Gemini yapar, uygulama yalnız tarifi hazırlar. Saat, tarih, hava ve pil resmin üstünde canlı durur. Kadran galeride \"\(AIFace.name)\" adıyla kalır.").font(.footnote).foregroundColor(.gray)
        }
        .onAppear { draw() }
        .onChange(of: item) { v in
            guard let v = v else { return }
            Task {
                if let data = try? await v.loadTransferable(type: Data.self), let im = UIImage(data: data), let jpg = im.downsized(maxSide: 1200).jpegData(compressionQuality: 0.9) {
                    try? jpg.write(to: AIFace.url)
                    await MainActor.run { msg = ""; draw() }
                } else { await MainActor.run { msg = "Bu resim açılamadı, başka bir resim seç." } }
            }
        }
    }
}

/// Sayaçlarım: her satır ayrı başlar, ayrı durur
struct TimersPage: View {
    @ObservedObject private var track = CoachTracker.shared
    @AppStorage("coachBuzz") private var buzz = true
    @AppStorage("coachOn") private var on = false
    @AppStorage("timNote") private var note = ""
    @AppStorage("timPhone") private var phone = true
    @AppStorage("timCard") private var card = true
    @AppStorage("timPair") private var pairId = ""
    @AppStorage("findAct") private var find = WatchFind.ring
    @AppStorage("musicAct") private var music = WatchFind.off
    @AppStorage("cameraAct") private var camera = WatchFind.off
    @AppStorage("timAlarm") private var alarm = false
    @AppStorage("timList") private var stored = Data()   // liste değişince sayfa yenilenir
    @State private var edit: MyTimer?
    @State private var working = false
    init() {}

    private func left(_ d: Date) -> String {
        let s = max(0, Int(d.timeIntervalSince(track.now).rounded(.down)))
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%02d:%02d", s / 60, s % 60)
    }
    private func row(_ t: MyTimer) -> some View {
        HStack(spacing: 12) {
            Button { if t.end == nil { edit = t } } label: {
                HStack(spacing: 12) {
                    Image(systemName: Timers.icons[t.icon % Timers.icons.count]).font(.system(size: 16, weight: .semibold)).foregroundColor(.white)
                        .frame(width: 34, height: 34).background(RoundedRectangle(cornerRadius: 9).fill(Timers.solid[t.color % Timers.solid.count]))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(t.name).font(.system(size: 17, weight: .medium)).foregroundColor(.uiInk).lineLimit(1)
                        Text("\(t.minutes) dk" + (t.end.map { ", kalan " + left($0) } ?? "")).font(.system(size: 14)).monospacedDigit().foregroundColor(.gray)
                    }
                    Spacer(minLength: 0)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            Button { if t.end == nil { Timers.start(t.id) } else { Timers.stop(t.id) } } label: {
                Text(t.end == nil ? "Başlat" : "Durdur").font(.system(size: 15, weight: .semibold)).foregroundColor(t.end == nil ? .white : .uiInk)
                    .padding(.horizontal, 15).frame(height: 36).background(Capsule().fill(t.end == nil ? ContentView.violet : Color.tone(0.22)))
            }.buttonStyle(.plain)
        }
        .padding(.horizontal, 14).frame(height: 62)
    }
    private func actRow(_ title: String, _ v: Binding<String>, _ none: String) -> some View {
        let all = Timers.list, known = [WatchFind.ring, WatchFind.off, WatchFind.workout, WatchFind.car]
        let safe = Binding<String>(get: { all.contains { $0.id == v.wrappedValue } || known.contains(v.wrappedValue) ? v.wrappedValue : none }, set: { v.wrappedValue = $0 })
        return HStack {
            Text(title).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Picker(title, selection: safe) {
                Text("Telefon çalsın").tag(WatchFind.ring)
                ForEach(all) { t in Text(t.name + " başlasın").tag(t.id) }
                Text("Egzersiz başlasın").tag(WatchFind.workout)
                Text("Araba oku çıksın").tag(WatchFind.car)
                Text("Bir şey olmasın").tag(WatchFind.off)
            }.labelsHidden().tint(ContentView.violet)
        }
    }
    var body: some View {
        let all = Timers.list, busy = all.contains { $0.end != nil }
        VStack(alignment: .leading, spacing: 12) {
            VStack(spacing: 0) {
                ForEach(all) { t in
                    if t.id != all.first?.id { Rectangle().fill(Color.tone(0.24)).frame(height: 0.7).padding(.leading, 60) }
                    row(t)
                }
            }
            .background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
            Button("Sayaç ekle") { edit = MyTimer() }.buttonStyle(Pill())
            if !note.isEmpty { Text(note).font(.footnote).foregroundColor(.orange) }
            Box { HideTimerRow() }
            Box { CountPicker(key: "timView") }
            Box {
                Toggle("Bitince saat titresin", isOn: $buzz).tint(ContentView.violet)
                Toggle("Bitince telefon da çalsın", isOn: $phone).tint(ContentView.violet)
                Toggle("Telefonun kilit ekranında göster", isOn: $card).tint(ContentView.violet)
                Picker("Yemek widget'ının sayacı", selection: Binding(get: { TimerCard.pair()?.id ?? "" }, set: { pairId = $0; TimerCard.sync() })) { ForEach(Timers.list) { Text($0.name).tag($0.id) } }.tint(ContentView.violet)
                Toggle("Telefon uzaktaysa saatin alarmı çalsın", isOn: $alarm).tint(ContentView.violet)
                Text("Sayaç başlayınca saate alarm da kurulur. Telefon yakındaysa bitince kapatılır, uzaktaysa saat en geç 1 dakika içinde kendisi çalar.").font(.footnote).foregroundColor(.gray)
            }
            Box {
                actRow("Saatte Telefonu bul'a basınca", $find, WatchFind.ring)
                Text("Sayaç ya da araba oku seçersen basınca başlar, yeniden basınca durur; telefon o zaman çalmaz. Telefon sessizdeyse çalmaz, yalnız bildirim görünür.").font(.footnote).foregroundColor(.gray)
                Divider()
                actRow("Saatte Müzik'i açınca", $music, WatchFind.off)
                actRow("Saatte Kamera'ya basınca", $camera, WatchFind.off)
                Text("Saatin hızlı menüsüne Müzik'i ya da Kamera'yı ekle, kısa yoldan basarsın. Kamera'da çekim tuşuna basman gerekebilir. İkisini de kendi işinde kullanıyorsan \"Bir şey olmasın\" kalsın.").font(.footnote).foregroundColor(.gray)
            }
            .onChange(of: alarm) { _ in TimerAlarm.resume() }
            .onChange(of: card) { v in TimerCard.on = v }
            .onChange(of: phone) { _ in Timers.notify(Timers.onWatch ? 25 : 0) }
            if !busy {
                if on, Coach.plan?.kind == .timers {
                    Button("Saatteki ekranı kapat") { Coach.stop() }.buttonStyle(Pill())
                } else if !on {
                    Button(working ? "Yükleniyor…" : "Saatte dene") {
                        working = true; note = "Deneme ekranları yükleniyor."
                        Coach.begin({ Coach.countTimers ? Coach.countTrial(.timers) : Coach.trial(.timers) }) { _, t in working = false; note = t }
                    }.buttonStyle(Pill()).disabled(working)
                }
            }
            NavigationLink { WatchSignalsPage() } label: {
                HStack { Text("Saatin kendi sayacını dene").foregroundColor(.uiInk); Spacer(); Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(.gray) }
                    .padding(14).background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
            }.buttonStyle(.plain)
            Text("Adını, süresini, simgesini değiştirmek ya da silmek için dururken üstüne dokun. Aynı anda en fazla \(Timers.most) sayaç çalışır. Sayaç başlatınca ve durdurunca saatte bir kez \"Yükseltiliyor\" çıkar, bitince çıkmaz. Uygulamayı yukarı kaydırıp kapatırsan saat titremez, telefona bildirim gelir.").font(.footnote).foregroundColor(.gray)
        }
        .onAppear { if !busy, !on { note = "" } }
        .sheet(item: $edit) { t in TimerEdit(t: t) }
    }
}

struct TimerEdit: View {
    @State var t: MyTimer
    @Environment(\.dismiss) private var dismiss
    init(t: MyTimer) { _t = State(initialValue: t) }
    private var old: Bool { Timers.list.contains { $0.id == t.id } }
    private var name: String { t.name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 12) {
                    Box {
                        Text("Adı").foregroundColor(.gray)
                        TextField("Örnek: Yumurta", text: Binding(get: { t.name }, set: { t.name = String($0.prefix(16)) })).font(.system(size: 19))
                    }
                    Box { Stepper("Süre: \(t.minutes) dk", value: $t.minutes, in: 1...600) }
                    Box {
                        Text("Simge").foregroundColor(.gray)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 10) {
                            ForEach(Timers.icons.indices, id: \.self) { i in
                                Button { t.icon = i } label: {
                                    Image(systemName: Timers.icons[i]).font(.system(size: 19)).foregroundColor(t.icon == i ? .white : .uiInk)
                                        .frame(width: 44, height: 44).background(RoundedRectangle(cornerRadius: 12).fill(t.icon == i ? Timers.solid[t.color % Timers.solid.count] : Color.tone(0.22)))
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                    Box {
                        Text("Renk").foregroundColor(.gray)
                        HStack(spacing: 14) {
                            ForEach(Timers.solid.indices, id: \.self) { i in
                                Button { t.color = i } label: {
                                    Circle().fill(Timers.solid[i]).frame(width: 34, height: 34).overlay(Circle().stroke(t.color == i ? Color.uiInk : Color.clear, lineWidth: 3))
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                    if old { Button("Sayacı sil") { Timers.delete(t.id); dismiss() }.buttonStyle(Pill(fill: Color(red: 0.75, green: 0.22, blue: 0.25))) }
                }.padding(18)
            }
            .background(Color.uiPage.ignoresSafeArea())
            .navigationTitle(old ? "Sayacı düzenle" : "Sayaç ekle").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Kaydet") { t.name = name; Timers.save(t); dismiss() }.disabled(name.isEmpty) }
            }
        }
    }
}

extension FaceCheck {
    /// (-sayaclar): sayaç ekranları, dosya boyu ve çizelge
    static func timers(_ lines: inout [String], _ dir: URL) {
        UserDefaults.standard.set(8, forKey: "cTemp"); UserDefaults.standard.set(3, forKey: "cCode")
        let now = Date(), f = DateFormatter(); f.dateFormat = "HH:mm:ss"
        func t(_ n: String, _ m: Double, _ i: Int, _ c: Int) -> MyTimer { MyTimer(id: n, name: n, minutes: Int(m), icon: i, color: c, end: now.addingTimeInterval(m * 60)) }
        let sets: [(String, [MyTimer])] = [("bir", [t("Yumurta", 7, 4, 0)]), ("iki", [t("Çay", 15, 0, 0), t("Fırın", 40, 1, 1)]),
                                          ("dort", [t("Çay", 15, 0, 0), t("Fırın", 15, 1, 1), t("Çamaşır makinesi", 90, 2, 2), t("İlaç", 90.5, 6, 5)])]
        for (n, a) in sets {
            let p = Coach.timers(a, now: now), d = Coach.file(p)
            lines.append("SAYAC|\(n)|ekran=\(p.screens.count)|resim=\(FaceBuilder.lastImageCount)|bayt=\(d.count)|" + p.steps.map { "\($0.screen) \(f.string(from: $0.end)) \($0.spoken)" }.joined(separator: " · "))
            for i in p.screens.indices { if let png = Coach.picture(p, i).pngData() { try? png.write(to: dir.appendingPathComponent("zz-say-\(n)-\(i).png")) } }
        }
        count(&lines, dir)
        let p = Coach.trial(.timers)
        lines.append("SAYAC|dene|" + p.steps.map { "\($0.screen) \(f.string(from: $0.end)) \($0.spoken)" }.joined(separator: " · "))
        // çalışma sırası: başlat, sınır, bitiş, durdur
        let old = UserDefaults.standard.data(forKey: "timList")
        UserDefaults.standard.removeObject(forKey: "timList")
        Timers.save(t("Beş", 5, 0, 0)); var b = Timers.list; for i in 0..<b.count { b[i].end = i < 4 ? now.addingTimeInterval(i == 0 ? -100 : 600) : nil }; Timers.list = b
        Timers.start("Beş")
        lines.append("SAYAC|sınır|çalışan=\(Timers.running.count)|\(Timers.note)")
        Timers.tick()
        lines.append("SAYAC|bitiş|çalışan=\(Timers.running.map { $0.name })")
        let act = UserDefaults.standard.string(forKey: "findAct")
        b = Timers.list; for i in 0..<b.count { b[i].end = nil }; Timers.list = b
        UserDefaults.standard.set("cay", forKey: "findAct")
        WatchFind.got(true); lines.append("SAYAC|telefonu bul|çalışan=\(Timers.running.map { $0.name })")
        WatchFind.got(true); lines.append("SAYAC|hemen ikinci sinyal|çalışan=\(Timers.running.map { $0.name })")
        Thread.sleep(forTimeInterval: 2.2); WatchFind.got(false); WatchFind.got(true)
        lines.append("SAYAC|yeniden basınca|çalışan=\(Timers.running.map { $0.name })|ses=\(Bundle.main.url(forResource: "sayac-alarm", withExtension: "wav") != nil)")
        // Müzik: başta kapalı, seçilince sayacı başlatır ve durdurur
        let run0 = Timers.running.count
        WatchFind.musicOpened(); lines.append("SAYAC|müzik kapalı|değişmedi=\(Timers.running.count == run0)")
        if let id = Timers.list.last(where: { $0.end == nil })?.id {
            UserDefaults.standard.set(id, forKey: "musicAct")
            WatchFind.musicOpened(); lines.append("SAYAC|müzik başlat=\(Timers.running.contains { $0.id == id })")
            WatchFind.musicOpened(); lines.append("SAYAC|müzik hemen ikinci=\(Timers.running.contains { $0.id == id })")
            Thread.sleep(forTimeInterval: 4.2); WatchFind.musicOpened(); lines.append("SAYAC|müzik durdur=\(!Timers.running.contains { $0.id == id })")
            UserDefaults.standard.removeObject(forKey: "musicAct")
            UserDefaults.standard.set(id, forKey: "cameraAct")
            let n = Date(), on = { Timers.running.contains { $0.id == id } }
            WatchFind.cameraUsed(now: n); WatchFind.cameraUsed(now: n.addingTimeInterval(9)); WatchFind.cameraUsed(now: n.addingTimeInterval(20))
            lines.append("SAYAC|kamera üç sinyal tek basış=\(on())")
            WatchFind.cameraUsed(now: n.addingTimeInterval(40)); lines.append("SAYAC|kamera durdur=\(!on())")
            UserDefaults.standard.removeObject(forKey: "cameraAct")
        }
        UserDefaults.standard.set(act, forKey: "findAct")
        Timers.delete("Beş"); lines.append("SAYAC|silme|\(Timers.list.map { $0.name })")
        UserDefaults.standard.set(old, forKey: "timList")
    }
}

extension FaceCheck {
    /// (-kocluk): Pomodoro, koşu ve yapay zekâ kadranı: resim, öğe sayısı, dosya boyu, zaman çizelgesi
    static func coach(_ lines: inout [String], _ dir: URL) {
        let ud = UserDefaults.standard
        func save(_ L: Renderer.Layout, _ n: String) { if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-\(n).png")) } }
        func live(_ L: Renderer.Layout) -> Int { let b = Renderer.bakeSet(L); return L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count }
        ud.set(8, forKey: "cTemp"); ud.set(3, forKey: "cCode")
        let f = DateFormatter(); f.dateFormat = "HH:mm:ss"
        for (n, p) in [("pomo", Coach.pomodoro(Coach.pomo)), ("kosu0", Coach.running(0)), ("kosu2", Coach.running(2)), ("dene", Coach.trial(.run))] {
            lines.append("KOC|\(n)|ekran=\(p.screens.count)|" + p.steps.map { "\($0.screen) \(f.string(from: $0.end)) \($0.spoken)" }.joined(separator: " · "))
            let L = Coach.layout(p, at: 0), d = Coach.file(p)
            lines.append("KOC|\(n)|öğe=\(live(L))|resim=\(FaceBuilder.lastImageCount)|bayt=\(d.count)")
            if n != "dene" { for i in p.screens.indices { save(Coach.layout(p, at: i), "koc-\(n)-\(i)") } }
        }
        ud.set(-12, forKey: "cTemp"); save(Coach.layout(Coach.pomodoro(Coach.pomo), at: 7), "koc-soguk")
        // hava paketi: değer yerine oturuyor mu
        let raw: [UInt8] = [0x1d, 6, 1, 3, 9, 5, 12, 0]
        ud.set(true, forKey: "coachOn"); ud.set(7, forKey: "coachVal")
        lines.append("KOC|paket|\(LiveText.patch(raw, LiveText.State()))|kapalı=\(FaceAlert.blocking)")
        ud.set(false, forKey: "coachOn")
        lines.append("KOC|paket kapalı|\(LiveText.patch(raw, LiveText.State()))|kapalı=\(FaceAlert.blocking)")
        // yapay zekâ kadranı: ayrıntılı bir resimle (dosya sınırı için zor durum)
        if let u = Bundle.main.url(forResource: "hw_gunduz_parcali", withExtension: "jpg") { AIFace.testPhoto = UIImage(contentsOfFile: u.path) }
        guard let t = Gallery.all.first(where: { $0.name == AIFace.name })?.template else { lines.append("KOC|yapay|YOK"); return }
        for (i, v) in [8, -12, 24].enumerated() {
            ud.set(v, forKey: "cTemp"); ud.set(Date(), forKey: "xAt")
            var d = Design(); d.template = t; d.aiPlace = i; d.showWxTime = false; d.showLoc = true; d.showMissed = true
            let L = Renderer.layout(d, photo: nil), size = Renderer.buildFile(d, photo: nil).count
            lines.append("KOC|yapay|\(i)|no=\(FaceNumber.of(t) ?? 0)|öğe=\(live(L))|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|küçültme=\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped.joined(separator: ","))|damga=\(WxStamp.isStamped(L))")
            save(L, "koc-yapay-\(i)")
        }
        if let t2 = Gallery.all.first(where: { $0.name == AIFace.dual })?.template {
            for (i, v) in [8, -12, 24].enumerated() {
                ud.set(v, forKey: "cTemp")
                var d = Design(); d.template = t2; d.aiPlace = i; d.showWxTime = false; d.showLoc = true; d.showMissed = true
                for (k, on) in [false, true].enumerated() {
                    NightSwitch.demo = on
                    let L = Renderer.layout(d, photo: nil), size = Renderer.buildFile(d, photo: nil).count
                    lines.append("KOC|gece|\(i)\(k)|no=\(FaceNumber.of(t2) ?? 0)|öğe=\(live(L))|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|küçültme=\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped.joined(separator: ","))|gece=\(LiveText.state(L).night)|paket=\(LiveText.patch(raw, LiveText.state(L)))")
                    save(L, "koc-gece-\(i)\(k)")
                }
            }
            NightSwitch.demo = nil
            lines.append("KOC|gece saatleri|" + [(1319, 1320, 420), (1320, 1320, 420), (30, 1320, 420), (420, 1320, 420), (700, 600, 720), (720, 600, 720), (5, 60, 60)].map { "\(NightSwitch.night($0.0, $0.1, $0.2))" }.joined(separator: ","))
        } else { lines.append("KOC|gece|YOK") }
        lines.append("KOC|parlaklık|" + [(720, true), (1200, false), (1330, false), (420, true), (400, true)].map { "\(WatchLight.part($0.0, day: $0.1, 1320, 420))" }.joined(separator: ","))
        AIFace.testPhoto = nil
        reloads(&lines, only: [AIFace.name, AIFace.dual])
    }
}

/// Gemini'nin telefon uygulamasını açar; yüklü değilse internet sayfası açılır
enum ChatApp {
    static func open() {
        guard let app = URL(string: "googlegemini://"), let web = URL(string: "https://gemini.google.com/app") else { return }
        UIApplication.shared.open(app, options: [:]) { ok in
            if !ok { UIApplication.shared.open(web) }
        }
    }
}
