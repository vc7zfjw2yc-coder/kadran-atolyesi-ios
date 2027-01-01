import SwiftUI
import UIKit

/// Cevapsız sayısı ve semt adı, kadran yeniden yüklenmeden değişir. Saat iki sayıyı hava paketinden canlı okuyor:
/// tür 21 = bugünün en düşüğü, tür 20 = bugünün en yükseği (o günün hava kodu 0 olmalı, yoksa saat üstüne 1-2 ekliyor; 17.12.2026'da videoyla ölçüldü).
/// Bu sayıların rakam resimleri yerine semt adları ve cevapsız yazıları konur: sayı değişince saat başka resmi gösterir.
/// Yönetici: Ali Kıyak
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
    static var cities: [String] { let a = FaceSame.drawnCities ?? building ?? names(); return HideTimer.wanted(HideTimer.drawing ?? Model.shared.d.template) ? Array(a.prefix(HideTimer.cityMax)) : a }
    static func index(_ list: [String]) -> Int { find(ud.string(forKey: "xCity") ?? "", list) ?? 0 }
    /// Adın kendisi, yoksa ilçesi
    private static func find(_ city: String, _ list: [String]) -> Int? { list.firstIndex(of: city) ?? list.firstIndex(of: district(city)) }
    static func knows(_ city: String) -> Bool { find(city, onFace.cities) != nil }

    // MARK: cevapsız
    /// Canlı cevapsız yeri boş mu: aynı satırda uzun hava yazısı, not ya da araba yazısı varken eski yöntem kullanılır
    /// Cevapsız aramayı hiç göstermeyen kadranlar: arama gelince kadran boşuna yüklenmesin (gece de uyandırmasın)
    static func quiet(_ t: Int) -> Bool { if HideTimer.wanted(t) { return true }; let n = Gallery.name(t) ?? ""; return NightClock.names.contains(n) || PicFace.names.contains(n) || n == DinFace.sky || n == Gallery.photoTimeName || n == DepthFace.name || n == MoonFace.name || n == ReadyFace.name || n == OwnPicFace.name || CityFace.list.contains(n) || GlassWx.list.contains(n) || PackFace.list.contains(n) || n == StepFace.name || n == WayFace.name || TallFace.list.contains(n) || StripeFace.list.contains(n) || n == AIFace.name || n == AIFace.dual || n == TopoFace.name || n == PeakFace.name || n == RainModular.name || TrioFace.list.contains(n) || n == MarkFace.name || n == BadgeFace.badge || n == BadgeFace.photo || n == DiceFace.name || n == DrawFace.name || NumFace.list.contains(n) || RingFace.list.contains(n) }
    static func missedOK(_ s: Design) -> Bool {
        !HideTimer.wanted(s.template) && (!quiet(s.template) || s.extra("missed")) && on && s.showMissed && (!s.showWxTime || Renderer.bare(s.template)) && FaceLine.note == nil && !(Car.onFaceOn && Car.fresh && Car.text != nil)
            && ud.object(forKey: "missedNoRoom") as? Int != s.template && ![97, 98, 99].contains(s.template)
    }
    /// Onlar basamağı hep 1 (boş resim), birler basamağı cevapsız (0: yok, 6…9: 1…4+).
    static func value(_ n: Int) -> Int { 10 + (n <= 0 ? 0 : 5 + min(n, 4)) }
    /// Eski sürümün saatteki kadranı (10: yok, 12…19: 1…8 cevapsız)
    static func oldValue(_ n: Int) -> Int { n <= 0 ? 10 : 11 + min(n, 8) }
    /// Saate gitmesi gereken durum; gidenle (sent) karşılaştırılır
    static var now: Int { MissedCalls.count }

    // MARK: saatteki kadranın durumu
    struct State { var cities: [String] = []; var missed = false; var v2 = true; var sky = false; var alert = false; var wear = false; var night = false; var timer = false; var oxy = false; var dice = false; var draw = false; var ram = false; var home = false; var water = false; var exit = false; var slots: [String] = []; var names: [String] = []; var ring = false; var way = false; var any: Bool { way || water || exit || home || ram || draw || dice || timer || oxy || missed || sky || alert || wear || night || !cities.isEmpty } }
    static var onFace: State {
        get { State(cities: ud.stringArray(forKey: "liveCities") ?? [], missed: ud.bool(forKey: "liveMissed"), v2: ud.bool(forKey: "liveV2"), sky: ud.bool(forKey: "liveSky"), alert: ud.bool(forKey: "liveAlert"), wear: ud.bool(forKey: "liveWear"), night: ud.bool(forKey: "liveNight"), timer: ud.bool(forKey: "liveTimer"), oxy: ud.bool(forKey: "liveOxy"), dice: ud.bool(forKey: "liveDice"), draw: ud.bool(forKey: "liveDraw"), ram: ud.bool(forKey: "liveRam"), home: ud.bool(forKey: "liveHome"), water: ud.bool(forKey: "liveWater"), exit: ud.bool(forKey: "liveExit"), slots: ud.stringArray(forKey: "liveSlots") ?? [], names: ud.stringArray(forKey: "liveTimerNames") ?? [], ring: ud.bool(forKey: "liveRing"), way: ud.bool(forKey: "liveWay")) }
        set { ud.set(newValue.cities, forKey: "liveCities"); ud.set(newValue.missed, forKey: "liveMissed"); ud.set(newValue.v2, forKey: "liveV2"); ud.set(newValue.sky, forKey: "liveSky"); ud.set(newValue.alert, forKey: "liveAlert"); ud.set(newValue.wear, forKey: "liveWear"); ud.set(newValue.night, forKey: "liveNight"); ud.set(newValue.timer, forKey: "liveTimer"); ud.set(newValue.oxy, forKey: "liveOxy"); ud.set(newValue.dice, forKey: "liveDice"); ud.set(newValue.draw, forKey: "liveDraw"); ud.set(newValue.ram, forKey: "liveRam"); ud.set(newValue.home, forKey: "liveHome"); ud.set(newValue.water, forKey: "liveWater"); ud.set(newValue.exit, forKey: "liveExit"); ud.set(newValue.slots, forKey: "liveSlots"); ud.set(newValue.ring, forKey: "liveRing"); ud.set(newValue.way, forKey: "liveWay"); if newValue.timer { StripAlert.mark() }; if newValue.oxy { RingFace.oxyLoaded() }; if newValue.timer { ud.set(newValue.names, forKey: "liveTimerNames") }; if newValue.night { NightSwitch.sent = -1 } }
    }
    static func state(_ L: Renderer.Layout) -> State {
        if L.items.contains(where: { $0.tag == WayFace.tag }) { return State(way: true) }
        if L.items.contains(where: { $0.tag == DiceFace.tag }) { return State(dice: true) }
        if L.items.contains(where: { $0.tag == DrawFace.tag }) { return State(draw: true) }
        if L.items.contains(where: { $0.tag == Ramadan.tag }) { return State(ram: true) }
        if L.items.contains(where: { $0.tag == HomeWay.tag }) { return State(home: true) }
        if L.items.contains(where: { $0.tag == Water.tag }) { return State(water: true) }
        if L.items.contains(where: { $0.tag == ExitClock.tag }) { return State(exit: true) }
        // Gökyüzü hava 4: aynı kanal gökyüzünü seçer, semt canlı değildir
        if L.items.contains(where: { $0.tag == AIFace.dualTag }) { return State(night: true) }
        if L.items.contains(where: { $0.tag == RingFace.oxyTag }) { return State(oxy: true) }
        if LiveSky.has(L) { return State(cities: [], missed: L.items.contains { $0.tag == "cevapsiz" }, sky: true) }
        return State(cities: L.items.contains { $0.kind == 6 && $0.type == typeCity && $0.tag != FaceAlert.tag && $0.tag != HideTimer.tag } ? cities : [], missed: L.items.contains { $0.tag == "cevapsiz" },
                     alert: L.items.contains { $0.tag == FaceAlert.tag }, wear: L.items.contains { $0.tag == PicFace.wearTag }, timer: L.items.contains { $0.tag == HideTimer.tag }, slots: L.items.contains { $0.tag == HideTimer.tag } ? HideTimer.alerts.map { $0.key } : [], names: HideTimer.names(in: L), ring: L.items.contains { $0.tag == HideTimer.tag && $0.type == typeCity && $0.dh == StepFace.side })
    }
    static var sent: Int { get { ud.integer(forKey: "missedSent") } set { ud.set(newValue, forKey: "missedSent") } }

    /// Hava paketindeki "bugün" tahminine semt sırasını ve cevapsız sayısını koyar
    static func patch(_ p: [UInt8], _ st: State) -> [UInt8] {
        let soft = st.timer ? HideTimer.values() : nil
        let alert = st.timer && !Coach.active ? StripAlert.current(st.slots) : nil
        let coach = soft?.0 ?? (HideTimer.running ? nil : Coach.value)   // Pomodoro ya da koşu ekranı saatteyken aynı sayı ekranı seçer
        guard st.any || coach != nil else { return p }
        var o = p, i = 0
        while i + 1 < o.count {
            let n = Int(o[i + 1])
            if o[i] == 0x1d, n >= 5, i + 6 < o.count, o[i + 2] == 1 {
                o[i + 3] = 0; o[i + 4] = 0
                o[i + 5] = coach.map { UInt8(max(0, min(9, $0))) } ?? UInt8(st.oxy ? RingFace.oxyValue() - 91 : st.night ? NightSwitch.index : alert != nil ? alert!.0 : st.sky ? LiveSky.index() : st.alert && FaceAlert.liveValue > 0 ? FaceAlert.liveValue : index(st.cities))
                o[i + 6] = UInt8(soft != nil ? soft!.1 : alert != nil ? alert!.1 : st.oxy ? RingFace.oxyValue() : st.wear ? PicFace.wearNow : st.v2 ? value(MissedCalls.count) : oldValue(MissedCalls.count))
                if st.way && coach == nil { o[i + 5] = UInt8(WayFinder.state); o[i + 6] = UInt8(WayFinder.tens) }
                if st.dice && coach == nil { o[i + 5] = UInt8(DiceFace.total); o[i + 6] = UInt8(DiceFace.packed) }
                if st.ram && coach == nil { let v = Ramadan.value(); o[i + 5] = UInt8(v.0); o[i + 6] = UInt8(v.1) }
                if st.home && coach == nil { let v = HomeWay.value; o[i + 5] = UInt8(v.0); o[i + 6] = UInt8(v.1) }
                if st.water && coach == nil { let v = Water.value(Water.state); o[i + 5] = UInt8(v.0); o[i + 6] = UInt8(v.1) }
                if st.exit && coach == nil { let v = ExitClock.value(ExitClock.left); o[i + 5] = UInt8(v.0); o[i + 6] = UInt8(v.1) }
                if st.draw && coach == nil { o[i + 6] = UInt8(DrawFace.value) }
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
        while ws.w > maxW, fs > 14 { fs -= 1; ws = Renderer.wordSet(Renderer.font(2, fs), list, col) }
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
        guard missedOK(s), Renderer.open(s, "missed", true), !L.items.contains(where: { $0.tag == "cevapsiz" }) else { return }
        let W = FaceBuilder.W, f = Renderer.font(2, 20 * CGFloat(s.size("havasaat")))
        let red = UIColor(red: 1, green: 0.42, blue: 0.38, alpha: 1)
        let a = Renderer.wordSet(f, (1...4).map { "\u{260E}\u{FE0E} \($0)" + ($0 == 4 ? "+" : "") }, red)
        let b = Renderer.wordSet(f, ["cevapsız"], red)
        let xa = W / 2 - (a.w + b.w - 2) / 2, xb = xa + a.w - 2
        // iki basamak yazılır (boş + yazı): soldaki boş resim de ekranın içinde kalmalı
        guard xa - a.w >= 0, xb - b.w >= 0 else { return }
        let y = L.wxTimeY ?? (FaceBuilder.H - 122), v = value(MissedCalls.count)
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

    /// Dakikalık kontrol: sayı gitmediyse yeniden dene
    static func tick() {
        let m = Model.shared
        let st = onFace
        if st.missed, missedOK(m.d), now != sent { m.sendLive() }
    }
}

struct LiveTextRow: View {
    let acc: Color
    @State private var on = LiveText.on
    init(acc: Color) { self.acc = acc }
    static let help = "\"Cevapsız ve semt yüklemeden değişsin\" açıkken bulunduğun yer, sık gittiğin ve çevredeki semtler kadrana önceden konur, \"Yükseltiliyor\" ekranı çıkmadan değişir. Listede olmayan bir semtte önce yalnız ilçe yazar. Kadran yalnız listede olmayan bir ilçeye gidince yüklenir. Saatin kendi hava ekranında bugünün en düşük ve en yüksek sıcaklığı yanlış görünür. Değiştirince bir kez Saate gönder."

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Cevapsız ve semt yüklemeden değişsin", isOn: Binding(get: { on }, set: { v in
                on = v; LiveText.on = v; UserDefaults.standard.removeObject(forKey: "missedNoRoom"); Model.shared.render()
            })).tint(acc).font(.subheadline)
        }
    }
}
