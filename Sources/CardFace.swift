import UIKit

/// Kartlı iki kadran: siyah zemin, sağ üstte saat, büyük gri gün adı, iki gri kart. Ali'nin gönderdiği resmin düzeni.
/// Kalan gün: Ali'nin yazdığı iki güne kaç gün kaldığı (günde bir kısa yükleme). Canlı kartlar: hava, cevapsız, adım, pil.
/// Design: Ali Kıyak
enum CardFace {
    static let daysName = "Kalan gün", liveName = "Canlı kartlar"
    static let names: Set<String> = [daysName, liveName]
    private static let gray = Draw.rgb(152, 152, 158), cream = Draw.rgb(236, 228, 212)

    /// Büyük harf yüksekliği cap olan iPhone yazısı
    private static func font(_ w: UIFont.Weight, _ cap: CGFloat) -> UIFont {
        let f = UIFont.systemFont(ofSize: 100, weight: w)
        return UIFont.systemFont(ofSize: cap * 100 / f.capHeight, weight: w)
    }
    private static func fit(_ t: String, _ w: UIFont.Weight, _ cap: CGFloat, _ maxW: CGFloat) -> UIFont {
        var c = cap
        while c > 9, Renderer.advance(font(w, c), t) > maxW { c -= 0.5 }
        return font(w, c)
    }

