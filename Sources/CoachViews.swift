import PhotosUI
import SwiftUI

/// Pomodoro, Koşu programı ve Yapay zekâ kadranı sayfaları. Design: Ali Kıyak
enum ExtraPage: String, Identifiable { case pomodoro, run, ai; var id: String { rawValue } }

struct ExtraPageView: View {
    let page: ExtraPage
    @ObservedObject var m: Model
    @Environment(\.dismiss) private var dismiss
    init(page: ExtraPage, m: Model) { self.page = page; self.m = m }
    var body: some View {
        NavigationView {
            ScrollView {
                Group {
                    switch page {
                    case .pomodoro: PomodoroPage()
                    case .run: RunPage()
                    case .ai: AIFacePage(m: m, close: { dismiss() })
                    }
                }
                .padding(18)
            }
            .background(Color.uiPage.ignoresSafeArea())
            .navigationTitle(page == .pomodoro ? "Pomodoro" : page == .run ? "Koşu programı" : "Yapay zekâ kadranı").navigationBarTitleDisplayMode(.inline)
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
            if on {
                Button("Durdur") { Coach.stop(); msg = "Durduruldu, kadranın geri yükleniyor." }.buttonStyle(Pill(fill: Color(red: 0.75, green: 0.22, blue: 0.25)))
            } else {
                Button(working ? "Yükleniyor…" : "Başlat") { go(make) }.buttonStyle(Pill(fill: ContentView.violet)).disabled(working)
                Button("Dene: ekranlar 15 saniyede bir geçsin") { go { Coach.trial(kind) } }.buttonStyle(Pill()).disabled(working)
            }
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
            Text("Başlarken ve bitince saatte birer kez \"Yükseltiliyor\" çıkar, aradaki geçişlerde çıkmaz. Telefon saate yakın olmalı. Uygulamayı yukarı kaydırıp kapatırsan geçişler saate gitmez, telefon bildirimi gelir.").font(.footnote).foregroundColor(.gray)
        }
    }
}

private struct PomodoroPage: View {
    @ObservedObject private var track = CoachTracker.shared
    @AppStorage("pomoWork") private var work = 25
    @AppStorage("pomoRest") private var rest = 5
    @AppStorage("pomoLong") private var long = 15
    @AppStorage("pomoRounds") private var rounds = 4
    init() {}

    private var state: (text: String, sub: String, part: Double) {
        guard Coach.active, let p = Coach.plan, p.kind == .pomodoro, let i = p.index(track.now) else { return (String(format: "%d:00", work), "Çalışma 1 / \(rounds)", 1) }
        let left = max(0, Int(p.steps[i].end.timeIntervalSince(track.now).rounded(.up)))
        let from = i == 0 ? p.start : p.steps[i - 1].end
        return (String(format: "%d:%02d", left / 60, left % 60), p.steps[i].spoken, Double(left) / max(1, p.steps[i].end.timeIntervalSince(from)))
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
            if !Coach.active {
                Box {
                    Stepper("Çalışma: \(work) dk", value: $work, in: 5...90, step: 5)
                    Stepper("Kısa mola: \(rest) dk", value: $rest, in: 1...30)
                    Stepper("Uzun mola: \(long) dk", value: $long, in: 5...60, step: 5)
                    Stepper("Tur sayısı: \(rounds)", value: $rounds, in: 1...4)
                }
            }
            CoachControls(kind: .pomodoro) { Coach.pomodoro(Coach.pomo) }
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
            let im = UIImage(cgImage: Renderer.compose(AIFace.layout(d)).cgImage)
            DispatchQueue.main.async { pic = im }
        }
    }
    private var ready: Bool { AIFace.photo != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Box {
                Text("1. Ne istiyorsun?").foregroundColor(.gray)
                TextField("Örnek: yağmurlu şehir, neon ışıklar", text: $text, axis: .vertical).lineLimit(2...5).font(.system(size: 18)).focused($typing)
            }
            Box { Text("2. Tarz").foregroundColor(.gray); chips(AIFace.styles, style) { style = $0 } }
            Box { Text("3. Saatin yeri").foregroundColor(.gray); chips(AIFace.places, place) { place = $0; draw() } }
            Button("Tarifi kopyala, ChatGPT'yi aç") {
                typing = false
                UIPasteboard.general.string = AIFace.prompt(text.trimmingCharacters(in: .whitespacesAndNewlines), style, place)
                msg = "Tarif kopyalandı. ChatGPT'ye yapıştır, çıkan resmi Fotoğraflar'a kaydet, sonra buraya dönüp seç."
                ChatApp.open()
            }
            .buttonStyle(Pill()).disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            PhotosPicker(selection: $item, matching: .images) {
                Label(ready ? "4. Resmi değiştir" : "4. Resmi seç", systemImage: "photo").font(.callout).frame(maxWidth: .infinity).frame(height: 46)
                    .background(Capsule().fill(Color.tone(0.16))).foregroundColor(.uiInk)
            }
            WatchPic(image: pic, w: 190).frame(maxWidth: .infinity).padding(.vertical, 4)
            Button("Saate gönder") {
                guard let t = Gallery.all.first(where: { $0.name == AIFace.name })?.template else { return }
                m.d.aiPlace = place; m.d.aiRev = (m.d.aiRev ?? 0) + 1; m.d.template = t
                m.send(); close()
            }
            .buttonStyle(Pill(fill: ContentView.violet)).disabled(!ready || m.busy).opacity(ready ? 1 : 0.5)
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
            Text("Resmi ChatGPT yapar, uygulama yalnız tarifi hazırlar. Saat, tarih, hava ve pil resmin üstünde canlı durur. Kadran galeride \"\(AIFace.name)\" adıyla kalır.").font(.footnote).foregroundColor(.gray)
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
            ud.set(v, forKey: "cTemp")
            var d = Design(); d.template = t; d.aiPlace = i; d.showWxTime = false; d.showLoc = true; d.showMissed = true
            let L = Renderer.layout(d, photo: nil), size = Renderer.buildFile(d, photo: nil).count
            lines.append("KOC|yapay|\(i)|no=\(FaceNumber.of(t) ?? 0)|öğe=\(live(L))|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|küçültme=\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped.joined(separator: ","))")
            save(L, "koc-yapay-\(i)")
        }
        AIFace.testPhoto = nil
        reloads(&lines, only: [AIFace.name])
    }
}

/// ChatGPT'nin telefon uygulamasını açar; yüklü değilse internet sayfası açılır
enum ChatApp {
    static func open() {
        guard let app = URL(string: "chatgpt://chatgpt.com/"), let web = URL(string: "https://chatgpt.com/") else { return }
        UIApplication.shared.open(app, options: [:]) { ok in
            if !ok { UIApplication.shared.open(web) }
        }
    }
}
