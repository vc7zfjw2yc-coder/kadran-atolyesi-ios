import SwiftUI
import UIKit

/// Tema galerisinin bölümleri: 8 düğme ve altlarındaki küçük bölümler. Bütün hava kadranları "Hava"da toplanır.
/// Kadranların şablon numaraları ve kategorileri değişmez, yalnız galerideki yerleri değişir. Yönetici: Ali Kıyak
enum GalleryGroup: String, CaseIterable, Identifiable {
    case used = "Kullandıklarım", new = "Yeni kadranlar", all = "Tüm kadranlar", fav = "Favoriler", wx = "Hava", apple = "Apple", digital = "Dijital"
    case analog = "Analog", sport = "Spor", car = "Araba", move = "Hareketli", brand = "Markalar", other = "Diğer"
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .used: return "clock.arrow.circlepath"
        case .new: return "sparkles"
        case .all: return "square.stack.3d.up"
        case .fav: return "heart.fill"
        case .wx: return "cloud.sun.fill"
        case .apple: return "applewatch"
        case .digital: return "textformat.123"
        case .analog: return "clock"
        case .sport: return "figure.run"
        case .car: return "car.fill"
        case .move: return "rotate.3d"
        case .brand: return "tag"
        case .other: return "square.grid.2x2"
        }
    }

    /// Alt bölümler (boşsa bölüm tek liste)
    var subs: [String] {
        switch self {
        case .wx: return ["Gökyüzü", "Tahminli", "Liquid Glass", "Bilgili", "Harita", "Deneme"]
        case .apple: return ["Modüler", "Analog", "Dijital", "Çelik kordon"]
        case .brand: return ["Huawei", "Samsung", "Garmin", "Amazfit", "Xiaomi", "Fitbit"]
        case .other: return ["Doğa", "Uzay", "Deneme"]
        default: return []
        }
    }

    private static let sky: Set<String> = ["Gökyüzü hava 4", "Gökyüzü hava 3", "Gökyüzü hava 3 sabit", "Gökyüzü hava 2", "Gökyüzü hava 2 sabit",
        "Gökyüzü hava", "Gökyüzü hava sabit", "Sade gökyüzü", "Gerçek hava", "Hareketli hava", "Canlı bulut", "Gökyüzü", "Cam pencere",
        "Fotoğraflı hava", "Çayır", "Hava gece", "Gece havası", "Yağmurlu gün", "Güneş yolu"]
    static let forecast: Set<String> = ["Hava ekranı", "Liquid Glass hava ekranı", "Liquid Glass modüler tahmin", "Modüler tahmin", "Modüler sade hava", "Hava paneli", "Renkli tahmin", "Hava şeridi",
        "Modüler hava grafiği", "Modüler ajanda", "Haftalık ajanda", "İnfograf canlı", "Tek kart hava", "Hava ve 3 gün", "İnfograf saatlik hava",
        "Hava ve gün kartı", "Hava şeritli dijital", "Dişli hava", "Güneşli hava", "Turuncu çift pil", "Mavi halka hava",
        "Analog ve saatlik yağış", "Hava kartı ve halkalar", "Süper Hava", "Etkinlik paneli", RainModular.name, TrioFace.ring, CityFace.night, CityFace.dusk, CityFace.castle, CityFace.tomb, GlassWx.full]
    private static let map: Set<String> = ["Harita", "Harita Pro", "Meşhur yer", "Meşhur yer büyük"]
    private static let info: Set<String> = [GlassWx.calm, PackFace.sheet, PackFace.arc, PackFace.arcPhoto, PackFace.beach, PackFace.fortNight, PackFace.palm, PackFace.flip, PackFace.tunnel, PackFace.carved, PackFace.balloon, PackFace.galata, PackFace.lake, PackFace.snow, PicFace.pamuk, PicFace.car, PicFace.card, "Krem hava", "Ana ekran", "Sade gri", "Canlı kartlar", "Kenar çizgili", "Pusula halkası", "Hava modüler", "Hava dev simge", "Saat ve hava kartları", "Hava ve halkalar", "Hava kartı ve değerler"]
    private static let tests: Set<String> = ["Hareket denemesi", "Veri bulucu (deneme)", "Veri bulucu 2 (deneme)", "Veri bulucu 3 (deneme)",
        "Veri bulucu 4 (deneme)", "Veri bulucu 5 (deneme)"]
    private static let hands: Set<String> = [MarkFace.name, NumFace.one, NumFace.plain, PicFace.planet, PicFace.single, PicFace.cat, "Turuncu saniye", "Turuncu saniye hava", "Analog takvim", "Birlik ışıkları", "Siyah altın rakamlı", "Krem analog", "Mor gradyan analog", "İkili analog dijital", "Okyanus mavisi analog",
        "Turuncu analog rakam", "Gri analog", "Analog halkalar köşe", "Yeşil analog rakam", "İnfograf", "Meridyen", "Metropol",
        "Tipograf", "Sayılar tek", "Basit", "Çizgiler", "Gradyan", "Köşeli klasik", "Yol bulucu",
        "Kaşif", "Kaliforniya", "Yardımcı", "Altın kronograf", "Kutup mavisi", "Lavanta analog", "Kırmızı ultra analog",
        "Beyaz zarif analog", "Turuncu pusula", "İnfograf ajanda", "İnfograf analog", "Lacivert kronograf", "Pusulalı modüler", "Köşe yazılı analog",
        "Rakamlı yardımcı", "Sade yardımcı", "İnfograf köşe", "Kaliforniya krem", "Faydalı", "Meridyen ak", "Tipografi",
        "Kronograf pro", "Basit siyah", "Renk paleti", "Kontur", "Metropol krem", "Aktivite analog yeni", "Kronograf siyah",
        "Saat odası", "Zümrüt", "Nokta kadran", "Su altı", "Siyah beyaz", "Mavi ve turuncu", "Gece modu analog",
        "Gök mavisi analog", "Şampanya", "Gül altın", "Beyaz rakamlı siyah", "Tam daire halka", "Rüzgâr pusulası", "Analog ve saatlik yağış"]

    /// Araba klasörü: bütün araç kadranları bir arada
    private static let carFaces = Set(PackFace.cars).union([PackFace.panel, PackFace.fuel, PicFace.car, WayFace.name, PackFace.trip])
    /// Hareketli klasörü: ibresi, gezegeni ya da rakamı dönen kadranlar
    private static let moving = Set(PackFace.space + PackFace.whirl).union([PicFace.planet, PicFace.record])
    /// Kadranın galerideki yeri
    static func place(_ t: Gallery.T) -> (group: GalleryGroup, sub: String) {
        let n = t.name
        if fixedSky(n) { return (.wx, "Deneme") }
        if tests.contains(n) { return (.other, "Deneme") }
        if moving.contains(n) { return (.move, "") }
        if n == PackFace.walk { return (.sport, "") }
        if t.cat == "Araba" || carFaces.contains(n) { return (.car, "") }
        if n.hasPrefix("Liquid Glass") { return (.wx, "Liquid Glass") }
        if sky.contains(n) { return (.wx, "Gökyüzü") }
        if forecast.contains(n) { return (.wx, "Tahminli") }
        if map.contains(n) { return (.wx, "Harita") }
        if info.contains(n) || t.cat == "Canlı hava" || t.cat == "Hava saatli" { return (.wx, "Bilgili") }
        if t.cat == "Çelik kordon" { return (.apple, "Çelik kordon") }
        if t.cat.contains("Apple") {
            if hands.contains(n) { return (.apple, "Analog") }
            return (.apple, n.contains("odüler") || n.contains("nfograf") || n.contains("yığın") ? "Modüler" : "Dijital")
        }
        switch t.cat {
        case "Dijital": return (.digital, "")
        case "Analog": return (.analog, "")
        case "Spor": return (.sport, "")
        case "Doğa", "Uzay": return (.other, t.cat)
        default:
            let b = t.cat.replacingOccurrences(of: " tarzı", with: "")
            return GalleryGroup.brand.subs.contains(b) ? (.brand, b) : (.other, "Deneme")
        }
    }

    /// Son eklenen 10 kadran, en yenisi başta. Yenisi gelince en eskisi buradan çıkar, kendi bölümünde kalır.
    static let newCount = 10
    static var newest: [Gallery.T] { Array(byDate.prefix(newCount)) }
    /// Bütün kadranlar: en son yapılan başta, ilk yapılan sonda (şablon numarası yapılış sırasıdır)
    private static let dated: [Gallery.T] = Gallery.all.filter { FaceNumber.of($0.template) != nil }.sorted { $0.template > $1.template }
    /// Gizlenenler çıkmış hâli
    static var byDate: [Gallery.T] { let h = Set(FaceHide.list).union(FaceHide.gone); return h.isEmpty ? dated : dated.filter { !h.contains($0.template) } }
    /// Saate en son gönderilen farklı kadranlar, yeniden eskiye
    static var lastUsed: [Gallery.T] {
        var seen = Set<String>(), out: [Gallery.T] = []
        for m in FaceUse.all().reversed() where seen.insert(m.n).inserted {
            if let t = Gallery.all.first(where: { $0.name == m.n && !FaceNumber.hidden($0.template) }) { out.append(t); if out.count == 8 { break } }
        }
        return out
    }
    static func faces(_ g: GalleryGroup, _ sub: String, favs: [Int]) -> [Gallery.T] {
        if g == .new { return newest }
        if g == .used { return lastUsed }
        if g == .all { return byDate }
        if g == .fav { return favs.filter { !FaceNumber.hidden($0) }.compactMap { f in Gallery.all.first { $0.template == f } } }
        let h = Set(FaceHide.list)
        return Gallery.all.filter { if FaceNumber.hidden($0.template) || h.contains($0.template) { return false }; let p = place($0); return p.group == g && (g.subs.isEmpty || p.sub == sub) }.sorted { $0.template > $1.template }
    }

    /// Tüm kadranlar: sıralama ve bölüm süzgeci (boş: hepsi)
    enum Order: String, CaseIterable, Identifiable {
        case new = "Yeniden eskiye", old = "Eskiden yeniye", number = "Numaraya göre", name = "Ada göre"
        var id: String { rawValue }
    }
    static let filters: [GalleryGroup] = [.wx, .apple, .digital, .analog, .sport, .car, .move, .brand, .other]
    static func every(_ order: Order, _ filter: String) -> [Gallery.T] {
        let fit = FaceFit.filters.first { $0.name == filter }?.test
        let list: [Gallery.T] = filter.isEmpty ? byDate : fit != nil ? byDate.filter { fit!($0.template) } : byDate.filter { place($0).group.rawValue == filter }
        switch order {
        case .new: return list
        case .old: return Array(list.reversed())
        case .number: return list.sorted { (FaceNumber.of($0.template) ?? 0) < (FaceNumber.of($1.template) ?? 0) }
        case .name:
            let tr = Locale(identifier: "tr_TR")
            return list.sorted { $0.name.compare($1.name, options: [.caseInsensitive, .numeric], range: nil, locale: tr) == .orderedAscending }
        }
    }

    static func search(_ q: String) -> [Gallery.T] {
        let tr = Locale(identifier: "tr_TR")
        let list = Gallery.all.filter { !FaceNumber.hidden($0.template) }
        let named = list.filter { $0.name.range(of: q, options: [.caseInsensitive, .diacriticInsensitive], range: nil, locale: tr) != nil }
        // numara yazıldıysa önce o numaralı kadran
        guard let n = Int(q.trimmingCharacters(in: .whitespaces)), let hit = list.first(where: { FaceNumber.of($0.template) == n }) else { return named }
        return [hit] + named.filter { $0.template != hit.template }
    }

    /// Gökyüzü hep aynı kalan örnek kadranlar
    static func fixedSky(_ n: String) -> Bool { n.hasPrefix("Deneme: ") || n.hasPrefix("Sade: ") }
}

