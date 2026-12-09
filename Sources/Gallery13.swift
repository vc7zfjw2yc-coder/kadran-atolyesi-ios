import UIKit

/// Tema galerisi, on üçüncü paket. Design: Ali Kıyak
extension Gallery {
    static let extra12: [(String, String, Build)] = [
        ("Gökkuşağı çentik", "Analog", { rainbowTicks($0) }),
    ]

    /// Siyah zemin, kenarda gökkuşağı renkli çentikler, üstte küçük sarı dijital saat, sağda sarı tarih kapsülü
    static func rainbowTicks(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let yellow = col(255, 214, 10)
        c.setLineCap(.round)
        for i in 0..<60 {
            let deg = CGFloat(i) * 6
            let major = i % 5 == 0
            let p1 = rectPoint(deg, CGRect(x: 10, y: 10, width: W - 20, height: H - 20))
            let inset: CGFloat = major ? 44 : 26
            let p2 = rectPoint(deg, CGRect(x: inset, y: inset, width: CGFloat(W) - inset * 2, height: CGFloat(H) - inset * 2))
            let hue = deg / 360
            c.setStrokeColor(UIColor(hue: hue, saturation: 0.85, brightness: 1, alpha: major ? 1 : 0.55).cgColor)
            c.setLineWidth(major ? 7 : 3)
            c.move(to: p1); c.addLine(to: p2); c.strokePath()
        }
        // sağda tarih kapsülü
        let cap = CGRect(x: CX + 70, y: CY - 26, width: 104, height: 52)
        c.setFillColor(yellow.cgColor); c.addPath(UIBezierPath(roundedRect: cap, cornerRadius: 26).cgPath); c.fillPath()
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 34, 120, yellow, yellow)
        putClock(&L, ck, 120, x: CX - 100)
        dayDate(&L, Int(cap.minX) + 14, Int(cap.midY) - 13, 24, col(20, 20, 20), col(20, 20, 20))
        hands(&L, hour: baton(14, 104, 16, .white), hourLen: 104, minute: baton(10, 166, 18, .white), minuteLen: 166,
              second: needle(176, 28, col(255, 70, 60), 2.5), secondLen: 176, cap: .white)
        return L
    }
}
