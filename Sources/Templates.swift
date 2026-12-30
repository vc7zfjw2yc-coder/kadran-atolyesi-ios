import UIKit

/// Hazır kadran şablonları: Modüler, Dev rakam, Halka, Minimal. Yönetici: Ali Kıyak
enum Templates {
    static let W = FaceBuilder.W, H = FaceBuilder.H
    // Saatin 0-10 arası seviye gösterdiği göstergeler (orijinal kadranlardan)
    static let gaugeSteps = 239, gaugeBattery = 54, gaugeHeart = 219

    struct Clock { var hd: [Bitmap]; var md: [Bitmap]; var colon: Bitmap?; var dw: Int; var dh: Int; var cw: Int }

    static func clock(_ s: Design, _ fontIdx: Int, _ targetH: Int, _ maxW: Int, _ across: Int, _ withColon: Bool) -> Clock {
        let c = Renderer.colors[min(s.color, Renderer.colors.count - 1)]
        let acc = Renderer.ui(s)
        let light = UIColor(red: min(255, 150 + c[0] / 3) / 255, green: min(255, 150 + c[1] / 3) / 255, blue: min(255, 150 + c[2] / 3) / 255, alpha: 1)
        var f = Renderer.font(fontIdx, 100)
        var ts = 100 * CGFloat(targetH) * 0.92 / max(1, Renderer.glyphHeight(f, "0"))
        for _ in 0..<6 {
            f = Renderer.font(fontIdx, ts)
            var mw: CGFloat = 0
            for i in 0..<10 { mw = max(mw, Renderer.advance(f, String(i))) }
            let dw = ceil(mw) + 4, cw = withColon ? ceil(Renderer.advance(f, ":")) + 10 : 0
            if CGFloat(across) * dw + cw <= CGFloat(maxW) { break }
            ts *= CGFloat(maxW) / (CGFloat(across) * dw + cw)
        }
        f = Renderer.font(fontIdx, ts)
        var top: UIColor = .white, bottom: UIColor = .white
        if s.fill == 0 { bottom = light } else if s.fill == 2 { top = acc; bottom = acc }
        let hd = Renderer.digitSet(f, top, bottom)
        let md = s.fill == 3 ? Renderer.digitSet(f, acc, acc) : hd
        var colon: Bitmap? = nil
        var cw = 0
        if withColon {
            cw = Int(ceil(Renderer.advance(f, ":"))) + 10
            let b = Bitmap(cw, hd.h)
            let zh = Renderer.glyphHeight(f, "0")
            Renderer.drawText(b, ":", f, (CGFloat(cw) - Renderer.advance(f, ":")) / 2, (CGFloat(hd.h) + zh) / 2 - CGFloat(hd.h) * 0.04, .white)
            Renderer.tint(b, top, bottom)
            colon = b
        }
        return Clock(hd: hd.imgs, md: md.imgs, colon: colon, dw: hd.w, dh: hd.h, cw: cw)
    }

    static func now() -> (h: Int, m: Int, day: Int, month: Int, dow: Int) {
        let cal = Calendar(identifier: .gregorian), d = Date()
        return (cal.component(.hour, from: d), cal.component(.minute, from: d), cal.component(.day, from: d),
                cal.component(.month, from: d) - 1, (cal.component(.weekday, from: d) + 5) % 7)
    }

    static func hhmm(_ L: inout Renderer.Layout, _ c: Clock, _ x0: Int, _ y: Int) {
        let t = now()
        L.items.append(Renderer.Item(6, c.hd, x0, y, type: DataType.hour, dw: c.dw, dh: c.dh, sample: t.h, pad2: true))
        if let col = c.colon { L.items.append(Renderer.Item(4, [col], x0 + 2 * c.dw, y)) }
        L.items.append(Renderer.Item(6, c.md, x0 + 2 * c.dw + c.cw, y, type: DataType.minute, dw: c.dw, dh: c.dh, sample: t.m, pad2: true))
    }