/// Hava kadranının özelliği: yeşil uygulama açılmadan, turuncu kadran yüklenince değişir, gri hep aynı
struct FaceFeature: Identifiable {
    enum Kind { case live, load, fixed }
    let kind: Kind, text: String
    var id: String { text }
    var color: Color {
        switch kind {
        case .live: return Color(red: 0.19, green: 0.82, blue: 0.35)
        case .load: return Color(red: 1, green: 0.62, blue: 0.04)
        case .fixed: return Color.tone(0.55)
        }
    }

    /// Özellikler kadranın kendisine bakılarak yazılır
    static func of(_ t: Int, _ L: Renderer.Layout) -> [FaceFeature] {
        guard let n = Gallery.name(t) else { return [] }
        var o: [FaceFeature] = []
        let liveSky = LiveSky.has(L)
        if liveSky { o.append(.init(kind: .live, text: "Semt kendiliğinden (kısa yükleme)")) }
        else if n == AIFace.dual { o.append(.init(kind: .live, text: "Gece siyah zemin kendiliğinden")) }
        else if L.items.contains(where: { $0.kind == 6 && $0.type == LiveText.typeCity }) { o.append(.init(kind: .live, text: "Semt kendiliğinden")) }
        else if n == UltraFace.night { o.append(.init(kind: .live, text: "Ay ve UV kendiliğinden (kısa yükleme)")) }
        else if n == CardFace.daysName { o.append(.init(kind: .live, text: "Gün sayısı kendiliğinden (kısa yükleme)")) }
        else if Renderer.hasOwnCity(t), !Glass.isGlass(t) { o.append(.init(kind: .load, text: "Semt yükleyince")) }
        let skies = SkyHours.kind(n) != nil, fc = GalleryGroup.forecast.contains(n)
        if GalleryGroup.fixedSky(n) { o.append(.init(kind: .fixed, text: "Gökyüzü hep aynı")) }
        else if liveSky { o.append(.init(kind: .live, text: "Gökyüzü kendiliğinden")) }
        else if skies, SkyAuto.enabled {
            o.append(.init(kind: .live, text: "Gökyüzü kendiliğinden (kısa yükleme)"))
            if fc { o.append(.init(kind: .load, text: "Tahmin yükleyince")) }
        }
        else if skies { o.append(.init(kind: .load, text: fc ? "Gökyüzü, tahmin yükleyince" : "Gökyüzü yükleyince")) }
        else if fc { o.append(.init(kind: .load, text: "Tahmin yükleyince")) }
        else if Gallery.baked(t) { o.append(.init(kind: .load, text: "Arka plan yükleyince")) }
        if o.count < 2, L.items.contains(where: { $0.kind == 6 && $0.type == Weather.typeTemp }) { o.insert(.init(kind: .live, text: "Derece kendiliğinden"), at: 0) }
        return o
    }
}

