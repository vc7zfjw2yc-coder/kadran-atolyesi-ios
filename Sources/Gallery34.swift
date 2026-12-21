import UIKit

/// Tema galerisi, otuz dördüncü paket: hareketli bulut denemesi. Saatin kendi kendine değişen değerlerinden biri
/// saniye mi diye bakılır; üç bulut şeridi üç farklı değere bağlıdır, hangisi akıyorsa o değer saniyedir. Design: Ali Kıyak
extension Gallery {
    static let extra34: [(String, String, Build)] = [
        ("Hareket denemesi", "Dijital", { motionProbe($0) }),
        ("Hareketli hava", catNewApple7, { ngCloudy($0, moving: true) }),
    ]
    static let extra34Names = extra34.map { $0.0 }

    /// Yatayda kendini tekrar eden bulut şeridinin bir karesi (period: tekrar boyu, shift: kayma)
    static func cloudStrip(w: Int, h: Int, period: CGFloat, shift: CGFloat, alpha: CGFloat = 0.92) -> Bitmap {
        let b = Bitmap(w, h), c = b.ctx
        c.setFillColor(UIColor(white: 1, alpha: alpha).cgColor)
        let sx = period / 240, sy = CGFloat(h) / 60   // bulut biçimi 240x60'lık tekrara göre çizildi
        c.saveGState(); c.scaleBy(x: sx, y: sy)
        let w0 = CGFloat(w) / sx, hh: CGFloat = 60, p0: CGFloat = 240, sh = shift / sx
        // tek bir tekrar içindeki bulutlar (düz beyaz: dosya küçük kalır)
        let puffs: [(CGFloat, CGFloat, CGFloat)] = [(20, 0.62, 16), (40, 0.45, 22), (64, 0.55, 18), (84, 0.7, 12),
                                                    (170, 0.6, 13), (186, 0.42, 18), (206, 0.56, 14)]
        // üst üste binen parçalar ayrı ayrı boyanınca yarı saydam bulutta koyu lekeler olur: tek yol olarak doldur
        let path = CGMutablePath()
        var k: CGFloat = -1
        while k * p0 < w0 + p0 {
            for p in puffs {
                let x = k * p0 + p.0 + sh
                path.addEllipse(in: CGRect(x: x - p.2, y: p.1 * hh - p.2, width: 2 * p.2, height: 2 * p.2))
            }
            for (x0, x1) in [(CGFloat(8), CGFloat(100)), (CGFloat(158), CGFloat(222))] {
                path.addRoundedRect(in: CGRect(x: k * p0 + x0 + sh, y: 0.62 * hh, width: x1 - x0, height: 0.22 * hh), cornerWidth: 6, cornerHeight: 6)
            }
            k += 1
        }
        c.addPath(path); c.fillPath(using: .winding)
        c.restoreGState()
        return b
    }

    /// Saniyeyle kayan bulut şeridi (N14 = saniye, sayı öğesi; onlar basamağı ekranın soluna, görünmeyen yere düşer).
    /// En başa konur ki öteki yazılar bulutların üstünde kalsın.
    static var cloudCache: [String: [Bitmap]] = [:]
    static func movingClouds(_ L: inout Renderer.Layout, y: Int, h: Int, alpha: CGFloat) {
        let frames = 5, period = CGFloat(W)   // 5 kare (dosya sınırı): her saniye 1/5 tur
        _ = period
        let key = "\(h)-\(alpha)"
        let uniq = cloudCache[key] ?? (0..<frames).map { softClouds(w: W - 1, h: h, shift: $0 * (W - 1) / frames, alpha: alpha) }
        cloudCache[key] = uniq   // her çizimde yeniden hesaplanmasın (piksel piksel gürültü yavaş)
        let imgs = (0..<10).map { uniq[$0 % frames] }
        // basamak eni 1 px: iki basamak (onlar ve birler) üst üste çizilir, kutu ekranın içinde kalır
        // (ekran dışına taşan öğe saati siyah ekranda bırakabiliyor). Onlar katmanı 10 sn'de, birler her saniye kayar.
        let it = Renderer.Item(6, imgs, 2, y, type: 14, align: Align.right, dw: 1, dh: h, sample: 3)
        it.tag = "bulut"
        L.items.insert(it, at: 0)
    }