    /// Gün adı + gün + ay; center true ise x merkezdir
    @discardableResult
    static func date(_ L: inout Renderer.Layout, _ s: Design, _ fontIdx: Int, _ x: Int, _ y: Int, _ size: CGFloat, center: Bool, dayColor: UIColor? = nil) -> Int {
        let wf = Renderer.font(fontIdx, size)
        let dayW = Renderer.wordSet(wf, Renderer.days, dayColor ?? Renderer.ui(s))
        let monW = Renderer.wordSet(wf, Renderer.months, .white)
        let dd = Renderer.digitSet(Renderer.font(fontIdx, size * 1.13), .white, .white)
        let total = dayW.w + 10 + 2 * dd.w + 10 + monW.w
        let left = center ? x - total / 2 : x
        let h = max(dayW.h, dd.h)
        let t = now()
        L.items.append(Renderer.Item(5, dayW.imgs, left, y + (h - dayW.h) / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, dd.imgs, left + dayW.w + 10 + dd.w, y + (h - dd.h) / 2, type: DataType.day, align: Align.center, dw: dd.w, dh: dd.h, sample: t.day))
        L.items.append(Renderer.Item(5, monW.imgs, left + dayW.w + 10 + 2 * dd.w + 10, y + (h - monW.h) / 2, type: DataType.month, sample: t.month))
        return h
    }

    static func smallFont(_ s: Design) -> Int { s.font == 3 ? 2 : s.font }

    static func label(_ bg: Bitmap, _ t: String, _ fontIdx: Int, _ size: CGFloat, _ col: UIColor, _ x: CGFloat, _ y: CGFloat) {
        let f = Renderer.font(fontIdx, size)
        let gb = Renderer.glyphBounds(f, t)
        Renderer.drawText(bg, t, f, x, y + gb.maxY, col)
    }

    static func pctNumber(_ L: inout Renderer.Layout, _ nd: (imgs: [Bitmap], w: Int, h: Int), _ pct: Bitmap, _ right: Int, _ y: Int, _ type: Int, _ sample: Int) {
        L.items.append(Renderer.Item(6, nd.imgs, right, y, type: type, align: Align.right, dw: nd.w, dh: nd.h, sample: sample))
        L.items.append(Renderer.Item(4, [pct], right + 2, y + nd.h - pct.h - 4))
    }

    // MARK: Modüler
    static func modular(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        var L = Renderer.Layout(bg: Renderer.background(s, photo: photo))
        let acc = Renderer.ui(s), sf = smallFont(s)
        let c = clock(s, s.font, min(130, max(80, s.size * 2 / 3)), W - 48, 4, true)
        hhmm(&L, c, 24, 34)
        var y = 34 + c.dh + 8
        if s.date { y += date(&L, s, sf, 26, y, 26, center: false) + 12 }
        var tiles: [Int] = []
        if s.steps { tiles += [0, 3] }
        if s.heart { tiles.append(1) }
        if s.battery { tiles.append(2) }
        if tiles.isEmpty { return L }
        let rows = (tiles.count + 1) / 2
        let top = max(y + 6, H - 30 - rows * 108)
        let th = min(100, (H - 30 - top) / rows - 10), tw = (W - 50) / 2
        let names = ["ADIM", "NABIZ", "PİL", "KALORİ"]
        let nd = Renderer.digitSet(Renderer.font(sf, 40), .white, .white)
        let pct = Renderer.textImage(Renderer.font(sf, 28), "%", .white)
        for (i, t) in tiles.enumerated() {
            let tx = 20 + (i % 2) * (tw + 10), ty = top + (i / 2) * (th + 10)
            let cg = L.bg.ctx
            cg.saveGState()
            cg.addPath(UIBezierPath(roundedRect: CGRect(x: tx, y: ty, width: tw, height: th), cornerRadius: 22).cgPath)
            cg.clip()
            Renderer.linear(cg, [UIColor(white: 1, alpha: 0.27), UIColor(white: 1, alpha: 0.12)], [0, 1], CGPoint(x: tx, y: ty), CGPoint(x: tx, y: ty + th))
            cg.restoreGState()
            L.items.append(Renderer.Item(4, [Renderer.icon(t, 26, acc)], tx + 12, ty + 12))
            label(L.bg, names[t], sf, 17, UIColor(white: 1, alpha: 0.8), CGFloat(tx + 46), CGFloat(ty + 16))
            let ny = ty + th - nd.h - 10
            let type = [DataType.steps, DataType.heart, DataType.battery, DataType.kcal][t]
            let sample = [6240, 72, 85, 245][t]
            if t == 2 { pctNumber(&L, nd, pct, tx + tw - 14 - pct.w - 2, ny, type, sample) }
            else { L.items.append(Renderer.Item(6, nd.imgs, tx + tw - 14, ny, type: type, align: Align.right, dw: nd.w, dh: nd.h, sample: sample)) }
        }
        return L
    }

