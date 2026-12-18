import SwiftUI
import UIKit

/// Cevapsız sayısı ve semt adı, kadran yeniden yüklenmeden değişir. Saat iki sayıyı hava paketinden canlı okuyor:
/// tür 21 = bugünün en düşüğü, tür 20 = bugünün en yükseği (o günün hava kodu 0 olmalı, yoksa saat üstüne 1-2 ekliyor; 17.12.2026'da videoyla ölçüldü).
/// Bu sayıların rakam resimleri yerine semt adları ve cevapsız yazıları konur: sayı değişince saat başka resmi gösterir.
/// Design: Ali Kıyak
enum LiveText {
    static let typeCity = 21, typeMissed = 20
    private static var ud: UserDefaults { .standard }
    static var on: Bool { get { ud.object(forKey: "liveText") as? Bool ?? true } set { ud.set(newValue, forKey: "liveText") } }

    // MARK: semtler
    /// Kadrana konacak adlar (en fazla 8; fazlası dosyayı büyütür): şimdiki yer, ilçesi, sık gidilenler, çevredeki ilçe ve semtler.
    /// Böylece semt adı bulunamayınca ya da yeni bir semte gidince de kadran yüklenmeden doğru ilçe yazılabilir.
    static let maxNames = 8
    static func names() -> [String] {
        let cur = ud.string(forKey: "xCity") ?? ""
        guard !cur.isEmpty else { return [] }
        let h = (ud.dictionary(forKey: "cityHist") as? [String: Int]) ?? [:]
        let hist: [String] = h.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }.map { $0.key }
        let near = Nearby.names
        var out = [cur]
        func add(_ n: String) {
            // uzun adlar bütün yazıyı küçültür: onların yerine ilçe yazılır
            if !n.isEmpty, n != "Konum", n.count <= 19, !out.contains(n), out.count < maxNames { out.append(n) }
        }
        add(district(cur))
        for n in hist.prefix(3) { add(n) }
        var ilce: [String] = []
        for n in near + hist { let d = district(n); if !d.isEmpty, !out.contains(d), !ilce.contains(d) { ilce.append(d) } }
        for d in ilce.prefix(2) { add(d) }
        for n in hist.dropFirst(3).prefix(2) { add(n) }
        for n in near { add(n) }
        return out
    }
    /// "Mamak, Misket" → "Mamak". Yalnız semt yazılıyorsa ilçe bilinmez.
    static func district(_ city: String) -> String {
        if ud.integer(forKey: "cityMode") == 1 { return "" }
        return city.components(separatedBy: ", ").first ?? city
    }
    /// Yeni bir semte geçildiğinde bir kez sayılır
    static func visit(_ city: String) {
        guard !city.isEmpty, city != ud.string(forKey: "cityLast") else { return }
        ud.set(city, forKey: "cityLast")
        var h = (ud.dictionary(forKey: "cityHist") as? [String: Int]) ?? [:]
        h[city, default: 0] += 1
        if h.count > 40 { h = h.filter { $0.value > 1 || $0.key == city } }
        ud.set(h, forKey: "cityHist")
    }
    /// Gönderilmekte olan kadranın semtleri (önizlemede nil)
    static var building: [String]? = nil
    static var cities: [String] { building ?? names() }
    static func index(_ list: [String]) -> Int { find(ud.string(forKey: "xCity") ?? "", list) ?? 0 }
    /// Adın kendisi, yoksa ilçesi
    private static func find(_ city: String, _ list: [String]) -> Int? { list.firstIndex(of: city) ?? list.firstIndex(of: district(city)) }
    static func knows(_ city: String) -> Bool { find(city, onFace.cities) != nil }

    // MARK: cevapsız
    /// Canlı cevapsız yeri boş mu: aynı satırda uzun hava yazısı, not ya da araba yazısı varken eski yöntem kullanılır
    static func missedOK(_ s: Design) -> Bool {
        on && s.showMissed && !s.showWxTime && FaceLine.note == nil && !(Car.onFaceOn && Car.fresh && Car.text != nil)
            && ud.object(forKey: "missedNoRoom") as? Int != s.template && ![97, 98, 99].contains(s.template)
    }
    /// Tek sayı iki bilgi taşır. Onlar basamağı bildirim simgesi (1: yok, 2…5: uygulamalar), birler basamağı cevapsız (0: yok, 6…9: 1…4+).
    /// Rakamlar ayrı olduğu için her öğe ötekinin basamağında boş resim gösterir.
    static func value(_ n: Int, _ badge: Int) -> Int { 10 * (1 + badge) + (n <= 0 ? 0 : 5 + min(n, 4)) }
    /// Eski sürümün saatteki kadranı (10: yok, 12…19: 1…8 cevapsız)
    static func oldValue(_ n: Int) -> Int { n <= 0 ? 10 : 11 + min(n, 8) }
    /// Saate gitmesi gereken durum; gidenle (sent) karşılaştırılır
    static var now: Int { MissedCalls.count * 10 + AppBadge.state(AppBadge.faceIds) }

    // MARK: saatteki kadranın durumu
    struct State { var cities: [String] = []; var missed = false; var badge = false; var v2 = true; var any: Bool { missed || badge || !cities.isEmpty } }
    static var onFace: State {
        get { State(cities: ud.stringArray(forKey: "liveCities") ?? [], missed: ud.bool(forKey: "liveMissed"), badge: ud.bool(forKey: "liveBadge"), v2: ud.bool(forKey: "liveV2")) }
        set { ud.set(newValue.cities, forKey: "liveCities"); ud.set(newValue.missed, forKey: "liveMissed"); ud.set(newValue.badge, forKey: "liveBadge"); ud.set(newValue.v2, forKey: "liveV2") }
    }
    static func state(_ L: Renderer.Layout) -> State {
        State(cities: L.items.contains { $0.kind == 6 && $0.type == typeCity } ? cities : [], missed: L.items.contains { $0.tag == "cevapsiz" }, badge: L.items.contains { $0.tag == "rozet" || hasBadge($0) })
    }
    static var sent: Int { get { ud.integer(forKey: "missedSent") } set { ud.set(newValue, forKey: "missedSent") } }

    /// Hava paketindeki "bugün" tahminine semt sırasını ve cevapsız sayısını koyar
    static func patch(_ p: [UInt8], _ st: State, _ ids: [String] = AppBadge.faceIds) -> [UInt8] {
        guard st.any else { return p }
        var o = p, i = 0
        while i + 1 < o.count {
            let n = Int(o[i + 1])
            if o[i] == 0x1d, n >= 5, i + 6 < o.count, o[i + 2] == 1 {
                o[i + 3] = 0; o[i + 4] = 0
                o[i + 5] = UInt8(index(st.cities))
                o[i + 6] = UInt8(st.v2 ? value(MissedCalls.count, st.badge ? AppBadge.state(ids) : 0) : oldValue(MissedCalls.count))
                return o
            }
            i += 2 + n
        }
        return o
    }

    // MARK: çizim
    static func cityItem(_ L: Renderer.Layout, _ s: Design, _ f: UIFont, _ col: UIColor) -> Renderer.Item? {
        let list = cities
        guard on, !list.isEmpty else { return nil }
        let words = list.map { "➤ " + $0 }
        var ws = Renderer.wordSet(f, words, col), fs = f.pointSize
        while ws.w > FaceBuilder.W - 16, fs > 14 { fs -= 1; ws = Renderer.wordSet(Renderer.font(2, fs), words, col) }
        guard ws.w <= FaceBuilder.W - 16 else { return nil }
        let imgs = (0..<10).map { ws.imgs[$0 < list.count ? $0 : 0] }
        let spot = Renderer.freeSpot(L, ws.w, ws.h, prefY: s.showPrayer ? 104 : 80)
        let it = Renderer.Item(6, imgs, spot.0, spot.1, type: typeCity, align: Align.left, dw: ws.w, dh: ws.h, sample: index(list))
        it.tag = "konum"
        return it
    }

    /// Semti kendi çizen kadranlar için: aynı yerde, sola dayalı, canlı semt. Kapalıysa false döner, kadran yazıyı kendi çizer.
    static func addCity(_ L: inout Renderer.Layout, _ size: CGFloat, _ col: UIColor, x: Int, cy: Int, maxW: Int) -> Bool {
        let list = cities
        guard on, !list.isEmpty else { return false }
        var fs = size
        var ws = Renderer.wordSet(Renderer.font(2, fs), list, col)
        while ws.w > maxW, fs > 20 { fs -= 2; ws = Renderer.wordSet(Renderer.font(2, fs), list, col) }
        guard ws.w <= maxW else { return false }
        // kısa adlar da okun hemen yanında başlasın (hazır resimler ortalı çizilir)
        let f = Renderer.font(2, fs)
        let left = list.enumerated().map { i, n -> Bitmap in
            let b = Bitmap(ws.w, ws.h)
            b.draw(ws.imgs[i], 3 - (CGFloat(ws.w) - Renderer.advance(f, n)) / 2, 0)
            return b
        }
        let it = Renderer.Item(6, (0..<10).map { left[$0 < list.count ? $0 : 0] }, x, cy - ws.h / 2, type: typeCity, align: Align.left, dw: ws.w, dh: ws.h, sample: index(list))
        it.tag = "sabit_konum"
        L.items.append(it)
        return true
    }

    static func addMissed(_ L: inout Renderer.Layout, _ s: Design) {
        guard missedOK(s) else { return }
        let W = FaceBuilder.W, f = Renderer.font(2, 20 * CGFloat(s.size("havasaat")))
        let red = UIColor(red: 1, green: 0.42, blue: 0.38, alpha: 1)
        let a = Renderer.wordSet(f, (1...4).map { "\u{260E}\u{FE0E} \($0)" + ($0 == 4 ? "+" : "") }, red)
        let b = Renderer.wordSet(f, ["cevapsız"], red)
        let xa = W / 2 - (a.w + b.w - 2) / 2, xb = xa + a.w - 2
        // iki basamak yazılır (boş + yazı): soldaki boş resim de ekranın içinde kalmalı
        guard xa - a.w >= 0, xb - b.w >= 0 else { return }
        let y = L.wxTimeY ?? (FaceBuilder.H - 122), v = value(MissedCalls.count, 0)
        func add(_ words: [Bitmap], _ x: Int, _ w: Int, _ h: Int) {
            let empty = Bitmap(w, h)
            let it = Renderer.Item(6, [Bitmap](repeating: empty, count: 6) + words, x - w, y, type: typeMissed, align: Align.left, dw: w, dh: h, sample: v)
            it.tag = "cevapsiz"
            L.items.append(it)
        }
        add(a.imgs, xa, a.w, a.h)
        add([Bitmap](repeating: b.imgs[0], count: 4), xb, b.w, b.h)
    }

    /// Kalabalık kadran: "☎ 1" ve "cevapsız" tek canlı öğe olur (öğe sınırı 15; dosya biraz büyür)
    static func mergeMissed(_ L: inout Renderer.Layout) {
        let mine = L.items.filter { $0.tag == "cevapsiz" }
        guard mine.count == 2, let a = mine.first, let b = mine.last, a.imgs.count == 10, b.imgs.count == 10 else { return }
        let xa = a.x + a.dw, xb = b.x + b.dw, w = xb + b.dw - xa, h = max(a.dh, b.dh)
        guard w > 0, xa - w >= 0 else { return }
        let empty = Bitmap(w, h)
        let words = (6..<10).map { i -> Bitmap in
            let o = Bitmap(w, h)
            o.draw(a.imgs[i], 0, 0); o.draw(b.imgs[i], CGFloat(xb - xa), 0)
            return o
        }
        let it = Renderer.Item(6, [Bitmap](repeating: empty, count: 6) + words, xa - w, a.y, type: typeMissed, align: Align.left, dw: w, dh: h, sample: a.sample)
        it.tag = "cevapsiz"
        L.items.removeAll { $0.tag == "cevapsiz" }
        L.items.append(it)
    }

    /// Bildirim simgesiyle birleşmiş cevapsız öğesi mi: onlar basamağının resmi boş değildir
    static func hasBadge(_ it: Renderer.Item) -> Bool { it.tag == "cevapsiz" && it.imgs.count == 10 && it.imgs[2] !== it.imgs[0] }
    static let badgeGap = AppBadge.size + 2

    /// Kalabalık kadran: bildirim simgesi cevapsız yazısının hemen soluna, aynı öğenin onlar basamağına konur. Ek öğe harcamaz.
    static func mergeBadge(_ L: inout Renderer.Layout) {
        let a = L.items.filter { $0.tag == "cevapsiz" }
        guard a.count == 1, let c = a.first, let b = L.items.first(where: { $0.tag == "rozet" }), c.imgs.count == 10, b.imgs.count == 10 else { return }
        let w = c.dw, h = max(c.dh, b.dh)
        guard w >= badgeGap else { return }
        let empty = Bitmap(w, h)
        var imgs = [Bitmap](repeating: empty, count: 10)
        for i in 2..<6 where b.imgs[i] !== b.imgs[0] {
            let o = Bitmap(w, h)
            o.draw(b.imgs[i], CGFloat(w - b.dw), CGFloat((h - b.dh) / 2))
            imgs[i] = o
        }
        for i in 6..<10 {
            let o = Bitmap(w, h)
            o.draw(c.imgs[i], 0, CGFloat((h - c.dh) / 2))
            imgs[i] = o
        }
        let v = (b.sample / 10) * 10 + c.sample % 10
        let it = Renderer.Item(6, imgs, c.x, max(0, c.y - (h - c.dh) / 2), type: typeMissed, align: Align.left, dw: w, dh: h, sample: v)
        it.tag = "cevapsiz"
        L.items.removeAll { $0.tag == "cevapsiz" || $0.tag == "rozet" }
        L.items.append(it)
    }

    /// Dakikalık kontrol: sayı gitmediyse yeniden dene
    static func tick() {
        let m = Model.shared
        let st = onFace
        if (st.missed && missedOK(m.d)) || st.badge, now != sent { m.sendLive() }
    }
}

struct LiveTextRow: View {
    let acc: Color
    @State private var on = LiveText.on

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Cevapsız ve semt yüklemeden değişsin", isOn: Binding(get: { on }, set: { v in
                on = v; LiveText.on = v; UserDefaults.standard.removeObject(forKey: "missedNoRoom"); Model.shared.render()
            })).tint(acc)
            Text("Bulunduğun yer, sık gittiğin ve çevredeki semtler kadrana önceden konur, \"Yükseltiliyor\" ekranı çıkmadan değişir. Listede olmayan bir semtte önce yalnız ilçe yazar. Kadran yalnız listede olmayan bir ilçeye gidince yüklenir. Saatin kendi hava ekranında bugünün en düşük ve en yüksek sıcaklığı yanlış görünür. Değiştirince bir kez Saate gönder.").font(.footnote).foregroundColor(.gray)
        }
    }
}
