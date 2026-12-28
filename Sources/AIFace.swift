import PhotosUI
import SwiftUI

/// Yapay zekâ kadranı: Gemini'de yaptırılan resim zemin olur; saat, tarih, hava ve pil üstünde canlı durur.
/// Resmi uygulama üretmez: tarifi hazırlayıp kopyalar, kullanıcı çıkan resmi seçer. Design: Ali Kıyak
enum AIFace {
    static let name = "Yapay zekâ kadranı"
    static let styles = ["Gerçekçi", "Çizim", "Neon", "Suluboya"]
    static let places = ["Üst", "Orta", "Alt"]
    static var url: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("yapay-zeka-zemin.jpg") }
    static var testPhoto: UIImage?
    static var photo: UIImage? { testPhoto ?? UIImage(contentsOfFile: url.path) }

    static func prompt(_ text: String, _ style: Int, _ place: Int) -> String {
        let look = ["gerçekçi fotoğraf gibi", "temiz, renkli bir çizim gibi", "neon ışıklı, koyu renkli", "yumuşak suluboya gibi"][style]
        let calm = ["üst üçte birlik kısmı", "orta kısmı", "alt üçte birlik kısmı"][place]
        return "Akıllı saat için dikey bir arka plan resmi yap (en boy oranı 410:502). Konu: \(text). Görünüşü \(look) olsun. "
            + "Resmin \(calm) sade kalsın, çünkü oraya saat yazılacak. Resme yazı, rakam, saat, çerçeve ya da logo koyma."
    }

    /// dark: gece hâli (siyah zemin, koyulaştırma yok). fixedIcon: hava simgesi zemine çizilir
    static func layout(_ s: Design, dark: Bool = false, fixedIcon: Bool = false) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, bg = Bitmap(W, H), c = bg.ctx, t = Templates.now(), ud = UserDefaults.standard
        if dark {
            c.setFillColor(UIColor.black.cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        } else if let im = photo?.cgImage, im.width > 0, im.height > 0 {
            let k = max(CGFloat(W) / CGFloat(im.width), CGFloat(H) / CGFloat(im.height)), w = CGFloat(im.width) * k, h = CGFloat(im.height) * k
            bg.draw(im, CGRect(x: (CGFloat(W) - w) / 2, y: (CGFloat(H) - h) / 2, width: w, height: h))
        } else {
            c.setFillColor(Draw.rgb(24, 30, 52).cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        }
        let place = max(0, min(2, s.aiPlace ?? 2))
        // saatin yazı çizgisi, tarihin çizgisi, hava ve pil satırının çizgisi
        let (yb, yd, yr) = [(124, 162, 472), (272, 312, 76), (436, 474, 76)][place]
        // yazıların arkası hafif koyulaşır (açık resimde de okunsun)
        func shade(_ mid: CGFloat, _ half: CGFloat, _ a: CGFloat) {
            for y in max(0, Int(mid - half))..<min(H, Int(mid + half)) {
                let q = 1 - abs(CGFloat(y) - mid) / half
                c.setFillColor(UIColor(white: 0, alpha: a * q * q * (3 - 2 * q)).cgColor); c.fill(CGRect(x: 0, y: y, width: W, height: 1))
            }
        }
        if !dark { shade(CGFloat(yb) - 18, 120, 0.42); shade(CGFloat(yr) + (place == 0 ? -26 : 6), 80, 0.36) }

        var L = Renderer.Layout(bg: bg)
        func font(_ z: CGFloat, _ w: UIFont.Weight) -> UIFont { UIFont.systemFont(ofSize: z, weight: w) }
        let big = Draw.Digits(font(place == 2 ? 82 : 90, .semibold), .white), colon = 28, x0 = W / 2 - (4 * big.w + colon) / 2, cap = CGFloat(big.up - 4)
        L.items.append(big.item(x0, yb, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(big.item(x0 + 2 * big.w + colon, yb, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.24, 0.68] as [CGFloat] { Draw.dot(c, CGFloat(W) / 2, CGFloat(yb) - cap * q, 5.5, 5.5, .white) }

        // 27 Aralık Pazar: üç parça da canlı, bugünkü genişliğe göre ortalanır
        let df = font(26, .medium), dd = Draw.Digits(df, .white), sp = Renderer.advance(df, " ")
        let months = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
        let days = ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"]
        let mo = Draw.words(months, df, .white, align: -1), wd = Draw.words(days, df, .white, align: -1)
        let n = t.day > 9 ? 2 : 1, mw = Renderer.advance(df, months[t.month]), ww = Renderer.advance(df, days[t.dow])
        let xd = Int(CGFloat(W) / 2 - (CGFloat(n * dd.w) + sp + mw + sp + ww) / 2)
        L.items.append(dd.item(xd, yd, DataType.day, Align.left, t.day))
        let xm = xd + n * dd.w + Int(sp)
        L.items.append(Renderer.Item(5, mo.imgs, xm - 2, yd - mo.up, type: DataType.month, sample: t.month))
        L.items.append(Renderer.Item(5, wd.imgs, xm + Int(mw + sp) - 2, yd - wd.up, type: DataType.weekday, sample: t.dow))

        // hava ve pil
        let f = font(28, .medium), d = Draw.Digits(f, .white), now = ud.object(forKey: "cTemp") as? Int ?? 21
        let cold = Glass.cells(now) > 2 ? 16 : 0   // -12° pile yaklaşmasın
        let icons = CreamFace.symbols.map { (n: String) -> Bitmap in
            let b = Bitmap(48, 40)
            Gallery.symAny(b, [n, "cloud.fill"], 30, .white, cx: 24, cy: 20)
            return b
        }
        let ic = Renderer.Item(5, icons, 82 - cold, yr - 10 - 20, type: Weather.typeIcon, sample: WxStamp.nowSlot)
        ic.tag = "sabit_hava"
        if fixedIcon { bg.draw(icons[max(0, min(icons.count - 1, WxStamp.nowSlot))], CGFloat(82 - cold), CGFloat(yr - 30)) } else { L.items.append(ic) }
        let right = 138 - cold + Glass.cells(now) * d.w
        let tp = d.item(right, yr, Weather.typeTemp, Align.right, now)
        tp.tag = "sabit_hava"; L.items.append(tp)
        Renderer.drawText(bg, "°", f, CGFloat(right), CGFloat(yr), .white)
        // havanın güncellendiği saat: havanın altında, hava en alttaysa üstünde. Kadran yüklenmeden değişir
        if let at = ud.object(forKey: "xAt") as? Date {
            let ws = fixedIcon ? AIFace.stamp(font(22, .medium)) : WxStamp.timeParts(font(22, .medium), .white, split: false)
            let mid = (82 - cold + right + 10) / 2, ux = mid - (22 + ws.w) / 2, uy = place == 0 ? yr - 45 : yr + 24
            Gallery.symAny(bg, ["arrow.clockwise"], 17, .white, cx: CGFloat(ux + 9), cy: CGFloat(uy))
            for p in ws.parts {
                let it = Renderer.Item(5, p.imgs, ux + 22 + p.dx, uy - ws.h / 2, type: Weather.typeIcon, sample: WxStamp.slotAt(at, WxStamp.layoutStart))
                it.tag = "havakisa"
                L.items.append(it)
            }
        }
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(2.6)
        let by = CGFloat(yr) - 20
        c.addPath(UIBezierPath(roundedRect: CGRect(x: 217, y: by, width: 38, height: 20), cornerRadius: 6).cgPath); c.strokePath()
        Draw.fill(c, UIBezierPath(roundedRect: CGRect(x: 258, y: by + 6, width: 3.5, height: 8), cornerRadius: 1.5), .white)
        L.items.append(Renderer.Item(5, (0...10).map { (i: Int) -> Bitmap in
            let q = Bitmap(28, 10)
            if i > 0 { Draw.fill(q.ctx, UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: max(4, 2.8 * CGFloat(i)), height: 10), cornerRadius: 2), .white) }
            return q
        }, 222, yr - 15, type: Templates.gaugeBattery, sample: 8))
        Renderer.drawText(bg, "%", f, 270, CGFloat(yr), .white)
        L.items.append(d.item(270 + Int(Renderer.advance(f, "%")), yr, DataType.battery, Align.left, 82))
        return L
    }

    /// Güncelleme saati iki parça: saat sağa, dakika sola dayalı (arada boşluk kalmaz, tek parçadan 35 KB küçük)
    static func stamp(_ f: UIFont, _ col: UIColor = .white) -> (parts: [(imgs: [Bitmap], dx: Int)], w: Int, h: Int) {
        let all = WxStamp.labels(WxStamp.layoutStart), h = Int(ceil(f.capHeight)) + 10
        func part(_ t: [String], right: Bool) -> (imgs: [Bitmap], w: Int) {
            let w = Int(ceil(t.map { Renderer.advance(f, $0) }.max() ?? 0)) + 4
            var made: [String: Bitmap] = [:]
            let imgs = t.map { (x: String) -> Bitmap in
                if let b = made[x] { return b }
                let b = Bitmap(w, h)
                Renderer.drawText(b, x, f, right ? CGFloat(w - 2) - Renderer.advance(f, x) : 2, CGFloat(h) / 2 + f.capHeight / 2, col)
                made[x] = b
                return b
            }
            return (imgs, w)
        }
        let a = part(all.map { String($0.prefix(2)) }, right: true), b = part(all.map { String($0.suffix(3)) }, right: false)
        return ([(a.imgs, 0), (b.imgs, a.w - 4)], a.w - 4 + b.w, h)
    }

    // MARK: gece gündüz

    static let dual = "Yapay zekâ gece gündüz", dualTag = "sabit_gece"
    /// Fotoğrafın üstünde dört parça durur: gündüz saydam, gece siyah (üstünde aynı yazı ve simgeler). Hangisinin görüneceğini
    /// hava paketindeki sayı seçer (Gökyüzü hava 4'teki yöntem), kadran yeniden yüklenmez.
    static func dualLayout(_ s: Design) -> Renderer.Layout {
        let day = layout(s, fixedIcon: true), dark = layout(s, dark: true, fixedIcon: true)
        var L = Renderer.Layout(bg: day.bg)
        let tw = Renderer.W / 2, th = Renderer.H / 2, clear = Bitmap(tw, th)
        for (x, y) in [(0, 0), (tw, 0), (0, th), (tw, th)] {
            let black = Gallery.crop(dark.bg, CGRect(x: x, y: y, width: tw, height: th))
            let imgs: [Bitmap] = (0..<10).map { $0 == 1 ? black : clear }
            let it = Renderer.Item(6, imgs, x, y, type: LiveText.typeCity, align: Align.left, dw: tw, dh: th, sample: NightSwitch.index)
            it.tag = dualTag
            L.items.append(it)
        }
        L.items += day.items
        return L
    }
}

/// Gece hâli hangi saatlerde görünsün; saatteki kadran zamanı gelince küçük hava paketiyle değişir
enum NightSwitch {
    private static var ud: UserDefaults { .standard }
    static var from: Int { get { ud.object(forKey: "aiNightFrom") as? Int ?? 22 * 60 } set { ud.set(newValue, forKey: "aiNightFrom") } }
    static var to: Int { get { ud.object(forKey: "aiNightTo") as? Int ?? 7 * 60 } set { ud.set(newValue, forKey: "aiNightTo") } }
    /// Önizleme için; nil: şu anki saat
    static var demo: Bool?
    static func night(_ m: Int, _ a: Int, _ b: Int) -> Bool { a == b ? false : a < b ? m >= a && m < b : m >= a || m < b }
    static var index: Int {
        if let d = demo { return d ? 1 : 0 }
        let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
        return night((c.hour ?? 0) * 60 + (c.minute ?? 0), from, to) ? 1 : 0
    }
    /// Gün değişince de bir kez gönderilir: saat gece yarısı ertesi günün sayısına geçer
    static var key: Int { Calendar.current.component(.day, from: Date()) * 10 + index }
    static var sent: Int { get { ud.object(forKey: "aiNightSent") as? Int ?? -1 } set { ud.set(newValue, forKey: "aiNightSent") } }
    /// Dakikalık kontrol
    static func tick() {
        let m = Model.shared, n = key
        guard LiveText.onFace.night, n != sent, !Coach.active, !WatchSport.active, !m.busy, !m.up.busy, let id = m.deviceId, let wx = ud.data(forKey: "lastWx") else { return }
        m.busy = true
        m.up.upload(id: id, file: nil, faceId: 0, weather: WxStamp.outgoing([UInt8](wx), at: ud.object(forKey: "xAt") as? Date ?? Date())) { ok, t in
            m.busy = false
            if ok { sent = n }
            Model.keepLog((n % 10 == 1 ? "Gece zemini" : "Gündüz zemini") + (ok ? " saate gönderildi" : " gitmedi: " + t))
        }
    }
}