    // MARK: Dev rakam
    static func giant(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        var L = Renderer.Layout(bg: Renderer.background(s, photo: photo))
        let dateH = s.date ? 40 : 0
        let miss = s.showMissed ? 34 : 0   // cevapsız yazısı rakamların üstüne binmesin
        let avail = H - 60 - dateH - miss
        let c = clock(s, s.font, min(220, (avail - 10) / 2), W - 40, 2, false)
        let x0 = (W - 2 * c.dw) / 2
        let y0 = 26 + (avail - (2 * c.dh + 6)) / 2
        let t = now()
        L.items.append(Renderer.Item(6, c.hd, x0, y0, type: DataType.hour, dw: c.dw, dh: c.dh, sample: t.h, pad2: true))
        L.items.append(Renderer.Item(6, c.md, x0, y0 + c.dh + 6, type: DataType.minute, dw: c.dw, dh: c.dh, sample: t.m, pad2: true))
        if miss > 0 { L.wxTimeY = y0 + 2 * c.dh + 10 }
        if s.date { date(&L, s, smallFont(s), W / 2, H - 30 - dateH + 6, 26, center: true) }
        return L
    }

    // MARK: Halka
    static func ring(_ size: Int, _ col: UIColor, _ track: UIColor) -> [Bitmap] {
        let sw = CGFloat(size) * 0.11
        let center = CGPoint(x: CGFloat(size) / 2, y: CGFloat(size) / 2)
        let r = CGFloat(size) / 2 - sw / 2 - 1
        return (0...10).map { i in
            let b = Bitmap(size, size)
            let c = b.ctx
            c.setLineWidth(sw); c.setLineCap(.round)
            let start = CGFloat.pi * 135 / 180
            c.setStrokeColor(track.cgColor)
            c.addArc(center: center, radius: r, startAngle: start, endAngle: start + CGFloat.pi * 270 / 180, clockwise: false)
            c.strokePath()
            if i > 0 {
                c.setStrokeColor(col.cgColor)
                c.addArc(center: center, radius: r, startAngle: start, endAngle: start + CGFloat.pi * CGFloat(27 * i) / 180, clockwise: false)
                c.strokePath()
            }
            return b
        }
    }

    static func rings(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        var L = Renderer.Layout(bg: Renderer.background(s, photo: photo))
        let acc = Renderer.ui(s), sf = smallFont(s)
        let c = clock(s, s.font, min(130, max(80, s.size * 2 / 3)), W - 40, 4, true)
        var y = 34
        hhmm(&L, c, (W - (4 * c.dw + c.cw)) / 2, y)
        y += c.dh + 10
        if s.date { y += date(&L, s, sf, W / 2, y, 26, center: true) + 10 }
        var which: [Int] = []
        if s.steps { which.append(0) }
        if s.battery { which.append(2) }
        if s.heart { which.append(1) }
        if which.isEmpty { return L }
        let n = which.count
        let size = min(122, min((W - 30) / n - 10, H - y - 30))
        let top = y + (H - y - 20 - size) / 2
        let nd = Renderer.digitSet(Renderer.font(sf, CGFloat(size) * 0.22), .white, .white)
        let pct = Renderer.textImage(Renderer.font(sf, CGFloat(size) * 0.18), "%", .white)
        let col = (W - 20) / n
        for (i, t) in which.enumerated() {
            let cx = 10 + col * i + col / 2, x = cx - size / 2
            let gauge = t == 0 ? gaugeSteps : (t == 2 ? gaugeBattery : gaugeHeart)
            let ringCol = t == 1 ? UIColor(red: 1, green: 0.31, blue: 0.39, alpha: 1) : acc
            L.items.append(Renderer.Item(5, ring(size, ringCol, UIColor(white: 1, alpha: 0.27)), x, top, type: gauge, sample: t == 0 ? 6 : (t == 2 ? 8 : 7)))
            let iz = size / 5
            L.items.append(Renderer.Item(4, [Renderer.icon(t, iz, ringCol)], cx - iz / 2, top + size / 2 - iz - 2))
            let ny = top + size / 2 + 2
            if t == 2 { pctNumber(&L, nd, pct, cx + pct.w / 2 - 2, ny, DataType.battery, 85) }
            else {
                L.items.append(Renderer.Item(6, nd.imgs, cx, ny, type: t == 0 ? DataType.steps : DataType.heart, align: Align.center, dw: nd.w, dh: nd.h, sample: t == 0 ? 6240 : 72))
            }
        }
        return L
    }

