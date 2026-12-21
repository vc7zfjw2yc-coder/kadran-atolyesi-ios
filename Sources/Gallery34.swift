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
    static func movingClouds(_ L: inout Renderer.Layout, y: Int, h: Int, alpha: CGFloat) {
        let frames = 10, period = CGFloat(W)
        let imgs = (0..<frames).map { cloudStrip(w: W, h: h, period: period, shift: CGFloat($0) * period / CGFloat(frames), alpha: alpha) }
        let it = Renderer.Item(6, imgs, W, y, type: 14, align: Align.right, dw: W, dh: h, sample: 3)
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
