import AppIntents
import SwiftUI
import UIKit

/// Bildirim gelen uygulamanın simgesi kadranda görünür, kadran yüklenmeden (hava paketindeki "bugünün en yükseği" sayısının onlar basamağı).
/// iPhone bildirimleri uygulamalara vermez; iOS 27 Kestirmeler'deki "bildirim gelince" otomasyonu buradaki eylemi çalıştırır.
/// Simge App Store'dan gelir. Design: Ali Kıyak
struct BadgeApp: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var icon: Data
}

enum AppBadge {
    static let max = 4, size = 42
    private static var ud: UserDefaults { .standard }

    static var apps: [BadgeApp] {
        get { ud.data(forKey: "badgeApps").flatMap { try? JSONDecoder().decode([BadgeApp].self, from: $0) } ?? [] }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "badgeApps") }
    }
    static var unread: [String] {
        get { ud.stringArray(forKey: "badgeUnread") ?? [] }
        set { ud.set(newValue, forKey: "badgeUnread") }
    }
    /// Saatteki kadranın uygulama sırası (liste sonradan değişse de doğru simge görünsün)
    static var faceIds: [String] {
        get { ud.stringArray(forKey: "badgeFace") ?? [] }
        set { ud.set(newValue, forKey: "badgeFace") }
    }
    /// 0: yok, 1…4: okunmamışlardan listede en üstte olan
    static func state(_ ids: [String]) -> Int { (ids.firstIndex { unread.contains($0) } ?? -1) + 1 }

    static func arrived(_ id: String) {
        guard let a = apps.first(where: { $0.id == id }) else { return }
        if !unread.contains(id) { unread.append(id) }
        Model.keepLog(LiveText.onFace.badge && faceIds.contains(id) ? "Bildirim: \(a.name), simgesi kadrana gönderiliyor"
                                                                  : "Bildirim: \(a.name). Simgesi saatteki kadranda yok, bir kez Saate gönder")
        push()
    }
    static func clear(_ id: String?, _ why: String) {
        guard !unread.isEmpty else { return }
        if let id = id { unread.removeAll { $0 == id } } else { unread = [] }
        Model.keepLog("Bildirim simgesi kaldırıldı (\(why))")
        push()
    }
    private static func push() {
        var bt = UIBackgroundTaskIdentifier.invalid
        bt = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(bt); bt = .invalid }
        DispatchQueue.main.async { LiveText.tick() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 25) { if bt != .invalid { UIApplication.shared.endBackgroundTask(bt); bt = .invalid } }
    }

    // MARK: çizim
    private static func picture(_ a: BadgeApp) -> Bitmap {
        let b = Bitmap(size, size)
        let side = CGFloat(size)
        let r = CGRect(x: 1, y: 1, width: side - 2, height: side - 2)
        if let im = UIImage(data: a.icon)?.cgImage {
            b.ctx.saveGState()
            b.ctx.addPath(UIBezierPath(roundedRect: r, cornerRadius: r.width * 0.23).cgPath)
            b.ctx.clip()
            b.draw(im, r)
            b.ctx.restoreGState()
        } else {
            Gallery.symAny(b, ["bell.fill"], side * 0.72, UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 1), cx: side / 2, cy: side / 2)
        }
        return b
    }
    /// Onlar basamağı simgeyi seçer (2…5), birler basamağında hep boş resim çıkar
    static func add(_ L: inout Renderer.Layout, _ s: Design) {
        let list = Array(apps.prefix(max))
        guard LiveText.on, !list.isEmpty, ![97, 98, 99].contains(s.template) else { return }
        let empty = Bitmap(size, size), pics = list.map { picture($0) }
        var imgs = [Bitmap](repeating: empty, count: 10)
        for (i, p) in pics.enumerated() { imgs[i + 2] = p }
        // önizlemede yeri belli olsun diye ilk simge görünür
        let ids: [String] = list.map { $0.id }
        var st: Int = state(ids)
        if LiveText.building == nil && st == 0 { st = 1 }
        let x: Int = FaceBuilder.W / 2 - size / 2
        let v: Int = 10 * (1 + st)
        let it = Renderer.Item(6, imgs, x, 40, type: LiveText.typeMissed, align: Align.left, dw: size, dh: size, sample: v)
        it.tag = "rozet"
        L.items.append(it)
    }

    // MARK: App Store'dan simge
    struct Hit: Identifiable { let id: String, name: String, url: URL }
    static func search(_ q: String) async -> [Hit] {
        var c = URLComponents(string: "https://itunes.apple.com/search")!
        c.queryItems = [URLQueryItem(name: "term", value: q), URLQueryItem(name: "country", value: "tr"),
                        URLQueryItem(name: "entity", value: "software"), URLQueryItem(name: "limit", value: "8")]
        guard let u = c.url, let (d, _) = try? await URLSession.shared.data(from: u),
              let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let rs = j["results"] as? [[String: Any]] else { return [] }
        return rs.compactMap { r in
            guard let id = r["trackId"] as? Int, let n = r["trackName"] as? String, let a = r["artworkUrl100"] as? String, let au = URL(string: a) else { return nil }
            return Hit(id: String(id), name: n, url: au)
        }
    }
    static func add(_ h: Hit) async -> Bool {
        guard apps.count < max, !apps.contains(where: { $0.id == h.id }),
              let (d, _) = try? await URLSession.shared.data(from: h.url), UIImage(data: d) != nil else { return false }
        // uzun mağaza adı kısalsın: "WhatsApp Messenger: …"
        let short = h.name.components(separatedBy: CharacterSet(charactersIn: ":-–|")).first?.trimmingCharacters(in: .whitespaces) ?? h.name
        apps.append(BadgeApp(id: h.id, name: short.isEmpty ? h.name : short, icon: d))
        return true
    }
}

