import UIKit

/// "Yeni Apple tarzı" kadranlarına canlı cevapsız çağrı: tasarımı bozmamak için boş bir yer aranır.
/// Yer yoksa ya da kadran öğe sınırındaysa (15) eklenmez; FaceCheck bunu raporlar.
enum AppleMissed {
    static var faceNames: Set<String> {
        Set(Gallery.extra26Names + Gallery.extra27Names + Gallery.extra28Names + Gallery.extra29Names + Gallery.extra30Names + Gallery.extra31Names + Gallery.extra32Names + Gallery.extra33Names + Gallery.extra35Names + Gallery.extra36Names + Gallery.extra37Names + Gallery.extra38Names + ["Hareketli hava", "Güneş yolu", "Modüler sade hava", "Gökyüzü hava", "Gökyüzü hava sabit", "Gökyüzü hava 2", "Gökyüzü hava 2 sabit", "Modüler tahmin", "Harita Pro", "Hava ekranı"])
    }
    static func isApple(_ t: Int) -> Bool { faceNames.contains(Gallery.name(t) ?? "") }

    /// Son denemenin sonucu (FaceCheck için): "yer x,y", "dolu N", "boş yer yok"
    static var lastResult = ""

    static let red = UIColor(red: 1, green: 0.27, blue: 0.23, alpha: 1)   // Apple kırmızısı

    /// Kullanıcının seçtiği yerler (bir şeyi çıkarıp yerine): yazının ortası x, ortası y, kısa yazı ("☎ 2"), boyut
    static let manual: [String: (cx: Int, cy: Int, short: Bool, size: CGFloat)] = [
        "Meridyen ak": (Renderer.W / 2, Renderer.H / 2 + 84, false, 20),
        "Kronograf pro": (Renderer.W / 2 - 73, Renderer.H / 2 + 9, true, 21),
        "Tam daire halka": (Renderer.W / 2, 352, false, 20),
        "Dijital ince mavi": (Renderer.W / 2 + 62, 452, false, 18),
        "Çelik sade": (Renderer.W / 2, Renderer.H / 2 + 122, false, 20),
        "Çelik bilgi": (Renderer.W / 2, 458, false, 19),
        "Lacivert kronograf": (Renderer.W / 2, Renderer.H - 40, false, 18),
        "Pusulalı modüler": (Renderer.W / 2, 440, false, 20),
        "Köşe yazılı analog": (Renderer.W / 2, Renderer.H / 2 + 120, false, 20),
        "Rakamlı yardımcı": (Renderer.W / 2, Renderer.H - 44, false, 17),
        "Gerçek hava": (Renderer.W / 2, 360, false, 19),
        "Hareketli hava": (Renderer.W / 2, 360, false, 19),
        "Gökyüzü hava": (Renderer.W / 2, 360, false, 19),
        "Gökyüzü hava sabit": (Renderer.W / 2, 360, false, 19),
        "Gökyüzü hava 2": (Renderer.W / 2, 360, false, 19),
        "Gökyüzü hava 4": (Renderer.W / 2, 360, false, 19),
        "Gökyüzü hava 3": (Renderer.W / 2, 360, false, 19),
        "Gökyüzü hava 3 sabit": (Renderer.W / 2, 360, false, 19),
        "Gökyüzü hava 2 sabit": (Renderer.W / 2, 360, false, 19),
        "Modüler tahmin": (Renderer.W / 2, 354, false, 18),
        "Harita Pro": (Renderer.W / 2, 172, false, 18),   // saatin altı, hava ve pil satırının altında   // saatlik tahminin altı, alt simgelerin üstü
        "Güneş yolu": (Renderer.W / 2, 386, false, 19),
        "Modüler sade hava": (Renderer.W / 2, 470, false, 19),
        "Sade yardımcı": (Renderer.W / 2, Renderer.H - 44, false, 17),
        "Siyah beyaz": (Renderer.W / 2, Renderer.H / 2 + 150, false, 20),
    ]

