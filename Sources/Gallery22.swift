import UIKit

/// Tema galerisi, yirmi ikinci paket: sağlık kadranları (öneri 43–48). Canlı: nabız, günün en yüksek / en düşük nabzı, stres.
/// Numaralar saatte "Veri bulucu" ile bulundu (N18 en yüksek nabız, N19 en düşük nabız, N26 stres). Yönetici: Ali Kıyak
extension Gallery {
    static let typeHeartMax = 18, typeHeartMin = 19, typeStress = 26

    static let extra22: [(String, String, Build)] = [
        ("Sağlık panosu", "Spor", { healthBoard($0) }),
        ("Kalp ritmi", "Spor", { heartRhythm($0) }),
        ("Dört halka", "Spor", { fourRings($0) }),
        ("Sağlık şeridi", "Spor", { healthStrip($0) }),
        ("Analog sağlık", "Analog", { analogHealth($0) }),
        ("Stres ölçer", "Spor", { stressMeter($0) }),
    ]
    static let healthNames = ["Sağlık panosu", "Kalp ritmi", "Dört halka", "Sağlık şeridi", "Analog sağlık", "Stres ölçer"]

    static let hRed = col(255, 77, 109), hBlue = col(56, 189, 248), hOrange = col(251, 191, 36), hGreen = col(126, 224, 138)
    static let hGray = col(163, 163, 173)

    /// Sola dayalı yazı (zemine çizilir)
    static func label(_ b: Bitmap, _ t: String, _ size: CGFloat, _ color: UIColor, x: CGFloat, cy: CGFloat) { leftText(b, t, 2, size, color, x: x, cy: cy) }

    /// Sağa dayalı yazı (zemine çizilir)
    static func rightLabel(_ b: Bitmap, _ t: String, _ size: CGFloat, _ color: UIColor, right: CGFloat, cy: CGFloat) {
        let f = Renderer.font(2, size)
        leftText(b, t, 2, size, color, x: right - Renderer.advance(f, t), cy: cy)
    }

    // MARK: 43 · Sağlık panosu