    // MARK: Minimal
    static func minimal(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor)
        bg.ctx.fillBox(CGRect(x: 0, y: 0, width: W, height: H))   // pil dostu: tamamen siyah
        var L = Renderer.Layout(bg: bg)
        let c = clock(s, s.font, s.size, W - 30, 4, true)
        let y = (H - c.dh) / 2 - (s.date ? 20 : 0)
        hhmm(&L, c, (W - (4 * c.dw + c.cw)) / 2, y)
        if s.date { date(&L, s, smallFont(s), W / 2, y + c.dh + 14, 24, center: true) }
        if s.battery {
            let soft = UIColor(white: 1, alpha: 0.8)
            let nd = Renderer.digitSet(Renderer.font(smallFont(s), 27), soft, soft)
            let pct = Renderer.textImage(Renderer.font(smallFont(s), 22), "%", soft)
            pctNumber(&L, nd, pct, W - 34 - pct.w, 30, DataType.battery, 85)
        }
        return L
    }

    // MARK: Gradyan rakam
    static func gradient(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let c = bg.ctx
        c.setFillColor(UIColor.black.cgColor)
        c.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        let c1 = Renderer.ui(s), c2 = Renderer.mix(s, 0.75, 1)
        let k = CGFloat(s.glow) / 100
        for i in 0..<5 {
            let base = CGFloat(H) * (0.55 + CGFloat(i) * 0.09), amp = CGFloat(26 + i * 6)
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: CGFloat(H)))
            path.addLine(to: CGPoint(x: 0, y: base))
            var x: CGFloat = 0
            while x <= CGFloat(W) {
                path.addLine(to: CGPoint(x: x, y: base + amp * sin(x / CGFloat(W) * .pi * 2 + CGFloat(i) * 0.9)))
                x += 10
            }
            path.addLine(to: CGPoint(x: CGFloat(W), y: CGFloat(H)))
            path.closeSubpath()
            let col = i % 2 == 0 ? c1 : c2
            c.saveGState()
            c.addPath(path); c.clip()
            Renderer.linear(c, [col.withAlphaComponent(0.35 * k), col.withAlphaComponent(0)], [0, 1], CGPoint(x: 0, y: base - amp), CGPoint(x: 0, y: CGFloat(H)))
            c.restoreGState()
        }
        var L = Renderer.Layout(bg: bg)
        var f = Renderer.font(s.font, 100)
        var ts = 100 * CGFloat(s.size) * 0.92 / max(1, Renderer.glyphHeight(f, "0"))
        for _ in 0..<6 {
            f = Renderer.font(s.font, ts)
            var mw: CGFloat = 0
            for i in 0..<10 { mw = max(mw, Renderer.advance(f, String(i))) }
            let dw = ceil(mw) + 4, cw = ceil(Renderer.advance(f, ":")) + 10
            if 4 * dw + cw <= CGFloat(W - 24) { break }
            ts *= CGFloat(W - 24) / (4 * dw + cw)
        }
        f = Renderer.font(s.font, ts)
        let top = Renderer.mix(s, 0.2, 1)
        let d = Renderer.digitSet(f, top, c2)
        let cw = Int(ceil(Renderer.advance(f, ":"))) + 10
        let colon = Bitmap(cw, d.h)
        let zh = Renderer.glyphHeight(f, "0")
        Renderer.drawText(colon, ":", f, (CGFloat(cw) - Renderer.advance(f, ":")) / 2, (CGFloat(d.h) + zh) / 2 - CGFloat(d.h) * 0.04, .white)
        Renderer.tint(colon, top, c2)
        let clk = Clock(hd: d.imgs, md: d.imgs, colon: colon, dw: d.w, dh: d.h, cw: cw)
        let y = s.position == 0 ? 50 : (s.position == 1 ? (H - d.h) / 2 - 40 : H - d.h - 140)
        hhmm(&L, clk, (W - (4 * d.w + cw)) / 2, y)
        if s.date { date(&L, s, smallFont(s), W / 2, y + d.h + 14, 26, center: true) }
        return L
    }
}