/// Galeri için örnek hava: yalnız o iş parçacığında geçerlidir, saate giden kadranı etkilemez
enum WxPreview {
    private static let key = "kadran.wxPreview"
    static var now: Gallery.HwDemo? {
        get { Thread.current.threadDictionary[key] as? Gallery.HwDemo }
        set { if let v = newValue { Thread.current.threadDictionary[key] = v } else { Thread.current.threadDictionary.removeObject(forKey: key) } }
    }
}

/// Hangi saatte hangi gökyüzü: gün doğumu ve batımına göre
enum SkyHours {
    enum Kind { case drawn, photo, dayNight }
    static func kind(_ n: String) -> Kind? {
        switch n {
        case "Gökyüzü hava 4", "Gökyüzü hava 3", "Gökyüzü hava 3 sabit", "Sade gökyüzü", "Hava ekranı", "Liquid Glass gökyüzü 3", "Liquid Glass sade gökyüzü", "Liquid Glass hava dev simge": return .drawn
        case "Gökyüzü hava", "Gökyüzü hava sabit", "Gökyüzü hava 2", "Gökyüzü hava 2 sabit", "Liquid Glass hava ekranı": return .photo
        case "Gerçek hava", "Hareketli hava": return .dayNight
        default: return nil
        }
    }

    struct Look: Identifiable { let id: String; let label: String; let demo: Gallery.HwDemo }
    struct Part: Identifiable { let id: String; let from: Int?; let to: Int?; let now: Bool; let looks: [Look]
        var hours: String { guard let a = from, let b = to else { return "" }; return SkyHours.hm(a) + " – " + SkyHours.hm(b) } }

    static func hm(_ m: Int) -> String { let v = (m + 1440) % 1440; return String(format: "%02d:%02d", v / 60, v % 60) }
    private static func mins(_ k: String) -> Int? {
        guard let t = (UserDefaults.standard.stringArray(forKey: k) ?? []).first else { return nil }
        let p = t.split(separator: ":").compactMap { Int($0) }
        return p.count == 2 ? p[0] * 60 + p[1] : nil
    }

    private static func look(_ code: Int, _ day: Bool, _ twi: Bool, _ label: String) -> Look {
        let text = code == 0 ? (day ? "Güneşli" : "Açık") : code == 2 ? "Parçalı bulutlu" : code == 3 ? "Bulutlu" : "Yağmurlu"
        return Look(id: "\(code)-\(day)-\(twi)", label: label, demo: .init(code: code, day: day, twi: twi, text: text))
    }

    static func parts(_ k: Kind) -> [Part] {
        let r = mins("xRise"), s = mins("xSet")
        let day = WeatherFetcher.dayNow, twi = WeatherFetcher.twilightNow, am = Calendar.current.component(.hour, from: Date()) < 12
        let dayLooks = [look(0, true, false, "Güneşli"), look(2, true, false, "Parçalı"), look(3, true, false, "Bulutlu"), look(63, true, false, "Yağmurlu")]
        let nightLooks = [look(0, false, false, "Açık"), look(2, false, false, "Parçalı"), look(3, false, false, "Bulutlu")]
        if k == .dayNight {
            return [Part(id: "Gündüz", from: r, to: s, now: day, looks: dayLooks), Part(id: "Gece", from: s, to: r, now: !day, looks: nightLooks)]
        }
        // fotoğraflı gökyüzlerinde açık ve parçalı akşam aynı fotoğraf
        let twiLooks = k == .photo ? [look(0, false, true, "Açık, parçalı"), look(3, false, true, "Bulutlu")]
            : [look(0, false, true, "Açık"), look(2, false, true, "Parçalı"), look(3, false, true, "Bulutlu")]
        return [Part(id: "Sabah alacakaranlığı", from: r.map { $0 - 60 }, to: r, now: twi && am, looks: twiLooks),
                Part(id: "Gündüz", from: r, to: s, now: day, looks: dayLooks),
                Part(id: "Akşam alacakaranlığı", from: s, to: s.map { $0 + 60 }, now: twi && !am, looks: twiLooks),
                Part(id: "Gece", from: s.map { $0 + 60 }, to: r.map { $0 - 60 }, now: !day && !twi, looks: nightLooks)]
    }
}

