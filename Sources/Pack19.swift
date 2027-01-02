import AppIntents
import SwiftUI

/// On dokuzuncu paket (2.1.2027): ortak tema. Bir temaya basınca saate kadranı gider, telefonun kilit ekranı aynı resme geçer.
/// iPhone duvar kâğıdını yalnız Kestirmeler değiştirebildiği için bir kez "Ortak tema" adlı kestirme kurulur.
/// Fotoğraflar: kumsal Owen Au (CC BY 3.0), Ankara Kalesi Diego Delso (CC BY-SA 4.0); kırpıldı, gökyüzü uzatıldı. Yönetici: Ali Kıyak
struct ThemePair: Identifiable {
    let id: Int, name: String, face: String, file: String?
    static let all = [ThemePair(id: 0, name: "Kumsal", face: PackFace.beach, file: "duvar_kumsal"), ThemePair(id: 1, name: "Ankara Kalesi", face: PackFace.fortNight, file: "duvar_kale"), ThemePair(id: 2, name: "Siyah ve bej", face: PackFace.agenda, file: nil),
        ThemePair(id: 3, name: "Palmiye", face: PackFace.palm, file: "duvar_palmiye"), ThemePair(id: 4, name: "Yaprak saat", face: PackFace.flip, file: "duvar_yaprak"), ThemePair(id: 5, name: "Siyah beyaz tünel", face: PackFace.tunnel, file: "duvar_siyahbeyaz"), ThemePair(id: 6, name: "Kündekâri", face: PackFace.carved, file: "duvar_kundekari"),
        ThemePair(id: 7, name: "Kapadokya", face: PackFace.balloon, file: "duvar_kapadokya"), ThemePair(id: 8, name: "Galata", face: PackFace.galata, file: "duvar_galata"), ThemePair(id: 9, name: "Yıldızlı göl", face: PackFace.lake, file: "duvar_gol"), ThemePair(id: 10, name: "Karlı orman", face: PackFace.snow, file: "duvar_orman")]
    /// Sayfadaki sıra: yeniler önce
    static let shown = Array(all.dropFirst(3)) + Array(all.prefix(3))
    static let shortcut = "Ortak tema"
    private static var ud: UserDefaults { .standard }
    static var current: ThemePair? { get { (ud.object(forKey: "ortakTema") as? Int).flatMap { i in all.first { $0.id == i } } } set { ud.set(newValue?.id, forKey: "ortakTema") } }
    /// Kestirme bir kez sorunsuz çalıştı
    static var ready: Bool { get { ud.bool(forKey: "ortakKurulu") } set { ud.set(newValue, forKey: "ortakKurulu") } }
    /// Telefon ne zaman değişsin: hemen (Kestirmeler bir an açılır) ya da uygulamadan çıkınca (kişisel otomasyon, sessiz)
    static var quiet: Bool { get { ud.bool(forKey: "ortakSessiz") } set { ud.set(newValue, forKey: "ortakSessiz") } }
    /// Kestirmeden dönünce kadran da gidecek mi
    private static var sendAfter = false
    static var changed: (() -> Void)?
    /// Kurulum denenmemiş: yalnız saat değişti, sayfa söyler
    static var hint: (() -> Void)?

