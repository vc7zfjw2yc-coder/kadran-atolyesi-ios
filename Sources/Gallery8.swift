import UIKit

/// Fotoğraflı hava: arka plan kullanıcının galeriden seçtiği fotoğraf; üstte adım, nabız, hava, pil; büyük sarı saat. Yönetici: Ali Kıyak
extension Gallery {
    /// Renderer.layout çağrısında verilen fotoğraf (galeri temaları için)
    static var photo: UIImage?

    static let extra7: [(String, String, Build)] = [
        ("Fotoğraflı hava", "Canlı hava", { photoWx($0) }),
        ("Gece kırmızı", "Dijital", { nightRed($0) }),
        ("Boş tuval", "Dijital", { canvasFace($0) }),
    ]

    /// Gece: göz yormayan koyu kırmızı, saf siyah zemin (pil dostu)
    static func nightRed(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        var L = Renderer.Layout(bg: bg)
        let red = col(150, 22, 22), dim = col(95, 16, 16)
        let ck = clk(s.font, 150, W - 50, red, dim)
        putClock(&L, ck, CY - ck.dh / 2 - 20)
        if s.date { date(&L, s, CY + ck.dh / 2, dim, size: 22) }
        return L
    }

    /// Boş tuval: düz zemin; öğeleri aç-kapa, sürükle, boyutlandır
    static func blankCanvas(_ s: Design) -> Renderer.Layout {
        let c = Renderer.colors[min(s.color, Renderer.colors.count - 1)]
        let a = [Double(c[0]), Double(c[1]), Double(c[2])]
        let bg = rows([a[0] * 0.22, a[1] * 0.22, a[2] * 0.26], [6, 6, 8])
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, 120, W - 60, .white, col(225, 228, 238))
        putClock(&L, ck, CY - ck.dh / 2 - 30)
        if s.date { date(&L, s, CY + ck.dh / 2 - 10, Renderer.ui(s), size: 22) }
        battery(&L, s, CX - 46, H - 50)
        return L
    }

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
        for y in 0..<240 { c.setFillColor(UIColor(white: 0, alpha: 0.55 * (1 - CGFloat(y) / 240)).cgColor); c.fillBox(CGRect(x: 0, y: y, width: W, height: 1)) }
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

    static func hasWeather(_ L: Renderer.Layout) -> Bool {
        L.items.contains { $0.type == Weather.typeIcon || ($0.kind == 6 && $0.type == Weather.typeTemp) }
    }

    /// Canlı hava: simge + sıcaklık (°C arka plana çizili; 2 parça). right: sıcaklık rakamlarının sağ kenarı
    @discardableResult
    static func weatherChip(_ L: inout Renderer.Layout, right: Int, y: Int, size: CGFloat, color: UIColor = .white) -> Int {
        let nd = Renderer.digitSet(Renderer.font(2, size), color, color)
        let iz = Int(size * 1.35)
        let minus = Bitmap(nd.w, nd.h)
        minus.ctx.setFillColor(color.cgColor)
        minus.ctx.fillBox(CGRect(x: CGFloat(nd.w) * 0.18, y: CGFloat(nd.h) * 0.46, width: CGFloat(nd.w) * 0.64, height: CGFloat(nd.h) * 0.09))
        let t = Renderer.Item(6, nd.imgs, right, y, type: Weather.typeTemp, align: Align.right, dw: nd.w, dh: nd.h, sample: 24)
        t.minus = minus
        L.items.append(t)
        let deg = Renderer.textImage(Renderer.font(2, size * 0.7), "°C", color)
        L.items.append(Renderer.Item(4, [deg], right + 2, y))
        // sıcaklık sağa yaslı: simge önde olursa tek haneli sıcaklıkta arada boşluk kalır; "arkada" seçilirse °C'nin hemen yanına
        if Renderer.wxIconAfter {
            liveIcon(&L, iz, right + 2 + deg.w + 6, y + nd.h / 2 - iz / 2)
        } else {
            liveIcon(&L, iz, right - 2 * nd.w - iz - 4, y + nd.h / 2 - iz / 2)
        }
        return iz + 4 + 2 * nd.w + deg.w + 2
    }
}
