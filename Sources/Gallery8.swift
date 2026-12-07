import UIKit

/// Fotoğraflı hava: arka plan kullanıcının galeriden seçtiği fotoğraf; üstte adım, nabız, hava, pil; büyük sarı saat. Design: Ali Kıyak
extension Gallery {
    /// Renderer.layout çağrısında verilen fotoğraf (galeri temaları için)
    static var photo: UIImage?

    static let extra7: [(String, String, Build)] = [
        ("Fotoğraflı hava", "Canlı hava", { photoWx($0) }),
    ]

    static func photoBg() -> Bitmap {
        let b = Bitmap(W, H), c = b.ctx
        if let ph = photo, let cg = ph.cgImage {
            let pw = CGFloat(cg.width), phh = CGFloat(cg.height)
            let sc = max(CGFloat(W) / pw, CGFloat(H) / phh)
            b.draw(cg, CGRect(x: (CGFloat(W) - pw * sc) / 2, y: (CGFloat(H) - phh * sc) / 2, width: pw * sc, height: phh * sc))
        } else {
            let g = layered([240, 150, 70], [255, 210, 140], skyH: 260, layers: [
                (250, 16, 80, [190, 110, 50], 41), (300, 12, 60, [140, 80, 34], 42), (360, 10, 50, [90, 54, 24], 43)], sun: (205, 250, 40, [255, 236, 180]))
            b.draw(g, 0, 0)
            text(b, "Fotoğraf seçmek için aşağıdaki", 2, 15, .white, cx: CGFloat(CX), cy: 410)
            text(b, "\"Fotoğraf seç\" düğmesine bas", 2, 15, .white, cx: CGFloat(CX), cy: 432)
        }
        // üst kısım okunabilsin: koyu geçiş
        for y in 0..<240 { c.setFillColor(UIColor(white: 0, alpha: 0.55 * (1 - CGFloat(y) / 240)).cgColor); c.fill(CGRect(x: 0, y: y, width: W, height: 1)) }
        return b
    }

    static func photoWx(_ s: Design) -> Renderer.Layout {
        let bg = photoBg()
        let orange = col(255, 150, 40), yellow = col(255, 206, 40)
        let nd = Renderer.digitSet(Renderer.font(2, 20), .white, .white)
        let y = 34
        // simgeler arka plana çizili (parça sayısı az kalsın)
        bg.draw(Renderer.icon(0, 20, orange), 40, y)
        bg.draw(Renderer.icon(1, 20, orange), 128, y)
        let pct = Renderer.textImage(Renderer.font(2, 15), "%", .white)
        let bRight = W - 40 - pct.w
        bg.draw(Renderer.icon(2, 20, orange), bRight - 3 * nd.w - 26, y)
        var L = Renderer.Layout(bg: bg)
        L.items.append(Renderer.Item(6, nd.imgs, 64, y - 1, type: DataType.steps, align: Align.left, dw: nd.w, dh: nd.h, sample: 8432))
        L.items.append(Renderer.Item(6, nd.imgs, 152, y - 1, type: DataType.heart, align: Align.left, dw: nd.w, dh: nd.h, sample: 72))
        liveIcon(&L, 30, 196, y - 6)
        liveTemp(&L, nd, right: 258, y: y - 1, unitFont: Renderer.font(2, 13), color: .white, unitDY: 1)
        Templates.pctNumber(&L, nd, pct, bRight, y - 1, DataType.battery, 85)
        let ck = clk(s.font, 112, W - 70, yellow, col(255, 170, 20), glow: UIColor(white: 0, alpha: 0.5))
        putClock(&L, ck, 74)
        if s.date { Templates.date(&L, s, 2, CX, 74 + ck.dh + 8, 24, center: true, dayColor: .white) }
        return L
    }
}
