import UIKit

/// Analog kadranlar: ibreleri saatin kendisi döndürür. Design: Ali Kıyak
enum Analog {
    static let W = FaceBuilder.W, H = FaceBuilder.H, CX = FaceBuilder.W / 2, CY = FaceBuilder.H / 2

    static func dial(_ bg: Bitmap, _ s: Design, numbers: Bool, faint: Bool) {
        let c = bg.ctx
        let acc = Renderer.ui(s)
        let rx = CGFloat(W) / 2 - 14, ry = CGFloat(H) / 2 - 14
        c.saveGState()
        c.setLineCap(.round)
        for i in 0..<60 {
            let a = CGFloat(i) * 6 * .pi / 180
            let big = i % 5 == 0
            let dx = sin(a), dy = -cos(a)
            var k = min(rx / max(1e-6, abs(dx)), ry / max(1e-6, abs(dy)))
            k = min(k, hypot(rx, ry))
            let len: CGFloat = big ? 22 : 9
            var col: UIColor = big ? (i == 0 ? acc : .white) : UIColor(white: 1, alpha: 0.55)
            if faint { col = col.withAlphaComponent(big ? 0.5 : 0.28) }
            c.setStrokeColor(col.cgColor)
            c.setLineWidth(big ? 6 : 2)
            c.move(to: CGPoint(x: CGFloat(CX) + dx * k, y: CGFloat(CY) + dy * k))
            c.addLine(to: CGPoint(x: CGFloat(CX) + dx * (k - len), y: CGFloat(CY) + dy * (k - len)))
            c.strokePath()
        }
        c.restoreGState()
        if numbers {
            let f = Renderer.font(s.font, 46)
            let items: [(String, CGFloat, CGFloat)] = [("12", CGFloat(CX), 78), ("3", CGFloat(W - 62), CGFloat(CY)),
                                                       ("6", CGFloat(CX), CGFloat(H - 62)), ("9", 62, CGFloat(CY))]
            for (i, it) in items.enumerated() {
                let gb = Renderer.glyphBounds(f, it.0)
                Renderer.drawText(bg, it.0, f, it.1 - Renderer.advance(f, it.0) / 2, it.2 + gb.height / 2, i == 0 ? acc : .white)
            }
        }
    }

