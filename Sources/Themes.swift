import UIKit

/// Hazır temalar: Kutup ışıkları, Gün batımı, Mermer, Kozmos. Arka planlar hesapla çizilir (resim dosyası yok). Design: Ali Kıyak
enum Themes {
    static let W = FaceBuilder.W, H = FaceBuilder.H
    static let names = ["Kutup ışıkları", "Gün batımı", "Mermer", "Kozmos"]
    static let colors = [3, 2, 7, 0]
    private static var cache: [Int: Bitmap] = [:]
    private static let lock = NSLock()   // her temaya yakışan saat rengi (Yeşil, Turuncu, Altın, Mor)

    /// Fraktal değer gürültüsü (0…1)
    struct Fbm {
        var grids: [[Double]] = [], ca: [Double] = [], sa: [Double] = [], ox: [Double] = [], oy: [Double] = [], sc: [Double] = []
        init(_ base: Double, _ oct: Int, _ seed: UInt64) {
            var s = seed
            func r() -> Double { s = s &* 6364136223846793005 &+ 1442695040888963407; return Double((s >> 11) & 0xFFFFFFFF) / 4294967296.0 }
            var scale = base
            for o in 0..<oct {
                grids.append((0..<4096).map { _ in r() })
                let a = 0.6 * Double(o) + 0.3
                ca.append(cos(a)); sa.append(sin(a)); ox.append(r() * 20); oy.append(r() * 20); sc.append(scale)
                scale /= 2
            }
        }
        func at(_ x: Double, _ y: Double) -> Double {
            var v = 0.0, amp = 1.0, tot = 0.0
            for o in 0..<grids.count {
                let u = (x * ca[o] - y * sa[o]) / sc[o] + ox[o] + 1000, w = (x * sa[o] + y * ca[o]) / sc[o] + oy[o] + 1000
                let fu = floor(u), fv = floor(w)
                var fx = u - fu, fy = w - fv
                fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
                let x0 = Int(fu) & 63, y0 = Int(fv) & 63, x1 = (x0 + 1) & 63, y1 = (y0 + 1) & 63
                let g = grids[o]
                v += amp * ((g[y0 * 64 + x0] * (1 - fx) + g[y0 * 64 + x1] * fx) * (1 - fy) + (g[y1 * 64 + x0] * (1 - fx) + g[y1 * 64 + x1] * fx) * fy)
                tot += amp; amp *= 0.5
            }
            return v / tot
        }
    }

    static func cl(_ v: Double) -> Double { min(1, max(0, v)) }
    static func lerp(_ a: [Double], _ b: [Double], _ t: Double) -> [Double] { [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t] }

    /// Her piksel için renk hesaplayıp doğrudan yazar; renkler 3'ün katına yuvarlanır (dosya küçük kalsın)
    static func paint(_ b: Bitmap, _ f: (Double, Double) -> [Double]) {
        guard let data = b.ctx.data else { return }
        let row = b.ctx.bytesPerRow
        let p = data.bindMemory(to: UInt8.self, capacity: row * b.h)
        for y in 0..<b.h {
            for x in 0..<b.w {
                let c = f(Double(x), Double(y))
                let o = y * row + x * 4
                p[o] = UInt8(min(255, max(0, (c[2] / 3).rounded() * 3)))
                p[o + 1] = UInt8(min(255, max(0, (c[1] / 3).rounded() * 3)))
                p[o + 2] = UInt8(min(255, max(0, (c[0] / 3).rounded() * 3)))
                p[o + 3] = 255
            }
        }
    }

    static func stars(_ b: Bitmap, _ n: Int, _ seed: UInt64, maxY: Double = 1, skip: ((Double, Double) -> Bool)? = nil) {
        var s = seed
        func r() -> Double { s = s &* 6364136223846793005 &+ 1442695040888963407; return Double((s >> 11) & 0xFFFFFFFF) / 4294967296.0 }
        for _ in 0..<n {
            let x = r() * Double(W), y = r() * Double(H) * maxY, a = 0.4 + r() * 0.6, big = r() > 0.8
            if let sk = skip, sk(x, y) { continue }
            b.ctx.setFillColor(UIColor(white: 1, alpha: CGFloat(a)).cgColor)
            b.ctx.fill(CGRect(x: x, y: y, width: big ? 2 : 1, height: big ? 2 : 1))
        }
    }

    static func ridge(_ f: Fbm, _ base: Double, _ amp: Double) -> [Double] {
        (0..<W).map { base + 2 * amp * (f.at(Double($0), 0) - 0.5) }
    }

    // MARK: arka planlar

    static func aurora() -> Bitmap {
        let b = Bitmap(W, H)
        let cf = Fbm(220, 3, 9), sf = Fbm(14, 2, 12)
        let center = (0..<W).map { 150 + 140 * (cf.at(Double($0), 0) - 0.5) }
        let r1 = ridge(Fbm(90, 3, 20), 395, 40), r2 = ridge(Fbm(90, 3, 21), 430, 30)
        paint(b) { x, y in
            let xi = Int(x)
            if y > r2[xi] { return [4, 6, 12] }
            if y > r1[xi] { return [10, 16, 26] }
            var c = lerp([4, 8, 22], [12, 24, 44], y / Double(H))
            let d = y - center[xi]
            let band = exp(-(d / 55) * (d / 55)) * (d < 0 ? 1 : exp(-(d / 25) * (d / 25)))
            let inten = band * (0.45 + 0.8 * sf.at(x, y * 0.05)) * 0.9
            let col = lerp([60, 255, 170], [150, 90, 255], cl(-d / 120 + 0.3))
            c = [c[0] + col[0] * inten, c[1] + col[1] * inten, c[2] + col[2] * inten]
            return c
        }
        stars(b, 70, 3, maxY: 0.72)
        return b
    }