// MARK: - Kestirmeler eylemleri

struct BadgeEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Uygulama"
    static var defaultQuery = BadgeQuery()
    var id: String
    var name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct BadgeQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [BadgeEntity] {
        AppBadge.apps.filter { identifiers.contains($0.id) }.map { BadgeEntity(id: $0.id, name: $0.name) }
    }
    func suggestedEntities() async throws -> [BadgeEntity] { AppBadge.apps.map { BadgeEntity(id: $0.id, name: $0.name) } }
}

struct BadgeOnIntent: AppIntent {
    static var title: LocalizedStringResource = "Bildirim simgesini göster"
    static var description = IntentDescription("Seçtiğin uygulamanın simgesini saatteki kadranda gösterir. \"Bildirim alınca\" otomasyonunda kullan.")
    static var openAppWhenRun = false

    @Parameter(title: "Uygulama")
    var app: BadgeEntity

    static var parameterSummary: some ParameterSummary { Summary("\(\.$app) simgesini kadranda göster") }

    @MainActor
    func perform() async throws -> some IntentResult {
        AppBadge.arrived(app.id)
        // paket saate ulaşana kadar iPhone uygulamayı durdurmasın
        try? await Task.sleep(nanoseconds: 6_000_000_000)
        return .result()
    }
}

struct BadgeOffIntent: AppIntent {
    static var title: LocalizedStringResource = "Bildirim simgesini kaldır"
    static var description = IntentDescription("Kadrandaki bildirim simgesini kaldırır. Uygulama açılınca çalışan otomasyonda kullan. Uygulama seçmezsen hepsi kalkar.")
    static var openAppWhenRun = false

    @Parameter(title: "Uygulama")
    var app: BadgeEntity?

    @MainActor
    func perform() async throws -> some IntentResult {
        AppBadge.clear(app?.id, "Kestirmeler")
        try? await Task.sleep(nanoseconds: 6_000_000_000)
        return .result()
    }
}

// MARK: - Ayarlar