    /// Gerçeğe yakın yumuşak bulut / sis tülü: yatayda kendini tekrar eden gürültü, birkaç saydamlık basamağı
    /// (dosya küçük kalsın), üstü ve altı yavaşça kaybolur (şerit kenarı görünmesin).
    static func softClouds(w: Int, h: Int, shift: Int, alpha: CGFloat) -> Bitmap {
        let b = Bitmap(w, h)
        guard let data = b.ctx.data else { return b }
        let px = data.assumingMemoryBound(to: UInt8.self), bpr = b.ctx.bytesPerRow
        // yatayda sarmalanan değer gürültüsü
        func lattice(_ cx: Int, _ cy: Int, _ seed: Int) -> Double {
            var x = UInt64(bitPattern: Int64(cx &* 374761393 &+ cy &* 668265263 &+ seed &* 2147483647))
            x = (x ^ (x >> 13)) &* 1274126177
            return Double((x ^ (x >> 16)) % 10000) / 10000
        }
        func noise(_ fx: Double, _ fy: Double, cellsX: Int, seed: Int) -> Double {
            let x0 = Int(floor(fx)), y0 = Int(floor(fy))
            let tx = fx - Double(x0), ty = fy - Double(y0)
            let sx = tx * tx * (3 - 2 * tx), sy = ty * ty * (3 - 2 * ty)
            func v(_ i: Int, _ j: Int) -> Double { lattice(((i % cellsX) + cellsX) % cellsX, j, seed) }
            let a = v(x0, y0) + (v(x0 + 1, y0) - v(x0, y0)) * sx
            let c = v(x0, y0 + 1) + (v(x0 + 1, y0 + 1) - v(x0, y0 + 1)) * sx
            return a + (c - a) * sy
        }
        let levels: Double = 16   // basamak görünmesin (az basamak harita çizgisi gibi duruyordu)
        for y in 0..<h {
            let fade = sin(Double(y) / Double(h - 1) * .pi)   // kenarlarda 0, ortada 1
            for x in 0..<w {
                let u = Double((x - shift + w * 4) % w) / Double(w)
                let v = Double(y) / Double(h)
                var n = noise(u * 4, v * 1.8, cellsX: 4, seed: 11) * 0.5
                n += noise(u * 9, v * 3.6, cellsX: 9, seed: 29) * 0.3
                n += noise(u * 19, v * 7.2, cellsX: 19, seed: 47) * 0.2
                var a = max(0, (n - 0.38) * 2.2) * fade
                a = min(1, a)
                a = (a * levels).rounded() / levels   // basamaklı saydamlık: aynı renk yan yana uzar, dosya küçük
                let al = UInt8(min(255, a * Double(alpha) * 255))
                let o = y * bpr + x * 4
                px[o] = al; px[o + 1] = al; px[o + 2] = al; px[o + 3] = al   // önceden çarpılmış beyaz
            }
        }
        return b
    }

