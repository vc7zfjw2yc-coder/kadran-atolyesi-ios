import CoreLocation
import SwiftUI
import UIKit

/// Yüklemesiz geri sayım (Ali'nin isteği, 28.12.2026): sayaç, kadranın alt bölümünün altında gizli durur. Üstünü iki parça örter;
/// parçaların resmini tür 21 sayısı seçer (semt adını seçen sayı), dakikayı tür 20 gösterir, saniyeyi saat kendi sayar.
/// Başlatınca, her dakikada ve bitince yalnız küçük hava paketi gider, "Yükseltiliyor" çıkmaz. Gece dağı'nda saatte denendi (29.12.2026).
/// Öbür kadranlarda sayaç en boş yere küçük bir şerit olarak konur (HideStrip). Yönetici: Ali Kıyak
enum HideTimer {
    static let tag = "sabit_sayac", cityMax = 2, over = 9
    private static var ud: UserDefaults { .standard }
    static var on: Bool { get { ud.bool(forKey: "hideTimer") } set { ud.set(newValue, forKey: "hideTimer") } }
    /// Aynı komutu başka iş için kullanan ya da sayaç eklenince renkleri bozulan kadranlar
    static func apart(_ t: Int) -> Bool { let n = Gallery.name(t) ?? ""; return n == LiveSky.faceName || PackFace.arcs.contains(n) || n == DiceFace.name || n == DrawFace.name || n == PackFace.ram || n == PackFace.home || n == PackFace.water || n == PackFace.exit || n == WayFace.name || n == RingFace.oxygen || n == AIFace.dual || PicFace.names.contains(n) || ["Sayılar tek", "Hareketli hava"].contains(n) || [97, 98, 99].contains(t) }
    static func wanted(_ t: Int) -> Bool { on && !apart(t) }
    /// Saatteki kadranda hazır mı
    static var ready: Bool { on && LiveText.onFace.timer }
    /// Süren geri sayım bu yolla mı gösteriliyor
    static var running: Bool { Coach.active && ud.bool(forKey: "coachSoft") }

    /// Örtünün on resmi: önce semtler, sonra açık uyarılar, sonra sayaç adları, 9 bitti
    static var alerts: [StripAlert] { let a = basic; return way ? Array(a.prefix(5)) + [.yon] : a }
    /// Arabanın yönü bu çizimde var mı: yer ya da dosya darsa önce o çıkar, sayaç ve uyarılar kalır
    static var way: Bool { !noWay && slim < 6 && Gallery.name(drawing ?? Model.shared.d.template) != StepFace.name }
    private static var noWay: Bool { get { slotOf("yonsuz") as? Bool ?? false } set { put("yonsuz", newValue ? true : nil) } }
    private static var basic: [StripAlert] {
        if Gallery.name(drawing ?? Model.shared.d.template) == StepFace.name { return [] }   // halka yalnız sayaç için
        if slim > 6 { return [] }   // son çare: uyarılar çıkar, sayaç kalır
        var e = StripAlert.enabled
        // Yemek sayacının adı her kadranda yazsın: bir yer ona ayrılır
        let most = over - cityMax - (TimerCard.food == nil ? 1 : 2) - (way ? 1 : 0)
        // dosya saate sığmıyorsa bütün örtü kalkmasın: önce az önemli uyarılar çıkar (en son pil kalır)
        if slim > 3 {
            let first: [StripAlert] = [.pil, .yagmur, .vardiya, .ilac, .cevapsiz, .takvim, .telefon, .su]
            let keep = first.filter { e.contains($0) }.prefix(slim == 4 ? 4 : slim == 5 ? 3 : 1)
            e = e.filter { keep.contains($0) }
        }
        // yağmurun ikinci resmi (%80+) yalnız yer varsa
        var o = Array(e.prefix(most))
        // yağmurun ek resimleri yalnız yer varsa: önce "şu an yağıyor", sonra %80+
        // Gece dağı'nda yer dar, büyük dosyada da: %80 resmi konmaz, "Şu an yağıyor" kalır
        let peak = Gallery.name(drawing ?? Model.shared.d.template) == PeakFace.name
        // Gece dağı resim sınırında (110): en çok 5 uyarı resmi, bir de "Sayaç". Fazlaysa önce su, telefon pili, randevu çıkar
        if peak {
            var p = e
            if let i = p.firstIndex(of: .yagmur) { p.insert(.yagiyor, at: i) }
            for d in [StripAlert.su, .telefon, .takvim] where p.count > 5 { p.removeAll { $0 == d } }
            if p.count < 5, let i = p.firstIndex(of: .vardiya) { p.insert(.vardk, at: i) }
            return Array(p.prefix(5))
        }
        for extra in peak || slim > 1 ? [StripAlert.yagiyor] : [StripAlert.yagiyor, .yagis] { if o.count < most, let i = o.firstIndex(of: .yagmur) { o.insert(extra, at: i) } }
        if o.count < most, let i = o.firstIndex(of: .vardiya) { o.insert(.vardk, at: i) }
        return o
    }
    /// Kadrana sığan sayaç adları: genel ad, listedeki sayaçlar, kalan yere Pomodoro'nun bölümleri
    static func names() -> [(String, UIColor)] {
        let violet = Draw.rgb(160, 140, 255)
        var o: [(String, UIColor)] = [("Sayaç", violet)]
        let most = slim > 2 ? 1 : max(1, over - cityMax - alerts.count)
        let food = TimerCard.food?.id
        for t in Timers.list.filter({ $0.id == food }) + Timers.list.filter({ $0.id != food }) where o.count < most && t.name.count <= 12 && !o.contains(where: { $0.0 == t.name }) { o.append((t.name, Timers.bright[t.color % Timers.bright.count])) }
        for (n, c) in [("Mola", Draw.rgb(240, 84, 78)), ("Çalış", violet)] where o.count < most && !o.contains(where: { $0.0 == n }) { o.append((n, c)) }
        return o
    }
    /// Bu çizimde örtüye konan adlar: 8'den aşağı, kapalı hâlle aynı resim gelene kadar
    static func names(in L: Renderer.Layout) -> [String] {
        guard let g = L.items.first(where: { $0.tag == tag && $0.type == LiveText.typeCity })?.imgs, g.count == 10 else { return [] }
        var n = 0
        while over - 1 - n >= cityMax + alerts.count, g[over - 1 - n] !== g[0] { n += 1 }
        return names().prefix(n).map { $0.0 }
    }
    static func slot(_ title: String) -> Int {
        let a = ud.stringArray(forKey: "liveTimerNames") ?? [], n = title == "Uzun mola" ? "Mola" : title
        return over - 1 - (a.firstIndex(of: n) ?? 0)
    }
    /// Pakete konacak iki sayı: örtünün resmi ve kalan dakika
    static func values() -> (Int, Int)? {
        guard running, let p = Coach.plan, let g = p.goal else { return nil }
        // paket yoldayken geçen süre ölçülür ve o kadar önceden yollanır; "Bitti" biraz daha erken: saniye 59'a dönüp yeni dakika başlamış gibi durmasın
        let left = g.timeIntervalSince(Date()) - lead
        if LiveText.onFace.ring { return StepFace.values(p, left) }
        return left > 0.8 ? (slot(p.screens[0].title), max(0, min(99, Int(ceil(left / 60)) - 1))) : (over, 0)
    }
    /// Komutun saate varma süresi (sn), son gönderimlerin ortalaması
    static var lead: Double { let v = ud.double(forKey: "hideLead"); return v > 0 ? max(0.6, min(4, v)) : 2.5 }
    static func learn(_ d: Double) { guard d > 0.1, d < 8 else { return }; let v = ud.double(forKey: "hideLead"); ud.set(v > 0 ? v * 0.7 + d * 0.3 : d, forKey: "hideLead") }
    static func can(_ p: Coach.Plan) -> Bool { ready && p.count == true && p.goal.map { CountFace.whole($0) } == true }