    static func sunset() -> Bitmap {
        let b = Bitmap(W, H)
        let layers: [(Double, Double, [Double], Fbm)] = [
            (320, 60, [120, 60, 96], Fbm(120, 4, 30)), (355, 45, [78, 38, 74], Fbm(105, 4, 31)),
            (400, 40, [44, 22, 50], Fbm(90, 4, 32)), (452, 30, [20, 10, 26], Fbm(75, 4, 33))]
        let ridges = layers.map { ridge($0.3, $0.0, $0.1) }
        paint(b) { x, y in
            let xi = Int(x)
            for i in stride(from: layers.count - 1, through: 0, by: -1) where y > ridges[i][xi] { return layers[i].2 }
            let t = cl(y / 320)
            var c = t < 0.5 ? lerp([38, 24, 84], [214, 92, 96], t * 2) : lerp([214, 92, 96], [255, 186, 104], (t - 0.5) * 2)
            let r = hypot(x - 205, y - 290)
            if r < 46 { return [255, 226, 170] }
            let g = pow(cl(1 - r / 180), 2)
            c = [c[0] + 60 * g, c[1] + 40 * g, c[2] + 10 * g]
            return c
        }
        return b
    }

    static func marble() -> Bitmap {
        let b = Bitmap(W, H)
        let n = Fbm(160, 4, 41), m = Fbm(90, 3, 44)
        paint(b) { x, y in
            let base = lerp([18, 18, 22], [34, 34, 40], y / Double(H))
            let v = abs(sin((x * 0.7 + y) / 55 + 7 * n.at(x, y)))
            let vein = pow(cl(1 - v / 0.06), 1.5)
            let fine = cl(1 - abs(sin((x - y * 0.4) / 23 + 9 * m.at(x, y))) / 0.04)
            return [base[0] + vein * 170 + fine * 42, base[1] + vein * 144 + fine * 42, base[2] + vein * 94 + fine * 45]
        }
        return b
    }

    static func cosmos() -> Bitmap {
        let b = Bitmap(W, H)
        let n = Fbm(170, 4, 61), m = Fbm(120, 4, 62)
        let cx = 330.0, cy = 420.0, pr = 120.0
        paint(b) { x, y in
            let d = hypot(x - cx, y - cy)
            if d < pr {
                let sh = cl(((x - cx) * -0.6 + (y - cy) * -0.8) / pr * 0.5 + 0.5)
                let p = lerp([30, 20, 60], [240, 140, 90], pow(sh, 1.5))
                return abs(d - pr) < 2 ? lerp(p, [255, 200, 160], 0.4) : p
            }
            let neb = pow(cl((n.at(x, y) - 0.45) / 0.3), 1.6)
            let col = lerp([60, 20, 120], [20, 90, 180], m.at(x, y))
            return [4 + col[0] * neb, 4 + col[1] * neb, 12 + col[2] * neb]
        }
        stars(b, 110, 7) { x, y in hypot(x - cx, y - cy) < pr + 3 }
        return b
    }

    // MARK: kadran

    static func layout(_ s: Design, _ k: Int) -> Renderer.Layout {
        // arka planlar ayarlara bağlı değil: bir kez hesaplanıp saklanır (önizleme hızlı kalsın)
        lock.lock()
        let cached = cache[k]
        lock.unlock()
        let bg: Bitmap
        if let c = cached { bg = c } else {
            switch k { case 0: bg = aurora(); case 1: bg = sunset(); case 2: bg = marble(); default: bg = cosmos() }
            lock.lock(); cache[k] = bg; lock.unlock()
        }
        var L = Renderer.Layout(bg: bg)
        var t = s
        t.color = colors[k]
        let sf = Templates.smallFont(t)
        let ck = Templates.clock(t, t.font, max(100, min(160, s.size)), W - 40, 4, true)
        let cy: Int
        switch k {
        case 0: cy = 230
        case 1: cy = 56
        case 2: cy = (H - ck.dh) / 2 - 20
        default: cy = 110
        }
        Templates.hhmm(&L, ck, (W - (4 * ck.dw + ck.cw)) / 2, cy)
        if s.date { Templates.date(&L, t, sf, W / 2, cy + ck.dh + 16, 26, center: true) }
        if s.battery {
            let nd = Renderer.digitSet(Renderer.font(sf, 22), .white, .white)
            let pct = Renderer.textImage(Renderer.font(sf, 18), "%", .white)
            L.items.append(Renderer.Item(4, [Renderer.icon(2, 22, .white)], W - 104, 16))
            Templates.pctNumber(&L, nd, pct, W - 34, 16, DataType.battery, 85)
        }
        return L
    }

    /// Daima açık ekran denemesi: siyah zemin, ince gri saat, tarih
    static func aodTest(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        var L = Renderer.Layout(bg: bg)
        var t = s; t.color = 5; t.fill = 1
        let ck = Templates.clock(t, 3, 130, W - 40, 4, true)
        let cy = (H - ck.dh) / 2 - 20
        Templates.hhmm(&L, ck, (W - (4 * ck.dw + ck.cw)) / 2, cy)
        Templates.date(&L, t, 2, W / 2, cy + ck.dh + 18, 24, center: true, dayColor: UIColor(white: 0.7, alpha: 1))
        return L
    }
}