/// Bir kadranın bütün gökyüzlerinin küçük resimleri
final class SkyThumbs: ObservableObject {
    @Published var images: [String: UIImage] = [:]
    private let q = DispatchQueue(label: "kadran.skythumbs", qos: .userInitiated)
    private var started = false

    func load(_ t: Int, _ base: Design, _ parts: [SkyHours.Part]) {
        guard !started else { return }
        started = true
        var d = base; d.template = t
        var seen = Set<String>()
        for l in parts.flatMap({ $0.looks }) where seen.insert(l.id).inserted {
            q.async { [weak self] in
                guard self != nil else { return }
                WxPreview.now = l.demo
                let img = Renderer.compose(Renderer.layout(d, photo: nil)).scaled(164, 200)
                WxPreview.now = nil
                let ui = UIImage(cgImage: img.cgImage)
                DispatchQueue.main.async { self?.images[l.id] = ui }
            }
        }
    }
}

/// "Saatleri gör" sayfası
struct SkyHoursView: View {
    let face: Gallery.T
    let design: Design
    let features: [FaceFeature]
    let choose: (Int) -> Void
    @Environment(\.dismiss) private var dismiss
    @StateObject private var thumbs = SkyThumbs()
    private let accent = Color(red: 0.48, green: 0.36, blue: 1)
    private let cols = [GridItem](repeating: GridItem(.flexible(), spacing: 8), count: 3)

    init(face: Gallery.T, design: Design, features: [FaceFeature], choose: @escaping (Int) -> Void) {
        self.face = face; self.design = design; self.features = features; self.choose = choose
    }

    var body: some View {
        let kind = SkyHours.kind(face.name) ?? .drawn
        let parts = SkyHours.parts(kind)
        NavigationView {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 5) { ForEach(features) { FeatureLine(f: $0) } }.padding(.bottom, 4)
                        ForEach(parts) { p in partCard(p) }
                        Text(note).font(.footnote).foregroundColor(.gray).multilineTextAlignment(.center).padding(.vertical, 6)
                    }
                    .padding(16)
                }
                Button { dismiss(); choose(face.template) } label: {
                    Text("Bu kadranı seç").font(.headline).foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 50)
                        .background(RoundedRectangle(cornerRadius: 16).fill(accent))
                }
                .buttonStyle(.plain).padding(.horizontal, 16).padding(.bottom, 10)
            }
            .navigationTitle(face.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("Kapat") { dismiss() } } }
        }
        .onAppear { thumbs.load(face.template, design, parts) }
    }

    private var note: String {
        "Saatler bugünün güneşine göre. " + (face.name == LiveSky.faceName || PackFace.arcs.contains(face.name) ? "Saatte değişmesi yarım saati bulabilir."
            : SkyAuto.enabled ? "Gökyüzü değişince kadran arka planda bir kez kendisi yüklenir; telefon saate yakın olmalı."
            : "Gökyüzünün değişmesi için kadranın yeniden yüklenmesi gerekir.")
            + (face.name == PackFace.arcPhoto ? " Fotoğraflar: Gerry Johansson, Yowan christo, Owen Au, nanamori, John Champion (Wikimedia, CC BY ve BY-SA, kırpıldı)." : "")
    }

    private func partCard(_ p: SkyHours.Part) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 9) {
                Text(p.id).font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
                Text(p.hours).font(.system(size: 15)).foregroundColor(Color.tone(0.77)).fixedSize()
                Spacer(minLength: 0)
                if p.now {
                    Text("Şimdi").font(.system(size: 12, weight: .semibold)).fixedSize().foregroundColor(.white).padding(.horizontal, 9).padding(.vertical, 3).background(Capsule().fill(accent))
                }
            }
            LazyVGrid(columns: cols, spacing: 8) {
                ForEach(p.looks) { l in
                    VStack(spacing: 4) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14).fill(Color.black)
                            if let i = thumbs.images[l.id] {
                                Image(uiImage: i).resizable().aspectRatio(410.0 / 502.0, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 14))
                            } else { ProgressView() }
                        }
                        .aspectRatio(410.0 / 502.0, contentMode: .fit)
                        Text(l.label).font(.system(size: 12)).foregroundColor(Color.tone(0.77)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.tone(0.15)))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(p.now ? accent : Color.clear, lineWidth: 2))
    }
}

