import UIKit

/// Tema galerisi, yirmi dokuzuncu paket: "Yeni Apple tarzı 4" bölümü (öneri 253, 256, 258). Yönetici: Ali Kıyak
extension Gallery {
    static let catNewApple4 = "Yeni Apple tarzı 4"

    static let extra29: [(String, String, Build)] = [
        ("Lacivert altın modüler", catNewApple4, { ndNavyGold($0) }),
        ("Saat ve hava kartları", catNewApple4, { ndClockWeatherCards($0) }),
        ("Sağlık modüler", catNewApple4, { ndHealthModular($0) }),
    ]
    static let extra29Names = extra29.map { $0.0 }

    // MARK: 253 · Lacivert altın modüler

    static func ndNavyGold(_ s: Design) -> Renderer.Layout {
        let bg = solid(col(11, 20, 51))
        let gold = col(232, 199, 102)
        var L = Renderer.Layout(bg: bg)
        modular4(bg, &L, tile: col(20, 32, 74), ink: .white, dateColor: gold, clockColor: col(248, 231, 176), labels: [gold, gold, gold, gold])
        return L
    }

    // MARK: 256 · Saat ve hava kartları

    static func ndClockWeatherCards(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let c1 = CGRect(x: 26, y: 34, width: W - 52, height: 210), c2 = CGRect(x: 26, y: 263, width: W - 52, height: 207)
        card(c, c1, aTile, 45)
        let tmp = Bitmap(Int(c2.width), Int(c2.height))
        vgrad(tmp, CGRect(x: 0, y: 0, width: c2.width, height: c2.height), [10, 132, 255], [94, 92, 230])
        c.saveGState(); c.addPath(UIBezierPath(roundedRect: c2, cornerRadius: 45).cgPath); c.clip()
        bg.draw(tmp, Int(c2.minX), Int(c2.minY))
        c.restoreGState()
        var L = Renderer.Layout(bg: bg)
        upperDayLeft(&L, x: Int(c1.minX) + 30, cy: Int(c1.minY) + 34, size: 21, color: aRed)
        let ck = clk(2, 100, 320, .white, .white)
        putClock(&L, ck, Int(c1.minY) + 72, x: Int(c1.minX) + 24)
        cityLive(&L, bg, size: 19, color: .white, x: Int(c2.minX) + 30, cy: Int(c2.minY) + 28, align: Align.left, maxW: 220)
        liveTemp(&L, 76, .white, x: Int(c2.minX) + 30, y: Int(c2.minY) + 102, align: Align.left)
        liveIcon(&L, 66, Int(c2.maxX) - 30 - 66, Int(c2.minY) + 64)
        wxWords(&L, x: Int(c2.minX) + 30, cy: Int(c2.maxY) - 28, size: 18, color: .white, align: Align.left)
        updStamp(&L, x: Int(c2.maxX) - 30, cy: Int(c2.maxY) - 28, size: 17, color: .white, align: Align.right)
        return L
    }

    // MARK: 258 · Sağlık modüler

    static func ndHealthModular(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let tw = (W - 52 - 15) / 2, th = 100
        let tiles: [(String, UIColor, Int, Int)] = [("NABIZ", aRed, DataType.heart, 72), ("STRES", aYellow, typeStress, 28),
                                                    ("EN YÜKSEK", aPurple, typeHeartMax, 110), ("EN DÜŞÜK", aCyan, typeHeartMin, 55)]
        var rects: [CGRect] = []
        for k in 0..<4 {
            let r = CGRect(x: 26 + (k % 2) * (tw + 15), y: 241 + (k / 2) * (th + 15), width: tw, height: th)
            rects.append(r)
            card(c, r, aTile, 34)
            label(bg, tiles[k].0, 17, tiles[k].1, x: r.minX + 22, cy: r.minY + 26)
        }
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 38, 30, 22, aRed, aRed)
        let ck = clk(2, 96, 330, .white, .white)
        putClock(&L, ck, 68, x: 28)
        for (k, r) in rects.enumerated() {
            aNum(&L, tiles[k].2, size: 38, color: .white, x: Int(r.minX) + 22, cy: Int(r.minY) + 66, align: Align.left, sample: tiles[k].3)
        }
        return L
    }
}
