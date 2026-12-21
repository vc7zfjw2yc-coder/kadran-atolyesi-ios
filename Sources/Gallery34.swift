import UIKit

/// Tema galerisi, otuz dördüncü paket: hareketli bulut denemesi. Saatin kendi kendine değişen değerlerinden biri
/// saniye mi diye bakılır; üç bulut şeridi üç farklı değere bağlıdır, hangisi akıyorsa o değer saniyedir. Design: Ali Kıyak
extension Gallery {
    static let extra34: [(String, String, Build)] = [
        ("Hareket denemesi", "Dijital", { motionProbe($0) }),
    ]
    static let extra34Names = extra34.map { $0.0 }

    /// Yatayda kendini tekrar eden bulut şeridinin bir karesi (period: tekrar boyu, shift: kayma)
    static func cloudStrip(w: Int, h: Int, period: CGFloat, shift: CGFloat) -> Bitmap {
        let b = Bitmap(w, h), c = b.ctx
        c.setFillColor(UIColor(white: 1, alpha: 0.92).cgColor)
        // tek bir tekrar içindeki bulutlar (düz beyaz: dosya küçük kalır)
        let puffs: [(CGFloat, CGFloat, CGFloat)] = [(20, 0.62, 16), (40, 0.45, 22), (64, 0.55, 18), (84, 0.7, 12),
                                                    (170, 0.6, 13), (186, 0.42, 18), (206, 0.56, 14)]
        var k: CGFloat = -1
        while k * period < CGFloat(w) + period {
            for p in puffs {
                let x = k * period + p.0 + shift
                let y = p.1 * CGFloat(h)
                c.fillEllipse(in: CGRect(x: x - p.2, y: y - p.2, width: 2 * p.2, height: 2 * p.2))
            }
            for (x0, x1) in [(CGFloat(8), CGFloat(100)), (CGFloat(158), CGFloat(222))] {
                c.fill(CGRect(x: k * period + x0 + shift, y: 0.62 * CGFloat(h), width: x1 - x0, height: 0.22 * CGFloat(h)))
            }
            k += 1
        }
        return b
    }

    static func motionProbe(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        vgrad(bg, CGRect(x: 0, y: 0, width: W, height: H), [30, 80, 170], [90, 150, 220])
        text(bg, "Hareket denemesi", 2, 22, .white, cx: CGFloat(CX), cy: 30)
        text(bg, "Hangi şerit saniyede bir kayıyor?", 2, 16, UIColor(white: 1, alpha: 0.85), cx: CGFloat(CX), cy: 56)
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
        // üç bulut şeridi: 8 kare, değer arttıkça bir kare kayar (60 değer, kareler tekrar eder)
        let period: CGFloat = 240, frames = 8
        for (k, t) in [14, 15, 16].enumerated() {
            let y = 250 + k * 78
            text(bg, "N\(t)", 2, 16, col(255, 210, 90), cx: 34, cy: CGFloat(y) + 30)
            let imgs = (0..<frames).map { cloudStrip(w: 330, h: 60, period: period, shift: CGFloat($0) * period / CGFloat(frames)) }
            let list = (0..<60).map { imgs[$0 % frames] }
            L.items.append(Renderer.Item(5, list, 62, y, type: t, sample: 3))
        }
        return L
    }
}