struct BadgeSettings: View {
    let acc: Color
    @State private var apps = AppBadge.apps
    @State private var q = ""
    @State private var hits: [AppBadge.Hit] = []
    @State private var msg = ""
    @State private var working = false

    private func save() { AppBadge.apps = apps; Model.shared.render() }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Bildirim gelince uygulama simgesi").font(.subheadline.weight(.semibold))
            ForEach(apps) { a in row(a) }
            if !apps.isEmpty { Button("Simgeyi kadrandan kaldır") { AppBadge.clear(nil, "düğme") }.font(.footnote) }
            if apps.count < AppBadge.max {
                HStack {
                    TextField("Uygulama ara (ör. WhatsApp)", text: $q).textFieldStyle(.roundedBorder).submitLabel(.search).onSubmit { find() }
                    Button("Ara") { find() }.disabled(working || q.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                ForEach(hits) { h in hitRow(h) }
            }
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(acc) }
            Text("En fazla 4 uygulama. Ekleyince bir kez Saate gönder; sonra simge \"Yükseltiliyor\" çıkmadan gelir. Birkaçından bildirim varsa listede en üstteki görünür. iOS 27 gerekir: Kestirmeler'de her uygulama için \"Bildirim aldığımda\" otomasyonu kur, eylem olarak \"Bildirim simgesini göster\" seç. Kaldırmak için \"Uygulama açıldığında\" otomasyonuna \"Bildirim simgesini kaldır\" ekle. Kadran Atölyesi'ni açınca da kalkar.")
                .font(.footnote).foregroundColor(.gray)
        }
    }

    private func test(_ a: BadgeApp) {
        AppBadge.arrived(a.id)
        msg = AppBadge.faceIds.contains(a.id) ? a.name + " simgesi saate gönderildi. Kadrana bak." : "Önce bir kez Saate gönder."
    }
    private func up(_ a: BadgeApp) {
        guard let i = apps.firstIndex(of: a), i > 0 else { return }
        apps.swapAt(i, i - 1); save()
    }
    private func remove(_ a: BadgeApp) {
        AppBadge.unread.removeAll { $0 == a.id }
        apps.removeAll { $0.id == a.id }
        save()
    }
    private func row(_ a: BadgeApp) -> some View {
        HStack(spacing: 10) {
            Image(uiImage: UIImage(data: a.icon) ?? UIImage()).resizable().frame(width: 30, height: 30).clipShape(RoundedRectangle(cornerRadius: 7))
            Text(a.name).lineLimit(1)
            Spacer()
            Button { up(a) } label: { Image(systemName: "arrow.up") }
            Button("Dene") { test(a) }
            Button { remove(a) } label: { Image(systemName: "trash").foregroundColor(.red) }
        }
        .buttonStyle(.borderless)
    }
    private func pick(_ h: AppBadge.Hit) {
        working = true
        Task { @MainActor in
            let ok = await AppBadge.add(h)
            working = false; apps = AppBadge.apps
            if ok { msg = (apps.last?.name ?? h.name) + " eklendi. Bitince bir kez Saate gönder."; hits = []; q = ""; Model.shared.render() }
            else { msg = "Eklenemedi." }
        }
    }
    private func hitRow(_ h: AppBadge.Hit) -> some View {
        Button { pick(h) } label: {
            HStack {
                AsyncImage(url: h.url) { $0.resizable() } placeholder: { Color.gray }
                    .frame(width: 28, height: 28).clipShape(RoundedRectangle(cornerRadius: 7))
                Text(h.name).lineLimit(1).font(.footnote)
                Spacer()
                Image(systemName: "plus.circle.fill")
            }
        }
        .buttonStyle(.borderless).disabled(working)
    }

    private func find() {
        let t = q.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        working = true; msg = ""
        Task { @MainActor in
            hits = await AppBadge.search(t)
            working = false
            if hits.isEmpty { msg = "Bulunamadı ya da internet yok." }
        }
    }
}
