import UIKit

/// Tema galerisi, yirmi beşinci paket: öneri 103, 104, 109, 142, 151. Design: Ali Kıyak
extension Gallery {
    static let extra25: [(String, String, Build)] = [
        ("Dakika çizgileri", "Dijital", { minuteBars($0) }),
        ("Yeşil analog spor", "Analog", { greenSportAnalog($0) }),
        ("Tam rakamlı analog", "Analog", { fullNumeralAnalog($0) }),
        ("Bayrak kırmızısı", "Dijital", { flagRed($0) }),
        ("Üst üste bilgi", "Dijital", { stackedInfo($0) }),
    ]
    static let extra25Names = extra25.map { $0.0 }

    // MARK: 103 · Dakika çizgileri (üstteki 15 çizgi adım hedefine göre dolar)

    static func minuteBars(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let amber = col(245, 158, 11), off = col(63, 63, 70)
        // 11 kare: 0 … 10 kademe, 15 çizginin o kadarı turuncu
        let frames: [Bitmap] = (0...10).map { k in
            let b = Bitmap(W - 40, 30), c = b.ctx
            let lit = Int((Double(k) / 10 * 15).rounded())
            for i in 0..<15 {
                let h: CGFloat = i % 5 == 0 ? 26 : 15
                c.setFillColor((i < lit ? amber : off).cgColor)
                c.addPath(UIBezierPath(roundedRect: CGRect(x: CGFloat(i) * 24.4, y: 0, width: 6, height: h), cornerRadius: 3).cgPath)
                c.fillPath()
            }
            return b
        }
        var L = Renderer.Layout(bg: bg)
        let bars = Renderer.Item(5, frames, 23, 26, type: Templates.gaugeSteps, sample: 7)
        bars.tag = "halka"
        L.items.append(bars)
        let ck = clk(2, 86, 330, .white, .white)
        putClock(&L, ck, 180)
        // "CMT 19 · ⛅ 4°" ortalı
        let f = Renderer.font(2, 22), t = Templates.now()
        let dw = sideWords(f, Renderer.days, hGray, left: false)
        let nd = Renderer.digitSet(f, hGray, hGray)
        let total = dw.w + 8 + 2 * nd.w + 16 + 30 + 4 + 2 * nd.w + 12
        let x0 = CX - total / 2, cy = 322
        L.items.append(Renderer.Item(5, dw.imgs, x0, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, nd.imgs, x0 + dw.w + 8, cy - nd.h / 2, type: DataType.day, align: Align.left, dw: nd.w, dh: nd.h, sample: t.day))
        let ix = x0 + dw.w + 8 + 2 * nd.w + 16
        liveIcon(&L, 30, ix, cy - 15)
        liveTemp(&L, 22, hGray, x: ix + 34, y: cy, align: Align.left)
        return L
    }

    // MARK: 104 · Yeşil analog spor

    static func greenSportAnalog(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let lime = col(163, 230, 53)
        ticks(bg.ctx, 180, 30, 11, lime, col(39, 39, 42), 6, 3)
        text(bg, "ADIM", 2, 15, col(113, 113, 122), cx: CGFloat(CX), cy: CGFloat(CY) + 100)
        var L = Renderer.Layout(bg: bg)
        _ = numberItem(&L, 26, lime, CX, CY + 54, DataType.steps, 6248, Align.center)
        hands(&L, hour: roundBar(12, 86, 14, .white), hourLen: 86, minute: roundBar(8, 134, 14, lime), minuteLen: 134,
              second: needle(160, 24, lime, 2.5), secondLen: 160, cap: lime)
        return L
    }

    // MARK: 109 · Tam rakamlı analog