    // MARK: çizim
    // halkanın içi tam siyah: çok koyu gri saatte satır satır çizgi yapıyordu (30.12.2026, saatte)
    static let box = (x: 0, y: 236, w: 410, h: 250)
    private static let cx: CGFloat = 205, cy: CGFloat = 361, R: CGFloat = 119, disc = UIColor.black, w = 41, h = 58
    private static var m1: Int { Int(cx) - 8 - 2 * w }
    private static var s1: Int { Int(cx) + 8 }
    private static var top: Int { Int(cy) - 30 }

    /// Uyarının zemini. Kenar yumuşatılmaz: siyah üstünde siyah olduğu için görünmüyor ama her resimde boşuna yer tutuyordu
    private static func flat(_ c: CGContext) {
        c.setShouldAntialias(false); Draw.dot(c, cx, cy, R - 14, R - 14, disc); c.setShouldAntialias(true)
    }
    /// Sayının hanesine göre ok: 1 ileri, 2 sağ, 3 arka, 4 sol, 9 yaklaştın; ötekiler boş
    static func arrows(_ n: Int, _ col: UIColor) -> [Bitmap] {
        let none = Bitmap(n, n)
        return (0..<10).map { (i: Int) -> Bitmap in
            guard (1...4).contains(i) || i == 9 else { return none }
            let b = Bitmap(n, n), c = b.ctx, m = CGFloat(n) / 2, k = CGFloat(n) / 64
            if i == 9 { Gallery.symAny(b, ["checkmark.circle.fill"], 44 * k, Draw.rgb(80, 200, 96), cx: m, cy: m); return b }
            let a = CGFloat(i - 1) * .pi / 2
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: m + (x * cos(a) - y * sin(a)) * k, y: m + (x * sin(a) + y * cos(a)) * k) }
            c.setStrokeColor(col.cgColor); c.setLineWidth(9 * k); c.setLineCap(.round); c.setLineJoin(.round)
            c.move(to: p(0, 24)); c.addLine(to: p(0, -22)); c.move(to: p(-19, -4)); c.addLine(to: p(0, -23)); c.addLine(to: p(19, -4)); c.strokePath()
            return b
        }
    }
    /// Geri sayımın zemini: halka, iki nokta, dk ve sn
    private static func base(_ from: Bitmap) -> Bitmap {
        let b = from.copy(), c = b.ctx
        c.setFillColor(UIColor.black.cgColor); c.fill(CGRect(x: box.x, y: box.y, width: box.w, height: box.h))
        Draw.dot(c, cx, cy, R, R, disc)
        for i in 0..<120 {
            let a = CGFloat(i) * .pi / 60, big = i % 10 == 0
            c.setStrokeColor((big ? Draw.rgb(205, 205, 212) : Draw.rgb(92, 92, 98)).cgColor); c.setLineWidth(big ? 2.4 : 1.4)
            c.move(to: CGPoint(x: cx + sin(a) * (R - 13), y: cy - cos(a) * (R - 13))); c.addLine(to: CGPoint(x: cx + sin(a) * (R - 1), y: cy - cos(a) * (R - 1))); c.strokePath()
        }
        let f = UIFont.systemFont(ofSize: 18, weight: .regular), g = Draw.rgb(170, 170, 178)
        Draw.text(b, "dk", f, cx - 8 - CGFloat(w), cy + 58, g); Draw.text(b, "sn", f, cx + 8 + CGFloat(w), cy + 58, g)
        return b
    }

    /// Semt adını da örtüyü de aynı sayı seçer: uyarı dururken semt değişemez, gönderildiği yerin adı kalırdı (29.12.2026).
    /// Saatlerce sürebilen uyarılarda yalnız ilçe yazar, o hep doğrudur; uyarı kalkınca semt geri gelir
    static func districts(_ L: Renderer.Layout) {
        let c = LiveText.cities
        guard c.count > 1, c[1] == LiveText.district(c[0]) else { return }
        for it in L.items where it.kind == 6 && it.type == LiveText.typeCity && it.tag != tag && it.imgs.count == 10 {
            for k in alerts.indices { it.imgs[cityMax + k] = it.imgs[1] }
        }
    }
    static func embed(_ L: inout Renderer.Layout, _ s: Design) -> Bool {
        noWay = false
        let before = L, items = L.items.map { ($0, $0.x, $0.y) }
        if fit(&L, s) { return true }
        guard way else { return false }
        // araba yönüyle sığmadı: onsuz dene, sayaç kalsın
        for (i, x, y) in items { i.x = x; i.y = y }
        L = before; noWay = true
        return fit(&L, s)
    }
    private static func fit(_ L: inout Renderer.Layout, _ s: Design) -> Bool {
        guard wanted(s.template) else { return true }
        if slim > 7 { extra = 1; cut = []; return false }
        if Gallery.name(s.template) == StepFace.name { return StepFace.embed(&L) }
        if Gallery.name(s.template) != PeakFace.name { return HideStrip.embed(&L, s) }
        func count() -> Int { let b = Renderer.bakeSet(L); return L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count }
        let before = L.items, cap = way ? 9 : 10
        // yer yoksa önce hava saati tek parçaya iner, yetmezse semt adı çizili olur (yer değişince kadran bir kez yenilenir)
        if count() > cap { WxStamp.mergeShort(&L) }
        // (araba yönü için semt çizili yapılmaz: yer değişince yükleme isterdi)
        if !way, count() > cap, let i = L.items.firstIndex(where: { $0.kind == 6 && $0.type == LiveText.typeCity }) {
            let k = L.items[i], one = Renderer.Item(4, [k.imgs[max(0, min(9, k.sample))]], k.x, k.y)
            one.tag = k.tag; L.items[i] = one
        }
        // yine sığmıyorsa sonradan eklenen öğeler bu kadrana konmaz (ayarı silinmez: sayaç kapatılınca geri gelirler)
        cut = []
        func drop(_ n: String, _ f: (Renderer.Item) -> Bool) {
            guard count() > cap, L.items.contains(where: f) else { return }
            L.items.removeAll(where: f); cut.append(n)
        }
        for (g, n) in FaceExtras.removable { drop(n) { $0.tag == g } }
        drop("Bağlantı simgesi") { $0.kind == 5 && $0.type == Renderer.typeLink }
        // dosya çok büyükse sayaç kadrandan çıkmasın: önce sonradan eklenen yazı ve simgeler çıkar
        if slim > 4 {
            for (g, n) in FaceExtras.removable where L.items.contains(where: { $0.tag == g }) { L.items.removeAll { $0.tag == g }; cut.append(n) }
            if L.items.contains(where: { $0.kind == 5 && $0.type == Renderer.typeLink }) { L.items.removeAll { $0.kind == 5 && $0.type == Renderer.typeLink }; cut.append("Bağlantı simgesi") }
        }
        let live = Renderer.bakeSet(L)
        // dakika cevapsız sayısının kanalını kullanır; ikisi birlikte olmaz
        guard count() <= cap, !L.items.contains(where: { $0.type == LiveText.typeMissed && $0.kind == 6 }) else { extra = count() - cap; L.items = before; cut = []; return false }
        extra = 0
        // sabit yazılar örtünün resmine girsin
        let old = L.bg.copy()
        for it in L.items where live.contains(ObjectIdentifier(it)) { old.draw(it.imgs[0], CGFloat(it.x), CGFloat(it.y)) }
        // gece göğünün çok koyu mavisi, canlı resimde yatay çizgili ve parlak çıkıyordu (29.12.2026, saatte): siyaha çekilir
        if FaceLook.now?.look.bg != FaceLook.photo { sink(old) }
        let down = base(old), t = Templates.now(), sec = Calendar(identifier: .gregorian).component(.second, from: Date())
        let f = UIFont.systemFont(ofSize: 66, weight: .thin)
        func glyph(_ v: Int?, _ wide: Int = HideTimer.w) -> Bitmap {
            let b = Bitmap(wide, h)
            b.ctx.setFillColor(disc.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
            if let v = v { Renderer.drawText(b, "\(v)", f, (CGFloat(w) - Renderer.advance(f, "\(v)")) / 2, 53, .white) }
            return b
        }
        let ten = (0..<10).map { glyph($0) }
        let units: [Bitmap] = Array(ten.reversed()), low: [Bitmap] = (0..<6).map { (i: Int) -> Bitmap in glyph(5 - i, 2 * w) }, tens = low + [Bitmap](repeating: low[5], count: 4)
        var a: [Renderer.Item] = [Renderer.Item(6, units, s1, top, type: 14, align: Align.left, dw: w, dh: h, sample: sec, pad2: true),
                 Renderer.Item(6, tens, s1, top, type: 14, align: Align.left, dw: 2 * w, dh: h, sample: sec, pad2: true),
                 Renderer.Item(6, ten, m1 + 2 * w, top, type: LiveText.typeMissed, align: Align.right, dw: w, dh: h, sample: WayFinder.sample ?? 12)]
        // arabanın oku: sayının birler hanesi; onlar hanesi hep örtülüdür
        let ac = 56, ax = Int(cx) - 28, ay = Int(cy) - 90
        if way { a.insert(Renderer.Item(6, arrows(ac, .white), ax - ac, ay, type: LiveText.typeMissed, align: Align.left, dw: ac, dh: ac, sample: WayFinder.sample ?? 32), at: 0) }
        // açık örtü: ad ve saniyenin sağa taşan ikinci hanesini kapatan zemin
        let list = names(), spill = CGRect(x: s1 + 2 * w, y: top, width: 2 * w, height: h)
        let extra = alerts, look = StripLook.Theme(panel: disc, digit: .white, accent: StripLook.ink == -2 ? nil : StripLook.ink >= 0 && StripLook.ink < StripLook.inks.count ? StripLook.inks[StripLook.ink].1 : StripLook.accent(Renderer.compose(L)) ?? .white)
        func face(_ k: Int) -> Bitmap {
            let b = Bitmap(Renderer.W, Renderer.H)
            // halkanın dışı saydam bırakılınca saatte çizgili görünüyordu: düz siyah, yalnız halkanın içi açık
            b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fill(CGRect(x: box.x, y: box.y, width: box.w, height: box.h))
            // kenar yumuşatılmaz: iki yanı da siyah, dosya küçülür
            b.ctx.setShouldAntialias(false); b.ctx.setBlendMode(.clear); b.ctx.fillEllipse(in: CGRect(x: cx - R - 1, y: cy - R - 1, width: 2 * R + 2, height: 2 * R + 2)); b.ctx.setBlendMode(.normal); b.ctx.setShouldAntialias(true)
            b.ctx.setFillColor(disc.cgColor)
            if k > list.count {   // uyarı
                let a = extra[k - list.count - 1], t = look.on(a.tint), l = a.lines
                flat(b.ctx)
                b.draw(Gallery.crop(down, spill), spill.minX, spill.minY)
                if a == .yon {
                    // ok, "300 m içinde": yüzler hanesi ve ok canlı
                    b.ctx.clear(CGRect(x: ax, y: ay, width: ac, height: ac))
                    b.ctx.clear(CGRect(x: m1, y: top, width: w, height: h))
                    for q in 1...2 { b.draw(ten[0], CGFloat(m1 + q * w), CGFloat(top)) }
                    Renderer.drawText(b, l.0, UIFont.systemFont(ofSize: 34, weight: .regular), CGFloat(m1 + 3 * w + 7), CGFloat(top) + 53, Draw.rgb(170, 170, 178))
                    Draw.text(b, l.1, UIFont.systemFont(ofSize: 24, weight: .semibold), cx, cy + 62, .white)
                    return b
                }
                Gallery.symAny(b, a.symbols, 36, t, cx: cx, cy: cy - 60)
                if a.number {
                    // sayı dakika rakamlarının yerinde görünür: orası açık bırakılır
                    b.ctx.clear(CGRect(x: m1, y: top, width: 2 * w, height: h))
                    if a.clock {
                        for y in [-10, 16] as [CGFloat] { Draw.dot(b.ctx, cx, cy + y, 2.8, 2.8, .white) }
                        for q in 0..<2 { b.draw(ten[0], CGFloat(s1 + q * w), CGFloat(top)) }
                        Draw.text(b, l.0, UIFont.systemFont(ofSize: 20, weight: .semibold), cx, cy + 54, .white)
                        Draw.text(b, l.1, UIFont.systemFont(ofSize: 18, weight: .semibold), cx, cy + 77, t)
                        return b
                    }
                    var z: CGFloat = 24
                    while z > 15, Renderer.advance(UIFont.systemFont(ofSize: z, weight: .semibold), l.0) > 82 { z -= 0.5 }
                    Renderer.drawText(b, l.0, UIFont.systemFont(ofSize: z, weight: .semibold), cx + 6, CGFloat(top) + 53, .white)
                    Draw.text(b, l.1, UIFont.systemFont(ofSize: 24, weight: .semibold), cx, cy + 62, t)
                } else {
                    Draw.text(b, l.0, UIFont.systemFont(ofSize: 32, weight: .semibold), cx, cy + 14, .white)
                    Draw.text(b, l.1, UIFont.systemFont(ofSize: 22, weight: .semibold), cx, cy + 48, t)
                }
            } else if k < list.count {
                // alttaki ok sayacın dakikasıyla da değişir: sayaçta görünmesin
                if way {
                    // halkanın çentiklerine değmesin
                    b.ctx.saveGState(); b.ctx.addEllipse(in: CGRect(x: cx - R + 14, y: cy - R + 14, width: 2 * R - 28, height: 2 * R - 28)); b.ctx.clip()
                    b.ctx.fill(CGRect(x: ax - ac, y: ay, width: 2 * ac, height: ac)); b.ctx.restoreGState()
                }
                b.draw(Gallery.crop(down, spill), spill.minX, spill.minY)
                var z: CGFloat = 28
                while z > 15, Renderer.advance(UIFont.systemFont(ofSize: z, weight: .semibold), list[k].0) > 150 { z -= 1 }
                Draw.text(b, list[k].0, UIFont.systemFont(ofSize: z, weight: .semibold), cx, cy - 44, look.name(list[k].1))
                // saatin iki noktası yalnız sayaç açıkken çizilir: zeminde durunca uyarının ortasından görünüyordu (29.12.2026, saatte)
                for y in [-10, 16] as [CGFloat] { Draw.dot(b.ctx, cx, cy + y, 2.8, 2.8, .white) }
            } else {
                flat(b.ctx)
                b.draw(Gallery.crop(down, spill), spill.minX, spill.minY)
                Gallery.symAny(b, ["checkmark"], 44, look.name(Draw.rgb(255, 150, 50)), cx: cx, cy: cy - 24)
                Draw.text(b, "Bitti", UIFont.systemFont(ofSize: 42, weight: .semibold), cx, cy + 46, .white)
            }
            return b
        }
        let open = (0...(list.count + extra.count)).map { face($0) }, half = box.w / 2, now = LiveText.index(LiveText.cities)
        // iki yarı ortada 2 nokta üst üste biner ve genişlikleri çifttir: saatte arada ince bir yarık kalıyordu
        for x in [0, half - 1] {
            let r = CGRect(x: x, y: box.y, width: half + 1, height: box.h), shut = Gallery.crop(old, r), o = open.map { Gallery.crop($0, r) }
            // 9 bitti, 8'den aşağı adlar, kalanı kapalı
            var all = [Bitmap](repeating: shut, count: 10)
            all[over] = o[list.count]
            for k in list.indices { all[over - 1 - k] = o[k] }
            for k in extra.indices { all[cityMax + k] = o[list.count + 1 + k] }
            let it = Renderer.Item(6, all, x, box.y, type: LiveText.typeCity, align: Align.left, dw: half + 1, dh: box.h, sample: show ?? now)
            it.tag = tag; a.append(it)
        }
        for it in a { it.tag = tag }
        var N = Renderer.Layout(bg: down)
        // yalnız örtünün dışındaki sabitler zeminde kalır: hepsi eski zemine çizildi
        N.items = a + L.items.filter { !live.contains(ObjectIdentifier($0)) }
        N.batSpot = L.batSpot; N.wxTimeY = L.wxTimeY
        L = N
        return true
    }
    /// Dosya büyükse sırayla: 1 küçük kart ve sade dağ, 2 %80 resmi çıkar, 3 yalnız "Sayaç" adı, 4-6 uyarılar azalır, 7 hiç uyarı kalmaz, 8 örtü konmaz
    static var slim: Int { get { slotOf("slim") as? Int ?? 0 } set { put("slim", newValue == 0 ? nil : newValue) } }
    static var seen: ((Bool, Int, FaceImage) -> Void)?   // denetim: saate giden parçalar
    /// Son çizimde sayaca yer açmak için kadrandan kaç öğe kaldırılmalı
    static var extra: Int { get { slotOf("extra") as? Int ?? 0 } set { put("extra", newValue) } }
    /// Son çizimde sayaca yer açmak için konmayan öğeler
    static var cut: [String] { get { slotOf("cut") as? [String] ?? [] } set { put("cut", newValue) } }
    /// Çok koyu tonları yumuşakça siyaha indirir; dağ ve yazılar aynı kalır
    private static func sink(_ b: Bitmap) {
        guard let d = b.ctx.data else { return }
        let p = d.bindMemory(to: UInt32.self, capacity: b.w * b.h)
        for i in 0..<(b.w * b.h) {
            let v = p[i], c0 = v & 0xff, c1 = (v >> 8) & 0xff, c2 = (v >> 16) & 0xff, m = max(c0, max(c1, c2))
            if m >= 40 { continue }
            let t: Float = max(0, (Float(m) - 19) / 21), k: Float = t * t * (3 - 2 * t)
            let r0 = UInt32(Float(c0) * k), r1 = UInt32(Float(c1) * k), r2 = UInt32(Float(c2) * k)
            p[i] = (v & 0xff000000) | (r2 << 16) | (r1 << 8) | r0
        }
    }
    /// Kadran hazır olmadan başlatılmış sayaçlar da tam dakikada bitsin: yoksa yüklemesiz açılamaz
    static func align() {
        guard ready else { return }
        var a = Timers.list, moved = false
        for i in a.indices { if let e = a[i].end, e > Date(), !CountFace.whole(e) { a[i].end = CountFace.nearMinute(e); moved = true } }
        if moved { Timers.list = a }
    }
    /// Önizleme ve denetim: örtünün hangi resmi görünsün
    static var show: Int? { get { slotOf("show") as? Int } set { put("show", newValue) } }
    private static func slotOf(_ k: String) -> Any? { Thread.current.threadDictionary["gizli." + k] }
    private static func put(_ k: String, _ v: Any?) { if let v = v { Thread.current.threadDictionary["gizli." + k] = v } else { Thread.current.threadDictionary.removeObject(forKey: "gizli." + k) } }
    /// Çizilmekte olan kadran (başka iş parçacığında çizilen küçük resimler karışmasın diye iş parçacığına yazılır)
    static var drawing: Int? {
        get { Thread.current.threadDictionary["gizliKadran"] as? Int }
        set { Thread.current.threadDictionary["gizliKadran"] = newValue }
    }

    // MARK: saatten geri alma
    /// Geri sayım bitti: kadranın kendi resmi geri gelsin. Gitmezse yeniden denenir
    static func close() { ud.set(true, forKey: "hideBack"); for k in [0.3, 6, 15, 30, 70, 150] { DispatchQueue.main.asyncAfter(deadline: .now() + k) { back() } } }
    static func back() {
        let m = Model.shared
        guard ud.bool(forKey: "hideBack"), !Coach.active, !m.busy, !m.up.busy, let id = m.deviceId, let wx = ud.data(forKey: "lastWx") else { return }
        m.busy = true; m.up.keep(id: id)
        m.up.upload(id: id, file: nil, faceId: 0, weather: WxStamp.outgoing([UInt8](wx), at: ud.object(forKey: "xAt") as? Date ?? Date())) { ok, t in
            m.busy = false
            if ok { ud.set(false, forKey: "hideBack"); StripAlert.mark() }
            Model.keepLog("Yüklemesiz sayaç kapandı" + (ok ? "" : ", gitmedi: " + t))
        }
    }
}