    /// Saniyeyle düşen yağmur ya da kar (bulut şeridiyle aynı yol: N14 sayı öğesi, onlar basamağı ekran dışında)
    static func fallingLayer(_ L: inout Renderer.Layout, snow: Bool) {
        // dosya küçük kalsın: kenar yumuşatma yok (tek renk), az damla, alçak şerit
        let frames = 5, h = 220, period: CGFloat = 220, top = 110   // 5 kare (dosya sınırı)
        var rng: UInt64 = snow ? 7 : 3
        func rnd() -> CGFloat { rng = rng &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((rng >> 33) % 10000) / 10000 }
        let drops = (0..<(snow ? 30 : 30)).map { _ in (x: rnd() * CGFloat(W), y: rnd() * period, s: 0.6 + rnd() * 0.7) }
        let imgs: [Bitmap] = (0..<frames).map { f in
            let b = Bitmap(W - 1, h), c = b.ctx
            c.setShouldAntialias(false)
            let dy = CGFloat(f) * period / CGFloat(frames)
            for d in drops {
                for rep in [-1, 0] {   // dikeyde kendini tekrar eden desen
                    let y = (d.y + dy).truncatingRemainder(dividingBy: period) + CGFloat(rep) * period + period
                    let yy = y.truncatingRemainder(dividingBy: period * 2) - (period - CGFloat(h)) / 2
                    guard yy > -30, yy < CGFloat(h) + 30 else { continue }
                    if snow {
                        let sway = sin((d.y + dy) / 40 + d.x) * 6
                        let r = 2.2 * d.s + 1
                        c.setFillColor(UIColor(white: 1, alpha: 0.85).cgColor)
                        c.fillEllipse(in: CGRect(x: d.x + sway - r, y: yy - r, width: 2 * r, height: 2 * r))
                    } else {
                        c.setStrokeColor(UIColor(white: 1, alpha: 0.55).cgColor); c.setLineWidth(2); c.setLineCap(.round)
                        let len = 14 * d.s + 8
                        c.move(to: CGPoint(x: d.x, y: yy)); c.addLine(to: CGPoint(x: d.x - len * 0.25, y: yy + len)); c.strokePath()
                    }
                }
            }
            return b
        }
        let all10 = (0..<10).map { imgs[$0 % frames] }
        let it = Renderer.Item(6, all10, 2, top, type: 14, align: Align.right, dw: 1, dh: h, sample: 4)
        it.tag = "bulut"
        L.items.insert(it, at: 0)
    }

    static func motionProbe(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        vgrad(bg, CGRect(x: 0, y: 0, width: W, height: H), [30, 80, 170], [90, 150, 220])
        text(bg, "Hareket denemesi", 2, 22, .white, cx: CGFloat(CX), cy: 30)
        text(bg, "Bulut şeritleri saniyede bir kayıyor mu?", 2, 16, UIColor(white: 1, alpha: 0.85), cx: CGFloat(CX), cy: 56)
        var L = Renderer.Layout(bg: bg)
        // üstte altı değer: hangisi 0–59 arası saniye gibi sayıyor
        let types = [14, 15, 16, 4, 20, 21]
        let cw = (W - 40 - 20) / 3, ch = 70
        for (k, t) in types.enumerated() {
            let r = CGRect(x: 20 + (k % 3) * (cw + 10), y: 76 + (k / 3) * (ch + 8), width: cw, height: ch)
            card(c, r, UIColor(white: 0, alpha: 0.35), 14)
            text(bg, "N\(t)", 2, 16, col(255, 210, 90), cx: r.midX, cy: r.minY + 16)
            _ = numberItem(&L, 28, .white, Int(r.midX), Int(r.minY) + 30, t, 37, Align.center)
        }
        // bulut şeridi saniyeye (N14) bağlı bir SAYI öğesi: her basamak bir bulut karesi. Sağa dayalı ve basamak eni
        // şerit eni kadar olduğu için birler basamağı şeridin yerine, onlar basamağı ekranın soluna, görünmeyen yere düşer.
        let period: CGFloat = 330, frames = 10, sw = 330
        for (k, sh) in [(0, 60), (1, 80)].enumerated() {
            let y = 262 + k * 100
            text(bg, k == 0 ? "1" : "2", 2, 18, col(255, 210, 90), cx: 34, cy: CGFloat(y + sh.1 / 2))
            let imgs = (0..<frames).map { cloudStrip(w: sw, h: sh.1, period: period, shift: CGFloat($0) * period / CGFloat(frames)) }
            L.items.append(Renderer.Item(6, imgs, 62 + sw, y, type: 14, align: Align.right, dw: sw, dh: sh.1, sample: 7))
        }
        return L
    }
}