    static func fullNumeralAnalog(_ s: Design) -> Renderer.Layout {
        let bg = black()
        ticks(bg.ctx, 184, 0, 8, .white, col(63, 63, 70), 0, 2)
        for i in 1...12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            text(bg, "\(i)", 2, 34, col(244, 244, 245), cx: CGFloat(CX) + dx * 152, cy: CGFloat(CY) + dy * 152)
        }
        let red = col(239, 68, 68)
        var L = Renderer.Layout(bg: bg)
        hands(&L, hour: roundBar(12, 90, 14, .white), hourLen: 90, minute: roundBar(8, 130, 14, .white), minuteLen: 130,
              second: needle(162, 26, red, 2.5), secondLen: 162, cap: red)
        return L
    }

    // MARK: 142 · Bayrak kırmızısı

    static func flagRed(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H), c = bg.ctx
        let red = col(227, 10, 23)
        c.setFillColor(red.cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        // hilal ve yıldız (bayrak oranlarıyla)
        let cc = CGPoint(x: 150, y: 132), r1: CGFloat = 49
        c.setFillColor(UIColor.white.cgColor); c.fillEllipse(in: CGRect(x: cc.x - r1, y: cc.y - r1, width: 2 * r1, height: 2 * r1))
        let ic = CGPoint(x: cc.x + r1 * 0.25, y: cc.y), r2 = r1 * 0.8
        c.setFillColor(red.cgColor); c.fillEllipse(in: CGRect(x: ic.x - r2, y: ic.y - r2, width: 2 * r2, height: 2 * r2))
        let sc = CGPoint(x: ic.x + r2 + r1 * 0.33, y: cc.y), sr = r1 * 0.5
        var pts: [CGPoint] = []
        for k in 0..<10 {
            let a = CGFloat.pi + CGFloat(k) * .pi / 5     // bir ucu hilale bakar
            let rr = k % 2 == 0 ? sr : sr * 0.382
            pts.append(CGPoint(x: sc.x + cos(a) * rr, y: sc.y + sin(a) * rr))
        }
        c.setFillColor(UIColor.white.cgColor)
        c.move(to: pts[0]); for p in pts.dropFirst() { c.addLine(to: p) }; c.closePath(); c.fillPath()
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 86, 320, .white, .white)
        putClock(&L, ck, 226)
        dayNumCentered(&L, trDaysFull, size: 22, color: col(254, 226, 226), cy: 372)
        return L
    }

    // MARK: 151 · Üst üste bilgi

    static func stackedInfo(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let rows: [(String, CGFloat)] = [("Gün", 196), ("Hava", 250), ("Adım", 304), ("Nabız", 358)]
        let left: CGFloat = 49, right = CGFloat(W - 49)
        for r in rows {
            c.setFillColor(col(39, 39, 42).cgColor); c.fill(CGRect(x: left, y: r.1 - 27, width: right - left, height: 2))
            label(bg, r.0, 24, col(113, 113, 122), x: left, cy: r.1)
        }
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 76, 300, .white, .white)
        putClock(&L, ck, 40)
        let f = Renderer.font(2, 24), t = Templates.now()
        let nd = Renderer.digitSet(f, col(212, 212, 216), col(212, 212, 216))
        L.items.append(Renderer.Item(6, nd.imgs, Int(right), rows[0].1.int - nd.h / 2, type: DataType.day, align: Align.right, dw: nd.w, dh: nd.h, sample: t.day))
        let dw = sideWords(f, trDaysFull, col(212, 212, 216), left: false)
        L.items.append(Renderer.Item(5, dw.imgs, Int(right) - 2 * nd.w - 8 - dw.w, rows[0].1.int - dw.h / 2, type: DataType.weekday, sample: t.dow))
        liveTemp(&L, 24, col(212, 212, 216), x: Int(right) - 14, y: rows[1].1.int, align: Align.right)
        liveIcon(&L, 32, Int(right) - 14 - 2 * nd.w - 38, rows[1].1.int - 16)
        _ = numberItem(&L, 24, col(212, 212, 216), Int(right), rows[2].1.int - nd.h / 2, DataType.steps, 6248, Align.right)
        _ = numberItem(&L, 24, col(212, 212, 216), Int(right), rows[3].1.int - nd.h / 2, DataType.heart, 72, Align.right)
        return L
    }
}

private extension CGFloat { var int: Int { Int(self) } }