    var wall: UIImage {
        if let f = file, let u = Bundle.main.url(forResource: f, withExtension: "jpg"), let i = UIImage(contentsOfFile: u.path) { return i }
        let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: 1170, height: 2532), format: f).image { c in UIColor.black.setFill(); c.fill(CGRect(x: 0, y: 0, width: 1170, height: 2532)) }
    }
    var template: Int? { Gallery.all.first { $0.name == face }?.template }
    static func runURL() -> URL? {
        var c = URLComponents(string: "shortcuts://x-callback-url/run-shortcut")
        c?.queryItems = [URLQueryItem(name: "name", value: shortcut), URLQueryItem(name: "x-success", value: "kadranatolyesi://ortaktema?ok=1"), URLQueryItem(name: "x-cancel", value: "kadranatolyesi://ortaktema?ok=0"), URLQueryItem(name: "x-error", value: "kadranatolyesi://ortaktema?ok=0")]
        return c?.url
    }
    /// Temayı uygula: önce telefon (Kestirmeler açılıp döner), sonra saat
    func apply(_ m: Model) {
        guard let t = template else { return }
        ThemePair.current = self
        ThemeShare.push()
        m.d.template = t; m.render()
        if ThemePair.quiet { ThemePair.watch() } else if ThemePair.ready, let u = ThemePair.runURL() {
            ThemePair.sendAfter = true
            UIApplication.shared.open(u) { ok in if !ok { ThemePair.sendAfter = false; ThemePair.watch() } }
        } else { ThemePair.watch(); ThemePair.hint?() }
        ThemePair.changed?()
    }
    static func watch() { let m = Model.shared; guard !m.busy else { return }; m.send() }
    static func back(_ url: URL) -> Bool {
        guard url.host == "ortaktema" else { return false }
        let ok = url.query?.contains("ok=1") ?? false
        ready = ok
        if sendAfter { sendAfter = false; watch() }
        if !ok { Model.shared.status = "Duvar kâğıdı değişmedi. Ortak tema sayfasındaki kurulumu kontrol et."; Model.shared.statusColor = Color.badText }
        changed?()
        return true
    }

    // MARK: Kale gecesi kadranı
    static func fortFace() -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, t = Templates.now(), white = UIColor.white, soft = Draw.rgb(225, 228, 238), bg = Bitmap(W, H)
        bg.draw(PicFace.pic("kale_bg"), 0, 0)
        var L = Renderer.Layout(bg: bg)
        let hf = PackFace.sys(88, .semibold), hd = Draw.Digits(hf, white), gap = 22, x0 = 205 - (4 * hd.w + gap) / 2, base = 144
        L.items.append(hd.item(x0, base, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(hd.item(x0 + 2 * hd.w + gap, base, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.2, 0.74] as [CGFloat] { Draw.dot(bg.ctx, CGFloat(x0 + 2 * hd.w) + CGFloat(gap) / 2, CGFloat(base) - hf.capHeight * q, 5.2, 5.2, white) }
        PackFace.day(&L, 23, 188, true, soft, .medium, first: true)
        // derece ve hava yazısı
        let f = PackFace.sys(23, .medium), dd = Draw.Digits(f, soft), deg = Int(ceil(Renderer.advance(f, "°"))), it = dd.item(162 - deg, 224, Weather.typeTemp, Align.right, UserDefaults.standard.object(forKey: "cTemp") as? Int ?? 21)
        it.tag = "sabit_hava"
        L.items.append(it)
        Renderer.drawText(bg, "°", f, CGFloat(162 - deg), 224, soft)
        let w = Int(ceil(GlassWx.words.values.map { Renderer.advance(f, $0) }.max() ?? 150)) + 4
        var both: [String: Bitmap] = [:]
        for (k, s) in GlassWx.words { let b = Bitmap(w, 34); Renderer.drawText(b, s, f, 2, 25, soft); both[k] = b }
        L.items.append(Renderer.Item(5, GlassWx.live.compactMap { both[$0] }, 172, 224 - 25, type: Weather.typeIcon, sample: WxStamp.nowSlot))
        return L
    }
}

/// Kilit ekranı resmi: temanın fotoğrafı, istenirse üstünde güncel hava ve gün
enum ThemeLock {
    private static var ud: UserDefaults { .standard }
    static var on: Bool { get { ud.object(forKey: "ortakHava") as? Bool ?? true } set { ud.set(newValue, forKey: "ortakHava") } }
    private static var keep: WeatherFetcher?
    /// Hava 40 dakikadan eskiyse yenilenir; 14 saniyede gelmezse eldekiyle çizilir
    @MainActor static func fresh() async {
        if let at = ud.object(forKey: "xAt") as? Date, Date().timeIntervalSince(at) < 2400 { return }
        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
            var open = true
            func end() { if open { open = false; keep = nil; c.resume() } }
            let w = WeatherFetcher(); keep = w
            w.fetch { _, _ in DispatchQueue.main.async { end() } }
            DispatchQueue.main.asyncAfter(deadline: .now() + 14) { end() }
        }
    }
    static func data() -> ThemeData {
        var d = ThemeData()
        d.city = (ud.string(forKey: "xCity") ?? "").components(separatedBy: ",").first ?? ""
        d.ok = ud.object(forKey: "cTemp") != nil
        d.temp = ud.integer(forKey: "cTemp"); d.hi = ud.integer(forKey: "dHi"); d.lo = ud.integer(forKey: "dLo")
        d.icon = ThemeData.icon(ud.object(forKey: "cCode") as? Int ?? 2, WeatherFetcher.dayNow)
        d.word = GlassWx.words[d.icon] ?? ""; d.battery = nil
        d.days = ThemeFace.days().map { ($0.0, $0.1, Int($0.2.replacingOccurrences(of: "°", with: "")) ?? 0) }
        return d
    }
    @MainActor static func image(_ t: ThemePair, _ d: ThemeData) -> UIImage {
        let w = t.wall
        let v = ThemeCard(theme: t.id, alarm: "", data: d, lock: true).environment(\.locale, Locale(identifier: "tr_TR"))
        let r = ImageRenderer(content: v); r.scale = 1170 / 410
        guard let top = r.uiImage else { return w }
        let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: 1170, height: 2532), format: f).image { _ in
            w.draw(in: CGRect(x: 0, y: 0, width: 1170, height: 2532))
            top.draw(in: CGRect(x: 0, y: 0, width: 1170, height: 1170 * top.size.height / top.size.width))
        }
    }
}