    static func handImage(_ w: Int, _ len: Int, _ tail: Int, _ col: UIColor, outline: Bool) -> Bitmap {
        let b = Bitmap(w, len + tail)
        let c = b.ctx
        let fw = CGFloat(w), fl = CGFloat(len)
        if outline {
            c.setFillColor(UIColor(red: 0.12, green: 0.12, blue: 0.13, alpha: 1).cgColor)
            c.addPath(UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: fw, height: fl * 0.78), cornerRadius: fw / 2).cgPath)
            c.fillPath()
            c.saveGState()
            c.addPath(UIBezierPath(roundedRect: CGRect(x: 1.5, y: 1.5, width: fw - 3, height: fl * 0.78 - 3), cornerRadius: fw / 2).cgPath)
            c.clip()
            Renderer.linear(c, [.white, UIColor(red: 0.78, green: 0.78, blue: 0.82, alpha: 1)], [0, 1], .zero, CGPoint(x: fw, y: 0))
            c.restoreGState()
            c.setFillColor(UIColor(red: 0.9, green: 0.9, blue: 0.93, alpha: 1).cgColor)
            c.fill(CGRect(x: fw / 2 - 2.5, y: fl * 0.7, width: 5, height: fl * 0.3 + CGFloat(tail)))
        } else {
            c.setFillColor(col.cgColor)
            c.addPath(UIBezierPath(roundedRect: CGRect(x: fw / 2 - 2, y: 0, width: 4, height: fl + CGFloat(tail)), cornerRadius: 2).cgPath)
            c.fillPath()
            c.fillEllipse(in: CGRect(x: 0, y: fl + CGFloat(tail) - fw, width: fw, height: fw))
        }
        return b
    }

    static func addHand(_ L: inout Renderer.Layout, _ b: Bitmap, _ px: Int, _ py: Int, _ type: Int, _ angle: Int) {
        let it = Renderer.Item(8, [b], CX, CY, type: type, sample: angle)
        it.px = px; it.py = py
        L.items.append(it)
    }

    static func hands(_ L: inout Renderer.Layout, _ s: Design, _ scale: CGFloat) {
        let cal = Calendar(identifier: .gregorian), d = Date()
        let h = cal.component(.hour, from: d) % 12, m = cal.component(.minute, from: d), sec = cal.component(.second, from: d)
        let acc = Renderer.ui(s)
        let hb = handImage(16, Int(118 * scale), 0, .white, outline: true)
        let mb = handImage(14, Int(180 * scale), 0, .white, outline: true)
        let sl = Int(190 * scale)
        let sb = handImage(12, sl, Int(34 * scale), acc, outline: false)
        addHand(&L, hb, hb.w / 2, hb.h, DataType.handHour, h * 30 + m / 2)
        addHand(&L, mb, mb.w / 2, mb.h, DataType.handMinute, m * 6)
        addHand(&L, sb, sb.w / 2, sl, DataType.handSecond, sec * 6)
        // ortadaki kapak ibrelerin üstünde kalsın diye en sona eklenir
        let cap = Bitmap(18, 18)
        cap.ctx.setFillColor(acc.cgColor); cap.ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: 18, height: 18))
        cap.ctx.setFillColor(UIColor(white: 0.08, alpha: 1).cgColor); cap.ctx.fillEllipse(in: CGRect(x: 5.5, y: 5.5, width: 7, height: 7))
        L.items.append(Renderer.Item(4, [cap], CX - 9, CY - 9))
    }

    static func dateWindow(_ L: inout Renderer.Layout, _ s: Design, _ x: Int, _ y: Int) {
        let sf = Templates.smallFont(s)
        let days = Renderer.wordSet(Renderer.font(sf, 22), Renderer.days, Renderer.ui(s))
        let dd = Renderer.digitSet(Renderer.font(sf, 25), .white, .white)
        let bw = days.w + 2 * dd.w + 22, bh = max(days.h, dd.h) + 12
        L.bg.ctx.setFillColor(UIColor(white: 1, alpha: 0.27).cgColor)
        L.bg.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: x, y: y, width: bw, height: bh), cornerRadius: 10).cgPath)
        L.bg.ctx.fillPath()
        let t = Templates.now()
        L.items.append(Renderer.Item(5, days.imgs, x + 8, y + (bh - days.h) / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, dd.imgs, x + 12 + days.w + dd.w, y + (bh - dd.h) / 2, type: DataType.day, align: Align.center, dw: dd.w, dh: dd.h, sample: t.day))
    }

    static func classic(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        var L = Renderer.Layout(bg: Renderer.background(s, photo: photo))
        dial(L.bg, s, numbers: true, faint: false)
        if s.date { dateWindow(&L, s, CX + 46, CY - 22) }
        hands(&L, s, 1)
        return L
    }

    static func sport(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        var L = Renderer.Layout(bg: Renderer.background(s, photo: photo))
        dial(L.bg, s, numbers: false, faint: false)
        let acc = Renderer.ui(s), sf = Templates.smallFont(s)
        let nd = Renderer.digitSet(Renderer.font(sf, 24), .white, .white)
        let pct = Renderer.textImage(Renderer.font(sf, 19), "%", .white)
        let size = 96
        let spots = [(CX - 104, CY), (CX, CY + 112), (CX + 104, CY)]
        let kinds = [0, 2, 1]
        let on = [s.steps, s.battery, s.heart]
        for i in 0..<3 where on[i] {
            let t = kinds[i], cx = spots[i].0, cy = spots[i].1
            let col = t == 1 ? UIColor(red: 1, green: 0.31, blue: 0.39, alpha: 1) : acc
            let gauge = t == 0 ? Templates.gaugeSteps : (t == 2 ? Templates.gaugeBattery : Templates.gaugeHeart)
            L.items.append(Renderer.Item(5, Templates.ring(size, col, UIColor(white: 1, alpha: 0.24)), cx - size / 2, cy - size / 2, type: gauge, sample: t == 0 ? 6 : (t == 2 ? 8 : 7)))
            L.items.append(Renderer.Item(4, [Renderer.icon(t, 22, col)], cx - 11, cy - 28))
            if t == 2 { Templates.pctNumber(&L, nd, pct, cx + pct.w / 2 - 1, cy, DataType.battery, 85) }
            else { L.items.append(Renderer.Item(6, nd.imgs, cx, cy, type: t == 0 ? DataType.steps : DataType.heart, align: Align.center, dw: nd.w, dh: nd.h, sample: t == 0 ? 6240 : 72)) }
        }
        if s.date { dateWindow(&L, s, CX - 62, CY - 132) }
        hands(&L, s, 1)
        return L
    }

    static func hybrid(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        var L = Renderer.Layout(bg: Renderer.background(s, photo: photo))
        dial(L.bg, s, numbers: false, faint: true)
        let c = Templates.clock(s, s.font, 70, W - 120, 4, true)
        Templates.hhmm(&L, c, (W - (4 * c.dw + c.cw)) / 2, CY + 70)
        if s.date { Templates.date(&L, s, Templates.smallFont(s), W / 2, CY - 110, 24, center: true) }
        hands(&L, s, 0.92)
        return L
    }
}
