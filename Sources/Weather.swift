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
        // hilal: ana dairenin içine kırpılır, yoksa kesen daire dışarı taşıp garip bir leke bırakıyordu
        let disk = CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r)
        c.addEllipse(in: disk); c.clip()
        let p = CGMutablePath()
        p.addEllipse(in: disk)
        let k = r * 0.82
        p.addEllipse(in: CGRect(x: cx + r * 0.5 - k, y: cy - r * 0.35 - k, width: 2 * k, height: 2 * k))
        c.addPath(p)
        c.setFillColor(moonC.cgColor)
        c.fillPath(using: .evenOdd)
        c.restoreGState()
    }

    /// Dört köşeli parıltı yıldızı (kenarları içe kavisli)
    static func sparkle(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ col: UIColor) {
        let p = CGMutablePath(), ctr = CGPoint(x: x, y: y)
        let tips = [CGPoint(x: x, y: y - r), CGPoint(x: x + r, y: y), CGPoint(x: x, y: y + r), CGPoint(x: x - r, y: y)]
        p.move(to: tips[0])
        for i in 1...4 {
            let t = tips[i % 4]
            // kontrol noktası merkeze yakın: ince, sivri kollar
            let a = tips[i - 1]
            let m = CGPoint(x: ctr.x + ((a.x + t.x) / 2 - ctr.x) * 0.25, y: ctr.y + ((a.y + t.y) / 2 - ctr.y) * 0.25)
            p.addQuadCurve(to: t, control: m)
        }
        p.closeSubpath()
        c.addPath(p); c.setFillColor(col.cgColor); c.fillPath()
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
        case 1:
            // açık gece: hilal ve yanında iki küçük yıldız (iPhone hava simgesi gibi)
            moon(c, cx - s * 0.08, cy + s * 0.06, s * 0.34)
            sparkle(c, cx + s * 0.2, cy - s * 0.24, s * 0.11, moonC)
            sparkle(c, cx + s * 0.34, cy - s * 0.04, s * 0.07, moonC)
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
        case 18: sun(c, cx, cy, s * 0.27)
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
        return Renderer.styleWeatherIcon(b)
    }

    static func layout(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        var L = Renderer.Layout(bg: Renderer.background(s, photo: photo))
        let sf = Templates.smallFont(s)
        L.items.append(Renderer.Item(5, (0..<24).map { icon($0, 104) }, 30, 30, type: typeIcon, sample: 11))
        let td = Renderer.digitSet(Renderer.font(s.font, 64), .white, .white)
        let units = Renderer.wordSet(Renderer.font(sf, 30), ["°C", "°F"], Renderer.ui(s))
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(minus.w) * 0.15, y: CGFloat(td.h) * 0.46, width: CGFloat(minus.w) * 0.7, height: CGFloat(td.h) * 0.1))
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

    /// Kart renkleri, "Renk" seçimine göre (Mor: alacakaranlık, Mavi: gündüz, Turuncu: gün batımı, Buz: gece …)
    static let colorPal: [[[CGFloat]]] = [
        [[58, 30, 140], [118, 80, 225], [185, 150, 255]], [[26, 84, 204], [69, 148, 242], [140, 204, 255]],
        [[120, 40, 90], [230, 90, 60], [255, 175, 90]], [[10, 90, 80], [30, 160, 130], [120, 220, 190]],
        [[110, 30, 90], [220, 70, 150], [255, 150, 200]], [[12, 22, 60], [30, 55, 120], [70, 100, 170]],
        [[110, 15, 25], [200, 40, 50], [250, 110, 100]], [[120, 80, 20], [210, 150, 50], [250, 210, 120]]]

    static func pal(_ s: Design) -> [[CGFloat]] { colorPal[min(max(s.color, 0), colorPal.count - 1)] }

    /// Kartı arka plana çizer (degrade satır satır düz renk: iOS degradesinin piksel gürültüsü dosyayı şişiriyordu)
    static func paintCard(_ c: CGContext, _ r: CGRect, _ p: [[CGFloat]], night: Bool) {
        c.saveGState()
        c.addPath(UIBezierPath(roundedRect: r, cornerRadius: 30).cgPath)
        c.clip()
        let h = Int(r.height)
        for y in 0..<h {
            let t = CGFloat(y) / CGFloat(max(1, h - 1))
            let (a, b, k) = t < 0.6 ? (p[0], p[1], t / 0.6) : (p[1], p[2], (t - 0.6) / 0.4)
            c.setFillColor(red: (a[0] + (b[0] - a[0]) * k) / 255, green: (a[1] + (b[1] - a[1]) * k) / 255, blue: (a[2] + (b[2] - a[2]) * k) / 255, alpha: 1)
            c.fill(CGRect(x: r.minX, y: r.minY + CGFloat(y), width: r.width, height: 1))
        }
        if night {
            for (x, y) in [(300, 40), (340, 90), (250, 70), (200, 30), (360, 150)] as [(CGFloat, CGFloat)] { circle(c, r.minX + x, r.minY + y, 2, UIColor(white: 1, alpha: 0.7)) }
        } else {
            let soft = UIColor(white: 1, alpha: 0.12)
            cloud(c, r.maxX - 70, r.maxY - 22, 170, soft)
            cloud(c, r.minX + 120, r.maxY + 6, 220, soft)
        }
        c.restoreGState()
    }

    /// Üstten aşağı siyaha karışan gökyüzü (Süper Hava)
    static func paintFade(_ c: CGContext, _ w: Int, _ h: Int, _ p: [[CGFloat]], night: Bool) {
        for y in 0..<h {
            let t = CGFloat(y) / CGFloat(max(1, h - 1))
            let k = min(1, t / 0.7)
            let a = p[0], m = p[1]
            let alpha = t < 0.55 ? 1 : max(0, 1 - (t - 0.55) / 0.45)
            c.setFillColor(red: (a[0] + (m[0] - a[0]) * k) / 255, green: (a[1] + (m[1] - a[1]) * k) / 255, blue: (a[2] + (m[2] - a[2]) * k) / 255, alpha: alpha)
            c.fill(CGRect(x: 0, y: CGFloat(y), width: CGFloat(w), height: 1))
        }
        if night {
            for (x, y) in [(60, 50), (110, 120), (330, 40), (370, 110), (300, 150), (40, 170)] as [(CGFloat, CGFloat)] { circle(c, x, y, 2, UIColor(white: 1, alpha: 0.7)) }
        }
    }

    /// Veri türü testi: aday türlerin değerlerini etiketleriyle gösterir (en düşük/en yüksek sıcaklık vb. bulmak için)
    static let probeTypes = [14, 15, 16, 20, 22, 23, 240, 241, 242, 243, 244, 245, 246, 247, 249, 250]
    static func probe(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        Templates.label(bg, "VERİ TESTİ", 2, 26, .white, 20, 12)
        var L = Renderer.Layout(bg: bg)
        let nd = Renderer.digitSet(Renderer.font(2, 30), .white, .white)
        let minus = Bitmap(nd.w, nd.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(minus.w) * 0.15, y: CGFloat(nd.h) * 0.46, width: CGFloat(minus.w) * 0.7, height: CGFloat(nd.h) * 0.1))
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

    /// Simge sırası denemesi: solda gönderilen hava kodu (sıcaklık alanından), sağda saatin 24 resimden seçtiğinin sırası.
    /// Amaç: "Hava güncellendi" saatini kadranı yeniden yüklemeden, hava koduyla değiştirebilmek.
    static func codeFace(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        var L = Renderer.Layout(bg: bg)
        let orange = UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1), green = UIColor(red: 0.45, green: 1, blue: 0.55, alpha: 1)
        let t1 = Renderer.textImage(Renderer.font(2, 34), "KOD", orange)
        let t2 = Renderer.textImage(Renderer.font(2, 34), "RESİM", green)
        L.items.append(Renderer.Item(4, [t1], W / 4 - t1.w / 2, 110))
        L.items.append(Renderer.Item(4, [t2], W * 3 / 4 - t2.w / 2, 110))
        let nd = Renderer.digitSet(Renderer.font(2, 120), orange, orange)
        L.items.append(Renderer.Item(6, nd.imgs, W / 4, 180, type: typeTemp, align: Align.center, dw: nd.w, dh: nd.h, sample: 26))
        let ws = Renderer.wordSet(Renderer.font(2, 120), (0..<24).map { String($0) }, green)
        L.items.append(Renderer.Item(5, ws.imgs, W * 3 / 4 - ws.w / 2, 180, type: typeIcon, sample: 2))
        return L
    }

    /// Bağlantı simgesi için veri türü arama: her hücre bir türün değerini gösterir; telefon bağlıyken ve değilken karşılaştırılır
    static let linkTypes: [Int] = [3, 5, 6, 7, 8, 10, 11, 18, 19, 21] + Array(24...50) + [53] + Array(55...72) + [74, 75, 76, 77]
    /// İkinci tur: resim listesi (gösterge) türleri; liste değeri kaçsa o rakam görünür
    static let listTypes: [Int] = Array(220...238) + Array(240...247) + Array(249...261)
    static func linkProbe(_ s: Design) -> Renderer.Layout {
        let batch = UserDefaults.standard.integer(forKey: "linkBatch2")
        let types = Array(listTypes.dropFirst(batch * 20).prefix(20))
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        Templates.label(bg, "LİSTE \(batch + 1)/2", 2, 30, .white, 20, 12)
        var L = Renderer.Layout(bg: bg)
        let nd = Renderer.digitSet(Renderer.font(2, 30), .white, .white)
        for (i, t) in types.enumerated() {
            let col = i / 5, row = i % 5
            let x0 = 14 + col * 100, y = 70 + row * 84
            Templates.label(bg, "\(t)", 2, 24, UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 1), CGFloat(x0), CGFloat(y + 4))
            L.items.append(Renderer.Item(5, nd.imgs, x0 + 8, y + 34, type: t, sample: 0))
        }
        return L
    }

    /// "Gökyüzü" kadranı: üstte gökyüzü kartı (canlı simge, sıcaklık, durum yazısı, tarih), altta büyük saat ve bilgiler
    static func sky(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        let bg = Renderer.background(s, photo: photo)
        let card = CGRect(x: 14, y: 14, width: CGFloat(W - 28), height: 210)
        // kart: o anki gerçek hava (gerçekçi bulutlar, yağmur, kar, gece …); kadran gönderildiği anki hali çizilir
        let dd = UserDefaults.standard
        let cb = Bitmap(Int(card.width), Int(card.height))
        scene(cb.ctx, dd.object(forKey: "cCode") as? Int ?? 2, dd.object(forKey: "cDay") as? Bool ?? true)
        // yazılar okunsun diye kartın üst kısmına hafif gölge
        for y in 0..<cb.h {
            let a = max(0, 0.28 * (1 - CGFloat(y) / CGFloat(cb.h)))
            cb.ctx.setFillColor(UIColor(white: 0, alpha: a).cgColor); cb.ctx.fill(CGRect(x: 0, y: CGFloat(y), width: CGFloat(cb.w), height: 1))
        }
        bg.ctx.saveGState()
        bg.ctx.addPath(UIBezierPath(roundedRect: card, cornerRadius: 30).cgPath)
        bg.ctx.clip()
        bg.draw(cb, card.minX, card.minY)
        bg.ctx.restoreGState()
        var L = Renderer.Layout(bg: bg)
        let sf = Templates.smallFont(s)
        // canlı hava simgesi
        L.items.append(Renderer.Item(5, (0..<24).map { icon($0, 124) }, 30, 34, type: typeIcon, sample: 11))
        // sıcaklık + birim
        let td = Renderer.digitSet(Renderer.font(s.font, 78), .white, .white)
        let units = Renderer.wordSet(Renderer.font(sf, 32), ["°C", "°F"], .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(minus.w) * 0.15, y: CGFloat(td.h) * 0.46, width: CGFloat(minus.w) * 0.7, height: CGFloat(td.h) * 0.1))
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

    /// "Süper Hava": tam ekran canlı gökyüzü, ortada büyük hava resmi, durum satırı, büyük saat + saniye, altta bilgiler
    static func superWx(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        paintFade(bg.ctx, W, 290, pal(s), night: s.color == 5)
        var L = Renderer.Layout(bg: bg)
        let sf = Templates.smallFont(s)
        let acc = Renderer.ui(s)
        // üstte pil
        let sd = Renderer.digitSet(Renderer.font(sf, 27), .white, .white)
        let pct = Renderer.textImage(Renderer.font(sf, 22), "%", .white)
        if s.battery {
            L.items.append(Renderer.Item(4, [Renderer.icon(2, 26, .white)], W / 2 - 56, 12))
            Templates.pctNumber(&L, sd, pct, W / 2 + 24, 12, DataType.battery, 85)
        }
        // büyük hava resmi
        L.items.append(Renderer.Item(5, (0..<24).map { icon($0, 140) }, (W - 140) / 2, 40, type: typeIcon, sample: 11))
        // durum satırı: sıcaklık | durum | nabız
        let rowY = 192
        let td = Renderer.digitSet(Renderer.font(sf, 30), .white, .white)
        let units = Renderer.wordSet(Renderer.font(sf, 22), ["°C", "°F"], .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(minus.w) * 0.15, y: CGFloat(td.h) * 0.46, width: CGFloat(minus.w) * 0.7, height: CGFloat(td.h) * 0.1))
        let tRight = 96
        let temp = Renderer.Item(6, td.imgs, tRight, rowY, type: typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 24)
        temp.minus = minus
        L.items.append(temp)
        L.items.append(Renderer.Item(5, units.imgs, tRight + 2, rowY + 2, type: typeUnit, sample: 0))
        let words = Renderer.wordSet(Renderer.font(sf, 24), names, .white)
        L.items.append(Renderer.Item(5, words.imgs, W / 2 - words.w / 2, rowY + (td.h - words.h) / 2, type: typeIcon, sample: 11))
        if s.heart {
            L.items.append(Renderer.Item(4, [Renderer.icon(1, 22, UIColor(red: 1, green: 0.35, blue: 0.4, alpha: 1))], W - 96, rowY + (td.h - 22) / 2))
            L.items.append(Renderer.Item(6, td.imgs, W - 30, rowY, type: DataType.heart, align: Align.right, dw: td.w, dh: td.h, sample: 72))
        }
        // tarih
        if s.date { Templates.date(&L, s, sf, W / 2, rowY + td.h + 14, 24, center: true) }
        // büyük saat
        let ck = Templates.clock(s, s.font, min(130, s.size), W - 40, 4, true)
        let cy = 288
        Templates.hhmm(&L, ck, (W - (4 * ck.dw + ck.cw)) / 2, cy)
        // altta adım, kalori, nabız yerine pil zaten üstte
        let nd = Renderer.digitSet(Renderer.font(sf, 26), .white, .white)
        let by = min(H - 50, cy + ck.dh + 30)
        let cols: [(Int, Int, Int)] = s.steps ? [(0, DataType.steps, 6240), (3, DataType.kcal, 245)] : []
        let colW = (W - 60) / max(1, cols.count)
        for (i, c) in cols.enumerated() {
            let cx = 30 + colW * i + colW / 2
            L.items.append(Renderer.Item(4, [Renderer.icon(c.0, 24, acc)], cx - 52, by + (nd.h - 24) / 2))
            L.items.append(Renderer.Item(6, nd.imgs, cx - 22, by, type: c.1, align: Align.left, dw: nd.w, dh: nd.h, sample: c.2))
        }
        return L
    }

    /// Open-Meteo (WMO) kodunu bizim 24 simgemizden birine çevirir (kadrana sabit çizilen saatlik tahmin için)
    static func iconFor(_ w: Int, _ day: Bool) -> Int {
        switch w {
        case 0: return day ? 18 : 1
        case 1, 2: return day ? 11 : 12
        case 3: return 2
        case 45, 48: return 4
        case 51...57: return 3
        case 65, 82: return 9
        case 61...67: return 14
        case 80, 81: return 16
        case 71...77, 85, 86: return 15
        default: return 19
        }
    }

    /// "Hava kadranı": kadran çevresinde önümüzdeki 12 saatin tahmini, ortada canlı sıcaklık ve durum, üstte saat
    static func dial(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let c = bg.ctx
        // arka plan: kadran gönderildiği andaki gerçek hava (açık, bulutlu, yağmurlu, karlı, gece …)
        let dd = UserDefaults.standard
        scene(c, dd.object(forKey: "cCode") as? Int ?? 2, dd.object(forKey: "cDay") as? Bool ?? true)
        let cx: CGFloat = 205, cy: CGFloat = 268
        // saat rakamları ve saatlik tahmin
        let d = UserDefaults.standard
        let codes = d.array(forKey: "hCodes") as? [Int] ?? []
        let days = d.array(forKey: "hDay") as? [Int] ?? []
        let start = d.integer(forKey: "hStart")
        let sf = Templates.smallFont(s)
        let nf = Renderer.font(sf, 19)
        for h in 0..<12 {
            let a = CGFloat(h) * .pi / 6 - .pi / 2
            let n = h == 0 ? "12" : "\(h)"
            let tx = cx + cos(a) * 182, ty = cy + sin(a) * 182
            let gb = Renderer.glyphBounds(nf, n)
            Renderer.drawText(bg, n, nf, tx - Renderer.advance(nf, n) / 2, ty + gb.height / 2, UIColor(white: 1, alpha: 0.85))
        }
        for k in 0..<min(12, codes.count) {
            let hour = (start + k) % 12
            let a = CGFloat(hour) * .pi / 6 - .pi / 2
            let ix = cx + cos(a) * 145, iy = cy + sin(a) * 145
            if k == 0 { circle(c, ix, iy, 21, UIColor(white: 1, alpha: 0.22)) }
            let dayFlag = k < days.count ? days[k] == 1 : true
            bg.draw(icon(iconFor(codes[k], dayFlag), 34), ix - 17, iy - 17)
        }
        // bugünün en düşük / en yüksek değeri (kadran gönderildiği andaki tahmin)
        if d.object(forKey: "dLo") != nil {
            let t = "D:\(d.integer(forKey: "dLo"))°  Y:\(d.integer(forKey: "dHi"))°"
            let f = Renderer.font(sf, 22)
            Renderer.drawText(bg, t, f, cx - Renderer.advance(f, t) / 2, cy + 52, UIColor(white: 1, alpha: 0.9))
        }

        var L = Renderer.Layout(bg: bg)
        // üstte saat
        let ck = Templates.clock(s, s.font, 46, W - 80, 4, true)
        Templates.hhmm(&L, ck, (W - (4 * ck.dw + ck.cw)) / 2, 18)
        // ortada canlı simge, sıcaklık, durum
        L.items.append(Renderer.Item(5, (0..<24).map { icon($0, 56) }, Int(cx) - 28, Int(cy) - 108, type: typeIcon, sample: 11))
        let td = Renderer.digitSet(Renderer.font(s.font, 66), .white, .white)
        let units = Renderer.wordSet(Renderer.font(sf, 26), ["°", "°F"], .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(minus.w) * 0.15, y: CGFloat(td.h) * 0.46, width: CGFloat(minus.w) * 0.7, height: CGFloat(td.h) * 0.1))
        let tRight = Int(cx) + td.w - 6
        let temp = Renderer.Item(6, td.imgs, tRight, Int(cy) - 46, type: typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 24)
        temp.minus = minus
        L.items.append(temp)
        L.items.append(Renderer.Item(5, units.imgs, tRight + 2, Int(cy) - 44, type: typeUnit, sample: 0))
        let words = Renderer.wordSet(Renderer.font(sf, 24), names, .white)
        L.items.append(Renderer.Item(5, words.imgs, Int(cx) - words.w / 2, Int(cy) + 82, type: typeIcon, sample: 11))
        // altta tarih
        if s.date { Templates.date(&L, s, sf, W / 2, H - 44, 24, center: true, dayColor: UIColor(white: 1, alpha: 0.85)) }
        // sağ altta pil (halkanın dışında, köşede)
        if s.battery {
            let nd = Renderer.digitSet(Renderer.font(sf, 27), .white, .white)
            let pct = Renderer.textImage(Renderer.font(sf, 22), "%", .white)
            L.items.append(Renderer.Item(4, [Renderer.icon(2, 26, .white)], W - 116, H - 78))
            Templates.pctNumber(&L, nd, pct, W - 30, H - 76, DataType.battery, 85)
        }
        return L
    }

    /// Gerçek havaya göre gökyüzü sahnesi (dosya küçük kalsın diye düz satırlar ve az sayıda şekil)
    static func scene(_ c: CGContext, _ code: Int, _ day: Bool) {
        var seed: UInt64 = 7
        func rnd() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((seed >> 33) % 10000) / 10000 }
        func grad(_ a: [CGFloat], _ b: [CGFloat], _ dim: CGFloat) {
            for y in 0..<H {
                let k = CGFloat(y) / CGFloat(H - 1)
                c.setFillColor(red: (a[0] + (b[0] - a[0]) * k) * dim / 255, green: (a[1] + (b[1] - a[1]) * k) * dim / 255, blue: (a[2] + (b[2] - a[2]) * k) * dim / 255, alpha: 1)
                c.fill(CGRect(x: 0, y: CGFloat(y), width: CGFloat(W), height: 1))
            }
        }
        func clouds(_ n: Int, _ alpha: CGFloat, _ y0: CGFloat, _ y1: CGFloat, _ shade: CGFloat = 1) {
            for _ in 0..<n { cloud(c, rnd() * CGFloat(W), y0 + rnd() * (y1 - y0), 120 + rnd() * 150, UIColor(white: shade, alpha: alpha)) }
        }
        func stars(_ n: Int) {
            for _ in 0..<n { circle(c, rnd() * CGFloat(W), rnd() * CGFloat(H) * 0.8, 0.8 + rnd() * 1.4, UIColor(white: 1, alpha: 0.4 + rnd() * 0.5)) }
        }
        // gerçekçi bulutlar (fraktal gürültü); açık havada yalnızca gökyüzü rengi
        let night = !day
        func cs(_ cover: Double, _ s0: [Double], _ s1: [Double], _ li: [Double], _ sh: [Double], soft: Double = 0.25, k: Double = 1) {
            cloudSky(c, cover: cover, sky0: s0.map { $0 * k }, sky1: s1.map { $0 * k }, light: li.map { $0 * k }, shade: sh.map { $0 * k }, soft: soft)
        }
        switch code {
        case 0:
            if day {
                grad([30, 110, 220], [150, 205, 250], 1)
                circle(c, 345, 62, 70, UIColor(red: 1, green: 0.9, blue: 0.6, alpha: 0.12)); circle(c, 345, 62, 34, UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 0.9))
            } else { grad([6, 12, 38], [30, 40, 82], 1); stars(45) }
        case 1, 2:
            if day { cs(code == 1 ? 0.3 : 0.45, [40, 110, 210], [140, 195, 245], [250, 250, 252], [170, 180, 195]) }
            else { cs(code == 1 ? 0.3 : 0.45, [8, 14, 40], [30, 40, 80], [70, 76, 96], [30, 34, 50]); stars(20) }
        case 3:
            cs(0.75, [105, 114, 128], [150, 156, 166], [222, 225, 230], [112, 118, 130], k: night ? 0.3 : 1)
        case 45, 48:
            cs(0.9, [170, 174, 180], [190, 192, 196], [215, 217, 220], [175, 178, 184], soft: 0.5, k: night ? 0.35 : 1)
        case 51...67, 80...82:
            cs(0.82, [60, 66, 78], [92, 98, 110], [140, 145, 155], [62, 66, 76], k: night ? 0.45 : 1)
            c.setStrokeColor(UIColor(red: 0.75, green: 0.85, blue: 1, alpha: 0.16).cgColor); c.setLineWidth(1.4); c.setLineCap(.round)
            for _ in 0..<((code == 65 || code == 82) ? 45 : 28) {
                let x = rnd() * CGFloat(W + 40), y = rnd() * CGFloat(H)
                c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x - 6, y: y + 20)); c.strokePath()
            }
        case 71...77, 85, 86:
            cs(0.8, [120, 132, 150], [175, 184, 198], [232, 236, 242], [130, 140, 158], k: night ? 0.4 : 1)
            for _ in 0..<35 { circle(c, rnd() * CGFloat(W), rnd() * CGFloat(H), 1.5 + rnd() * 1.5, UIColor(white: 1, alpha: 0.55)) }
        default:
            cs(0.85, [40, 34, 60], [70, 62, 90], [120, 112, 140], [38, 32, 52], k: night ? 0.6 : 1)
        }
    }

    /// Fraktal gürültüyle gerçekçi bulutlu gökyüzü; doğrudan piksellere yazılır. Renkler 3'ün katına yuvarlanır (dosya küçük kalsın)
    static func cloudSky(_ c: CGContext, cover: Double, sky0: [Double], sky1: [Double], light: [Double], shade: [Double], soft: Double) {
        guard let data = c.data else { return }
        let w = c.width, h = c.height, row = c.bytesPerRow
        var seed: UInt64 = 0x9E3779B97F4A7C15
        func rnd() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double((seed >> 11) & 0xFFFFFFFF) / 4294967296.0 }
        var n = [Double](repeating: 0, count: w * h)
        var amp = 1.0, tot = 0.0, scale = 190.0
        for o in 0..<4 {
            let g = (0..<(64 * 64)).map { _ in rnd() }
            let ang = 0.6 * Double(o) + 0.3, ca = cos(ang), sa = sin(ang)
            let ox = rnd() * 20, oy = rnd() * 20
            for y in 0..<h {
                for x in 0..<w {
                    let u = (Double(x) * ca - Double(y) * sa) / scale + ox + 1000, v = (Double(x) * sa + Double(y) * ca) / scale + oy + 1000
                    let fu = floor(u), fv = floor(v)
                    var fx = u - fu, fy = v - fv
                    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
                    let x0 = Int(fu) & 63, y0 = Int(fv) & 63, x1 = (x0 + 1) & 63, y1 = (y0 + 1) & 63
                    let a = g[y0 * 64 + x0], b = g[y0 * 64 + x1], cc = g[y1 * 64 + x0], d = g[y1 * 64 + x1]
                    n[y * w + x] += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (cc * (1 - fx) + d * fx) * fy)
                }
            }
            tot += amp; amp *= 0.5; scale /= 2
        }
        let p = data.bindMemory(to: UInt8.self, capacity: row * h)
        for y in 0..<h {
            let k = Double(y) / Double(max(1, h - 1))
            for x in 0..<w {
                let v = n[y * w + x] / tot
                var t = min(1, max(0, (v - (1 - cover)) / soft)); t = t * t * (3 - 2 * t)
                let up = y >= 8 ? n[(y - 8) * w + x] / tot : v - 0.01
                let lit = min(1, max(0, (v - up) * 5 + 0.55))
                var rgb = [0.0, 0.0, 0.0]
                for i in 0..<3 {
                    let sky = sky0[i] * (1 - k) + sky1[i] * k
                    let cl = shade[i] * (1 - lit) + light[i] * lit
                    rgb[i] = min(255, max(0, ((sky * (1 - t) + cl * t) / 3).rounded() * 3))
                }
                let o = y * row + x * 4
                p[o] = UInt8(rgb[2]); p[o + 1] = UInt8(rgb[1]); p[o + 2] = UInt8(rgb[0]); p[o + 3] = 255
            }
        }
    }

    /// "Canlı bulut": arka plan gerçek hava (bulutlar, yağmur, kar, gece …), ortada büyük saat, üstte canlı sıcaklık
    static func cloudsFace(_ s: Design, photo: UIImage?) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let c = bg.ctx
        let dd = UserDefaults.standard
        scene(c, dd.object(forKey: "cCode") as? Int ?? 3, dd.object(forKey: "cDay") as? Bool ?? true)
        var L = Renderer.Layout(bg: bg)
        let sf = Templates.smallFont(s)
        let ck = Templates.clock(s, s.font, max(110, min(190, s.size + 30)), W - 30, 4, true)
        let cy = (H - ck.dh) / 2 - 10
        // saatin arkasında yumuşak gölge: açık renkli bulutlarda da okunsun
        for y in 0..<H {
            let dist = abs(CGFloat(y) - CGFloat(cy + ck.dh / 2)) / CGFloat(ck.dh + 60)
            let a = max(0, 0.32 * (1 - dist * dist))
            if a > 0.005 { c.setFillColor(UIColor(white: 0, alpha: a).cgColor); c.fill(CGRect(x: 0, y: CGFloat(y), width: CGFloat(W), height: 1)) }
        }
        Templates.hhmm(&L, ck, (W - (4 * ck.dw + ck.cw)) / 2, cy)
        if s.date { Templates.date(&L, s, sf, W / 2, cy + ck.dh + 16, 26, center: true, dayColor: UIColor(white: 1, alpha: 0.9)) }
        // üstte canlı hava: simge + sıcaklık
        let td = Renderer.digitSet(Renderer.font(sf, 34), .white, .white)
        let units = Renderer.wordSet(Renderer.font(sf, 24), ["°C", "°F"], .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(minus.w) * 0.15, y: CGFloat(td.h) * 0.46, width: CGFloat(minus.w) * 0.7, height: CGFloat(td.h) * 0.1))
        L.items.append(Renderer.Item(5, (0..<24).map { icon($0, 52) }, W / 2 - 92, 22, type: typeIcon, sample: 11))
        let tRight = W / 2 + 2 * td.w - 10
        let temp = Renderer.Item(6, td.imgs, tRight, 22 + (52 - td.h) / 2, type: typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 24)
        temp.minus = minus
        L.items.append(temp)
        L.items.append(Renderer.Item(5, units.imgs, tRight + 2, 22 + (52 - td.h) / 2 + 2, type: typeUnit, sample: 0))
        // altta pil
        if s.battery {
            let nd = Renderer.digitSet(Renderer.font(sf, 29), .white, .white)
            let pct = Renderer.textImage(Renderer.font(sf, 24), "%", .white)
            L.items.append(Renderer.Item(4, [Renderer.icon(2, 28, .white)], W / 2 - 60, H - 52))
            Templates.pctNumber(&L, nd, pct, W / 2 + 24, H - 52, DataType.battery, 85)
        }
        return L
    }
}