/// Sayaçlarım ve Pomodoro sayfasındaki tuş
struct HideTimerRow: View {
    @ObservedObject private var m = Model.shared
    @State private var on = HideTimer.on
    @State private var edit = false
    @State private var note = ""
    @State private var pic: UIImage?
    @State private var tight = 0
    private var face: String { Gallery.name(m.d.template) ?? "Bu" }
    @State private var gone: [String] = []
    private var set: Bool { m.busy ? false : LiveText.onFace.timer }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: $on) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Yüklemesiz sayaç").font(.system(size: 16, weight: .semibold))
                    Text("Sayaç kadranının içinde açılır, \"Yükseltiliyor\" ekranı çıkmaz. Seçili kadranında, en boş yerde durur.").font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
                }
            }.tint(ContentView.violet).onChange(of: on) { v in HideTimer.on = v; note = ""; draw() }
            if on {
                HStack(alignment: .top, spacing: 14) {
                    ZStack { Color.black; if let p = pic { Image(uiImage: p).resizable() } }.frame(width: 92, height: 112).clipShape(RoundedRectangle(cornerRadius: 19))
                    VStack(alignment: .leading, spacing: 8) {
                        if tight > 0 { Text("\(face) kadranında sayaca yer yok: sayaç başlarken ve bitince saate yükleme olur. Yüklemesiz istersen galeride altında \"Yüklemesiz\" yazan bir kadran seç.").font(.footnote.weight(.semibold)).foregroundColor(.orange).fixedSize(horizontal: false, vertical: true) }
                        if !gone.isEmpty { Text("Yer açmak için bu kadrandan çıkarıldı: " + gone.joined(separator: ", ") + ". Yüklemesiz sayacı kapatınca geri gelir.").font(.footnote).foregroundColor(.orange).fixedSize(horizontal: false, vertical: true) }
                        if tight == 0 { Text(set ? "Kadranında hazır. Sayacı ya da Pomodoro'yu başlat." : "Henüz saatte yok. \(face) kadranını bir kez gönder, sonra sayaçlar yüklemeden açılır.").font(.footnote).foregroundColor(.uiInk).fixedSize(horizontal: false, vertical: true) }
                        if tight == 0 { Button(set ? "Kadranı yeniden gönder" : "Kadranı gönder") {
                            guard !Coach.active else { note = "Önce çalışan sayacı durdur."; return }
                            m.send(); note = "Gönderiliyor…"
                        }.font(.system(size: 15, weight: .semibold)).tint(ContentView.violet).disabled(m.busy) }
                        if !note.isEmpty { Text(m.busy ? note : m.status).font(.footnote).foregroundColor(.orange) }
                    }
                }
                Text("Bitiş en yakın tam dakikaya yuvarlanır, süre en çok 30 saniye uzar ya da kısalır. Dakikayı telefon yollar, telefon yakında dursun. Yeni sayaç eklersen adının görünmesi için kadranı yeniden gönder. Açıkken kadranın kendi cevapsız arama yazısı görünmez; istersen aşağıdaki listeden uyarı olarak aç. Saat hazır bir kadrana düşerse bunu kapatıp kadranını yeniden gönder.").font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
                Button { edit = true } label: {
                    HStack { Image(systemName: "slider.horizontal.3"); Text("Yeri, rengi ve uyarılar"); Spacer(); Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(.gray) }
                        .font(.system(size: 16, weight: .medium)).foregroundColor(ContentView.violet).frame(minHeight: 40).contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
        }.onAppear { draw() }.sheet(isPresented: $edit, onDismiss: { draw() }) { StripEditor(m: m) }
    }
    private func draw() {
        guard on else { return }
        DispatchQueue.main.async {
            let d = m.d
            HideTimer.show = HideTimer.over - 1
            pic = UIImage(cgImage: Renderer.compose(Renderer.layout(d, photo: m.photo)).cgImage)
            tight = HideTimer.apart(d.template) ? 1 : max(0, HideTimer.extra); gone = HideTimer.cut
            HideTimer.show = nil
        }
    }
}

