import UIKit

/// Tema galerisi, otuz ikinci paket: "Çelik kordon" bölümü. Gümüş çelik kordona uygun iki kadran:
/// sade analog ve derece / güncelleme saati / kısa tarih / semt olan dijital. Yazı SF. Yönetici: Ali Kıyak
extension Gallery {
    static let catSteel = "Çelik kordon"

    static let extra32: [(String, String, Build)] = [
        ("Çelik sade", catSteel, { steelPlain($0) }),
        ("Çelik bilgi", catSteel, { steelInfo($0) }),
    ]
    static let extra32Names = extra32.map { $0.0 }

    // gümüş tonları: parlak üst, koyu alt (fırçalanmış çelik gibi)
    static let steelHi = col(250, 250, 252), steelLo = col(150, 153, 160), steelGray = col(142, 142, 147)

    /// Merkezden dışa koyu gri, hafif metal parıltı
    static func steelBg() -> Bitmap {
        let bg = black()
        radialBg(bg, center: CGPoint(x: CGFloat(CX), y: CGFloat(CY) - 40), radius: 300, inner: col(30, 30, 33), outer: .black)
        return bg
    }

    /// Gümüş çubuk: boyuna açık-koyu-açık geçiş (cilalı çelik)
    static func steelBar(_ c: CGContext, _ r: CGRect, radius: CGFloat) {
        c.saveGState()
        c.addPath(UIBezierPath(roundedRect: r, cornerRadius: radius).cgPath); c.clip()
        let cs = CGColorSpaceCreateDeviceRGB()
        let cols = [col(120, 122, 128), steelHi, col(185, 188, 194), col(110, 112, 118)].map { $0.cgColor }
        if let g = CGGradient(colorsSpace: cs, colors: cols as CFArray, locations: [0, 0.35, 0.65, 1]) {
            c.drawLinearGradient(g, start: CGPoint(x: r.minX, y: r.midY), end: CGPoint(x: r.maxX, y: r.midY), options: [])
        }
        c.restoreGState()
    }

    // MARK: Çelik sade: gümüş çubuk işaretler ve gümüş ibreler, başka hiçbir şey

    static func steelPlain(_ s: Design) -> Renderer.Layout {
        let bg = steelBg(), c = bg.ctx
        // dakika çizgileri
        c.setStrokeColor(col(72, 72, 76).cgColor); c.setLineWidth(2); c.setLineCap(.round)
        for i in 0..<60 where i % 5 != 0 {
            let a = CGFloat(i) * .pi / 30
            c.move(to: CGPoint(x: CGFloat(CX) + sin(a) * 182, y: CGFloat(CY) - cos(a) * 182))
            c.addLine(to: CGPoint(x: CGFloat(CX) + sin(a) * 190, y: CGFloat(CY) - cos(a) * 190))
            c.strokePath()
        }
        // saat işaretleri: gümüş çubuklar (12'de çift)
        for i in 0..<12 {
            let a = CGFloat(i) * .pi / 6
            c.saveGState()
            c.translateBy(x: CGFloat(CX), y: CGFloat(CY)); c.rotate(by: a)
            if i == 0 {
                steelBar(c, CGRect(x: -15, y: -190, width: 11, height: 40), radius: 3)
                steelBar(c, CGRect(x: 4, y: -190, width: 11, height: 40), radius: 3)
            } else {
                steelBar(c, CGRect(x: -5.5, y: -190, width: 11, height: i % 3 == 0 ? 40 : 30), radius: 3)
            }
            c.restoreGState()
        }
        var L = Renderer.Layout(bg: bg)
        aHands(&L, hour: col(236, 236, 240), minute: col(236, 236, 240), second: col(188, 190, 196), cap: col(210, 212, 218))
        return L
    }

    // MARK: Çelik bilgi: kısa tarih, büyük gümüş saat, derece, semt ve hava güncelleme saati

    static func steelInfo(_ s: Design) -> Renderer.Layout {
        let bg = steelBg(), c = bg.ctx
        // saatin altında ince çelik çizgi
        steelBar(c, CGRect(x: CGFloat(CX) - 90, y: 274, width: 180, height: 3), radius: 1.5)
        var L = Renderer.Layout(bg: bg)
        dayNumCentered(&L, Renderer.days, size: 24, color: steelGray, cy: 66, gap: 10)
        let ck = clk(1, 118, 360, steelHi, steelLo)
        putClock(&L, ck, 104)
        // hava: simge + derece, ortalı
        liveIcon(&L, 44, CX - 74, 322 - 22)
        liveTemp(&L, 42, steelHi, x: CX - 22, y: 322, align: Align.left)
        cityLive(&L, bg, size: 24, color: col(210, 212, 218), x: CX, cy: 378, align: Align.center, maxW: 330)
        updStamp(&L, x: CX, cy: 418, size: 19, color: steelGray, align: Align.center)
        return L
    }
}
