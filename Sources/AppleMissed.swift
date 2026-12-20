import UIKit

/// "Yeni Apple tarzı" kadranlarına canlı cevapsız çağrı: tasarımı bozmamak için boş bir yer aranır.
/// Yer yoksa ya da kadran öğe sınırındaysa (15) eklenmez; FaceCheck bunu raporlar.
enum AppleMissed {
    static var faceNames: Set<String> {
        Set(Gallery.extra26Names + Gallery.extra27Names + Gallery.extra28Names + Gallery.extra29Names + Gallery.extra30Names + Gallery.extra31Names)
    }
    static func isApple(_ t: Int) -> Bool { faceNames.contains(Gallery.name(t) ?? "") }

    /// Son denemenin sonucu (FaceCheck için): "yer x,y", "dolu N", "boş yer yok"
    static var lastResult = ""

    static let red = UIColor(red: 1, green: 0.27, blue: 0.23, alpha: 1)   // Apple kırmızısı

    /// Canlı öğe sayısı (güncelleme saati parçaları tek öğe sayılır: kalabalıkta birleşiyorlar)
    static func liveCount(_ L: Renderer.Layout) -> Int {
        let b = Renderer.bakeSet(L)
        let live = L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }
        let stamp = live.filter { $0.tag == "havakisa" }.count
        return live.count - max(0, stamp - 1)
    }

    static func add(_ L: inout Renderer.Layout, _ s: Design) {
        lastResult = ""
        guard isApple(s.template), LiveText.on, s.showMissed, FaceLine.note == nil,
              !L.items.contains(where: { $0.tag == "cevapsiz" }) else { return }
        let n = liveCount(L)
        guard n <= 14 else { lastResult = "dolu \(n)"; return }

        // yazılar: "☎ 1 cevapsız" … "☎ 4+ cevapsız" (tek canlı öğe)
        let old = Renderer.appleFonts
        Renderer.appleFonts = true
        defer { Renderer.appleFonts = old }
        var fs: CGFloat = 20
        var ws = Renderer.wordSet(Renderer.font(2, fs), (1...4).map { "\u{260E}\u{FE0E} \($0)" + ($0 == 4 ? "+" : "") + " cevapsız" }, red)
        guard let spot = findSpot(L, w: ws.w, h: ws.h) ?? {
            fs = 17
            ws = Renderer.wordSet(Renderer.font(2, fs), (1...4).map { "\u{260E}\u{FE0E} \($0)" + ($0 == 4 ? "+" : "") + " cevapsız" }, red)
            return findSpot(L, w: ws.w, h: ws.h)
        }() else { lastResult = "boş yer yok"; return }

        // sayı öğesi iki basamak yazar: soldaki hep boş, sağdaki yazı (0: yok, 6…9: 1…4+)
        let w = ws.w, h = ws.h
        let empty = Bitmap(w, h)
        let it = Renderer.Item(6, [Bitmap](repeating: empty, count: 6) + ws.imgs, spot.x - w, spot.y,
                               type: LiveText.typeMissed, align: Align.left, dw: w, dh: h, sample: LiveText.value(MissedCalls.count))
        it.tag = "cevapsiz"
        L.items.append(it)
        lastResult = "yer \(spot.x),\(spot.y)"
    }

    /// Yazının sol üst köşesi için boş bir yer: kenarı, çizgisi, yazısı olmayan düz bir alan
    static func findSpot(_ L: Renderer.Layout, w: Int, h: Int) -> (x: Int, y: Int)? {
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
            return true
        }
        // sayı öğesinin boş sol basamağı ekranın içinde kalmalı: yazı en az w kadar sağda başlar
        let xs = [W / 2 - w / 2, W - 30 - w, W / 2 - w / 2 + 40, W / 2 - w / 2 - 30].filter { $0 >= w }
        // önce alt yarı (aşağıdan yukarı), sonra üst yarı (yukarıdan aşağı)
        let lower = stride(from: H - 24 - h, through: H / 2, by: -2), upper = stride(from: 24, to: H / 2, by: 2)
        for y in lower { for x in xs where free(x, y) { return (x, y) } }
        for y in upper { for x in xs where free(x, y) { return (x, y) } }
        blocked.removeAll()
        return nil
    }
}