/// Kestirmeler için: seçili ortak temanın duvar kâğıdı
struct ThemeWallIntent: AppIntent {
    static var title: LocalizedStringResource = "Ortak temanın resmi"
    static var description = IntentDescription("Kadran Atölyesi'nde seçtiğin ortak temanın duvar kâğıdını verir. Arkasına duvar kâğıdını ayarlayan eylemi ekle.")
    static var openAppWhenRun = false
    @Parameter(title: "Yalnız fotoğraf", description: "Açıkken hava ve tarih yazılmaz. Ana ekran için kullan.", default: false) var plain: Bool
    @MainActor func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        let t = ThemePair.current ?? ThemePair.all[0]
        var i = t.wall
        if ThemeLock.on, !plain { await ThemeLock.fresh(); i = ThemeLock.image(t, ThemeLock.data()) }
        return .result(value: IntentFile(data: i.jpegData(compressionQuality: 0.92) ?? Data(), filename: "ortak-tema.jpg", type: .jpeg))
    }
}

struct ThemePairPage: View {
    @ObservedObject var m: Model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var now = ThemePair.current?.id
    @State private var ready = ThemePair.ready
    @State private var faces: [Int: UIImage] = [:]
    @State private var walls: [Int: UIImage] = [:]
    @State private var open = false
    @State private var saved = ""
    @State private var tell = false
    @State private var quiet = ThemePair.quiet
    @State private var wx = ThemeLock.on
    @State private var lockPic: UIImage?
    private let steps = ["Kestirmeler'i aç, sağ üstteki + işaretine bas.",
                         "Aramaya Ortak tema yaz, \"Ortak temanın resmi\" eylemine bas.",
                         "Aramaya duvar kâğıdı yaz, duvar kâğıdı fotoğrafını ayarlayan eyleme bas.",
                         "Soluk yazan Duvar Kâğıdı'na bas, kullandığın duvar kâğıdını seç. Ekran olarak Kilitli Ekran'ı seç.",
                         "Yanındaki oka bas; Önizlemeyi Göster, Nesneye Kadar Kırp ve Okunurluk Bulanıklığı'nı kapat.",
                         "En üstteki ada bas, Adını Değiştir de, Ortak tema yaz. Bitti'ye bas.",
                         "Buraya dön, Kurulumu dene'ye bas. İzin sorarsa İzin Ver de."]
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) { ForEach(ThemePair.shown) { t in card(t) } }
                    if !m.status.isEmpty { Text(m.status).font(.footnote).foregroundColor(m.statusColor).frame(maxWidth: .infinity, alignment: .leading) }
                    setup
                    when
                    lockCard
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Ana ekrana da koy").font(.headline)
                        Text("Ana ekranda boş yere basılı tut, Düzenle › Widget Ekle › Kadran Atölyesi › Ortak tema. Tema değişince widget da değişir.").font(.footnote).foregroundColor(.gray)
                        ThemeCard(theme: now ?? 3, alarm: PhoneAlarm.next().map { PhoneAlarm.text($0) } ?? "Yok", data: .sample).frame(width: 236, height: 247).clipShape(RoundedRectangle(cornerRadius: 24)).frame(maxWidth: .infinity)
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
                    Text("Fotoğraflar (Wikimedia, kırpıldı): Owen Au, Diego Delso, Senur senadeera, Klaus Wessel, Mustafa Duman, cankurtaran, Nevit Dilmen, Giles Laurent, Dreamy Pixel. CC BY ve CC BY-SA.").font(.caption2).foregroundColor(.gray)
                }
                .padding(18)
            }
            .navigationTitle("Ortak tema")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("Kapat") { dismiss() } } }
        }
        .alert("Telefon değişmedi", isPresented: $tell) {
            Button("Kurulumu dene") { if let u = ThemePair.runURL() { openURL(u) } }
            Button("Yalnız saat değişsin", role: .cancel) { }
        } message: { Text("Ortak tema kestirmesini kurduysan bir kez denemen yeter. Sonra telefon ve saat birlikte değişir.") }
        .onAppear { open = !ready; ThemePair.hint = { tell = true }; ThemePair.changed = { now = ThemePair.current?.id; ready = ThemePair.ready; draw() }; load(); draw() }
    }
    private func card(_ t: ThemePair) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Group { if let w = walls[t.id] { Image(uiImage: w).resizable().scaledToFill() } else { Color.black } }.frame(width: 54, height: 116).clipShape(RoundedRectangle(cornerRadius: 11)).overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.tone(0.3), lineWidth: 2))
                Group { if let f = faces[t.id] { Image(uiImage: f).resizable().scaledToFill() } else { Color.black } }.frame(width: 76, height: 93).clipShape(RoundedRectangle(cornerRadius: 20)).overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.tone(0.3), lineWidth: 2))
            }
            HStack(spacing: 5) {
                if now == t.id { Image(systemName: "checkmark.circle.fill").foregroundColor(.green) }
                Text(t.name).font(.system(size: 16, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            HStack(spacing: 12) {
                Button { t.apply(m) } label: { Text(now == t.id ? "Yeniden" : "Uygula").font(.system(size: 15, weight: .semibold)).padding(.horizontal, 16).padding(.vertical, 9).background(Capsule().fill(ContentView.violet)).foregroundColor(.white) }.buttonStyle(.plain).disabled(m.busy)
                Button { save(t) } label: { Image(systemName: saved == t.name ? "checkmark" : "square.and.arrow.down").font(.system(size: 17, weight: .medium)).frame(width: 34, height: 34) }.buttonStyle(.plain).foregroundColor(ContentView.violet).accessibilityLabel("Duvar kâğıdını fotoğraflara kaydet")
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
    }
    private var setup: some View {
        VStack(alignment: .leading, spacing: 12) {
            DisclosureGroup(ready ? "Telefon kurulumu tamam" : "Telefon kurulumu (bir kez)", isExpanded: $open) {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(steps.indices, id: \.self) { i in HStack(alignment: .top, spacing: 12) { Text("\(i + 1)").fontWeight(.semibold).foregroundColor(ContentView.violet).frame(width: 18); Text(steps[i]).fixedSize(horizontal: false, vertical: true) } }
                    HStack(spacing: 18) {
                        Button("Kestirmeler'i aç") { if let u = URL(string: "shortcuts://create-shortcut") { openURL(u) } }
                        Button("Kurulumu dene") { if ThemePair.current == nil { ThemePair.current = ThemePair.all[0] }; if let u = ThemePair.runURL() { openURL(u) } }
                    }.font(.system(size: 16, weight: .semibold)).tint(ContentView.violet)
                }.padding(.top, 12)
            }.tint(ContentView.violet)
            Text("Kurmazsan yalnız saat değişir. Resmi kaydet, duvar kâğıdını elle koymak içindir.").font(.footnote).foregroundColor(.gray)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
    }
    private let quietSteps = ["Önce yukarıdaki kurulumu bitir.",
                              "Kestirmeler'de alttaki Otomasyon'a bas, + işaretine bas.",
                              "Uygulama'yı seç. Uygulama olarak Kadran Atölyesi'ni seç.",
                              "Kapatıldığında'yı işaretle, Açıldığında'nın işaretini kaldır. Hemen Çalıştır'ı seç, İleri'ye bas.",
                              "Listeden Ortak tema kestirmesini seç."]
    private var when: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Telefon ne zaman değişsin").font(.headline)
            Picker("Telefon ne zaman değişsin", selection: $quiet) { Text("Hemen").tag(false); Text("Uygulamadan çıkınca").tag(true) }
                .pickerStyle(.segmented).labelsHidden()
                .onChange(of: quiet) { v in ThemePair.quiet = v }
            if quiet {
                ForEach(quietSteps.indices, id: \.self) { i in HStack(alignment: .top, spacing: 12) { Text("\(i + 1)").fontWeight(.semibold).foregroundColor(ContentView.violet).frame(width: 18); Text(quietSteps[i]).fixedSize(horizontal: false, vertical: true) } }
                Text("Otomasyon açıkken uygulamadan her çıkışta temanın resmi konur. Kendi resmini kullanmak istersen otomasyonu kapat.").font(.footnote).foregroundColor(.gray)
            } else { Text("Kestirmeler bir an açılır, sonra buraya döner.").font(.footnote).foregroundColor(.gray) }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
    }
    private let hourSteps = ["Kestirmeler'de Otomasyon'a bas, + işaretine bas, Günün Saati'ni seç.",
                             "Saati 07:00 yap. Günlük ve Hemen Çalıştır'ı seç, İleri'ye bas.",
                             "Listeden Ortak tema kestirmesini seç.",
                             "Aynısını 12:00, 18:00 ve 00:01 için de yap. 00:01, yeni günün tarihi içindir."]
    private var lockCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Kilit ekranında hava yazsın", isOn: $wx).font(.headline).tint(ContentView.violet).onChange(of: wx) { v in ThemeLock.on = v; draw() }
            if let p = lockPic { Image(uiImage: p).resizable().scaledToFit().frame(height: 300).clipShape(RoundedRectangle(cornerRadius: 24)).frame(maxWidth: .infinity) }
            if wx {
                Text("Hava ve tarih resmin içindedir, kestirme her çalıştığında yenilenir. Kendiliğinden yenilensin diye bir kez kur:").font(.footnote).foregroundColor(.gray)
                ForEach(hourSteps.indices, id: \.self) { i in HStack(alignment: .top, spacing: 12) { Text("\(i + 1)").fontWeight(.semibold).foregroundColor(ContentView.violet).frame(width: 18); Text(hourSteps[i]).fixedSize(horizontal: false, vertical: true) } }
                Text("Kestirmede Kilitli Ekran ve Ana Ekran birlikte seçiliyse yazılar ana ekranda da çıkar. Yalnız Kilitli Ekran'ı seç.").font(.footnote).foregroundColor(.gray)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
    }
    @MainActor private func draw() {
        let t = ThemePair.current ?? ThemePair.all[3], i = wx ? ThemeLock.image(t, ThemeLock.data()) : t.wall
        lockPic = i.preparingThumbnail(of: CGSize(width: 585, height: 1266)) ?? i
    }
    private func save(_ t: ThemePair) { UIImageWriteToSavedPhotosAlbum(t.wall, nil, nil, nil); saved = t.name }
    private func load() {
        let base = m.d
        DispatchQueue.global(qos: .userInitiated).async {
            for t in ThemePair.shown {
                let w = autoreleasepool { t.wall.preparingThumbnail(of: CGSize(width: 234, height: 506)) }
                DispatchQueue.main.async { walls[t.id] = w }
                guard let n = t.template else { continue }
                var d = base; d.template = n
                let i = autoreleasepool { UIImage(cgImage: Renderer.compose(Renderer.layout(d, photo: nil)).cgImage) }
                DispatchQueue.main.async { faces[t.id] = i }
            }
        }
    }
}

extension FaceCheck {
    static func pack19(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        vardiyaAlarm(&lines)
        let ud = UserDefaults.standard, c = Calendar.current
        ud.set("Mamak, Misket", forKey: "xCity"); ud.set(8, forKey: "dHi"); ud.set(1, forKey: "dLo"); ud.set(["08:06"], forKey: "xRise"); ud.set(["17:32"], forKey: "xSet")
        ud.set(3, forKey: "cTemp"); one(PackFace.fortNight, "a", nil, Look1()); ud.set(-12, forKey: "cTemp"); ud.set(2, forKey: "cCode"); one(PackFace.fortNight, "b", nil, Look1())
        one(PackFace.agenda, "a", nil, Look1())
        lines.append("TEMA|" + ThemePair.all.map { "\($0.name) \($0.template ?? -1) \($0.wall.size)" }.joined(separator: ", ") + "|\(ThemePair.runURL()?.absoluteString ?? "-")|" + PackFace.late.suffix(3).map { n in Gallery.all.first { $0.name == n }.map { "\(n) \(FaceNumber.of($0.template) ?? 0) \(GalleryGroup.place($0).group.rawValue)" } ?? "-" }.joined(separator: ", "))
    }
}