    static func healthBoard(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let tw = (W - 60 - 15) / 2, th = 94
        let tiles: [(String, Int, UIColor, Int)] = [("NABIZ", DataType.heart, hRed, 72), ("EN YÜKSEK", typeHeartMax, hBlue, 110),
                                                    ("STRES", typeStress, hOrange, 28), ("ADIM", DataType.steps, hGreen, 6248)]
        var rects: [CGRect] = []
        for k in 0..<4 {
            let r = CGRect(x: 30 + (k % 2) * (tw + 15), y: 116 + (k / 2) * (th + 15), width: tw, height: th)
            rects.append(r)
            card(c, r, col(23, 23, 28), 26)
            label(bg, tiles[k].0, 17, tiles[k].2, x: r.minX + 18, cy: r.minY + 24)
        }
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 34, 30, 22, hRed, hRed)
        let ck = clk(2, 52, 200, .white, .white)
        putClock(&L, ck, 22, x: W - 34 - (4 * ck.dw + ck.cw))
        for (k, r) in rects.enumerated() {
            _ = numberItem(&L, 34, .white, Int(r.minX) + 18, Int(r.minY) + 42, tiles[k].1, tiles[k].3, Align.left)
        }
        let by = 420
        liveIcon(&L, 34, CX - 96, by - 17)
        liveTemp(&L, 24, hGray, x: CX - 56, y: by, align: Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 24), hGray, hGray)
        let pctImg = Renderer.textImage(Renderer.font(2, 16), "%", hGray)
        Templates.pctNumber(&L, nd, pctImg, CX + 40 + 3 * nd.w, by - nd.h / 2, DataType.battery, 85)
        return L
    }

    // MARK: 44 · Kalp ritmi

    static func heartRhythm(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        sym(bg, "heart.fill", 84, hRed, cx: CGFloat(CX), cy: 162)
        // EKG çizgisi
        let pts: [(CGFloat, CGFloat)] = [(20, 200), (70, 200), (80, 186), (88, 214), (98, 170), (108, 216), (116, 200), (150, 200), (156, 193), (162, 200), (198, 200)]
        let k: CGFloat = CGFloat(W) / 218
        c.setStrokeColor(hRed.cgColor); c.setLineWidth(4.5); c.setLineJoin(.round); c.setLineCap(.round)
        c.move(to: CGPoint(x: pts[0].0 * k, y: pts[0].1 * k))
        for p in pts.dropFirst() { c.addLine(to: CGPoint(x: p.0 * k, y: p.1 * k)) }
        c.strokePath()
        rightLabel(bg, "bpm", 24, hGray, right: CGFloat(CX) + 120, cy: 262)
        sym(bg, "arrow.up", 18, hBlue, cx: 54, cy: 448)
        sym(bg, "arrow.down", 18, hBlue, cx: 130, cy: 448)
        label(bg, "Stres", 22, hOrange, x: CGFloat(W - 48 - 104), cy: 448)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 52, 200, .white, .white)
        putClock(&L, ck, 30)
        _ = numberItem(&L, 72, .white, CX, 216, DataType.heart, 72, Align.center)
        _ = numberItem(&L, 22, hBlue, 66, 436, typeHeartMax, 110, Align.left)
        _ = numberItem(&L, 22, hBlue, 142, 436, typeHeartMin, 55, Align.left)
        _ = numberItem(&L, 22, hOrange, W - 48, 436, typeStress, 28, Align.right)
        return L
    }

    // MARK: 45 · Dört halka

    static func fourRings(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let r = 56, lw: CGFloat = 13, size = 2 * r + Int(lw) + 2
        let spots: [(Int, Int, UIColor, String, Int?, Int, Int)] = [
            (124, 207, hRed, "NABIZ", Templates.gaugeHeart, DataType.heart, 72),
            (286, 207, hBlue, "ADIM", Templates.gaugeSteps, DataType.steps, 6248),
            (124, 376, hOrange, "STRES", nil, typeStress, 28),
            (286, 376, hGreen, "PİL", Templates.gaugeBattery, DataType.battery, 85),
        ]
        for sp in spots {
            text(bg, sp.3, 2, 15, sp.2, cx: CGFloat(sp.0), cy: CGFloat(sp.1) + 22)
            if sp.4 == nil {   // stres: halkası dolmaz, yalnız iz
                c.setStrokeColor(sp.2.withAlphaComponent(0.2).cgColor); c.setLineWidth(lw)
                c.strokeEllipse(in: CGRect(x: sp.0 - r, y: sp.1 - r, width: 2 * r, height: 2 * r))
            }
        }
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 58, 230, .white, .white)
        putClock(&L, ck, 28)
        for sp in spots {
            if let g = sp.4 {
                let it = Renderer.Item(5, fullRing(size, lw, sp.2, sp.2.withAlphaComponent(0.2)), sp.0 - size / 2, sp.1 - size / 2, type: g, sample: 6)
                it.tag = "halka"
                L.items.append(it)
            }
            if sp.5 == DataType.battery {
                let nd = Renderer.digitSet(Renderer.font(2, 28), .white, .white)
                let pctImg = Renderer.textImage(Renderer.font(2, 18), "%", .white)
                Templates.pctNumber(&L, nd, pctImg, sp.0 + (3 * nd.w + pctImg.w) / 2 - pctImg.w, sp.1 - 30, sp.5, sp.6)
            } else {
                _ = numberItem(&L, sp.5 == DataType.steps ? 24 : 28, .white, sp.0, sp.1 - 30, sp.5, sp.6, Align.center)
            }
        }
        return L
    }

    // MARK: 46 · Sağlık şeridi

    static func healthStrip(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let cols: [(UIColor, String, Int, Int)] = [(hRed, "NABIZ", DataType.heart, 72), (hBlue, "EN YÜKSEK", typeHeartMax, 110), (hOrange, "STRES", typeStress, 28)]
        let cw = (W - 52 - 24) / 3
        for (k, cc) in cols.enumerated() {
            let x = 26 + k * (cw + 12)
            c.setFillColor(cc.0.cgColor); c.fillBox(CGRect(x: x, y: 300, width: cw, height: 6))
            text(bg, cc.1, 2, 17, cc.0, cx: CGFloat(x + cw / 2), cy: 384)
        }
        var L = Renderer.Layout(bg: bg)
        let dw = Renderer.wordSet(Renderer.font(2, 20), trDaysFull.map { $0.uppercased(with: Locale(identifier: "tr")) }, hGray)
        let nd = Renderer.digitSet(Renderer.font(2, 20), hGray, hGray)
        L.items.append(Renderer.Item(5, dw.imgs, CX - dw.w / 2 - nd.w, 76, type: DataType.weekday, sample: Templates.now().dow))
        L.items.append(Renderer.Item(6, nd.imgs, CX + dw.w / 2 - nd.w + 4, 76 + (dw.h - nd.h) / 2, type: DataType.day, align: Align.left, dw: nd.w, dh: nd.h, sample: Templates.now().day))
        let ck = clk(2, 96, W - 80, .white, .white)
        putClock(&L, ck, 116)
        for (k, cc) in cols.enumerated() {
            let x = 26 + k * (cw + 12)
            _ = numberItem(&L, 34, .white, x + cw / 2, 320, cc.2, cc.3, Align.center)
        }
        return L
    }

    // MARK: 47 · Analog sağlık

    static func analogHealth(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let r: CGFloat = 132
        c.setStrokeColor(col(42, 42, 48).cgColor); c.setLineWidth(3)
        c.strokeEllipse(in: CGRect(x: CGFloat(CX) - r, y: CGFloat(CY) - r, width: 2 * r, height: 2 * r))
        c.setStrokeColor(col(221, 221, 221).cgColor); c.setLineWidth(5); c.setLineCap(.round)
        for k in 0..<4 {
            let (dx, dy) = ang(CGFloat(k) * 90)
            c.move(to: CGPoint(x: CGFloat(CX) + dx * r, y: CGFloat(CY) + dy * r))
            c.addLine(to: CGPoint(x: CGFloat(CX) + dx * (r - 17), y: CGFloat(CY) + dy * (r - 17)))
            c.strokePath()
        }
        label(bg, "NABIZ", 17, hRed, x: 46, cy: 52)
        rightLabel(bg, "EN YÜKSEK", 17, hBlue, right: CGFloat(W - 46), cy: 52)
        label(bg, "STRES", 17, hOrange, x: 46, cy: CGFloat(H - 92))
        rightLabel(bg, "PİL", 17, hGreen, right: CGFloat(W - 46), cy: CGFloat(H - 92))
        var L = Renderer.Layout(bg: bg)
        _ = numberItem(&L, 28, .white, 46, 66, DataType.heart, 72, Align.left)
        _ = numberItem(&L, 28, .white, W - 46, 66, typeHeartMax, 110, Align.right)
        _ = numberItem(&L, 28, .white, 46, H - 78, typeStress, 28, Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 28), .white, .white)
        let pctImg = Renderer.textImage(Renderer.font(2, 18), "%", .white)
        Templates.pctNumber(&L, nd, pctImg, W - 46 - pctImg.w, H - 78, DataType.battery, 85)
        hands(&L, hour: roundBar(12, 66, 14, .white), hourLen: 66, minute: roundBar(8, 100, 14, .white), minuteLen: 100,
              second: nil, secondLen: 0, cap: hRed)
        return L
    }

    // MARK: 48 · Stres ölçer

    static func stressMeter(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let cen = CGPoint(x: CGFloat(CX), y: 357), rr: CGFloat = 122
        let stops: [(CGFloat, [Double])] = [(0, [74, 222, 128]), (0.5, [251, 191, 36]), (1, [239, 68, 68])]
        func colAt(_ t: CGFloat) -> UIColor {
            let (a, b) = t < 0.5 ? (stops[0], stops[1]) : (stops[1], stops[2])
            let u = Double((t - a.0) / (b.0 - a.0))
            return col(a.1[0] + (b.1[0] - a.1[0]) * u, a.1[1] + (b.1[1] - a.1[1]) * u, a.1[2] + (b.1[2] - a.1[2]) * u)
        }
        c.setLineWidth(22); c.setLineCap(.butt)
        let n = 60
        for i in 0..<n {
            let t0 = CGFloat(i) / CGFloat(n), t1 = CGFloat(i + 1) / CGFloat(n)
            c.setStrokeColor(colAt((t0 + t1) / 2).cgColor)
            c.addArc(center: cen, radius: rr, startAngle: .pi + t0 * .pi - 0.004, endAngle: .pi + t1 * .pi + 0.004, clockwise: false)
            c.strokePath()
        }
        for (t, cc) in [(CGFloat(0), colAt(0)), (CGFloat(1), colAt(1))] {   // yuvarlak uçlar
            let a = CGFloat.pi + t * .pi
            c.setFillColor(cc.cgColor)
            c.fillDot(in: CGRect(x: cen.x + cos(a) * rr - 11, y: cen.y + sin(a) * rr - 11, width: 22, height: 22))
        }
        text(bg, "STRES", 2, 18, hGray, cx: CGFloat(CX), cy: 362)
        sym(bg, "heart.fill", 22, hRed, cx: 64, cy: 452)
        sym(bg, "arrow.up", 20, hBlue, cx: CGFloat(W - 52 - 66), cy: 452)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 70, 260, .white, .white)
        putClock(&L, ck, 40)
        _ = numberItem(&L, 64, .white, CX, 272, typeStress, 28, Align.center)
        _ = numberItem(&L, 24, hRed, 82, 440, DataType.heart, 72, Align.left)
        _ = numberItem(&L, 24, hBlue, W - 52, 440, typeHeartMax, 110, Align.right)
        return L
    }
}
