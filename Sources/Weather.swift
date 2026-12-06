import UIKit

/// Hava durumu kadranı ve kendi çizdiğimiz 24 hava simgesi. Design: Ali Kıyak
enum Weather {
    static let W = FaceBuilder.W, H = FaceBuilder.H
    // Saatin veri türleri (orijinal kadrandan): simge listesi, sıcaklık, birim (°C/°F)
    static let typeIcon = 248, typeTemp = 4, typeUnit = 73

    static let sunC = UIColor(red: 1, green: 0.77, blue: 0.24, alpha: 1), moonC = UIColor(red: 0.98, green: 0.89, blue: 0.47, alpha: 1)
    static let cloudC = UIColor(red: 0.93, green: 0.94, blue: 0.97, alpha: 1), darkC = UIColor(red: 0.67, green: 0.71, blue: 0.77, alpha: 1)
    static let rainC = UIColor(red: 0.35, green: 0.67, blue: 1, alpha: 1), snowC = UIColor(red: 0.67, green: 0.86, blue: 1, alpha: 1)
    static let boltC = UIColor(red: 1, green: 0.84, blue: 0.24, alpha: 1), windC = UIColor(red: 0.63, green: 0.9, blue: 0.82, alpha: 1)

    static func line(_ c: CGContext, _ a: CGPoint, _ b: CGPoint, _ col: UIColor, _ w: CGFloat) {
        c.setStrokeColor(col.cgColor); c.setLineWidth(w); c.setLineCap(.round)
        c.move(to: a); c.addLine(to: b); c.strokePath()
    }

    static func circle(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ col: UIColor) {
        c.setFillColor(col.cgColor); c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
    }

    static func sun(_ c: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
        for i in 0..<8 {
            let a = CGFloat.pi / 4 * CGFloat(i)
            line(c, CGPoint(x: cx + cos(a) * r * 1.3, y: cy + sin(a) * r * 1.3), CGPoint(x: cx + cos(a) * r * 1.65, y: cy + sin(a) * r * 1.65), sunC, r * 0.16)
        }
        circle(c, cx, cy, r, sunC)
    }