/// Renkli nokta ve yazı
struct FeatureLine: View {
    let f: FaceFeature
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Circle().fill(f.color).frame(width: 8, height: 8).frame(width: 15)
            Text(f.text).font(.system(size: 13)).foregroundColor(Color.tone(0.6)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Kadranların küçük resimleri ve özellikleri
final class ThumbCache: ObservableObject {
    @Published var images: [Int: UIImage] = [:]
    @Published var features: [Int: [FaceFeature]] = [:]
    private let q = DispatchQueue(label: "kadran.thumbs", qos: .userInitiated)
    private var pending = Set<Int>(), order: [Int] = []

    func load(_ t: Int, _ base: Design) {
        guard images[t] == nil, !pending.contains(t) else { return }
        pending.insert(t)
        var d = base; d.template = t
        q.async {
            let L = Renderer.layout(d, photo: nil)
            let img = Renderer.compose(L).scaled(328, 400)   // küçük resim bulanık durmasın
            let ui = UIImage(cgImage: img.cgImage), fs = FaceFeature.of(t, L)
            DispatchQueue.main.async {
                self.images[t] = ui; self.features[t] = fs; self.pending.remove(t)
                // bellek dolmasın: en eski resimler bırakılır, karta dönünce yeniden çizilir
                self.order.append(t); if self.order.count > 90 { self.images[self.order.removeFirst()] = nil }
            }
        }
    }
}

/// Tema galerisi ekranı
struct GalleryView: View {
    let design: Design
    let choose: (Int) -> Void
    let custom: (() -> Void)?
    @State private var group: GalleryGroup = CommandLine.arguments.contains("galeri") ? .all : CommandLine.arguments.contains("galeri-bolum") ? .new : (UserDefaults.standard.array(forKey: "favs") as? [Int] ?? []).isEmpty ? .wx : .fav
    @State private var subs: [String: String] = [:]
    @State private var query = ""
    @State private var order: GalleryGroup.Order = GalleryGroup.Order(rawValue: UserDefaults.standard.string(forKey: "galOrder") ?? "") ?? .new
    @State private var filter = ""
    @State private var hiddenOnly = false
    @State private var hideRev = 0
    @State private var favs: [Int] = UserDefaults.standard.array(forKey: "favs") as? [Int] ?? []
    @State private var hoursFor: Gallery.T? = nil
    @State private var infoFor: Gallery.T? = nil
    @StateObject private var cache = ThumbCache()
    @AppStorage("eskiGaleri") private var oldLook = false
    @State private var sections = CommandLine.arguments.contains("galeri-bolum")
    @State private var finding = false
    @State private var erasing = false
    @FocusState private var typing: Bool
    @AppStorage("galRenk") private var tone = "F07A13"
    /// Galerinin rengi: Ali seçer (Bölümler sayfasının altında), eski düzende mor kalır
    private var accent: Color { oldLook ? Color(red: 0.48, green: 0.36, blue: 1) : Self.color(tone) }
    private static let tones = ["F07A13", "E5484D", "E93D82", "7A5CFF", "2F7BF6", "12A594", "30A46C", "8B8D98"]
    private static func color(_ h: String) -> Color { let v = Int(h, radix: 16) ?? 0xF07A13; return Color(red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255) }
    private var anyTone: Binding<Color> {
        Binding(get: { Self.color(tone) }, set: { c in
            var a: CGFloat = 0, b: CGFloat = 0, d: CGFloat = 0
            guard UIColor(c).getRed(&a, green: &b, blue: &d, alpha: nil) else { return }
            func n(_ x: CGFloat) -> Int { Int((min(1, max(0, x)) * 255).rounded()) }
            tone = String(format: "%02X%02X%02X", n(a), n(b), n(d))
        })
    }
    private let box = Color.tone(0.16)
    private let cols = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]
    private let groupCols = [GridItem](repeating: GridItem(.flexible(), spacing: 8), count: 3)

    /// @State alanları private olduğu için açık yazılır: App.swift buradan açar
    init(design: Design, choose: @escaping (Int) -> Void, custom: (() -> Void)? = nil) {
        self.design = design; self.choose = choose; self.custom = custom
    }

    private var text: String { query.trimmingCharacters(in: .whitespaces) }
    private var sub: String { subs[group.rawValue] ?? group.subs.first ?? "" }
    private var shown: [Gallery.T] {
        if hiddenOnly { return hideRev >= 0 ? FaceHide.faces : [] }
        if !text.isEmpty { return GalleryGroup.search(text) }
        return group == .all ? GalleryGroup.every(order, filter) : GalleryGroup.faces(group, sub, favs: favs)
    }

    private func toggleFav(_ t: Int) {
        if let i = favs.firstIndex(of: t) { favs.remove(at: i) } else { favs.append(t) }
        UserDefaults.standard.set(favs, forKey: "favs")
    }

    var body: some View {
        Group { if oldLook { oldBody } else { newBody } }
        .sheet(item: $infoFor) { t in FaceInfoSheet(face: t, features: cache.features[t.template] ?? [], choose: choose) }
        .sheet(item: $hoursFor) { t in
            SkyHoursView(face: t, design: design, features: cache.features[t.template] ?? [], choose: choose)
        }
    }

    // MARK: yeni düzen: kadranlar bütün ekranda, üstte camdan tek satır, bölümler alttan açılan sayfada
    private var place: String { hiddenOnly ? "Gizlenenler" : !text.isEmpty ? "Arama" : group.rawValue }
    private var newBody: some View {
        ScrollView {
            VStack(spacing: 12) {
                if hiddenOnly {
                    Text("Geri getirmek için adının yanındaki göze dokun.").font(.footnote).foregroundColor(.gray)
                    if hideRev >= 0, !FaceHide.list.isEmpty {
                        Button(role: .destructive) { erasing = true } label: { Label("Hepsini sil (\(FaceHide.list.count))", systemImage: "trash").font(.system(size: 15, weight: .medium)).padding(.horizontal, 18).frame(height: 42).contentShape(Rectangle()) }
                            .buttonStyle(.plain).foregroundColor(.red).modifier(GlassPlate())
                    }
                }
                else if text.isEmpty {
                    if !group.subs.isEmpty { subRow }
                    if group == .all { orderRow }
                }
                faceGrid
            }.padding(.top, 6)
        }
        .id(listID)
        .scrollDismissesKeyboard(.immediately)
        .safeAreaInset(edge: .top, spacing: 0) { glassBar }
        .sheet(isPresented: $sections) { sectionSheet }
        .confirmationDialog("Gizlediğin \(FaceHide.list.count) kadran silinsin mi?", isPresented: $erasing, titleVisibility: .visible) {
            Button("Hepsini sil", role: .destructive) { FaceHide.erase(); favs = UserDefaults.standard.array(forKey: "favs") as? [Int] ?? []; hideRev += 1; if FaceHide.list.isEmpty { hiddenOnly = false } }
            Button("Vazgeç", role: .cancel) {}
        } message: { Text(FaceHide.days == 0 ? "Galeride ve aramada artık çıkmazlar. Ayarlar › Görünüm'den geri getirebilirsin." : "Galeride ve aramada artık çıkmazlar. \(FaceHide.days) gün içinde Ayarlar › Görünüm'den geri getirebilirsin.") }
    }
    private var glassBar: some View {
        HStack(spacing: 9) {
            if finding {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundColor(Color.tone(0.6))
                    TextField("Ad ya da numara", text: $query).font(.system(size: 16)).autocorrectionDisabled().submitLabel(.done).focused($typing)
                }.padding(.horizontal, 16).frame(height: 48).modifier(GlassPlate())
                Button { query = ""; typing = false; finding = false } label: { Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).foregroundColor(.uiInk).frame(width: 48, height: 48).contentShape(Rectangle()) }
                    .buttonStyle(.plain).modifier(GlassPlate()).accessibilityLabel("Aramayı kapat")
            } else {
                Button { sections = true } label: {
                    HStack(spacing: 9) {
                        Image(systemName: hiddenOnly ? "eye.slash" : group.icon).font(.system(size: 16))
                        Text(place).font(.system(size: 16, weight: .semibold)).lineLimit(1)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.down").font(.system(size: 13, weight: .semibold))
                    }.foregroundColor(.uiInk).padding(.horizontal, 17).frame(maxWidth: .infinity).frame(height: 48).contentShape(Rectangle())
                }.buttonStyle(.plain).modifier(GlassPlate(tint: accent))
                Button { hiddenOnly = false; finding = true; typing = true } label: {
                    HStack(spacing: 7) { Image(systemName: "magnifyingglass").font(.system(size: 16)); Text("Ara").font(.system(size: 16, weight: .medium)) }.foregroundColor(.uiInk).padding(.horizontal, 17).frame(height: 48).contentShape(Rectangle())
                }.buttonStyle(.plain).modifier(GlassPlate())
            }
        }.padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 8)
    }
    private var sectionSheet: some View {
        VStack(spacing: 8) {
            Text("Bölümler").font(.system(size: 17, weight: .semibold)).padding(.bottom, 6)
            if !GalleryGroup.lastUsed.isEmpty { wide(GalleryGroup.used.icon, GalleryGroup.used.rawValue, "Son \(GalleryGroup.lastUsed.count)", !hiddenOnly && group == .used) { go(.used) } }
            wide(GalleryGroup.new.icon, GalleryGroup.new.rawValue, "Son \(GalleryGroup.newCount)", !hiddenOnly && group == .new) { go(.new) }
            wide(GalleryGroup.all.icon, GalleryGroup.all.rawValue, "\(GalleryGroup.byDate.count) kadran", !hiddenOnly && group == .all) { go(.all) }
            if hideRev >= 0, !FaceHide.list.isEmpty { wide("eye.slash", "Gizlenenler", "\(FaceHide.list.count) kadran", hiddenOnly) { query = ""; finding = false; hiddenOnly = true; sections = false } }
            if let custom = custom { wide("paintbrush.pointed.fill", "Kendi kadranın", "", false) { sections = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { custom() } } }
            LazyVGrid(columns: [GridItem](repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(GalleryGroup.allCases.filter { $0 != .new && $0 != .all && $0 != .used }) { g in
                    Button { go(g) } label: {
                        VStack(spacing: 5) { Image(systemName: g.icon).font(.system(size: 20)).frame(height: 24); Text(g.rawValue).font(.system(size: 13, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8) }
                            .foregroundColor(.uiInk).frame(maxWidth: .infinity).frame(height: 66).contentShape(Rectangle())
                    }.buttonStyle(.plain).modifier(GlassPlate(tint: !hiddenOnly && g == group ? accent : nil, radius: 20))
                }
            }
            HStack(spacing: 0) {
                Text("Renk").font(.system(size: 15, weight: .medium)).foregroundColor(.uiInk)
                ForEach(Self.tones, id: \.self) { h in
                    Spacer(minLength: 0)
                    Button { tone = h } label: { Circle().fill(Self.color(h)).frame(width: 24, height: 24).padding(4).overlay(Circle().strokeBorder(tone == h ? Color.uiInk : Color.clear, lineWidth: 2)).contentShape(Rectangle()) }.buttonStyle(.plain)
                }
                Spacer(minLength: 4)
                ColorPicker("", selection: anyTone, supportsOpacity: false).labelsHidden()
            }.padding(.horizontal, 14).frame(height: 50).modifier(GlassPlate()).padding(.top, 4)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16).padding(.top, 26)
        .presentationDetents([.height(sheetHeight)]).presentationDragIndicator(.visible).modifier(GlassSheet())
    }
    private var sheetHeight: CGFloat { 474 + 56 * CGFloat((GalleryGroup.lastUsed.isEmpty ? 0 : 1) + (FaceHide.list.isEmpty ? 0 : 1) + (custom == nil ? 0 : 1)) }
    private func go(_ g: GalleryGroup) { query = ""; finding = false; hiddenOnly = false; group = g; sections = false }
    private func wide(_ icon: String, _ t: String, _ note: String, _ on: Bool, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            HStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 17)).frame(width: 24)
                Text(t).font(.system(size: 16, weight: .medium))
                Spacer()
                Text(note).font(.system(size: 14)).foregroundColor(Color.tone(0.7))
            }.foregroundColor(.uiInk).padding(.horizontal, 16).frame(maxWidth: .infinity).frame(height: 48).contentShape(Rectangle())
        }.buttonStyle(.plain).modifier(GlassPlate(tint: on ? accent : nil))
    }

    // MARK: ortak liste
    private var listID: String { hiddenOnly ? "gizli" : text.isEmpty ? group.rawValue + sub + (group == .all ? order.rawValue + filter : "") : "ara" }   // bölüm değişince liste baştan başlasın
    @ViewBuilder private var faceGrid: some View {
        LazyVGrid(columns: cols, alignment: .center, spacing: 18) {
            ForEach(shown) { t in card(t) }
        }
        .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 16)
        if !text.isEmpty && shown.isEmpty {
            Text("Bu adda ya da numarada kadran yok.").font(.callout).foregroundColor(.gray).padding(30)
        } else if !hiddenOnly && text.isEmpty && group == .fav && favs.isEmpty {
            Text("Henüz favorin yok. Beğendiğin kadranın adının yanındaki kalbe dokun, burada durur.")
                .font(.callout).foregroundColor(.gray).multilineTextAlignment(.center).padding(30)
        }
        hiddenRow
        Text("Bir temaya dokun, sonra ana ekranda Saate gönder'e bas. Yönetici: Ali Kıyak")
            .font(.footnote).foregroundColor(.gray).multilineTextAlignment(.center).padding(.horizontal, 16).padding(.bottom, 20)
    }

    // MARK: eski düzen (Ayarlar › Görünüm)
    private var oldBody: some View {
        NavigationView {
            VStack(spacing: 12) {
                if hiddenOnly {
                    Button { hiddenOnly = false } label: { Label("Galeriye dön", systemImage: "chevron.left").font(.system(size: 16, weight: .medium)).frame(maxWidth: .infinity, alignment: .leading) }.padding(.horizontal, 16)
                    Text("Geri getirmek için adının yanındaki göze dokun.").font(.footnote).foregroundColor(.gray)
                } else { topRow }
                if text.isEmpty, !hiddenOnly {
                    groupGrid
                    if !group.subs.isEmpty { subRow }
                    if group == .all { orderRow }
                }
                ScrollView { faceGrid }.id(listID)
            }
            .padding(.top, 8)
            .navigationTitle("Tema galerisi")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    @ViewBuilder private var hiddenRow: some View {
        if hiddenOnly {
            if FaceHide.list.isEmpty { Text("Gizli kadran kalmadı.").font(.callout).foregroundColor(.gray).padding(20) }
        } else {
            Text("Beğenmediğin kadranı gizlemek için adının yanındaki göze dokun. Silinmez.").font(.footnote).foregroundColor(.gray).padding(.bottom, 2)
        }
    }

    private var topRow: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundColor(.gray)
                TextField("Ad ya da numara", text: $query).font(.system(size: 16)).autocorrectionDisabled().submitLabel(.done)
                if !query.isEmpty {
                    Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundColor(.gray) }.buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12).frame(height: 42).background(RoundedRectangle(cornerRadius: 13).fill(box))
            if let custom = custom {
                Button(action: custom) {
                    HStack(spacing: 6) {
                        Image(systemName: "paintbrush.pointed.fill").font(.system(size: 14))
                        Text("Kendi kadranın").font(.system(size: 14, weight: .medium)).lineLimit(1)
                    }
                    .foregroundColor(.uiInk).padding(.horizontal, 12).frame(height: 42).background(RoundedRectangle(cornerRadius: 13).fill(box))
                }
                .buttonStyle(.plain).fixedSize()
            }
        }
        .padding(.horizontal, 16)
    }

    private var groupGrid: some View {
        VStack(spacing: 8) {
        if !GalleryGroup.lastUsed.isEmpty { wideButton(.used, "Son \(GalleryGroup.lastUsed.count)") }
        wideButton(.new, "Son \(GalleryGroup.newCount)")
        wideButton(.all, "\(GalleryGroup.byDate.count) kadran")
        if hideRev >= 0, !FaceHide.list.isEmpty {
            Button { query = ""; hiddenOnly = true } label: {
                HStack(spacing: 8) {
                    Image(systemName: "eye.slash").font(.system(size: 17)).frame(width: 24)
                    Text("Gizlenenler").font(.system(size: 14, weight: .medium))
                    Spacer()
                    Text("\(FaceHide.list.count) kadran").font(.system(size: 12.5)).opacity(0.7)
                }
                .foregroundColor(Color.tone(0.84)).padding(.horizontal, 16).frame(maxWidth: .infinity).frame(height: 44)
                .background(RoundedRectangle(cornerRadius: 15).fill(box)).contentShape(Rectangle())
            }.buttonStyle(.plain)
        }
        LazyVGrid(columns: groupCols, spacing: 8) {
            ForEach(GalleryGroup.allCases.filter { $0 != .new && $0 != .all && $0 != .used }) { g in
                let on = g == group
                Button { group = g } label: {
                    VStack(spacing: 5) {
                        Image(systemName: g.icon).font(.system(size: 20)).frame(height: 24)
                        Text(g.rawValue).font(.system(size: 12.5, weight: .medium)).lineLimit(1)
                    }
                    .foregroundColor(on ? Color.uiInk : Color.tone(0.84))
                    .frame(maxWidth: .infinity).frame(height: 64)
                    .background(RoundedRectangle(cornerRadius: 15).fill(on ? accent.opacity(0.5) : box))
                    .overlay(RoundedRectangle(cornerRadius: 15).stroke(on ? accent : Color.clear, lineWidth: 1.5))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        }
        .padding(.horizontal, 16)
    }

    /// Boydan boya düğme: Yeni kadranlar ve Tüm kadranlar
    private func wideButton(_ g: GalleryGroup, _ note: String) -> some View {
        let on = group == g
        return Button { group = g } label: {
            HStack(spacing: 8) {
                Image(systemName: g.icon).font(.system(size: 17)).frame(width: 24)
                Text(g.rawValue).font(.system(size: 14, weight: .medium))
                Spacer()
                Text(note).font(.system(size: 12.5)).opacity(0.7)
            }
            .foregroundColor(on ? Color.uiInk : Color.tone(0.84))
            .padding(.horizontal, 16).frame(maxWidth: .infinity).frame(height: 44)
            .background(RoundedRectangle(cornerRadius: 15).fill(on ? accent.opacity(0.5) : box))
            .overlay(RoundedRectangle(cornerRadius: 15).stroke(on ? accent : Color.clear, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// Tüm kadranlar: solda sıralama, sağda süzgeç
    private var orderRow: some View {
        HStack(spacing: 8) {
            Menu {
                Picker("Sırala", selection: $order) { ForEach(GalleryGroup.Order.allCases) { o in Text(o.rawValue).tag(o) } }
            } label: { pill("arrow.up.arrow.down", order.rawValue, false) }
            Menu {
                Picker("Filtre", selection: $filter) {
                    Text("Hepsi (\(GalleryGroup.byDate.count))").tag("")
                    ForEach(FaceFit.filters.map { $0.name }, id: \.self) { f in Text("\(f) (\(GalleryGroup.every(.new, f).count))").tag(f) }
                    ForEach(GalleryGroup.filters) { g in Text("\(g.rawValue) (\(GalleryGroup.every(.new, g.rawValue).count))").tag(g.rawValue) }
                }
            } label: { pill("line.3.horizontal.decrease.circle", filter.isEmpty ? "Filtre: Hepsi" : FaceFit.filters.contains(where: { $0.name == filter }) ? filter : "Filtre: " + filter, !filter.isEmpty) }
        }
        .padding(.horizontal, 16)
        .onChange(of: order) { v in UserDefaults.standard.set(v.rawValue, forKey: "galOrder") }
    }
    private func pill(_ icon: String, _ t: String, _ on: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 14))
            Text(t).font(.system(size: 14, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            Image(systemName: "chevron.down").font(.system(size: 11, weight: .semibold)).opacity(0.6)
        }
        .foregroundColor(on ? Color.uiInk : Color.tone(0.84))
        .padding(.horizontal, 12).frame(maxWidth: .infinity).frame(height: 38)
        .background(Capsule().fill(on ? accent.opacity(0.5) : box))
        .contentShape(Capsule())
    }

    private var subRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(group.subs, id: \.self) { s in
                    let on = s == sub
                    Button { subs[group.rawValue] = s } label: {
                        Text(s).font(.system(size: 14, weight: .medium)).padding(.horizontal, 11).frame(height: 32)
                            .foregroundColor(on ? Color.dyn(.black, .white) : Color.tone(0.72)).background(Capsule().fill(on ? Color.uiInk : Color.clear))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    /// Liquid Glass sekmesinde ortak ön ad yazılmaz, yoksa kadranın asıl adı kesiliyor
    private func shortName(_ n: String) -> String {
        let pre = "Liquid Glass "
        guard group == .wx, sub == "Liquid Glass", n.hasPrefix(pre) else { return n }
        let r = String(n.dropFirst(pre.count))
        return r.prefix(1).uppercased(with: Locale(identifier: "tr_TR")) + r.dropFirst()
    }

    private func card(_ t: Gallery.T) -> some View {
        let sel = design.template == t.template, fav = favs.contains(t.template)
        let isWx = GalleryGroup.place(t).group == .wx
        return VStack(alignment: .leading, spacing: 5) {
            Button { choose(t.template) } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 26).fill(Color.tone(0.09))
                    if let img = cache.images[t.template] {
                        Image(uiImage: img).resizable().aspectRatio(410.0 / 502.0, contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 20)).padding(6)
                    } else { ProgressView() }
                }
                .aspectRatio(410.0 / 502.0, contentMode: .fit)
                .overlay(RoundedRectangle(cornerRadius: 26).stroke(sel ? accent : Color.tone(0.2), lineWidth: sel ? 3 : 1))
            }
            .buttonStyle(.plain)
            .contextMenu {
                Button { toggleFav(t.template) } label: { Label(fav ? "Favorilerden çıkar" : "Favoriye ekle", systemImage: fav ? "heart.slash" : "heart") }
                Button { withAnimation { FaceHide.toggle(t.template); hideRev += 1 } } label: { Label(FaceHide.has(t.template) ? "Geri getir" : "Bu kadranı gizle", systemImage: FaceHide.has(t.template) ? "eye" : "eye.slash") }
            }
            HStack(spacing: 4) {
                (Text(FaceNumber.label(t.template)).foregroundColor(accent) + Text(shortName(t.name)).foregroundColor(.uiInk)).font(.system(size: 15, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.75)
                Spacer(minLength: 0)
                let gone = FaceHide.has(t.template)
                Button { withAnimation { FaceHide.toggle(t.template); hideRev += 1 } } label: {
                    Image(systemName: gone ? "eye" : "eye.slash").font(.system(size: 16))
                        .foregroundColor(gone ? accent : Color.tone(0.6)).frame(width: 30, height: 34).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityLabel(gone ? "Geri getir" : "Bu kadranı gizle")
                Button { withAnimation { toggleFav(t.template) } } label: {
                    Image(systemName: fav ? "heart.fill" : "heart").font(.system(size: 19))
                        .foregroundColor(fav ? Color(red: 1, green: 0.3, blue: 0.4) : Color.tone(0.6))
                        .frame(width: 32, height: 34).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.leading, 4)
            FaceFitLine(template: t.template) { infoFor = t }
            if isWx, SkyHours.kind(t.name) != nil {
                VStack(alignment: .leading, spacing: 4) {
                    Button { hoursFor = t } label: {
                        HStack(spacing: 3) {
                            Text("Saatleri gör").font(.system(size: 13.5, weight: .semibold))
                            Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold))
                        }
                        .foregroundColor(Color.dyn(UIColor(red: 0.68, green: 0.6, blue: 1, alpha: 1), UIColor(red: 0.4, green: 0.27, blue: 0.95, alpha: 1))).padding(.vertical, 5).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.leading, 4)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .onAppear { cache.load(t.template, design) }
    }
}

/// Buzlu cam düğme: iOS 26'da Apple'ın camı, eskisinde bulanık malzeme
struct GlassPlate: ViewModifier {
    var tint: Color? = nil, radius: CGFloat = 24
    init(tint: Color? = nil, radius: CGFloat = 24) { self.tint = tint; self.radius = radius }
    @ViewBuilder func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) { content.glassEffect(.regular.tint(tint?.opacity(0.35)).interactive(), in: RoundedRectangle(cornerRadius: radius)) } else { frosted(content) }
        #else
        frosted(content)
        #endif
    }
    private func frosted(_ c: Content) -> some View {
        c.background { ZStack { RoundedRectangle(cornerRadius: radius).fill(.ultraThinMaterial); if let t = tint { RoundedRectangle(cornerRadius: radius).fill(t.opacity(0.38)) } } }
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(LinearGradient(colors: [.white.opacity(0.75), .white.opacity(0.15)], startPoint: .top, endPoint: .bottom), lineWidth: 1))
            .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
    }
}
struct GlassSheet: ViewModifier {
    init() {}
    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 16.4, *) { content.presentationBackground(.ultraThinMaterial).presentationCornerRadius(36) } else { content }
    }
}
