import AppIntents
import SwiftUI

/// On dokuzuncu paket (2.1.2027): ortak tema. Bir temaya basınca saate kadranı gider, telefonun kilit ekranı aynı resme geçer.
/// iPhone duvar kâğıdını yalnız Kestirmeler değiştirebildiği için bir kez "Ortak tema" adlı kestirme kurulur.
/// Fotoğraflar: kumsal Owen Au (CC BY 3.0), Ankara Kalesi Diego Delso (CC BY-SA 4.0); kırpıldı, gökyüzü uzatıldı. Yönetici: Ali Kıyak
struct ThemePair: Identifiable {
    let id: Int, name: String, face: String, file: String?
    static let all = [ThemePair(id: 0, name: "Kumsal", face: PackFace.beach, file: "duvar_kumsal"), ThemePair(id: 1, name: "Ankara Kalesi", face: PackFace.fortNight, file: "duvar_kale"), ThemePair(id: 2, name: "Siyah ve bej", face: PackFace.agenda, file: nil)]
    static let shortcut = "Ortak tema"
    private static var ud: UserDefaults { .standard }
    static var current: ThemePair? { get { (ud.object(forKey: "ortakTema") as? Int).flatMap { i in all.first { $0.id == i } } } set { ud.set(newValue?.id, forKey: "ortakTema") } }
    /// Kestirme bir kez sorunsuz çalıştı
    static var ready: Bool { get { ud.bool(forKey: "ortakKurulu") } set { ud.set(newValue, forKey: "ortakKurulu") } }
    /// Kestirmeden dönünce kadran da gidecek mi
    private static var sendAfter = false
    static var changed: (() -> Void)?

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
        m.d.template = t; m.render()
        if ThemePair.ready, let u = ThemePair.runURL() {
            ThemePair.sendAfter = true
            UIApplication.shared.open(u) { ok in if !ok { ThemePair.sendAfter = false; ThemePair.watch() } }
        } else { ThemePair.watch() }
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
        if let u = Bundle.main.url(forResource: "sehir_kale_gece", withExtension: "jpg"), let im = UIImage(contentsOfFile: u.path)?.cgImage { bg.draw(im, CGRect(x: 0, y: 0, width: W, height: H)) }
        var L = Renderer.Layout(bg: bg)
        let hf = PackFace.sys(88, .semibold), hd = Draw.Digits(hf, white), gap = 22, x0 = 205 - (4 * hd.w + gap) / 2, base = 144
        L.items.append(hd.item(x0, base, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(hd.item(x0 + 2 * hd.w + gap, base, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.2, 0.74] as [CGFloat] { Draw.dot(bg.ctx, CGFloat(x0 + 2 * hd.w) + CGFloat(gap) / 2, CGFloat(base) - hf.capHeight * q, 5.2, 5.2, white) }
        PackFace.day(&L, 23, 188, true, soft, .medium)
        // derece ve hava yazısı
        let f = PackFace.sys(23, .medium), dd = Draw.Digits(f, soft), deg = Int(ceil(Renderer.advance(f, "°"))), it = dd.item(178 - deg, 224, Weather.typeTemp, Align.right, UserDefaults.standard.object(forKey: "cTemp") as? Int ?? 21)
        it.tag = "sabit_hava"
        L.items.append(it)
        Renderer.drawText(bg, "°", f, CGFloat(178 - deg), 224, soft)
        let w = Int(ceil(GlassWx.words.values.map { Renderer.advance(f, $0) }.max() ?? 150)) + 4
        var both: [String: Bitmap] = [:]
        for (k, s) in GlassWx.words { let b = Bitmap(w, 34); Renderer.drawText(b, s, f, 2, 25, soft); both[k] = b }
        L.items.append(Renderer.Item(5, GlassWx.live.compactMap { both[$0] }, 188, 224 - 25, type: Weather.typeIcon, sample: WxStamp.nowSlot))
        return L
    }
}

/// Kestirmeler için: seçili ortak temanın duvar kâğıdı
struct ThemeWallIntent: AppIntent {
    static var title: LocalizedStringResource = "Ortak temanın resmi"
    static var description = IntentDescription("Kadran Atölyesi'nde seçtiğin ortak temanın duvar kâğıdını verir. Arkasına duvar kâğıdını ayarlayan eylemi ekle.")
    static var openAppWhenRun = false
    @MainActor func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        let d = (ThemePair.current ?? ThemePair.all[0]).wall.jpegData(compressionQuality: 0.92) ?? Data()
        return .result(value: IntentFile(data: d, filename: "ortak-tema.jpg", type: .jpeg))
    }
}

struct ThemePairPage: View {
    @ObservedObject var m: Model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var now = ThemePair.current?.id
    @State private var ready = ThemePair.ready
    @State private var faces: [Int: UIImage] = [:]
    @State private var open = false
    @State private var saved = ""
    private let steps = ["Kestirmeler'i aç, sağ üstteki + işaretine bas.",
                         "Aramaya Ortak tema yaz, \"Ortak temanın resmi\" eylemine bas.",
                         "Aramaya duvar kâğıdı yaz, duvar kâğıdı fotoğrafını ayarlayan eyleme bas.",
                         "Bu eylemde Kilitli Ekran'ı seç. Yanındaki oka bas, Ön İzlemeyi Göster'i kapat.",
                         "En üstteki ada bas, Adını Değiştir de, Ortak tema yaz. Bitti'ye bas.",
                         "Buraya dön, Kurulumu dene'ye bas. İzin sorarsa İzin Ver de."]
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    ForEach(ThemePair.all) { t in card(t) }
                    if !m.status.isEmpty { Text(m.status).font(.footnote).foregroundColor(m.statusColor).frame(maxWidth: .infinity, alignment: .leading) }
                    setup
                }
                .padding(18)
            }
            .navigationTitle("Ortak tema")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("Kapat") { dismiss() } } }
        }
        .onAppear { open = !ready; ThemePair.changed = { now = ThemePair.current?.id; ready = ThemePair.ready }; load() }
    }
    private func card(_ t: ThemePair) -> some View {
        HStack(spacing: 16) {
            Image(uiImage: t.wall).resizable().scaledToFill().frame(width: 76, height: 160).clipShape(RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.tone(0.3), lineWidth: 2))
            Group { if let f = faces[t.id] { Image(uiImage: f).resizable().scaledToFill() } else { Color.black } }.frame(width: 90, height: 110).clipShape(RoundedRectangle(cornerRadius: 24)).overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.tone(0.3), lineWidth: 2))
            VStack(alignment: .leading, spacing: 10) {
                Text(t.name).font(.headline)
                if now == t.id { Label("Seçili", systemImage: "checkmark.circle.fill").font(.footnote).foregroundColor(.green) }
                Button { t.apply(m) } label: { Text(now == t.id ? "Yeniden uygula" : "Uygula").font(.system(size: 15, weight: .semibold)).padding(.horizontal, 14).padding(.vertical, 9).background(Capsule().fill(ContentView.violet)).foregroundColor(.white) }.buttonStyle(.plain).disabled(m.busy).opacity(m.busy ? 0.5 : 1)
                Button { save(t) } label: { Text(saved == t.name ? "Kaydedildi" : "Resmi kaydet").font(.footnote) }.tint(ContentView.violet)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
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
    private func save(_ t: ThemePair) { UIImageWriteToSavedPhotosAlbum(t.wall, nil, nil, nil); saved = t.name }
    private func load() {
        let base = m.d
        DispatchQueue.global(qos: .userInitiated).async {
            for t in ThemePair.all {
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
        for (h, v, tag) in [(8, 3, "a-sabah"), (13, 24, "b-ogle"), (17, -12, "c-aksam"), (23, 1, "d-gece")] { PackFace.testNow = c.date(bySettingHour: h, minute: 10, second: 0, of: Date()); ud.set(v, forKey: "cTemp"); ud.set(h == 13 ? 2 : 0, forKey: "cCode"); ud.set(h < 17, forKey: "cDay"); ud.removeObject(forKey: "yayBasamak"); one(PackFace.beach, tag, nil, Look1()) }
        PackFace.testNow = nil
        ud.set(3, forKey: "cTemp"); one(PackFace.fortNight, "a", nil, Look1()); ud.set(-12, forKey: "cTemp"); ud.set(2, forKey: "cCode"); one(PackFace.fortNight, "b", nil, Look1())
        one(PackFace.agenda, "a", nil, Look1())
        lines.append("TEMA|" + ThemePair.all.map { "\($0.name) \($0.template ?? -1) \($0.wall.size)" }.joined(separator: ", ") + "|\(ThemePair.runURL()?.absoluteString ?? "-")|" + PackFace.late.suffix(3).map { n in Gallery.all.first { $0.name == n }.map { "\(n) \(FaceNumber.of($0.template) ?? 0) \(GalleryGroup.place($0).group.rawValue)" } ?? "-" }.joined(separator: ", "))
    }
}