    static func moon(_ c: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
        c.saveGState()
        let p = CGMutablePath()
        p.addEllipse(in: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
        let k = r * 0.85
        p.addEllipse(in: CGRect(x: cx + r * 0.55 - k, y: cy - r * 0.4 - k, width: 2 * k, height: 2 * k))
        c.addPath(p)
        c.setFillColor(moonC.cgColor)
        c.fillPath(using: .evenOdd)
        c.restoreGState()
    }

    static func cloud(_ c: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ s: CGFloat, _ col: UIColor) {
        circle(c, cx - s * 0.32, cy + s * 0.05, s * 0.26, col)
        circle(c, cx + s * 0.02, cy - s * 0.12, s * 0.36, col)
        circle(c, cx + s * 0.36, cy + s * 0.06, s * 0.24, col)
        c.setFillColor(col.cgColor)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: cx - s * 0.58, y: cy + s * 0.02, width: s * 1.18, height: s * 0.28), cornerRadius: s * 0.15).cgPath)
        c.fillPath()
    }

    static func drops(_ c: CGContext, _ cx: CGFloat, _ y: CGFloat, _ s: CGFloat, _ n: Int, _ slant: Bool) {
        let gap = s * 0.22, x0 = cx - gap * CGFloat(n - 1) / 2
        for i in 0..<n {
            let x = x0 + gap * CGFloat(i)
            line(c, CGPoint(x: x, y: y), CGPoint(x: x - (slant ? s * 0.08 : 0), y: y + s * 0.16), rainC, s * 0.07)
        }
    }

    static func flake(_ c: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ col: UIColor) {
        for i in 0..<3 {
            let a = CGFloat.pi / 3 * CGFloat(i)
            line(c, CGPoint(x: cx - cos(a) * r, y: cy - sin(a) * r), CGPoint(x: cx + cos(a) * r, y: cy + sin(a) * r), col, r * 0.18)
        }
    }

    static func bolt(_ c: CGContext, _ cx: CGFloat, _ y: CGFloat, _ s: CGFloat) {
        c.setFillColor(boltC.cgColor)
        c.move(to: CGPoint(x: cx + s * 0.05, y: y))
        c.addLine(to: CGPoint(x: cx - s * 0.12, y: y + s * 0.2))
        c.addLine(to: CGPoint(x: cx + s * 0.02, y: y + s * 0.2))
        c.addLine(to: CGPoint(x: cx - s * 0.08, y: y + s * 0.4))
        c.addLine(to: CGPoint(x: cx + s * 0.16, y: y + s * 0.14))
        c.addLine(to: CGPoint(x: cx + s * 0.02, y: y + s * 0.14))
        c.closePath(); c.fillPath()
    }

    static func wind(_ c: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ s: CGFloat, _ col: UIColor) {
        c.setStrokeColor(col.cgColor); c.setLineWidth(s * 0.07); c.setLineCap(.round); c.setLineJoin(.round)
        for a in [(-0.4, -0.18, 0.25), (-0.45, 0.02, 0.4), (-0.35, 0.22, 0.15)] as [(CGFloat, CGFloat, CGFloat)] {
            c.move(to: CGPoint(x: cx + s * a.0, y: cy + s * a.1))
            c.addLine(to: CGPoint(x: cx + s * a.2, y: cy + s * a.1))
            c.addQuadCurve(to: CGPoint(x: cx + s * (a.2 + 0.14), y: cy + s * (a.1 - 0.08)), control: CGPoint(x: cx + s * (a.2 + 0.14), y: cy + s * a.1))
            c.strokePath()
        }
    }

    /// 0..23: saatin hava durumu sırası
    static func icon(_ i: Int, _ size: Int) -> Bitmap {
        let b = Bitmap(size, size)
        let c = b.ctx
        let s = CGFloat(size), cx = s / 2, cy = s / 2
        switch i {
        case 0: flake(c, cx - s * 0.12, cy - s * 0.1, s * 0.24, snowC); wind(c, cx + s * 0.05, cy + s * 0.22, s * 0.6, windC)
        case 1: moon(c, cx, cy, s * 0.3)
        case 2: cloud(c, cx + s * 0.12, cy - s * 0.14, s * 0.55, darkC); cloud(c, cx - s * 0.04, cy + s * 0.04, s * 0.7, cloudC)
        case 3: cloud(c, cx, cy - s * 0.1, s * 0.75, cloudC); drops(c, cx, cy + s * 0.22, s, 2, false)
        case 4:
            for k in 0..<4 {
                let y = s * (0.3 + CGFloat(k) * 0.13)
                line(c, CGPoint(x: s * (0.18 + CGFloat(k % 2) * 0.08), y: y), CGPoint(x: s * (0.82 - CGFloat(k % 2) * 0.06), y: y), cloudC, s * 0.06)
            }
        case 5: cloud(c, cx, cy - s * 0.1, s * 0.75, cloudC); drops(c, cx - s * 0.1, cy + s * 0.22, s, 2, false); flake(c, cx + s * 0.2, cy + s * 0.3, s * 0.07, snowC)
        case 6: cloud(c, cx, cy - s * 0.1, s * 0.75, cloudC); for k in 0..<3 { circle(c, cx + CGFloat(k - 1) * s * 0.2, cy + s * (0.27 + CGFloat(k % 2) * 0.08), s * 0.045, snowC) }
        case 7: sun(c, cx, cy, s * 0.24); circle(c, cx, cy, s * 0.14, UIColor(red: 1, green: 0.55, blue: 0.16, alpha: 1))
        case 8: wind(c, cx, cy, s * 0.95, UIColor(red: 1, green: 0.43, blue: 0.35, alpha: 1))
        case 9: cloud(c, cx, cy - s * 0.1, s * 0.75, darkC); drops(c, cx, cy + s * 0.22, s, 4, true)
        case 10:
            cloud(c, cx, cy, s * 0.8, darkC)
            let f = UIFont.systemFont(ofSize: s * 0.4, weight: .heavy)
            Renderer.drawText(b, "?", f, cx - Renderer.advance(f, "?") / 2, cy + s * 0.2, UIColor(red: 1, green: 0.59, blue: 0.24, alpha: 1))
        case 11: sun(c, cx + s * 0.14, cy - s * 0.14, s * 0.16); cloud(c, cx - s * 0.04, cy + s * 0.08, s * 0.72, cloudC)
        case 12: moon(c, cx + s * 0.16, cy - s * 0.16, s * 0.17); cloud(c, cx - s * 0.04, cy + s * 0.08, s * 0.72, cloudC)
        case 13: cloud(c, cx, cy - s * 0.12, s * 0.75, darkC); bolt(c, cx, cy + s * 0.1, s)
        case 14: cloud(c, cx, cy - s * 0.1, s * 0.75, cloudC); drops(c, cx, cy + s * 0.22, s, 3, false)
        case 15: flake(c, cx, cy, s * 0.34, snowC)
        case 16: cloud(c, cx, cy - s * 0.1, s * 0.75, cloudC); drops(c, cx, cy + s * 0.22, s, 3, true)
        case 17: cloud(c, cx, cy - s * 0.1, s * 0.75, cloudC); drops(c, cx - s * 0.12, cy + s * 0.22, s, 2, true); flake(c, cx + s * 0.2, cy + s * 0.3, s * 0.07, snowC)
        case 18: sun(c, cx, cy, s * 0.24)
        case 19: cloud(c, cx, cy - s * 0.12, s * 0.75, darkC); bolt(c, cx, cy + s * 0.1, s); drops(c, cx - s * 0.24, cy + s * 0.2, s, 1, true); drops(c, cx + s * 0.26, cy + s * 0.2, s, 1, true)
        case 20: cloud(c, cx, cy - s * 0.12, s * 0.75, darkC); bolt(c, cx - s * 0.14, cy + s * 0.1, s * 0.9); bolt(c, cx + s * 0.16, cy + s * 0.12, s * 0.9)
        case 21:
            for k in 0..<6 {
                let w = s * (0.36 - CGFloat(k) * 0.055), y = s * (0.2 + CGFloat(k) * 0.11), dx = CGFloat(k) * s * 0.02
                line(c, CGPoint(x: cx - w + dx, y: y), CGPoint(x: cx + w + dx, y: y), boltC, s * 0.06)
            }
        case 22:
            let red = UIColor(red: 1, green: 0.35, blue: 0.31, alpha: 1)
            c.setStrokeColor(red.cgColor); c.setLineWidth(s * 0.08); c.setLineCap(.round)
            for st in [200.0, 20.0] as [CGFloat] {
                c.addArc(center: CGPoint(x: cx, y: cy), radius: s * 0.26, startAngle: st * .pi / 180, endAngle: (st + 130) * .pi / 180, clockwise: false)
                c.strokePath()
            }
            circle(c, cx, cy, s * 0.08, red)
        default: wind(c, cx, cy, s * 0.95, windC)
        }
        return b
    }

    static func layout(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        var L = Renderer.Layout(bg: Renderer.background(s, photo: photo))
        let sf = Templates.smallFont(s)
        L.items.append(Renderer.Item(5, (0..<24).map { icon($0, 104) }, 30, 30, type: typeIcon, sample: 11))
        let td = Renderer.digitSet(Renderer.font(s.font, 64), .white, .white)
        let units = Renderer.wordSet(Renderer.font(sf, 30), ["°C", "°F"], Renderer.ui(s))
        let minus = Bitmap(td.w * 2 / 3, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: 3, y: CGFloat(td.h) * 0.46, width: CGFloat(minus.w - 6), height: CGFloat(td.h) * 0.1))
        let right = W - 34 - units.w
        let ty = 30 + (104 - td.h) / 2
        let temp = Renderer.Item(6, td.imgs, right, ty, type: typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 24)
        temp.minus = minus
        L.items.append(temp)
        L.items.append(Renderer.Item(5, units.imgs, right + 2, ty + 4, type: typeUnit, sample: 0))
        let c = Templates.clock(s, s.font, min(150, s.size), W - 30, 4, true)
        let cy = 160 + max(0, (150 - c.dh) / 2)
        Templates.hhmm(&L, c, (W - (4 * c.dw + c.cw)) / 2, cy)
        var y = cy + c.dh + 12
        if s.date { y += Templates.date(&L, s, sf, W / 2, y, 26, center: true) + 10 }
        var which: [Int] = []
        if s.steps { which.append(0) }
        if s.heart { which.append(1) }
        if s.battery { which.append(2) }
        if !which.isEmpty {
            let n = which.count, col = (W - 40) / n, iy = max(y + 6, H - 96)
            let nd = Renderer.digitSet(Renderer.font(sf, 28), .white, .white)
            let pct = Renderer.textImage(Renderer.font(sf, 24), "%", .white)
            for (i, t) in which.enumerated() {
                let cx = 20 + col * i + col / 2
                L.items.append(Renderer.Item(4, [Renderer.icon(t, 26, Renderer.ui(s))], cx - 13, iy))
                let ny = iy + 32
                if t == 2 { Templates.pctNumber(&L, nd, pct, cx + pct.w / 2 - 2, ny, DataType.battery, 85) }
                else { L.items.append(Renderer.Item(6, nd.imgs, cx, ny, type: t == 0 ? DataType.steps : DataType.heart, align: Align.center, dw: nd.w, dh: nd.h, sample: t == 0 ? 6240 : 72)) }
            }
        }
        return L
    }

    /// Saatin 24 hava simgesine karşılık gelen kısa durum yazıları (aynı sırayla)
    static let names = ["Tipi", "Açık", "Bulutlu", "Çisenti", "Sisli", "Karla karışık", "Dolu", "Sıcak",
                        "Fırtına", "Sağanak", "Bilinmiyor", "Parçalı bulutlu", "Parçalı bulutlu", "Gök gürültülü",
                        "Yağmurlu", "Karlı", "Sağanak", "Karla karışık", "Güneşli", "Gök gürültülü",
                        "Şiddetli fırtına", "Tozlu", "Kasırga", "Rüzgarlı"]

    /// Canlı kart renkleri: havaya göre (güneşli, parçalı, gece, bulutlu, yağmur, kar, fırtına, rüzgâr)
    static let wxPal: [[[CGFloat]]] = [
        [[20, 110, 230], [60, 160, 250], [130, 210, 255]], [[40, 100, 200], [80, 140, 225], [150, 195, 240]],
        [[8, 14, 45], [20, 35, 90], [45, 70, 140]], [[55, 70, 95], [90, 108, 135], [140, 155, 180]],
        [[30, 45, 75], [50, 75, 115], [85, 115, 155]], [[70, 95, 135], [110, 140, 180], [165, 190, 220]],
        [[30, 20, 55], [65, 45, 95], [110, 85, 140]], [[20, 90, 100], [40, 140, 145], [110, 195, 190]]]
    /// saatin 24 simgesinin hangi renk grubuna düştüğü
    static let wxGroup = [5, 2, 3, 4, 3, 5, 5, 0, 6, 4, 1, 1, 2, 6, 4, 5, 4, 5, 0, 6, 6, 3, 6, 7]

    static func cardImage(_ g: Int, _ w: Int, _ h: Int) -> Bitmap {
        let b = Bitmap(w, h)
        let c = b.ctx
        let r = CGRect(x: 0, y: 0, width: w, height: h)
        c.addPath(UIBezierPath(roundedRect: r, cornerRadius: 30).cgPath)
        c.clip()
        // degrade satır satır düz renkle çizilir: iOS'un degrade çiziminin piksel gürültüsü dosyayı şişiriyordu
        let p = wxPal[g]
        for y in 0..<h {
            let t = CGFloat(y) / CGFloat(max(1, h - 1))
            let (a, b, k) = t < 0.6 ? (p[0], p[1], t / 0.6) : (p[1], p[2], (t - 0.6) / 0.4)
            c.setFillColor(red: (a[0] + (b[0] - a[0]) * k) / 255, green: (a[1] + (b[1] - a[1]) * k) / 255, blue: (a[2] + (b[2] - a[2]) * k) / 255, alpha: 1)
            c.fill(CGRect(x: 0, y: CGFloat(y), width: CGFloat(w), height: 1))
        }
        if g == 2 {
            for (x, y) in [(300, 40), (340, 90), (250, 70), (200, 30), (360, 150)] as [(CGFloat, CGFloat)] { circle(c, x, y, 2, UIColor(white: 1, alpha: 0.7)) }
        } else if g != 0 {
            let soft = UIColor(white: 1, alpha: 0.12)
            cloud(c, r.maxX - 70, r.maxY - 22, 170, soft)
            cloud(c, 120, r.maxY + 6, 220, soft)
        }
        return b
    }

    /// Veri türü testi: aday türlerin değerlerini etiketleriyle gösterir (en düşük/en yüksek sıcaklık vb. bulmak için)
    static let probeTypes = [14, 15, 16, 20, 22, 23, 240, 241, 242, 243, 244, 245, 246, 247, 249, 250]
    static func probe(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        Templates.label(bg, "VERİ TESTİ", 2, 26, .white, 20, 12)
        var L = Renderer.Layout(bg: bg)
        let nd = Renderer.digitSet(Renderer.font(2, 30), .white, .white)
        let minus = Bitmap(nd.w * 2 / 3, nd.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: 2, y: CGFloat(nd.h) * 0.46, width: CGFloat(minus.w - 4), height: CGFloat(nd.h) * 0.1))
        for (i, t) in probeTypes.enumerated() {
            let col = i / 8, row = i % 8
            let x0 = 20 + col * 200, y = 56 + row * 54
            Templates.label(bg, "\(t):", 2, 26, UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 1), CGFloat(x0), CGFloat(y + 4))
            let it = Renderer.Item(6, nd.imgs, x0 + 180, y, type: t, align: Align.right, dw: nd.w, dh: nd.h, sample: 0)
            it.minus = minus
            L.items.append(it)
        }
        return L
    }

    /// "Gökyüzü" kadranı: üstte gökyüzü kartı (canlı simge, sıcaklık, durum yazısı, tarih), altta büyük saat ve bilgiler
    static func sky(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        let bg = Renderer.background(s, photo: photo)
        let card = CGRect(x: 14, y: 14, width: CGFloat(W - 28), height: 210)

        var L = Renderer.Layout(bg: bg)
        let sf = Templates.smallFont(s)
        // canlı kart: rengi havaya göre değişir (simgeyle aynı veri; gece laciverti, yağmurda gri-mavi …)
        let cards = (0..<8).map { cardImage($0, Int(card.width), Int(card.height)) }
        L.items.append(Renderer.Item(5, wxGroup.map { cards[$0] }, Int(card.minX), Int(card.minY), type: typeIcon, sample: 11))
        // canlı hava simgesi
        L.items.append(Renderer.Item(5, (0..<24).map { icon($0, 124) }, 30, 34, type: typeIcon, sample: 11))
        // sıcaklık + birim
        let td = Renderer.digitSet(Renderer.font(s.font, 78), .white, .white)
        let units = Renderer.wordSet(Renderer.font(sf, 32), ["°C", "°F"], .white)
        let minus = Bitmap(td.w * 2 / 3, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: 3, y: CGFloat(td.h) * 0.46, width: CGFloat(minus.w - 6), height: CGFloat(td.h) * 0.1))
        let right = Int(card.maxX) - 26 - units.w
        let ty = 36
        let temp = Renderer.Item(6, td.imgs, right, ty, type: typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 24)
        temp.minus = minus
        L.items.append(temp)
        L.items.append(Renderer.Item(5, units.imgs, right + 2, ty + 6, type: typeUnit, sample: 0))
        // canlı durum yazısı (simgeyle aynı veri)
        let words = Renderer.wordSet(Renderer.font(sf, 27), names, .white)
        let colCx = (170 + Int(card.maxX) - 20) / 2
        L.items.append(Renderer.Item(5, words.imgs, colCx - words.w / 2, ty + td.h + 10, type: typeIcon, sample: 11))
        // kartın altında tarih
        if s.date { _ = Templates.date(&L, s, sf, W / 2, Int(card.maxY) - 44, 24, center: true, dayColor: UIColor(white: 1, alpha: 0.85)) }

        // büyük saat
        let ck = Templates.clock(s, s.font, min(140, s.size), W - 30, 4, true)
        let cy = Int(card.maxY) + 22 + max(0, (140 - ck.dh) / 2)
        Templates.hhmm(&L, ck, (W - (4 * ck.dw + ck.cw)) / 2, cy)
        // alt bilgiler
        var which: [Int] = []
        if s.steps { which.append(0) }
        if s.heart { which.append(1) }
        if s.battery { which.append(2) }
        if !which.isEmpty {
            let n = which.count, col = (W - 40) / n, iy = H - 92
            let nd = Renderer.digitSet(Renderer.font(sf, 28), .white, .white)
            let pct = Renderer.textImage(Renderer.font(sf, 24), "%", .white)
            for (i, t) in which.enumerated() {
                let cx = 20 + col * i + col / 2
                L.items.append(Renderer.Item(4, [Renderer.icon(t, 26, Renderer.ui(s))], cx - 13, iy))
                let ny = iy + 32
                if t == 2 { Templates.pctNumber(&L, nd, pct, cx + pct.w / 2 - 2, ny, DataType.battery, 85) }
                else { L.items.append(Renderer.Item(6, nd.imgs, cx, ny, type: t == 0 ? DataType.steps : DataType.heart, align: Align.center, dw: nd.w, dh: nd.h, sample: t == 0 ? 6240 : 72)) }
            }
        }
        return L
    }

    /// "Süper Hava" için üst gökyüzü: havaya göre renk, aşağıya doğru siyaha karışır
    static func skyFade(_ g: Int, _ w: Int, _ h: Int) -> Bitmap {
        let b = Bitmap(w, h)
        let c = b.ctx
        let p = wxPal[g]
        for y in 0..<h {
            let t = CGFloat(y) / CGFloat(max(1, h - 1))
            let k = min(1, t / 0.7)
            let a = p[0], m = p[1]
            let alpha = t < 0.55 ? 1 : max(0, 1 - (t - 0.55) / 0.45)
            c.setFillColor(red: (a[0] + (m[0] - a[0]) * k) / 255, green: (a[1] + (m[1] - a[1]) * k) / 255, blue: (a[2] + (m[2] - a[2]) * k) / 255, alpha: alpha)
            c.fill(CGRect(x: 0, y: CGFloat(y), width: CGFloat(w), height: 1))
        }
        if g == 2 {
            for (x, y) in [(60, 50), (110, 120), (330, 40), (370, 110), (300, 150), (40, 170)] as [(CGFloat, CGFloat)] { circle(c, x, y, 2, UIColor(white: 1, alpha: 0.7)) }
        }
        return b
    }

    /// "Süper Hava": tam ekran canlı gökyüzü, ortada büyük hava resmi, durum satırı, büyük saat + saniye, altta bilgiler
    static func superWx(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        var L = Renderer.Layout(bg: bg)
        let sf = Templates.smallFont(s)
        let acc = Renderer.ui(s)
        // canlı gökyüzü
        let skies = (0..<8).map { skyFade($0, W, 290) }
        L.items.append(Renderer.Item(5, wxGroup.map { skies[$0] }, 0, 0, type: typeIcon, sample: 11))
        // üstte pil
        let sd = Renderer.digitSet(Renderer.font(sf, 22), .white, .white)
        let pct = Renderer.textImage(Renderer.font(sf, 18), "%", .white)
        L.items.append(Renderer.Item(4, [Renderer.icon(2, 22, .white)], W / 2 - 46, 12))
        Templates.pctNumber(&L, sd, pct, W / 2 + 24, 12, DataType.battery, 85)
        // büyük hava resmi
        L.items.append(Renderer.Item(5, (0..<24).map { icon($0, 140) }, (W - 140) / 2, 40, type: typeIcon, sample: 11))
        // durum satırı: sıcaklık | durum | nabız
        let rowY = 192
        let td = Renderer.digitSet(Renderer.font(sf, 30), .white, .white)
        let units = Renderer.wordSet(Renderer.font(sf, 22), ["°C", "°F"], .white)
        let minus = Bitmap(td.w * 2 / 3, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: 2, y: CGFloat(td.h) * 0.46, width: CGFloat(minus.w - 4), height: CGFloat(td.h) * 0.1))
        let tRight = 96
        let temp = Renderer.Item(6, td.imgs, tRight, rowY, type: typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 24)
        temp.minus = minus
        L.items.append(temp)
        L.items.append(Renderer.Item(5, units.imgs, tRight + 2, rowY + 2, type: typeUnit, sample: 0))
        let words = Renderer.wordSet(Renderer.font(sf, 24), names, .white)
        L.items.append(Renderer.Item(5, words.imgs, W / 2 - words.w / 2, rowY + (td.h - words.h) / 2, type: typeIcon, sample: 11))
        L.items.append(Renderer.Item(4, [Renderer.icon(1, 22, UIColor(red: 1, green: 0.35, blue: 0.4, alpha: 1))], W - 96, rowY + (td.h - 22) / 2))
        L.items.append(Renderer.Item(6, td.imgs, W - 30, rowY, type: DataType.heart, align: Align.right, dw: td.w, dh: td.h, sample: 72))
        // tarih
        Templates.date(&L, s, sf, W / 2, rowY + td.h + 14, 24, center: true)
        // büyük saat + saniye
        let secF = Renderer.font(s.font, 44)
        let sec = Renderer.digitSet(secF, acc, acc)
        let ck = Templates.clock(s, s.font, min(120, s.size), W - 40 - 2 * sec.w - 10, 4, true)
        let total = 4 * ck.dw + ck.cw + 10 + 2 * sec.w
        let cx0 = (W - total) / 2, cy = 288
        Templates.hhmm(&L, ck, cx0, cy)
        L.items.append(Renderer.Item(6, sec.imgs, cx0 + 4 * ck.dw + ck.cw + 10, cy + ck.dh - sec.h - 4, type: 14, dw: sec.w, dh: sec.h, sample: 36, pad2: true))
        // altta adım, kalori, nabız yerine pil zaten üstte
        let nd = Renderer.digitSet(Renderer.font(sf, 26), .white, .white)
        let by = min(H - 50, cy + ck.dh + 30)
        let cols: [(Int, Int, Int)] = [(0, DataType.steps, 6240), (3, DataType.kcal, 245)]
        let colW = (W - 60) / cols.count
        for (i, c) in cols.enumerated() {
            let cx = 30 + colW * i + colW / 2
            L.items.append(Renderer.Item(4, [Renderer.icon(c.0, 24, acc)], cx - 52, by + (nd.h - 24) / 2))
            L.items.append(Renderer.Item(6, nd.imgs, cx - 22, by, type: c.1, align: Align.left, dw: nd.w, dh: nd.h, sample: c.2))
        }
        return L
    }
}