    /// Zemin, saat, gün adı, kartlar ve başlıklar
    private static func base(_ h1: String, _ h2: String) -> Renderer.Layout {
        let bg = Bitmap(Renderer.W, Renderer.H), c = bg.ctx, t = Templates.now()
        c.setFillColor(UIColor.black.cgColor); c.fill(CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
        for (y, h) in [(172, 107), (353, 103)] {
            Draw.fill(c, UIBezierPath(roundedRect: CGRect(x: 25, y: y, width: 360, height: h), cornerRadius: 24), Draw.rgb(34, 34, 36))
        }
        Renderer.drawText(bg, h1, font(.medium, 16.5), 49, 162, .white)
        Renderer.drawText(bg, h2, font(.medium, 16.5), 49, 340, .white)
        var L = Renderer.Layout(bg: bg)
        let cf = font(.medium, 20.5), cd = Draw.Digits(cf, .white), colon = Int(ceil(Renderer.advance(cf, ":"))), x0 = 361 - 4 * cd.w - colon
        L.items.append(cd.item(x0, 83, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(cd.item(x0 + 2 * cd.w + colon, 83, DataType.minute, Align.left, t.m, pad2: true))
        Draw.text(bg, ":", cf, CGFloat(x0 + 2 * cd.w) + CGFloat(colon) / 2, 82, .white)
        let dw = Draw.words(Gallery.trDaysFull, font(.regular, 30), Draw.rgb(128, 128, 132), align: -1)
        L.items.append(Renderer.Item(5, dw.imgs, 47, 119 - dw.up, type: DataType.weekday, sample: t.dow))
        return L
    }

    // MARK: Kalan gün

    static func dayText(_ date: Date) -> String {
        let cal = Calendar.current
        let n = cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: date)).day ?? 0
        return n == 0 ? "Bugün" : n == 1 ? "Yarın" : n > 0 ? "\(n) gün kaldı" : "\(-n) gün geçti"
    }
    /// Yakın olan önce; geçmiş günler sona
    static func events(_ s: Design) -> [(title: String, date: Date)] {
        let today = Calendar.current.startOfDay(for: Date())
        return [(s.dayTitle1, s.dayDate1), (s.dayTitle2, s.dayDate2)]
            .map { (title: $0.0.isEmpty ? "Gün" : $0.0, date: $0.1) }
            .sorted { a, b in (a.date < today) != (b.date < today) ? b.date < today : a.date < b.date }
    }
    static func days(_ s: Design) -> Renderer.Layout {
        let L = base("Sıradaki", "Sonra"), e = events(s)
        func put(_ t: String, _ w: UIFont.Weight, _ cap: CGFloat, _ y: CGFloat, _ c: UIColor) { Renderer.drawText(L.bg, t, fit(t, w, cap, 312), 49, y, c) }
        put(e[0].title, .semibold, 20.5, 213, .white); put(dayText(e[0].date), .semibold, 25, 260, cream)
        put(e[1].title, .regular, 20.5, 396, .white); put(dayText(e[1].date), .regular, 16.5, 435, gray)
        return L
    }

    // MARK: Canlı kartlar

    static func live(_ s: Design) -> Renderer.Layout {
        var L = base("Hava", "Bugün")
        let ud = UserDefaults.standard, bg = L.bg, small = font(.medium, 16.5)
        // hava adı çizilidir; değişince kadran kısa yükleme yapar
        let word = Weather.liveNames[WxStamp.nowSlot], wf = fit(word, .medium, 16.5, 150), ww = Renderer.advance(wf, word)
        Renderer.drawText(bg, word, wf, 361 - ww, 213, gray)
        Draw.city(&L, { font(.semibold, $0) }, 20.5, 49, 213, .white, maxW: 300 - ww, left: true)
        let tf = font(.semibold, 25), td = Draw.Digits(tf, cream), now = ud.object(forKey: "cTemp") as? Int ?? 21, right = 49 + Glass.cells(now) * td.w
        let tp = td.item(right, 260, Weather.typeTemp, Align.right, now)
        tp.tag = "sabit_hava"
        L.items.append(tp)
        Renderer.drawText(bg, "°", tf, CGFloat(right), 260, cream)
        if ud.object(forKey: "xAt") != nil {
            let x = 361 - Draw.stampWidth(small, gray)
            Gallery.symAny(bg, ["arrow.clockwise"], 17, gray, cx: CGFloat(x - 13), cy: 252)
            Draw.stamp(&L, small, gray, x, 252)
        }
        // cevapsız arama sayısı
        let mf = font(.regular, 20.5), md = Draw.Digits(mf, .white)
        if LiveText.missedOK(s) {
            func n(_ t: String) -> Bitmap {
                let b = Bitmap(md.w * 2, md.h)
                Renderer.drawText(b, t, mf, CGFloat(md.w * 2 - 2) - Renderer.advance(mf, t), CGFloat(md.up), .white)
                return b
            }
            // iki basamak yazılır: ilki her zaman boş, ikincisi sayı. Boş resim de ekranın içinde kalır
            let none = Bitmap(md.w * 2, md.h), x = 49 - (md.w * 2 - 2) + md.w
            let it = Renderer.Item(6, [n("0")] + [Bitmap](repeating: none, count: 5) + ["1", "2", "3", "4+"].map(n), max(0, x - md.w * 2), 396 - md.up,
                                   type: LiveText.typeMissed, align: Align.left, dw: md.w * 2, dh: md.h, sample: LiveText.value(MissedCalls.count))
            it.tag = "cevapsiz"
            L.items.append(it)
        } else { Draw.text(bg, String(MissedCalls.count), mf, 49 + CGFloat(md.w) / 2, 396, .white) }
        Renderer.drawText(bg, "cevapsız arama", mf, CGFloat(49 + md.w + 8), 396, .white)
        // adım ve pil
        let sf = font(.regular, 16.5), sd = Draw.Digits(sf, gray), a = "Adım ", p = "Pil %"
        Renderer.drawText(bg, a, sf, 49, 435, gray)
        L.items.append(sd.item(49 + Int(Renderer.advance(sf, a)), 435, DataType.steps, Align.left, 6248))
        let px = 361 - 3 * sd.w
        Renderer.drawText(bg, p, sf, CGFloat(px) - Renderer.advance(sf, p), 435, gray)
        L.items.append(sd.item(px, 435, DataType.battery, Align.left, 80))
        return L
    }
}