    /// Canlı öğe sayısı (güncelleme saati parçaları tek öğe sayılır: kalabalıkta birleşiyorlar)
    static func liveCount(_ L: Renderer.Layout) -> Int {
        let b = Renderer.bakeSet(L)
        let live = L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }
        let stamp = live.filter { $0.tag == "havakisa" }.count
        return live.count - max(0, stamp - 1)
    }

    static func add(_ L: inout Renderer.Layout, _ s: Design) {
        lastResult = ""
        guard isApple(s.template), ![AIFace.name, AIFace.dual, TopoFace.name, StripeFace.sunset, StripeFace.vivid, TallFace.sunset, TallFace.tall, DinFace.name, DinFace.sky, CreamFace.name, HomeFace.name, GrayFace.name, CardFace.daysName, CardFace.liveName, UltraFace.edge, UltraFace.night, UltraFace.compass, NightClock.green, NightClock.red].contains(Gallery.name(s.template) ?? ""), !LiveText.quiet(s.template), LiveText.on, s.showMissed, FaceLine.note == nil,
              !L.items.contains(where: { $0.tag == "cevapsiz" }), !LiveSky.has(L) else { return }
        let n = liveCount(L)
        guard n <= 14 else { lastResult = "dolu \(n)"; return }

        // yazılar: "☎ 1 cevapsız" … "☎ 4+ cevapsız" (tek canlı öğe)
        let old = Renderer.appleFonts
        Renderer.appleFonts = true
        defer { Renderer.appleFonts = old }
        if let m = manual[Gallery.name(s.template) ?? ""] {
            let words = (1...4).map { "\u{260E}\u{FE0E} \($0)" + ($0 == 4 ? "+" : "") + (m.short ? "" : " cevapsız") }
            var ws = Renderer.wordSet(Renderer.font(2, m.size), words, red)
            // zeminde kırmızı okunmuyorsa (mor, pembe…) okunur renk
            let col: UIColor = LiveSky.has(L) ? .white : readable(on: bgColor(L.bg, CGRect(x: m.cx - ws.w / 2, y: m.cy - ws.h / 2, width: ws.w, height: ws.h)))
            if col != red { ws = Renderer.wordSet(Renderer.font(2, m.size), words, col) }
            place(&L, ws, x: m.cx - ws.w / 2, y: m.cy - ws.h / 2)
            return
        }
        let words = (1...4).map { "\u{260E}\u{FE0E} \($0)" + ($0 == 4 ? "+" : "") + " cevapsız" }
        var fs: CGFloat = 20
        var ws = Renderer.wordSet(Renderer.font(2, fs), words, red)
        guard let spot = findSpot(L, w: ws.w, h: ws.h) ?? {
            for f: CGFloat in [17, 15] {
                fs = f
                ws = Renderer.wordSet(Renderer.font(2, fs), words, red)
                if let sp = findSpot(L, w: ws.w, h: ws.h) { return sp }
            }
            return nil
        }() else { lastResult = "boş yer yok"; return }
        // kırmızı zeminde okunmuyorsa (pembe, mor, mavi…) beyaz ya da koyu yazı
        let col = readable(on: spot.bg)
        if col != red { ws = Renderer.wordSet(Renderer.font(2, fs), words, col) }

        place(&L, ws, x: spot.x, y: spot.y)
    }

    /// Sayı öğesi iki basamak yazar: soldaki hep boş, sağdaki yazı (0: yok, 6…9: 1…4+)
    static func place(_ L: inout Renderer.Layout, _ ws: (imgs: [Bitmap], w: Int, h: Int), x: Int, y: Int) {
        let w = ws.w, h = ws.h
        guard x - w >= 0 else { lastResult = "sol taşma"; return }
        let empty = Bitmap(w, h)
        let it = Renderer.Item(6, [Bitmap](repeating: empty, count: 6) + ws.imgs, x - w, y,
                               type: LiveText.typeMissed, align: Align.left, dw: w, dh: h, sample: LiveText.value(MissedCalls.count))
        it.tag = "cevapsiz"
        L.items.append(it)
        lastResult = "yer \(x),\(y)"
    }

    /// Zeminin bir bölgesinin ortalama rengi (r, g, b; 0…1)
    static func bgColor(_ b: Bitmap, _ r: CGRect) -> (CGFloat, CGFloat, CGFloat) {
        guard let data = b.ctx.data else { return (0, 0, 0) }
        let px = data.assumingMemoryBound(to: UInt8.self), bpr = b.ctx.bytesPerRow
        var s = (0, 0, 0), n = 0
        let x0 = max(0, Int(r.minX)), x1 = min(b.w - 1, Int(r.maxX)), y0 = max(0, Int(r.minY)), y1 = min(b.h - 1, Int(r.maxY))
        guard x1 > x0, y1 > y0 else { return (0, 0, 0) }
        for y in stride(from: y0, to: y1, by: 2) { for x in stride(from: x0, to: x1, by: 2) { let o = y * bpr + x * 4; s.0 += Int(px[o + 2]); s.1 += Int(px[o + 1]); s.2 += Int(px[o]); n += 1 } }
        n = max(1, n)
        return (CGFloat(s.0) / CGFloat(n) / 255, CGFloat(s.1) / CGFloat(n) / 255, CGFloat(s.2) / CGFloat(n) / 255)
    }

    static func lum(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> CGFloat {
        func c(_ v: CGFloat) -> CGFloat { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * c(r) + 0.7152 * c(g) + 0.0722 * c(b)
    }
    static func readable(on bg: (CGFloat, CGFloat, CGFloat)) -> UIColor {
        let lb = lum(bg.0, bg.1, bg.2), lr = lum(1, 0.27, 0.23)
        func ratio(_ a: CGFloat, _ b: CGFloat) -> CGFloat { (max(a, b) + 0.05) / (min(a, b) + 0.05) }
        if ratio(lr, lb) >= 3 { return red }
        return lb < 0.4 ? .white : UIColor(white: 0.12, alpha: 1)
    }

    /// Yazının sol üst köşesi için boş bir yer: kenarı, çizgisi, yazısı olmayan düz bir alan.
    /// Kadranın ana zemin rengi belirginse yalnız o renkteki alanlar sayılır (kartların içine konmaz).
    static func findSpot(_ L: Renderer.Layout, w: Int, h: Int) -> (x: Int, y: Int, bg: (CGFloat, CGFloat, CGFloat))? {
        let W = Renderer.W, H = Renderer.H
        // ibreler hariç kadranın görüntüsü
        var noHands = L
        noHands.items = L.items.filter { $0.kind != 8 }
        let img = Renderer.compose(noHands)
        guard let data = img.ctx.data else { return nil }
        let px = data.assumingMemoryBound(to: UInt8.self), bpr = img.ctx.bytesPerRow
        // kenar haritası: komşusundan belirgin farklı piksel
        var edge = [Bool](repeating: false, count: W * H)
        func p(_ x: Int, _ y: Int) -> (Int, Int, Int) {
            let o = y * bpr + x * 4
            return (Int(px[o]), Int(px[o + 1]), Int(px[o + 2]))
        }
        for y in 0..<H - 1 {
            for x in 0..<W - 1 {
                let a = p(x, y), b = p(x + 1, y), c = p(x, y + 1)
                let d = max(abs(a.0 - b.0), abs(a.1 - b.1), abs(a.2 - b.2), abs(a.0 - c.0), abs(a.1 - c.1), abs(a.2 - c.2))
                if d > 10 { edge[y * W + x] = true }
            }
        }
        // ana zemin rengi (kaba renk sayımı); payı küçükse (geçişli zemin) renk şartı yok
        var hist = [Int: Int]()
        for y in stride(from: 0, to: H, by: 3) { for x in stride(from: 0, to: W, by: 3) { let c = p(x, y); hist[(c.2 >> 4) << 8 | (c.1 >> 4) << 4 | (c.0 >> 4), default: 0] += 1 } }
        let total = hist.values.reduce(0, +)
        let top = hist.max { $0.value < $1.value }
        let domKey: Int? = (top.map { Double($0.value) / Double(max(1, total)) } ?? 0) >= 0.35 ? top?.key : nil
        func avg(_ r: CGRect) -> (Int, Int, Int) {
            var s = (0, 0, 0), n = 0
            for yy in stride(from: Int(r.minY), to: Int(r.maxY), by: 2) { for xx in stride(from: Int(r.minX), to: Int(r.maxX), by: 2) { let c = p(xx, yy); s.0 += c.0; s.1 += c.1; s.2 += c.2; n += 1 } }
            n = max(1, n)
            return (s.0 / n, s.1 / n, s.2 / n)   // b, g, r sırası
        }
        // canlı öğelerin kutuları (şu an boş görünen değerler de dahil) ve ibrelerin döndüğü daire
        var blocked: [CGRect] = L.items.filter { $0.kind != 8 }.map { Renderer.box($0).insetBy(dx: -4, dy: -4) }
        var handR: CGFloat = 0
        for it in L.items where it.kind == 8 { handR = max(handR, CGFloat(max(it.py, it.imgs[0].h - it.py))) }
        let cx = CGFloat(W) / 2, cy = CGFloat(H) / 2
        let pad = 5
        func free(_ x: Int, _ y: Int) -> Bool {
            let r = CGRect(x: x - pad, y: y - pad, width: w + 2 * pad, height: h + 2 * pad)
            // ekranın yuvarlak köşeleri ve kenarları
            guard r.minX >= 22, r.maxX <= CGFloat(W - 22), r.minY >= 16, r.maxY <= CGFloat(H - 16) else { return false }
            if (r.minY < 70 || r.maxY > CGFloat(H - 70)) && (r.minX < 56 || r.maxX > CGFloat(W - 56)) { return false }
            if blocked.contains(where: { $0.intersects(r) }) { return false }
            if handR > 0 {
                let nx = max(r.minX, min(cx, r.maxX)), ny = max(r.minY, min(cy, r.maxY))
                if hypot(nx - cx, ny - cy) < handR + 4 { return false }
            }
            for yy in Int(r.minY)..<Int(r.maxY) {
                let row = yy * W
                for xx in Int(r.minX)..<Int(r.maxX) where edge[row + xx] { return false }
            }
            if let k = domKey {
                let a = avg(r)
                let dr = (k & 15) * 16 + 8, dg = ((k >> 4) & 15) * 16 + 8, db = (k >> 8) * 16 + 8
                if max(abs(a.0 - dr), abs(a.1 - dg), abs(a.2 - db)) > 22 { return false }
            }
            return true
        }
        func found(_ x: Int, _ y: Int) -> (x: Int, y: Int, bg: (CGFloat, CGFloat, CGFloat)) {
            let a = avg(CGRect(x: x, y: y, width: w, height: h))
            return (x, y, (CGFloat(a.2) / 255, CGFloat(a.1) / 255, CGFloat(a.0) / 255))
        }
        // sayı öğesinin boş sol basamağı ekranın içinde kalmalı: yazı en az w kadar sağda başlar
        let xs = [W / 2 - w / 2, W - 30 - w, W / 2 - w / 2 + 40, W / 2 - w / 2 - 30].filter { $0 >= w }
        // önce alt yarı (aşağıdan yukarı), sonra üst yarı (yukarıdan aşağı)
        let lower = stride(from: H - 24 - h, through: H / 2, by: -2), upper = stride(from: 24, to: H / 2, by: 2)
        for y in lower { for x in xs where free(x, y) { return found(x, y) } }
        for y in upper { for x in xs where free(x, y) { return found(x, y) } }
        blocked.removeAll()
        return nil
    }
}