extension FaceCheck {
    private static func write(_ im: FaceImage, _ u: URL) {
        let b = Bitmap(im.w, im.h)
        for y in 0..<im.h { for x in 0..<im.w {
            let v = im.argb[y * im.w + x], a = CGFloat(v >> 24) / 255
            b.ctx.setFillColor(UIColor(red: CGFloat((v >> 16) & 0xff) / 255, green: CGFloat((v >> 8) & 0xff) / 255, blue: CGFloat(v & 0xff) / 255, alpha: a).cgColor)
            b.ctx.fill(CGRect(x: x, y: y, width: 1, height: 1))
        } }
        try? UIImage(cgImage: b.cgImage).pngData()?.write(to: u)
    }
    /// (-gizli) Gece dağı: kapalı, sayaç, mola, bitti; öğe, resim ve bayt sayıları
    static func hidden(_ lines: inout [String], _ dir: URL) {
        guard let t = Gallery.all.first(where: { $0.name == PeakFace.name })?.template else { return }
        let ud = UserDefaults.standard
        if ud.object(forKey: "xAt") == nil { ud.set(Date(), forKey: "xAt") }
        if ud.string(forKey: "xCity") == nil { ud.set("Mamak", forKey: "xCity") }
        Timers.list = [MyTimer(name: "Çay", minutes: 12, icon: 0, color: 0), MyTimer(name: "Çamaşır", minutes: 40, icon: 1, color: 2)]
        for q in [false, true] {
            HideTimer.on = q
            for k in q ? [nil, 9, 8, 7, 5, 4, 3, 2] as [Int?] : [nil] {
                HideTimer.show = k
                var d = Design(); d.template = t
                let L = Renderer.layout(d, photo: nil), b = Renderer.bakeSet(L)
                if k == nil { lines.append("GİZLİ|\(q)|öğe=\(L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count)|düşen=\(Renderer.lastDropped)|bayt=\(Renderer.buildFile(d, photo: nil).count)|resim=\(FaceBuilder.lastImageCount)|\(Renderer.lastSqueeze)|durum=\(LiveText.state(L).timer)|semt=\(LiveText.cities.count)") }
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-gizli-\(q)-\(k ?? -1).png")) }
            }
            HideTimer.show = nil
        }
        // Yemek sayacı: duran, dolu, yarım ve bitti hâli
        if let y = Gallery.all.first(where: { $0.name == StepFace.name })?.template {
            var d = Design(); d.template = y
            for k in [0, 8, 5, 9, 7] {
                HideTimer.show = k
                if k == 7 { d.stepText = "Fırında tavuklu makarna"; d.look.bg = 3 }
                let L = Renderer.layout(d, photo: nil)
                if k == 0 { lines.append("GİZLİ|yemek|öğe=\(L.items.count)|bayt=\(Renderer.buildFile(d, photo: nil).count)|resim=\(FaceBuilder.lastImageCount)|halka=\(LiveText.state(L).ring)") }
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-gizli-yemek-\(k).png")) }
            }
            if let p = UIImage(cgImage: Renderer.compose(Gallery.photoTime(Design())).cgImage).pngData() { try? p.write(to: dir.appendingPathComponent("zz-gizli-foto.png")) }
            HideTimer.show = nil
        }
        // arabanın yönü seçili kadranın içinde: Gece dağı ve şeritli kadranlar; sayaç ve yön
        do {
            for (i, n) in [PeakFace.name, MarkFace.name, "Hava ekranı"].enumerated() {
                guard let y = Gallery.all.first(where: { $0.name == n })?.template else { continue }
                var d = Design(); d.template = y; d.markText = "Topak Kıyak"
                HideTimer.slim = 0
                let L0 = Renderer.layout(d, photo: nil), st = LiveText.state(L0)
                lines.append("GİZLİ|yonic|\(n)|bayt=\(Renderer.buildFile(d, photo: nil).count)|resim=\(FaceBuilder.lastImageCount)|\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped)|\(LiveText.state(Renderer.layout(d, photo: nil)).slots)|\(st.names)")
                HideTimer.slim = 0
                let at = HideTimer.cityMax + (st.slots.firstIndex(of: "yon") ?? 0)
                for (k, v) in [(at, 31), (at, 32), (at, 19), (8, 12)] {
                    HideTimer.show = k; WayFinder.sample = v
                    if let png = UIImage(cgImage: Renderer.compose(Renderer.layout(d, photo: nil)).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-gizli-yonic-\(i)-\(v).png")) }
                }
                HideTimer.show = nil; WayFinder.sample = nil
            }
            // Ali'nin Gece dağı'na benzer hâller: ek simgeler, yazı stilleri, bütün uyarılar açık
            let keepA = StripAlert.enabled, keepC = ud.string(forKey: "xCity")
            StripAlert.enabled = StripAlert.listed; ud.set("Mamak, Misket", forKey: "xCity")
            do { for fnt in [0, 2] { for ks in [["link"], ["link", "wxtext"], ["link", "battery", "wxtext", "wx"]] {
                var d = Design(); d.template = t; d.look = Look1(font: fnt == 0 ? nil : fnt); d.showLoc = true; d.showWxTime = true
                for k in ks { d.setExtra(k, true) }
                let n = Renderer.buildFile(d, photo: nil).count, st = LiveText.state(Renderer.layout(d, photo: nil))
                lines.append("GİZLİ|sığma|yazı=\(fnt)|\(ks.joined(separator: "+"))|bayt=\(n)|resim=\(FaceBuilder.lastImageCount)|\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped)|fazla=\(HideTimer.extra)|sayaç=\(st.timer)|\(st.slots)|\(st.names)|\(Renderer.lastBreakdown)")
            } } }
            HideTimer.slim = 0
            StripAlert.enabled = keepA; ud.set(keepC, forKey: "xCity")
        }
        if let y = Gallery.all.first(where: { $0.name == WayFace.name })?.template {
            var d = Design(); d.template = y
            for k in 0..<10 {
                WayFinder.show = k
                let L = Renderer.layout(d, photo: nil)
                if k == 0 { lines.append("GİZLİ|yon|öğe=\(L.items.count)|bayt=\(Renderer.buildFile(d, photo: nil).count)|resim=\(FaceBuilder.lastImageCount)|\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped)|yön=\(LiveText.state(L).way)") }
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-gizli-yon-\(k).png")) }
            }
            WayFinder.show = nil
        }
        if #available(iOS 17.0, *) {
            var s = TimerCardState(); s.name = "Patates sote"; s.minutes = 5
            let now = Date()
            s.start = now.addingTimeInterval(-198); s.end = now.addingTimeInterval(102)
            TimerLink.food.write(s.packed); lines.append("GİZLİ|kanal|\(TimerLink.food.read() == s.packed)|\(TimerCardState(packed: s.packed) != nil)|\(s.packed)")
        }
        // eklenen simgelerle de sığıyor mu
        HideTimer.on = true
        do {
            ud.set("Mamak, Misket", forKey: "xCity")
            var d = Design(); d.template = t
            let L = Renderer.layout(d, photo: nil), c = L.items.first { $0.kind == 6 && $0.type == LiveText.typeCity && $0.tag != HideTimer.tag }
            lines.append("GİZLİ|semt|\(LiveText.cities)|uyarı=\(c.map { $0.imgs[2] === $0.imgs[1] } as Any)|sayaç=\(c.map { $0.imgs[8] === $0.imgs[0] } as Any)")
            ud.set("Mamak", forKey: "xCity")
        }
        for n in 1...4 {
            var d = Design(); d.template = t
            for k in ["link", "steps", "heart", "missed"].prefix(n) { d.setExtra(k, true) }
            let L = Renderer.layout(d, photo: nil), b = Renderer.bakeSet(L)
            HideTimer.slim = 0
            lines.append("GİZLİ|ek=\(n)|öğe=\(L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count)|düşen=\(Renderer.lastDropped)|fazla=\(HideTimer.extra)|çıkan=\(HideTimer.cut)|bayt=\(Renderer.buildFile(d, photo: nil).count)|resim=\(FaceBuilder.lastImageCount)|\(Renderer.lastSqueeze)|durum=\(LiveText.state(L).timer)")
            if n < 3, let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-gizli-ek\(n).png")) }
        }
        // Ali'nin kadranı: yazılı analog, bağlantı, pil, güncelleme saati, semt, dijital saat; derece de sığıyor mu
        if let t = Gallery.all.first(where: { $0.name == MarkFace.name })?.template {
            ud.set("Mamak, Misket", forKey: "xCity"); ud.set(12, forKey: "cTemp")
            for (i, ks) in [["link", "battery", "wxshort", "loc", "digi"], ["link", "battery", "wxshort", "loc", "digi", "wx"], ["wx"]].enumerated() {
                var d = Design(); d.template = t; d.markText = "Topak Kıyak"
                for k in ks { d.setExtra(k, true) }
                let L = Renderer.layout(d, photo: nil), b = Renderer.bakeSet(L)
                let live = L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }
                lines.append("GİZLİ|yazılı=\(i)|öğe=\(live.count)|sayaç=\(LiveText.state(L).timer)|düşen=\(Renderer.lastDropped)|çıkan=\(HideTimer.cut)|fazla=\(HideTimer.extra)|resim=\(FaceBuilder.lastImageCount)|\(live.map { "\($0.kind).\($0.type).\($0.tag ?? "-")" })")
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-yazili-\(i).png")) }
            }
        }
        // Ali'nin Gece dağı: çok adlı sayaçlar, eklenen simgeler, başka yazı; saate giden parçaların kendisi yazılır
        let keepT = Timers.list
        Timers.list = [MyTimer(name: "Çay", minutes: 12, icon: 0, color: 0), MyTimer(name: "Çamaşır", minutes: 40, icon: 1, color: 2), MyTimer(name: "Yumurta", minutes: 7, icon: 2, color: 3), MyTimer(name: "Fırın", minutes: 30, icon: 3, color: 1)]
        for (i, fnt) in [0, 1, 4].enumerated() {
            for ks in [["link", "missed"], ["link", "missed", "wx", "wxtext", "digi", "steps", "heart"]] {
                var d = Design(); d.template = t; d.look = Look1(font: fnt == 0 ? nil : fnt)
                for k in ks { d.setExtra(k, true) }
                var parts: [String: FaceImage] = [:]
                HideTimer.seen = { shut, x, im in parts["\(shut ? "dag" : "halka")-\(x > 0 ? 1 : 0)"] = im }
                let n = Renderer.buildFile(d, photo: nil).count
                HideTimer.seen = nil
                lines.append("GİZLİ|ali|yazı=\(fnt)|\(ks.count)|bayt=\(n)|resim=\(FaceBuilder.lastImageCount)|\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped)|\(Renderer.lastBreakdown)")
                HideTimer.slim = 0
                if ks.count == 2 { for (k, im) in parts { write(im, dir.appendingPathComponent("zz-parca-\(i)-\(k).png")) } }
            }
        }
        Timers.list = keepT
        // yeni işler
        let now = Date(), h0 = Calendar.current.startOfDay(for: now)
        lines.append("YENİ|liste|sığan=\(GalleryGroup.every(.new, FaceFit.yes).count)|sığmayan=\(GalleryGroup.every(.new, FaceFit.no).count)")
        let mins: [Double] = [200, 30, 27, 3, 0.5]
        let left: [Int] = mins.map { (m: Double) -> Int in
            let e = CalAlert.Event(title: "a", place: "", at: now.addingTimeInterval(m * 60))
            return CalAlert.left([e], now, lead: 30) ?? -1
        }
        lines.append("YENİ|takvim|\(left)")
        let f = [DayPlan.work: 1, DayPlan.rest: 2, "v:Gece": 3, DayPlan.over: 4]
        let p1 = DayPlan.pick(f, shift: nil, overtime: false, weekend: false) ?? 0, p2 = DayPlan.pick(f, shift: "Gece", overtime: false, weekend: true) ?? 0
        let p3 = DayPlan.pick(f, shift: "Sabah", overtime: false, weekend: true) ?? 0, p4 = DayPlan.pick(f, shift: "Gece", overtime: true, weekend: false) ?? 0
        lines.append("YENİ|günler|\(p1),\(p2),\(p3),\(p4)")
        let w1 = WatchSaver.want(21, active: false, at: 20), w2 = WatchSaver.want(20, active: false, at: 20), w3 = WatchSaver.want(24, active: true, at: 20), w4 = WatchSaver.want(25, active: true, at: 20)
        lines.append("YENİ|tasarruf|\(w1),\(w2),\(w3),\(w4)")
        let raw = Data(#"[{"eventID":"1","location":"Gölbaşı (Adıyaman)","latitude":"37.78","longitude":"37.73","magnitude":"4.6","date":"2026-12-29T05:27:43"},{"eventID":"2","location":"Bala (Ankara)","latitude":"39.55","longitude":"33.12","magnitude":"4.1","date":"2026-12-29T05:30:00"}]"#.utf8)
        let q = Quakes.parse(raw) ?? [], home = CLLocation(latitude: 39.93, longitude: 32.92), qt = q.first?.at.addingTimeInterval(600) ?? now
        let q1: [String] = Quakes.fresh(q, [], home, mag: 4, km: 300, now: qt).map { $0.id }, q2: [String] = Quakes.fresh(q, ["2"], home, mag: 4, km: 0, now: qt).map { $0.id }
        let qx = Quakes.text(Quakes.fresh(q, [], home, mag: 4, km: 0, now: qt), home)
        lines.append("YENİ|deprem|\(q.count)|\(q1)|\(q2)|\(qx?.0 ?? "yok") / \(qx?.1 ?? "")")
        let days = (1...14).map { i -> DayRec in var r = DayRec(day: h0.addingTimeInterval(-Double(i) * 86400)); r.rest = i <= 3 ? 64 : 57; r.sleep = i % 2 == 0 ? 330 : 450; r.steps = i % 2 == 0 ? 5000 : 8000; r.bpm = 75; return r }
        let hs = RestHeart.state(days), few = RestHeart.state(Array(days.prefix(8))) == nil, sx = SleepDay.make(days)
        lines.append("YENİ|nabız|\(hs?.usual ?? 0)|\(hs?.last ?? [])|\(hs?.high ?? false)|\(few)|\(sx == nil ? "yok" : SleepDay.text(sx!))")
        var sd = Design(); sd.template = t; sd.setExtra("link", true); sd.noteText = "gizli"
        let was = Model.shared.d
        Model.shared.d = sd
        let file = FacePack.write(Model.shared), got = FacePack.read(file)
        lines.append("YENİ|paylaş|\(file.lastPathComponent)|\(got?.design.template == t)|\(got?.design.extra("link") == true)|\(got?.design.noteText == nil)")
        Model.shared.d = was
        // paket: seçilen sayı ve dakika yerine oturuyor mu
        ud.set(HideTimer.names().map { $0.0 }, forKey: "liveTimerNames")
        let g = CountFace.upMinute(Date().addingTimeInterval(12 * 60)), old = Coach.plan
        ud.set(true, forKey: "coachOn"); ud.set(true, forKey: "coachSoft")
        Coach.plan = Coach.count(.timers, "Çay", "", "Bitti", goal: g, key: nil, hold: 20, now: Date())
        var st = LiveText.State(); st.timer = true
        lines.append("GİZLİ|değer=\(HideTimer.values().map { "\($0.0),\($0.1)" } ?? "yok")|paket=\(LiveText.patch([0x1d, 5, 1, 7, 7, 7, 7], st))")
        ud.set(false, forKey: "coachOn"); ud.set(false, forKey: "coachSoft"); Coach.plan = old; HideTimer.on = false
    }
}
