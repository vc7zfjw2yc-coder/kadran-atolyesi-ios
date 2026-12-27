import UIKit

/// Tema galerisi, on beşinci paket: hava ağırlıklı kadranlar (kendi çizimimiz). Design: Ali Kıyak
extension Gallery {
    /// Kübik Bézier noktası (derleyici uzun ifadede zorlanmasın diye ayrı)
    static func cubic(_ p0: CGPoint, _ p1: CGPoint, _ p2: CGPoint, _ p3: CGPoint, _ t: CGFloat, _ u: CGFloat) -> CGPoint {
        let a: CGFloat = u * u * u, b: CGFloat = 3 * u * u * t, c: CGFloat = 3 * u * t * t, d: CGFloat = t * t * t
        let x: CGFloat = a * p0.x + b * p1.x + c * p2.x + d * p3.x
        let y: CGFloat = a * p0.y + b * p1.y + c * p2.y + d * p3.y
        return CGPoint(x: x, y: y)
    }

    static let extra14: [(String, String, Build)] = [
        ("Hava şeridi", "Canlı hava", { wxRibbon($0) }),
        ("Halka sayaçları", "Canlı hava", { ringCounters($0) }),
        ("Güneşli hava", "Canlı hava", { sunnyWeather($0) }),
        ("Sade melez", "Analog", { plainHybrid($0) }),
        ("Turuncu nabız", "Apple tarzı", { orangePulse($0) }),
        ("Turuncu pusula", "Apple tarzı", { orangeCompass($0) }),
        ("Ultra modüler pusula", "Apple tarzı", { ultraCompass($0) }),
        ("Dağ manzarası", "Dijital", { mountainScale($0) }),
        ("Etkinlik paneli", "Canlı hava", { activityPanel($0) }),
        ("Tek kart hava", "Apple tarzı", { singleWeatherCard($0) }),
        ("İnfograf ajanda", "Apple tarzı", { infoAgenda($0) }),
        ("İnfograf analog", "Apple tarzı", { infographAnalog($0) }),
        ("Galata gecesi", "Doğa", { galataNight($0) }),
        ("Fiorino", "Araba", { fiorinoFace($0) }),
    ]

    static func rightText(_ b: Bitmap, _ t: String, _ font: Int, _ size: CGFloat, _ color: UIColor, right: CGFloat, cy: CGFloat) {
        let f = Renderer.font(font, size)
        leftText(b, t, font, size, color, x: right - Renderer.advance(f, t), cy: cy)
    }

    /// Yarım daire gösterge: canlı değilse (değer sabit) arka plana çizilir
    static func halfArc(_ c: CGContext, cx: CGFloat, cy: CGFloat, r: CGFloat, lw: CGFloat, color: UIColor, track: UIColor, frac: CGFloat) {
        c.setLineCap(.round); c.setLineWidth(lw)
        c.setStrokeColor(track.cgColor)
        c.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .pi, endAngle: 2 * .pi, clockwise: false); c.strokePath()
        if frac > 0 {
            c.setStrokeColor(color.cgColor)
            c.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: .pi, endAngle: .pi + .pi * min(1, frac), clockwise: false); c.strokePath()
        }
    }

    static func phoneBattery() -> Int? {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let v = UIDevice.current.batteryLevel
        return v < 0 ? nil : Int((v * 100).rounded())
    }

    // MARK: Hava şeridi: üstte büyük saat, konum ve tarih, 5 sütun tahmin, altta üç yarım gösterge

    static func wxRibbon(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let blue = col(80, 170, 255)
        // konum
        sym(bg, "mappin.and.ellipse", 20, blue, cx: 34, cy: 168)
        leftText(bg, e.city, 2, 22, blue, x: 50, cy: 168)
        // tahmin sütunları
        let top: CGFloat = 196, colW = CGFloat(W - 30) / 5
        let dn = ["PZT", "SAL", "ÇAR", "PER", "CUM", "CMT", "PAZ"]
        text(bg, "ŞİMDİ", 2, 19, UIColor(white: 1, alpha: 0.6), cx: 15 + colW / 2, cy: top + 10)
        for (k, f) in e.fc.prefix(4).enumerated() where f.count == 4 {
            let cx = 15 + colW * (CGFloat(k + 1) + 0.5)
            text(bg, dn[f[3] % 7], 2, 19, UIColor(white: 1, alpha: 0.6), cx: cx, cy: top + 10)
            bg.draw(Weather.icon(Weather.iconFor(f[0], true), 46), Int(cx) - 23, Int(top) + 30)
            text(bg, "\(f[1])°", 2, 24, .white, cx: cx, cy: top + 106)
        }
        // alt göstergeler: nem sabit (gönderirken), pil ve nabız canlı
        let gy = 430, gw = 112
        let xs = [20, CX - gw / 2, W - 20 - gw]
        if e.hum >= 0 {
            halfArc(c, cx: CGFloat(xs[2] + gw / 2), cy: CGFloat(gy) + CGFloat(gw) / 2 - 56, r: CGFloat(gw) / 2 - 9, lw: 12,
                    color: col(90, 110, 255), track: UIColor(white: 1, alpha: 0.15), frac: CGFloat(e.hum) / 100)
            text(bg, "\(e.hum)", 2, 28, .white, cx: CGFloat(xs[2] + gw / 2), cy: CGFloat(gy) + 2)
        }
        sym(bg, "bolt.fill", 18, col(80, 220, 110), cx: CGFloat(xs[0] + gw / 2), cy: CGFloat(gy) + 34)
        sym(bg, "heart.fill", 18, col(255, 120, 80), cx: CGFloat(xs[1] + gw / 2), cy: CGFloat(gy) + 34)
        sym(bg, "drop.fill", 18, col(90, 110, 255), cx: CGFloat(xs[2] + gw / 2), cy: CGFloat(gy) + 34)
        var L = Renderer.Layout(bg: bg)
        // saat
        let ck = clk(2, 120, W - 60, .white, .white)
        putClock(&L, ck, 26)
        // tarih: ay ve gün (sağda)
        let mw = Renderer.wordSet(Renderer.font(2, 22), Renderer.months, blue)
        let nd = Renderer.digitSet(Renderer.font(2, 22), blue, blue)
        L.items.append(Renderer.Item(5, mw.imgs, W - 30 - 2 * nd.w - 8 - mw.w, 168 - mw.h / 2, type: DataType.month, sample: Templates.now().month))
        L.items.append(Renderer.Item(6, nd.imgs, W - 30 - 2 * nd.w, 168 - nd.h / 2, type: DataType.day, dw: nd.w, dh: nd.h, sample: Templates.now().day))
        // şimdi: canlı simge ve sıcaklık
        let n0 = L.items.count
        liveIcon(&L, 46, 15 + Int(colW / 2) - 23, Int(top) + 30)
        let td = Renderer.digitSet(Renderer.font(2, 24), .white, .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let t = Renderer.Item(6, td.imgs, 15 + Int(colW / 2) + 4, Int(top) + 106 - td.h / 2, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 9)
        t.minus = minus
        L.items.append(t)
        L.items.append(Renderer.Item(4, [Renderer.textImage(Renderer.font(2, 24), "°", .white)], 15 + Int(colW / 2) + 5, Int(top) + 106 - td.h / 2))
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        // pil ve nabız yarım göstergeleri
        for (i, g) in [(Templates.gaugeBattery, col(80, 220, 110), DataType.battery, 85), (Templates.gaugeHeart, col(255, 120, 80), DataType.heart, 72)].enumerated() {
            let k0 = L.items.count
            L.items.append(Renderer.Item(5, arcFrames(gw, 12, g.1, UIColor(white: 1, alpha: 0.15)), xs[i], gy - 58, type: g.0, sample: 8))
            let ndw = Renderer.digitSet(Renderer.font(2, 28), .white, .white)
            L.items.append(Renderer.Item(6, ndw.imgs, xs[i] + gw / 2, gy + 2 - ndw.h / 2, type: g.2, align: Align.center, dw: ndw.w, dh: ndw.h, sample: g.3))
            for it in L.items[k0...] { it.tag = i == 0 ? "sabit_pil" : "sabit_nabiz" }
        }
        L.wxTimeY = 336
        L.wxTimeSmall = true
        return L
    }

    // MARK: Halka sayaçları: kenarda altı yay (adım, nem, saat pili, nabız, telefon pili, rüzgâr), ortada hava, büyük saat ve tarih

    /// Yay üzerinde kavisli yazı; alt yarıda soldan sağa okunsun diye ters yönde dizilir
    static func arcText(_ b: Bitmap, _ t: String, cx: CGFloat, cy: CGFloat, r: CGFloat, deg: CGFloat, size: CGFloat, color: UIColor) {
        let f = Renderer.font(2, size)
        let chars = t.map { String($0) }
        let widths = chars.map { Renderer.advance(f, $0) }
        let total = widths.reduce(0, +) / r
        let bottom = sin(deg * .pi / 180) > 0.2
        var a = deg * .pi / 180 + (bottom ? total / 2 : -total / 2)
        let c = b.ctx
        for (i, ch) in chars.enumerated() {
            let w = widths[i] / r
            let mid = bottom ? a - w / 2 : a + w / 2
            let img = Renderer.textImage(f, ch, color)
            c.saveGState()
            c.translateBy(x: cx + cos(mid) * r, y: cy + sin(mid) * r)
            c.rotate(by: bottom ? mid - .pi / 2 : mid + .pi / 2)
            b.draw(img, CGFloat(-img.w) / 2, CGFloat(-img.h) / 2)
            c.restoreGState()
            a = bottom ? a - w : a + w
        }
    }

    static func ringCounters(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let cen = CGPoint(x: CGFloat(CX), y: 250), R: CGFloat = 186, lw: CGFloat = 20
        // yuvalar: (merkez açı, renk başı, renk sonu); ekranda y aşağı, açı saat yönünde artar
        let slots: [(CGFloat, UIColor, UIColor)] = [
            (-90, col(30, 80, 200), col(40, 140, 255)),      // adım (üst)
            (-30, col(110, 50, 200), col(190, 90, 255)),     // nem
            (30, col(200, 40, 220), col(255, 90, 230)),      // saat pili
            (90, col(150, 100, 80), col(255, 170, 190)),     // nabız (alt)
            (150, col(40, 160, 230), col(120, 220, 255)),    // telefon pili
            (210, col(30, 90, 170), col(60, 200, 255)),      // rüzgâr
        ]
        let span: CGFloat = 46
        func pt(_ d: CGFloat, _ r: CGFloat) -> CGPoint { CGPoint(x: cen.x + cos(d * .pi / 180) * r, y: cen.y + sin(d * .pi / 180) * r) }
        func stroke(_ ctx: CGContext, _ off: CGPoint, _ d0: CGFloat, _ d1: CGFloat, _ c0: UIColor, _ c1: UIColor, alpha: CGFloat) {
            ctx.setLineCap(.round); ctx.setLineWidth(lw)
            let n = 24
            for i in 0..<n {
                let a0 = d0 + (d1 - d0) * CGFloat(i) / CGFloat(n), a1 = d0 + (d1 - d0) * CGFloat(i + 1) / CGFloat(n)
                var r0: CGFloat = 0, g0: CGFloat = 0, b0: CGFloat = 0, r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, al: CGFloat = 0
                c0.getRed(&r0, green: &g0, blue: &b0, alpha: &al); c1.getRed(&r1, green: &g1, blue: &b1, alpha: &al)
                let k = CGFloat(i) / CGFloat(n)
                ctx.setStrokeColor(UIColor(red: r0 + (r1 - r0) * k, green: g0 + (g1 - g0) * k, blue: b0 + (b1 - b0) * k, alpha: alpha).cgColor)
                let p0 = pt(a0, R), p1 = pt(a1, R)
                ctx.move(to: CGPoint(x: p0.x - off.x, y: p0.y - off.y)); ctx.addLine(to: CGPoint(x: p1.x - off.x, y: p1.y - off.y)); ctx.strokePath()
            }
        }
        // soluk izler ve sabit değerler (nem, telefon pili, rüzgâr) arka plana
        for (i, sl) in slots.enumerated() {
            stroke(c, .zero, sl.0 - span / 2, sl.0 + span / 2, sl.1.withAlphaComponent(1), sl.2, alpha: 0.22)
            var frac: CGFloat? = nil
            if i == 1, e.hum >= 0 { frac = CGFloat(e.hum) / 100 }
            if i == 4, let pb = phoneBattery() { frac = CGFloat(pb) / 100 }
            if i == 5, e.wind >= 0 { frac = min(1, CGFloat(e.wind) / 50) }
            if let f = frac, f > 0 {
                // alt yarıda yay sağdan sola dolsun (okuma yönüyle aynı)
                let bottom = sin(sl.0 * .pi / 180) > 0.2
                let a0 = bottom ? sl.0 + span / 2 : sl.0 - span / 2
                let a1 = bottom ? a0 - span * f : a0 + span * f
                stroke(c, .zero, a0, a1, sl.1, sl.2, alpha: 1)
            }
        }
        // yazılar
        let pb = phoneBattery()
        let labels = ["ADIM", e.hum >= 0 ? "NEM %\(e.hum)" : "NEM", "SAAT PİLİ", "NABIZ",
                      pb.map { "TELEFON %\($0)" } ?? "TELEFON", e.wind >= 0 ? "RÜZGÂR \(e.wind) km/sa" : "RÜZGÂR"]
        for (i, sl) in slots.enumerated() {
            arcText(bg, labels[i], cx: cen.x, cy: cen.y, r: R - 26, deg: sl.0, size: 15, color: UIColor(white: 1, alpha: 0.85))
        }
        // ayraç çentikleri
        c.setLineCap(.round); c.setStrokeColor(UIColor(white: 1, alpha: 0.9).cgColor); c.setLineWidth(5)
        for k in 0..<6 {
            let d = CGFloat(k) * 60
            let p0 = pt(d, R - 6), p1 = pt(d, R + 6)
            c.move(to: p0); c.addLine(to: p1); c.strokePath()
        }
        // şehir
        var cs: CGFloat = 22   // uzun semt sağdaki yayın üstüne taşmasın
        while cs > 12, Renderer.advance(Renderer.font(2, cs), e.city) > 124 { cs -= 1 }
        leftText(bg, e.city, 2, cs, UIColor(white: 1, alpha: 0.85), x: CGFloat(CX) - 20, cy: 166)
        // alt satır simgeleri
        sym(bg, "figure.walk", 18, col(60, 150, 255), cx: CGFloat(CX) - 120, cy: 352)
        sym(bg, "heart.fill", 18, col(230, 60, 80), cx: CGFloat(CX) - 22, cy: 352)
        sym(bg, "applewatch", 18, col(240, 90, 230), cx: CGFloat(CX) + 66, cy: 352)

        var L = Renderer.Layout(bg: bg)
        // canlı yaylar: adım, saat pili, nabız (yalnız dolan kısım; iz arka planda)
        for (i, g) in [(0, Templates.gaugeSteps), (2, Templates.gaugeBattery), (3, Templates.gaugeHeart)].enumerated() {
            let sl = slots[g.0]
            let bottom = sin(sl.0 * .pi / 180) > 0.2
            let a0 = bottom ? sl.0 + span / 2 : sl.0 - span / 2
            // yayın kutusu
            var minX = CGFloat.greatestFiniteMagnitude, minY = minX, maxX = -minX, maxY = -minX
            for k in 0...20 {
                let p = pt(sl.0 - span / 2 + span * CGFloat(k) / 20, R)
                minX = min(minX, p.x); minY = min(minY, p.y); maxX = max(maxX, p.x); maxY = max(maxY, p.y)
            }
            let off = CGPoint(x: floor(minX - lw), y: floor(minY - lw))
            let w = Int(ceil(maxX - minX + 2 * lw)), h = Int(ceil(maxY - minY + 2 * lw))
            let frames: [Bitmap] = (0...10).map { f in
                let b = Bitmap(w, h)
                if f > 0 {
                    let a1 = bottom ? a0 - span * CGFloat(f) / 10 : a0 + span * CGFloat(f) / 10
                    stroke(b.ctx, off, a0, a1, sl.1, sl.2, alpha: 1)
                }
                return b
            }
            let it = Renderer.Item(5, frames, Int(off.x), Int(off.y), type: g.1, sample: [7, 8, 6][i])
            it.tag = "sabit_halka"
            L.items.append(it)
        }
        // hava: canlı simge ve sıcaklık
        let n0 = L.items.count
        liveIcon(&L, 64, CX - 104, 104)
        let td = Renderer.digitSet(Renderer.font(2, 44), .white, .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let t = Renderer.Item(6, td.imgs, CX - 20 + 2 * td.w, 108, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 29)
        t.minus = minus
        L.items.append(t)
        L.items.append(Renderer.Item(4, [Renderer.textImage(Renderer.font(2, 44), "°C", .white)], CX - 18 + 2 * td.w, 108))
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        // büyük saat
        let ck = clk(2, 104, 270, .white, .white)
        putClock(&L, ck, 186)
        // tarih: gün ve ay
        // gün rakamları alt satırla aynı (22): resim sayısı düşük kalsın, fazlası saatte siyah ekran
        let dd = Renderer.digitSet(Renderer.font(2, 22), .white, .white)
        let mw = Renderer.wordSet(Renderer.font(2, 24), Renderer.months, .white)
        let dx = CX - (2 * dd.w + 10 + mw.w) / 2
        L.items.append(Renderer.Item(6, dd.imgs, dx, 306, type: DataType.day, dw: dd.w, dh: dd.h, sample: Templates.now().day))
        L.items.append(Renderer.Item(5, mw.imgs, dx + 2 * dd.w + 10, 306 + (dd.h - mw.h) / 2, type: DataType.month, sample: Templates.now().month))
        // alt satır: adım, nabız, saat pili (aynı rakam resimleri)
        let sd = Renderer.digitSet(Renderer.font(2, 22), .white, .white)
        for (x, ty, smp) in [(CX - 106, DataType.steps, 6240), (CX - 8, DataType.heart, 71), (CX + 80, DataType.battery, 85)] {
            L.items.append(Renderer.Item(6, sd.imgs, x, 352 - sd.h / 2, type: ty, dw: sd.w, dh: sd.h, sample: smp))
        }
        L.wxTimeY = 382
        L.wxTimeSmall = true
        return L
    }

    // MARK: Güneşli hava: solda pil göstergesi, sağda gün ve büyük saat, ortada büyük hava çizimi, altta doğuş, sıcaklık ve batış

    static func sunnyWeather(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let green = col(70, 200, 90)
        // pil simgesi (göstergenin ortasında)
        sym(bg, "battery.100", 26, .white, cx: 84, cy: 98)
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(3)
        c.move(to: CGPoint(x: 52, y: 118)); c.addLine(to: CGPoint(x: 116, y: 118)); c.strokePath()
        // rüzgâr ve nem
        sym(bg, "wind", 22, .white, cx: 30, cy: 206)
        leftText(bg, e.wind >= 0 ? "\(e.wind)" : "-", 2, 24, .white, x: 50, cy: 206)
        if e.hum >= 0 {
            rightText(bg, "%\(e.hum)", 2, 24, .white, right: CGFloat(W) - 18, cy: 206)
            let f = Renderer.font(2, 24)
            sym(bg, "drop.fill", 18, col(140, 200, 255), cx: CGFloat(W) - 30 - Renderer.advance(f, "%\(e.hum)"), cy: 206)
        }
        // büyük hava çizimi (gönderirken o anki hava)
        let big = Weather.icon(Weather.iconFor(e.code, e.day), 200)
        bg.draw(big, CX - 100, 214)
        // en düşük / en yüksek
        if e.hasLoHi {
            sym(bg, "thermometer.low", 20, col(80, 160, 255), cx: 26, cy: 374)
            leftText(bg, "\(e.lo)", 2, 24, col(80, 160, 255), x: 40, cy: 374)
            rightText(bg, "\(e.hi)", 2, 24, col(255, 80, 70), right: CGFloat(W) - 40, cy: 374)
            sym(bg, "thermometer.high", 20, col(255, 80, 70), cx: CGFloat(W) - 26, cy: 374)
        }
        // altta üç daire: doğuş, sıcaklık (canlı), batış
        let cy: CGFloat = 446, r: CGFloat = 50
        let xs: [CGFloat] = [72, CGFloat(CX), CGFloat(W) - 72]
        for (i, x) in xs.enumerated() {
            c.saveGState()
            c.addEllipse(in: CGRect(x: x - r, y: cy - r, width: r * 2, height: r * 2)); c.clip()
            if i == 1 {
                let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [col(70, 70, 76).cgColor, col(20, 20, 24).cgColor] as CFArray, locations: [0, 1])!
                c.drawLinearGradient(g, start: CGPoint(x: x, y: cy - r), end: CGPoint(x: x, y: cy + r), options: [])
            } else {
                // üst yarı güneş, alt yarı koyu
                let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [col(255, 200, 60).cgColor, col(240, 130, 20).cgColor] as CFArray, locations: [0, 1])!
                c.drawRadialGradient(g, startCenter: CGPoint(x: x, y: cy), startRadius: 0, endCenter: CGPoint(x: x, y: cy), endRadius: r, options: [])
                c.setFillColor(col(40, 40, 44).cgColor); c.fill(CGRect(x: x - r, y: cy, width: r * 2, height: r))
                c.setStrokeColor(UIColor(white: 0, alpha: 0.85).cgColor); c.setLineWidth(5); c.setLineCap(.round)
                let up = i == 0
                c.move(to: CGPoint(x: x - 14, y: cy - (up ? 14 : 26))); c.addLine(to: CGPoint(x: x, y: cy - (up ? 28 : 12))); c.addLine(to: CGPoint(x: x + 14, y: cy - (up ? 14 : 26))); c.strokePath()
            }
            c.restoreGState()
            c.setStrokeColor(UIColor(white: 1, alpha: 0.5).cgColor); c.setLineWidth(3)
            c.strokeEllipse(in: CGRect(x: x - r, y: cy - r, width: r * 2, height: r * 2))
        }
        text(bg, e.rise, 2, 22, .white, cx: xs[0], cy: cy + 24)
        text(bg, e.set, 2, 22, .white, cx: xs[2], cy: cy + 24)
        var L = Renderer.Layout(bg: bg)
        // pil göstergesi
        let k0 = L.items.count
        L.items.append(Renderer.Item(5, arcFrames(132, 24, green, UIColor(white: 1, alpha: 0.18)), 18, 40, type: Templates.gaugeBattery, sample: 10))
        let bd = Renderer.digitSet(Renderer.font(2, 30), .white, .white)
        L.items.append(Renderer.Item(6, bd.imgs, 84, 138 - bd.h / 2, type: DataType.battery, align: Align.center, dw: bd.w, dh: bd.h, sample: 100))
        for it in L.items[k0...] { it.tag = "sabit_pil" }
        // gün adı ve gün, büyük saat
        let dw = Renderer.wordSet(Renderer.font(2, 34), Renderer.days, redDay)
        L.items.append(Renderer.Item(5, dw.imgs, W - 104 - dw.w, 20, type: DataType.weekday, sample: Templates.now().dow))
        L.items.append(Renderer.Item(6, bd.imgs, W - 92, 22, type: DataType.day, dw: bd.w, dh: bd.h, sample: Templates.now().day))
        let ck = clk(2, 104, W - 180, .white, .white)
        putClock(&L, ck, 74, x: W - 16 - (4 * ck.dw + ck.cw))
        // ortadaki dairede canlı sıcaklık
        let n0 = L.items.count
        let td = Renderer.digitSet(Renderer.font(2, 46), .white, .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let t = Renderer.Item(6, td.imgs, CX - 4, Int(cy) - td.h / 2, type: Weather.typeTemp, align: Align.center, dw: td.w, dh: td.h, sample: 29)
        t.minus = minus
        L.items.append(t)
        L.items.append(Renderer.Item(4, [Renderer.textImage(Renderer.font(2, 18), "°C", .white)], CX + td.w + 2, Int(cy) - td.h / 2))
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        L.wxTimeY = 186
        L.wxTimeSmall = true
        return L
    }

    // MARK: Sade melez: üstte ince dijital saat, sıcaklık ve tarih; altta silik çentikli analog saat, en altta not / yaklaşan takvim notu

    static func plainHybrid(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let orange = col(255, 140, 30), dim = UIColor(white: 0.28, alpha: 1)
        let hc = CGPoint(x: CGFloat(CX), y: 312), hr: CGFloat = 128
        // saat başı çentikleri (silik)
        c.setLineCap(.round); c.setStrokeColor(dim.cgColor); c.setLineWidth(2.5)
        for i in 0..<12 {
            let a = CGFloat(i) * .pi / 6
            let r0: CGFloat = i % 3 == 0 ? hr - 26 : hr - 18
            c.move(to: CGPoint(x: hc.x + sin(a) * r0, y: hc.y - cos(a) * r0)); c.addLine(to: CGPoint(x: hc.x + sin(a) * hr, y: hc.y - cos(a) * hr)); c.strokePath()
        }
        // en alt satır: yaklaşan takvim notu (Takvim notları)
        var line = ""
        if let up = CalMarks.upcoming().first {
            let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM"
            let nm = CalMarks.types[min(up.1, CalMarks.types.count - 1)].name
            line = Calendar.current.isDateInToday(up.0) ? "\(nm) bugün" : "\(nm) · \(f.string(from: up.0))"
        }
        if !line.isEmpty { leftText(bg, line, 2, 26, .white, x: 30, cy: 466) }
        var L = Renderer.Layout(bg: bg)
        // ince dijital saat
        let ck = clk(3, 84, 250, .white, .white)
        putClock(&L, ck, 26, x: 30)
        // sağ üst: canlı sıcaklık
        let n0 = L.items.count
        let td = Renderer.digitSet(Renderer.font(3, 34), .white, .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.06))
        let t = Renderer.Item(6, td.imgs, W - 44, 40, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 23)
        t.minus = minus
        L.items.append(t)
        L.items.append(Renderer.Item(4, [Renderer.textImage(Renderer.font(3, 34), "°", .white)], W - 43, 40))
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        // tarih: gün adı (kalın), ay, gün (turuncu)
        let dw = Renderer.wordSet(Renderer.font(1, 28), Renderer.days, .white)
        let mw = Renderer.wordSet(Renderer.font(2, 28), Renderer.months, .white)
        let dd = Renderer.digitSet(Renderer.font(2, 28), orange, orange)
        let y = 126
        L.items.append(Renderer.Item(5, dw.imgs, 30, y, type: DataType.weekday, sample: Templates.now().dow))
        L.items.append(Renderer.Item(5, mw.imgs, 30 + dw.w + 14, y + (dw.h - mw.h) / 2, type: DataType.month, sample: Templates.now().month))
        L.items.append(Renderer.Item(6, dd.imgs, 30 + dw.w + 14 + mw.w + 12, y + (dw.h - dd.h) / 2, type: DataType.day, dw: dd.w, dh: dd.h, sample: Templates.now().day))
        // ibreler: koyu gri akrep ve yelkovan, turuncu saniye
        let hourB = Analog.handImage(12, 70, 0, UIColor(white: 0.42, alpha: 1), outline: false)
        let minB = Analog.handImage(12, 110, 0, UIColor(white: 0.42, alpha: 1), outline: false)
        let secB = Bitmap(8, 150)
        secB.ctx.setFillColor(orange.cgColor)
        secB.ctx.fill(CGRect(x: 3, y: 0, width: 2.5, height: 150))
        let cal = Calendar(identifier: .gregorian), d = Date()
        let h = cal.component(.hour, from: d) % 12, m = cal.component(.minute, from: d), sc = cal.component(.second, from: d)
        for (b, py, ty, a) in [(hourB, 70, DataType.handHour, h * 30 + m / 2), (minB, 110, DataType.handMinute, m * 6), (secB, 124, DataType.handSecond, sc * 6)] {
            Analog.addHand(&L, b, b.w / 2, py, ty, a)
            L.items.last!.x = Int(hc.x); L.items.last!.y = Int(hc.y)
        }
        let capB = Bitmap(16, 16)
        capB.ctx.setFillColor(orange.cgColor); capB.ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: 16, height: 16))
        capB.ctx.setFillColor(UIColor.black.cgColor); capB.ctx.fillEllipse(in: CGRect(x: 6, y: 6, width: 4, height: 4))
        L.items.append(Renderer.Item(4, [capB], Int(hc.x) - 8, Int(hc.y) - 8))
        return L
    }

    // MARK: Turuncu nabız: kenarda turuncu dakika çentikleri, tarih ve büyük turuncu saat, nabız kartı ve bugünkü adım grafiği, altta pil, adım ve koşu simgesi

    static func orangePulse(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let or = col(255, 150, 40), dimOr = col(140, 70, 20)
        // kenar çentikleri: yuvarlatılmış dikdörtgenin çevresinde eşit aralıklı
        let rr = CGRect(x: 10, y: 10, width: CGFloat(W) - 20, height: CGFloat(H) - 20), cr: CGFloat = 70
        let path = UIBezierPath(roundedRect: rr, cornerRadius: cr).cgPath
        var pts: [CGPoint] = []
        path.applyWithBlock { el in
            let e = el.pointee
            switch e.type {
            case .moveToPoint, .addLineToPoint: pts.append(e.points[0])
            case .addCurveToPoint:
                let p0 = pts.last ?? e.points[0]
                for k in 1...12 {
                    let t = CGFloat(k) / 12, u = 1 - t
                    pts.append(cubic(p0, e.points[0], e.points[1], e.points[2], t, u))
                }
            default: break
            }
        }
        if let f = pts.first { pts.append(f) }
        var lens: [CGFloat] = [0]
        for i in 1..<pts.count { lens.append(lens[i - 1] + hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y)) }
        let total = lens.last ?? 1
        let n = 120
        c.setLineCap(.round)
        for k in 0..<n {
            let d = total * CGFloat(k) / CGFloat(n)
            guard let j = lens.firstIndex(where: { $0 >= d }), j > 0 else { continue }
            let t = (d - lens[j - 1]) / max(0.001, lens[j] - lens[j - 1])
            let p = CGPoint(x: pts[j - 1].x + (pts[j].x - pts[j - 1].x) * t, y: pts[j - 1].y + (pts[j].y - pts[j - 1].y) * t)
            let vx = CGFloat(CX) - p.x, vy = 251 - p.y, vl = max(1, hypot(vx, vy))
            let big = k % 10 == 0
            let l: CGFloat = big ? 16 : 9
            c.setStrokeColor((big ? or : dimOr).cgColor); c.setLineWidth(big ? 3.5 : 2)
            c.move(to: p); c.addLine(to: CGPoint(x: p.x + vx / vl * l, y: p.y + vy / vl * l)); c.strokePath()
        }
        // nabız kartı
        let card = CGRect(x: 40, y: 196, width: CGFloat(W) - 80, height: 140)
        c.setFillColor(col(60, 30, 10).cgColor)
        c.addPath(UIBezierPath(roundedRect: card, cornerRadius: 16).cgPath); c.fillPath()
        sym(bg, "heart.fill", 18, or, cx: card.minX + 22, cy: card.minY + 22)
        leftText(bg, "NABIZ", 2, 20, or, x: card.minX + 92, cy: card.minY + 22)
        // bugünkü adımlar: saatlik çubuklar (gönderildiği ana kadar)
        let cal = Calendar.current, today = cal.startOfDay(for: Date())
        var hours = [Int](repeating: 0, count: 24)
        for r in HealthLog.steps where r.t >= today { hours[min(23, cal.component(.hour, from: r.t))] += r.steps }
        let mx = max(1, hours.max() ?? 1)
        let gx = card.minX + 16, gw = card.width - 32, gy0 = card.maxY - 28, gh: CGFloat = 66
        c.setStrokeColor(UIColor(white: 1, alpha: 0.12).cgColor); c.setLineWidth(1)
        for k in 0...4 { let x = gx + gw * CGFloat(k) / 4; c.move(to: CGPoint(x: x, y: gy0 - gh)); c.addLine(to: CGPoint(x: x, y: gy0)); c.strokePath() }
        let bw = gw / 24
        for (h, v) in hours.enumerated() where v > 0 {
            let bh = max(2, gh * CGFloat(v) / CGFloat(mx))
            c.setFillColor(or.cgColor); c.fill(CGRect(x: gx + bw * CGFloat(h) + 1, y: gy0 - bh, width: bw - 2, height: bh))
        }
        for (k, t) in ["00", "06", "12", "18"].enumerated() {
            text(bg, t, 2, 14, UIColor(white: 1, alpha: 0.6), cx: gx + gw * CGFloat(k) / 4 + bw, cy: gy0 + 14)
        }
        rightText(bg, "Bugün adım", 2, 14, UIColor(white: 1, alpha: 0.6), right: card.maxX - 14, cy: card.minY + 22)
        // alt daireler
        let cy: CGFloat = 418, r: CGFloat = 44
        let xs: [CGFloat] = [CGFloat(CX) - 104, CGFloat(CX), CGFloat(CX) + 104]
        for x in xs { c.setFillColor(col(34, 22, 12).cgColor); c.fillEllipse(in: CGRect(x: x - r, y: cy - r, width: r * 2, height: r * 2)) }
        sym(bg, "figure.run", 34, or, cx: xs[2], cy: cy)
        var L = Renderer.Layout(bg: bg)
        // tarih: gün adı, gün, ay
        let f = Renderer.font(2, 24)
        let dw = Renderer.wordSet(f, Renderer.days, .white), dd = Renderer.digitSet(f, .white, .white), mw = Renderer.wordSet(f, Renderer.months, .white)
        let tw = dw.w + 8 + 2 * dd.w + 8 + mw.w, x0 = CX - tw / 2
        L.items.append(Renderer.Item(5, dw.imgs, x0, 40, type: DataType.weekday, sample: Templates.now().dow))
        L.items.append(Renderer.Item(6, dd.imgs, x0 + dw.w + 8, 40 + (dw.h - dd.h) / 2, type: DataType.day, dw: dd.w, dh: dd.h, sample: Templates.now().day))
        L.items.append(Renderer.Item(5, mw.imgs, x0 + dw.w + 16 + 2 * dd.w, 40, type: DataType.month, sample: Templates.now().month))
        // büyük turuncu saat
        let ck = clk(2, 104, W - 100, or, col(255, 120, 30))
        putClock(&L, ck, 76)
        // canlı nabız
        let hd = Renderer.digitSet(Renderer.font(2, 24), or, or)
        L.items.append(Renderer.Item(6, hd.imgs, Int(card.minX) + 38, Int(card.minY) + 22 - hd.h / 2, type: DataType.heart, dw: hd.w, dh: hd.h, sample: 62))
        // pil halkası ve sayısı, adım halkası
        for (i, g) in [(Templates.gaugeBattery, or), (Templates.gaugeSteps, col(255, 70, 90))].enumerated() {
            let it = Renderer.Item(5, fullRing(Int(r * 2) - 8, 8, g.1, .clear), Int(xs[i] - r) + 4, Int(cy - r) + 4, type: g.0, sample: 7)
            it.tag = i == 0 ? "sabit_pil" : "sabit_halka"
            L.items.append(Renderer.Item(4, [ringTrack(Int(r * 2) - 8, 8, g.1.withAlphaComponent(0.25))], Int(xs[i] - r) + 4, Int(cy - r) + 4))
            L.items.last!.tag = it.tag
            L.items.append(it)
        }
        let bd = Renderer.digitSet(Renderer.font(2, 24), .white, .white)
        let bn = Renderer.Item(6, bd.imgs, Int(xs[0]), Int(cy) - bd.h / 2, type: DataType.battery, align: Align.center, dw: bd.w, dh: bd.h, sample: 85)
        bn.tag = "sabit_pil"
        L.items.append(bn)
        sym(bg, "figure.walk", 20, col(255, 70, 90), cx: xs[1], cy: cy)
        L.wxTimeY = 352
        L.wxTimeSmall = true
        return L
    }

    static func ringTrack(_ size: Int, _ lw: CGFloat, _ color: UIColor) -> Bitmap {
        let b = Bitmap(size, size), r = CGFloat(size) / 2 - lw / 2 - 1
        b.ctx.setLineWidth(lw); b.ctx.setStrokeColor(color.cgColor)
        b.ctx.strokeEllipse(in: CGRect(x: CGFloat(size) / 2 - r, y: CGFloat(size) / 2 - r, width: r * 2, height: r * 2))
        return b
    }

    // MARK: Turuncu pusula: turuncu derece halkası, krem renkli yazılı iç halka, analog ibreler, üç küçük kadran ve köşelerde bilgiler

    static func orangeCompass(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let or = col(255, 110, 20), cream = col(245, 232, 215), green = col(60, 220, 90)
        let cen = CGPoint(x: CGFloat(CX), y: CGFloat(CY))
        func p(_ deg: CGFloat, _ r: CGFloat) -> CGPoint { let a = (deg - 90) * .pi / 180; return CGPoint(x: cen.x + cos(a) * r, y: cen.y + sin(a) * r) }
        // dış turuncu derece halkası
        c.setStrokeColor(or.cgColor); c.setLineWidth(30)
        c.strokeEllipse(in: CGRect(x: cen.x - 172, y: cen.y - 172, width: 344, height: 344))
        c.setLineCap(.butt)
        for k in 0..<72 {
            let d = CGFloat(k) * 5, big = k % 6 == 0
            if big && k % 6 == 0 && k != 0 { }
            c.setStrokeColor(UIColor(white: 0, alpha: 0.85).cgColor); c.setLineWidth(big ? 3 : 1.5)
            if k % 6 != 0 { c.move(to: p(d, 186)); c.addLine(to: p(d, 178)); c.strokePath() }
        }
        for k in 0..<12 {
            let d = CGFloat(k) * 30
            let t = k == 0 ? "K" : "\(k * 30)"
            let pp = p(d, 172)
            if k == 0 {
                // kuzey: üçgen
                c.setFillColor(UIColor.black.cgColor)
                c.move(to: CGPoint(x: pp.x, y: pp.y - 10)); c.addLine(to: CGPoint(x: pp.x - 9, y: pp.y + 8)); c.addLine(to: CGPoint(x: pp.x + 9, y: pp.y + 8)); c.fillPath()
            } else {
                text(bg, t, 2, 15, .black, cx: pp.x, cy: pp.y)
            }
        }
        // krem iç halka ve üzerinde kavisli yazılar
        c.setStrokeColor(cream.cgColor); c.setLineWidth(24)
        c.strokeEllipse(in: CGRect(x: cen.x - 144, y: cen.y - 144, width: 288, height: 288))
        c.setStrokeColor(or.cgColor); c.setLineWidth(2.5)
        c.strokeEllipse(in: CGRect(x: cen.x - 157, y: cen.y - 157, width: 314, height: 314))
        c.strokeEllipse(in: CGRect(x: cen.x - 131, y: cen.y - 131, width: 262, height: 262))
        let hm: String = { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: WxStamp.layoutStart) }()
        arcText(bg, e.city.uppercased(with: Locale(identifier: "tr_TR")), cx: cen.x, cy: cen.y, r: 144, deg: -90, size: 15, color: or)
        arcText(bg, "GÜNCELLENDİ \(hm)", cx: cen.x, cy: cen.y, r: 144, deg: 90, size: 15, color: or)
        if e.wind >= 0 { arcText(bg, "RÜZGÂR \(e.wind) KM/SA", cx: cen.x, cy: cen.y, r: 144, deg: 180, size: 13, color: or) }
        if e.hum >= 0 { arcText(bg, "NEM %\(e.hum)", cx: cen.x, cy: cen.y, r: 144, deg: 0, size: 13, color: or) }
        // iç kadran: saat çentikleri
        for k in 0..<60 {
            let big = k % 5 == 0
            c.setStrokeColor(UIColor(white: 1, alpha: big ? 0.9 : 0.35).cgColor); c.setLineWidth(big ? 3 : 1.2)
            c.move(to: p(CGFloat(k) * 6, 128)); c.addLine(to: p(CGFloat(k) * 6, big ? 116 : 122)); c.strokePath()
        }
        // üstte rüzgâr yönü ve yeşil noktalar
        text(bg, e.wdir.isEmpty ? "--" : e.wdir, 2, 20, .white, cx: cen.x, cy: cen.y - 82)
        for k in 0..<4 {
            c.setFillColor(green.withAlphaComponent(k < 3 ? 1 : 0.3).cgColor)
            c.fillEllipse(in: CGRect(x: cen.x - 34 + CGFloat(k) * 18, y: cen.y - 62, width: 10, height: 10))
        }
        // küçük kadranlar: sol hava, sağ nabız, alt pil
        let subs: [CGPoint] = [CGPoint(x: cen.x - 62, y: cen.y + 4), CGPoint(x: cen.x + 62, y: cen.y + 4), CGPoint(x: cen.x, y: cen.y + 66)]
        for sp in subs {
            c.setStrokeColor(UIColor(white: 1, alpha: 0.3).cgColor); c.setLineWidth(1.5)
            c.strokeEllipse(in: CGRect(x: sp.x - 34, y: sp.y - 34, width: 68, height: 68))
        }
        sym(bg, "heart.fill", 12, col(255, 70, 90), cx: subs[1].x, cy: subs[1].y + 20)
        sym(bg, "bolt.fill", 12, green, cx: subs[2].x, cy: subs[2].y + 20)
        // köşeler: sol üst sıcaklık, sağ üst UV, sol alt gün batımı, sağ alt adım
        sym(bg, "location.fill", 16, or, cx: 24, cy: 28)
        if e.uv >= 0 {
            rightText(bg, "UV", 2, 18, col(255, 200, 40), right: CGFloat(W) - 52, cy: 30)
            text(bg, "\(e.uv)", 2, 30, .white, cx: CGFloat(W) - 28, cy: 30)
            let frac = min(1, CGFloat(e.uv) / 11)
            c.setLineCap(.round); c.setLineWidth(6)
            c.setStrokeColor(UIColor(white: 1, alpha: 0.15).cgColor); c.move(to: CGPoint(x: CGFloat(W) - 150, y: 56)); c.addLine(to: CGPoint(x: CGFloat(W) - 16, y: 56)); c.strokePath()
            c.setStrokeColor(col(170, 90, 255).cgColor); c.move(to: CGPoint(x: CGFloat(W) - 150, y: 56)); c.addLine(to: CGPoint(x: CGFloat(W) - 150 + 134 * frac, y: 56)); c.strokePath()
        }
        sym(bg, e.nextIsSet ? "sunset.fill" : "sunrise.fill", 20, or, cx: 28, cy: CGFloat(H) - 58)
        leftText(bg, e.nextTime, 2, 22, or, x: 16, cy: CGFloat(H) - 30)
        var L = Renderer.Layout(bg: bg)
        // sol üst canlı sıcaklık
        let td = Renderer.digitSet(Renderer.font(2, 24), .white, .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let t = Renderer.Item(6, td.imgs, 40, 28 - td.h / 2, type: Weather.typeTemp, align: Align.left, dw: td.w, dh: td.h, sample: 4)
        t.minus = minus
        L.items.append(t)
        // küçük kadranlar: canlı hava simgesi, nabız yayı ve sayısı, pil sayısı
        liveIcon(&L, 40, Int(subs[0].x) - 20, Int(subs[0].y) - 20)
        let arc = (0...10).map { i -> Bitmap in
            let b = Bitmap(68, 68), bc = b.ctx
            bc.setLineCap(.round); bc.setLineWidth(5)
            bc.setStrokeColor(UIColor(white: 1, alpha: 0.15).cgColor)
            bc.addArc(center: CGPoint(x: 34, y: 34), radius: 30, startAngle: .pi * 0.75, endAngle: .pi * 2.25, clockwise: false); bc.strokePath()
            if i > 0 {
                bc.setStrokeColor(green.cgColor)
                bc.addArc(center: CGPoint(x: 34, y: 34), radius: 30, startAngle: .pi * 0.75, endAngle: .pi * 0.75 + .pi * 1.5 * CGFloat(i) / 10, clockwise: false); bc.strokePath()
            }
            return b
        }
        L.items.append(Renderer.Item(5, arc, Int(subs[1].x) - 34, Int(subs[1].y) - 34, type: Templates.gaugeHeart, sample: 6))
        let sd = Renderer.digitSet(Renderer.font(2, 24), .white, .white)
        L.items.append(Renderer.Item(6, sd.imgs, Int(subs[1].x), Int(subs[1].y) - 4 - sd.h / 2, type: DataType.heart, align: Align.center, dw: sd.w, dh: sd.h, sample: 61))
        L.items.append(Renderer.Item(6, sd.imgs, Int(subs[2].x), Int(subs[2].y) - 4 - sd.h / 2, type: DataType.battery, align: Align.center, dw: sd.w, dh: sd.h, sample: 85))
        // sağ alt: adım halkası ve adım sayısı
        L.items.append(Renderer.Item(4, [ringTrack(52, 7, col(255, 60, 90).withAlphaComponent(0.25))], W - 64, H - 64))
        L.items.append(Renderer.Item(5, fullRing(52, 7, col(255, 60, 90), .clear), W - 64, H - 64, type: Templates.gaugeSteps, sample: 7))
        let st = Renderer.digitSet(Renderer.font(2, 20), green, green)
        L.items.append(Renderer.Item(6, st.imgs, W - 72, H - 38 - st.h / 2, type: DataType.steps, align: Align.right, dw: st.w, dh: st.h, sample: 3500))
        // ibreler
        hands(&L, hour: baton(12, 84, 16, .white), hourLen: 84, minute: baton(9, 118, 18, .white), minuteLen: 118,
              second: needle(126, 24, or, 2), secondLen: 126, cap: or)
        L.wxTimeY = H - 26
        L.wxTimeSmall = true
        return L
    }

    /// Gökkuşağı renkli yay (yeşil → sarı → turuncu → kırmızı → mor)
    static func rainbowArc(_ c: CGContext, _ cen: CGPoint, _ r: CGFloat, _ lw: CGFloat, from a0: CGFloat, to a1: CGFloat) {
        let cols: [(CGFloat, CGFloat, CGFloat)] = [(80, 220, 100), (230, 220, 60), (255, 150, 40), (255, 60, 60), (190, 80, 255)]
        let n = 40
        c.setLineCap(.butt); c.setLineWidth(lw)
        for i in 0..<n {
            let t = CGFloat(i) / CGFloat(n - 1) * CGFloat(cols.count - 1)
            let k = min(cols.count - 2, Int(t)), f = t - CGFloat(k)
            let a = cols[k], b = cols[k + 1]
            c.setStrokeColor(UIColor(red: (a.0 + (b.0 - a.0) * f) / 255, green: (a.1 + (b.1 - a.1) * f) / 255, blue: (a.2 + (b.2 - a.2) * f) / 255, alpha: 1).cgColor)
            let s0 = a0 + (a1 - a0) * CGFloat(i) / CGFloat(n), s1 = a0 + (a1 - a0) * CGFloat(i + 1) / CGFloat(n) + 0.01
            c.addArc(center: cen, radius: r, startAngle: s0, endAngle: s1, clockwise: false); c.strokePath()
        }
    }

    // MARK: Ultra modüler pusula: fotoğrafa birebir: kenarda yükseklik ölçeği, üstte üç küçük kadran, sağda saat,
    // ortada yön ve pusula cetveli, altta halkalar, gün batımı ve UV, en altta turuncu değer

    static func ultraCompass(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let or = col(255, 80, 30), grey = UIColor(white: 0.55, alpha: 1)
        // kenar ölçeği: yalnız sol ve sağ kenarlar (köşelerden kıvrılarak), alt yarı turuncu
        let rr = CGRect(x: 26, y: 44, width: CGFloat(W) - 52, height: CGFloat(H) - 74)
        let path = UIBezierPath(roundedRect: rr, cornerRadius: 70).cgPath
        var pts: [CGPoint] = []
        path.applyWithBlock { el in
            let q = el.pointee
            switch q.type {
            case .moveToPoint, .addLineToPoint: pts.append(q.points[0])
            case .addCurveToPoint:
                let p0 = pts.last ?? q.points[0]
                let a1 = q.points[0], a2 = q.points[1], a3 = q.points[2]
                for k in 1...16 {
                    let t = CGFloat(k) / 16, u = 1 - t
                    let w0: CGFloat = u * u * u, w1: CGFloat = 3 * u * u * t, w2: CGFloat = 3 * u * t * t, w3: CGFloat = t * t * t
                    let x: CGFloat = w0 * p0.x + w1 * a1.x + w2 * a2.x + w3 * a3.x
                    let y: CGFloat = w0 * p0.y + w1 * a1.y + w2 * a2.y + w3 * a3.y
                    pts.append(CGPoint(x: x, y: y))
                }
            default: break
            }
        }
        if let f = pts.first { pts.append(f) }
        var lens: [CGFloat] = [0]
        for i in 1..<pts.count { lens.append(lens[i - 1] + hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y)) }
        let total = lens.last ?? 1
        let step: CGFloat = 8.5
        var d: CGFloat = 0, idx = 0
        c.setLineCap(.butt)
        while d < total {
            defer { d += step; idx += 1 }
            guard let j = lens.firstIndex(where: { $0 >= d }), j > 0 else { continue }
            let t = (d - lens[j - 1]) / max(0.001, lens[j] - lens[j - 1])
            let p = CGPoint(x: pts[j - 1].x + (pts[j].x - pts[j - 1].x) * t, y: pts[j - 1].y + (pts[j].y - pts[j - 1].y) * t)
            if p.x > 100 && p.x < CGFloat(W) - 100 { continue }        // üst ve alt kenarda ölçek yok
            if p.y < 56 || p.y > CGFloat(H) - 50 { continue }
            let vx = CGFloat(CX) - p.x, vy = 251 - p.y, vl = max(1, hypot(vx, vy))
            let mid = abs(p.y - 250) < 4.5
            let big = idx % 5 == 0
            let l: CGFloat = mid ? 22 : (big ? 16 : 10)
            let colr = mid ? or : (p.y > 250 ? or : grey)
            c.setStrokeColor(colr.cgColor); c.setLineWidth(mid ? 6 : (big ? 2.4 : 1.6))
            c.move(to: p); c.addLine(to: CGPoint(x: p.x + vx / vl * l, y: p.y + vy / vl * l)); c.strokePath()
        }
        // ortadaki turuncu kalın işaretler (sol ve sağ)
        c.setStrokeColor(or.cgColor); c.setLineWidth(7); c.setLineCap(.round)
        c.move(to: CGPoint(x: 28, y: 250)); c.addLine(to: CGPoint(x: 48, y: 250)); c.strokePath()
        c.move(to: CGPoint(x: CGFloat(W) - 28, y: 250)); c.addLine(to: CGPoint(x: CGFloat(W) - 48, y: 250)); c.strokePath()
        text(bg, "500", 2, 15, grey, cx: 90, cy: 56)
        text(bg, "150", 2, 15, grey, cx: CGFloat(W) - 82, cy: 56)
        text(bg, "FT", 2, 15, grey, cx: 82, cy: 436)
        text(bg, "M", 2, 15, grey, cx: CGFloat(W) - 80, cy: 438)
        // üst sıra: nabız göstergesi, pusula, çadır
        let hg = CGPoint(x: 119, y: 104), cp = CGPoint(x: 206, y: 102), tp = CGPoint(x: 292, y: 102)
        rainbowArc(c, hg, 32, 7, from: .pi * 0.72, to: .pi * 2.28)
        c.setFillColor(UIColor.white.cgColor); c.fillEllipse(in: CGRect(x: hg.x + 22, y: hg.y - 28, width: 8, height: 8))
        for (k, t) in ["K", "KD", "D", "GD", "G", "GB", "B", "KB"].enumerated() {
            let a = CGFloat(k) * .pi / 4 - .pi / 8
            text(bg, t, 2, k % 2 == 0 ? 10 : 7, UIColor(white: 1, alpha: 0.85), cx: cp.x + sin(a) * 26, cy: cp.y - cos(a) * 26)
        }
        for k in 0..<36 {
            let a = CGFloat(k) * .pi / 18
            c.setStrokeColor(UIColor(white: 1, alpha: 0.5).cgColor); c.setLineWidth(1)
            c.move(to: CGPoint(x: cp.x + sin(a) * 32, y: cp.y - cos(a) * 32)); c.addLine(to: CGPoint(x: cp.x + sin(a) * 36, y: cp.y - cos(a) * 36)); c.strokePath()
        }
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(2.5)
        c.move(to: CGPoint(x: cp.x - 16, y: cp.y)); c.addLine(to: CGPoint(x: cp.x + 16, y: cp.y)); c.strokePath()
        c.move(to: CGPoint(x: cp.x, y: cp.y - 16)); c.addLine(to: CGPoint(x: cp.x, y: cp.y + 16)); c.strokePath()
        c.setStrokeColor(or.cgColor); c.setLineWidth(2)
        c.move(to: CGPoint(x: cp.x + 1, y: cp.y - 4)); c.addLine(to: CGPoint(x: cp.x + 11, y: cp.y - 4)); c.strokePath()
        c.move(to: CGPoint(x: cp.x + 6, y: cp.y - 10)); c.addLine(to: CGPoint(x: cp.x + 6, y: cp.y + 2)); c.strokePath()
        for k in 0..<36 {
            let a = CGFloat(k) * .pi / 18
            c.setStrokeColor((k == 33 ? or : UIColor(white: 1, alpha: 0.5)).cgColor); c.setLineWidth(k % 9 == 0 ? 2.5 : 1)
            c.move(to: CGPoint(x: tp.x + sin(a) * (k % 9 == 0 ? 28 : 32), y: tp.y - cos(a) * (k % 9 == 0 ? 28 : 32)))
            c.addLine(to: CGPoint(x: tp.x + sin(a) * 36, y: tp.y - cos(a) * 36)); c.strokePath()
        }
        c.setFillColor(or.cgColor)
        c.move(to: CGPoint(x: tp.x, y: tp.y - 14)); c.addLine(to: CGPoint(x: tp.x - 16, y: tp.y + 12)); c.addLine(to: CGPoint(x: tp.x + 16, y: tp.y + 12)); c.fillPath()
        c.setFillColor(UIColor.black.cgColor)
        c.move(to: CGPoint(x: tp.x, y: tp.y)); c.addLine(to: CGPoint(x: tp.x - 6, y: tp.y + 12)); c.addLine(to: CGPoint(x: tp.x + 6, y: tp.y + 12)); c.fillPath()
        c.move(to: CGPoint(x: tp.x - 14, y: tp.y - 22)); c.addLine(to: CGPoint(x: tp.x - 22, y: tp.y - 26)); c.addLine(to: CGPoint(x: tp.x - 14, y: tp.y - 30))
        c.setFillColor(or.cgColor); c.fillPath()
        // yön (rüzgâr) ve pusula cetveli
        let dirs = ["K", "KD", "D", "GD", "G", "GB", "B", "KB"]
        let wi = dirs.firstIndex(of: e.wdir) ?? 7
        let hdg = wi * 45
        let fH = Renderer.font(2, 34)
        leftText(bg, "\(hdg)°", 2, 34, or, x: 89, cy: 250)
        leftText(bg, dirs[wi], 2, 30, .white, x: 89 + Renderer.advance(fH, "\(hdg)°") + 10, cy: 250)
        let x0: CGFloat = 67, x1: CGFloat = 343, ty: CGFloat = 329
        let span = 120  // derece
        for k in 0...48 {
            let x = x0 + (x1 - x0) * CGFloat(k) / 48
            let deg = hdg - span / 2 + k * span / 48
            let dd = ((deg % 360) + 360) % 360
            let big = deg % 15 == 0
            let fade = min(1, min(CGFloat(k), CGFloat(48 - k)) / 6)
            let right = x > (x0 + x1) / 2
            c.setStrokeColor((right ? or : UIColor.white).withAlphaComponent(0.35 + 0.65 * fade).cgColor)
            c.setLineWidth(big ? 2.2 : 1.4)
            c.move(to: CGPoint(x: x, y: ty - (big ? 30 : 18))); c.addLine(to: CGPoint(x: x, y: ty)); c.strokePath()
            if dd % 30 == 0 && k > 2 && k < 46 {
                text(bg, "\(dd)", 2, 15, or, cx: x, cy: 281)
            }
            if dd % 45 == 0 && k > 2 && k < 46 {
                text(bg, dirs[dd / 45], 2, 15, .white, cx: x, cy: 342)
            }
        }
        c.setFillColor(or.cgColor)
        let px = (x0 + x1) / 2
        c.move(to: CGPoint(x: px, y: ty - 10)); c.addLine(to: CGPoint(x: px - 8, y: ty + 2)); c.addLine(to: CGPoint(x: px + 8, y: ty + 2)); c.fillPath()
        // alt sıra: gün batımı ve UV
        let sc = CGPoint(x: 206, y: 395)
        c.setFillColor(col(30, 30, 32).cgColor); c.fillEllipse(in: CGRect(x: sc.x - 38, y: sc.y - 38, width: 76, height: 76))
        sym(bg, e.nextIsSet ? "sunset.fill" : "sunrise.fill", 20, col(255, 150, 40), cx: sc.x, cy: sc.y - 13)
        text(bg, e.nextTime, 2, 19, .white, cx: sc.x, cy: sc.y + 12)
        let uc = CGPoint(x: 294, y: 392)
        rainbowArc(c, uc, 32, 7, from: .pi * 0.72, to: .pi * 2.28)
        c.setFillColor(UIColor.white.cgColor); c.fillEllipse(in: CGRect(x: uc.x - 4 - 22, y: uc.y - 30, width: 8, height: 8))
        text(bg, e.uv >= 0 ? "\(e.uv)" : "-", 2, 30, .white, cx: uc.x, cy: uc.y - 2)
        sym(bg, "sun.max.fill", 14, col(255, 220, 40), cx: uc.x, cy: uc.y + 26)
        var L = Renderer.Layout(bg: bg)
        // nabız sayısı (göstergede)
        let hd = Renderer.digitSet(Renderer.font(2, 34), .white, .white)
        L.items.append(Renderer.Item(6, hd.imgs, Int(hg.x), Int(hg.y) - 4 - hd.h / 2, type: DataType.heart, align: Align.center, dw: hd.w, dh: hd.h, sample: 72))
        // büyük saat (sağda)
        let ck = clk(2, 92, 200, .white, .white)
        putClock(&L, ck, 138, x: W - 50 - (4 * ck.dw + ck.cw))
        // halkalar: adım (dış, pembe-kırmızı), pil (iç, yeşil)
        let rc = CGPoint(x: 117, y: 395)
        for (sz, colr, ty2) in [(72, col(255, 40, 110), Templates.gaugeSteps), (48, col(150, 255, 0), Templates.gaugeBattery)] {
            let k0 = L.items.count
            L.items.append(Renderer.Item(4, [ringTrack(sz, 11, colr.withAlphaComponent(0.25))], Int(rc.x) - sz / 2, Int(rc.y) - sz / 2))
            L.items.append(Renderer.Item(5, fullRing(sz, 11, colr, .clear), Int(rc.x) - sz / 2, Int(rc.y) - sz / 2, type: ty2, sample: 7))
            for it in L.items[k0...] { it.tag = "sabit_halka" }
        }
        // en altta turuncu: canlı sıcaklık
        let td = Renderer.digitSet(Renderer.font(2, 26), or, or)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(or.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let t = Renderer.Item(6, td.imgs, CX + 4, 456 - td.h / 2, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 3)
        t.minus = minus
        L.items.append(t)
        L.items.append(Renderer.Item(4, [Renderer.textImage(Renderer.font(2, 20), "°C", or)], CX + 7, 456 - td.h / 2 + 4))
        // pil yüzdesi üstte ortada: alttaki sıcaklıkla (°C) üst üste binmesin
        L.batSpot = (right: CX + 40, y: 12)
        L.wxTimeY = H - 24
        L.wxTimeSmall = true
        return L
    }

    // MARK: Dağ manzarası: çizgi dağlar, güneş ve bulutlar; altta dönen dakika ölçeği ve kapsül pencerede saat

    static func mountainScale(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let white = UIColor.white, grey = UIColor(white: 0.55, alpha: 1)
        let dc = CGPoint(x: CGFloat(CX), y: 346)          // dönen ölçeğin merkezi
        // 196 yarıçaplı resim dosyayı 588 KB yapıyordu, saate sığmıyordu
        let R = 136, lr: CGFloat = 106                    // resim yarıçapı, rakam yarıçapı
        // dönen dakika ölçeği: dakika ibresi olarak döner. k. dakika (180 - 6k)° konumda çizilir;
        // ibre m*6° dönünce o anki dakika tam alta (kapsülün içine) gelir, soldan sağa artarak okunur
        let disc = Bitmap(2 * R, 2 * R), dcx = disc.ctx
        dcx.setLineCap(.round)
        for k in 0..<60 {
            let th = (180 - CGFloat(k) * 6) * .pi / 180
            let big = k % 5 == 0
            let r0: CGFloat = big ? 114 : 120, r1: CGFloat = 132
            dcx.setStrokeColor((big ? white : grey).cgColor); dcx.setLineWidth(big ? 3 : 1.6)
            dcx.move(to: CGPoint(x: CGFloat(R) + sin(th) * r0, y: CGFloat(R) - cos(th) * r0))
            dcx.addLine(to: CGPoint(x: CGFloat(R) + sin(th) * r1, y: CGFloat(R) - cos(th) * r1)); dcx.strokePath()
            if big {
                let img = Renderer.textImage(Renderer.font(2, 26), String(format: "%02d", k), grey)
                dcx.saveGState()
                dcx.translateBy(x: CGFloat(R) + sin(th) * (lr - 22), y: CGFloat(R) - cos(th) * (lr - 22))
                dcx.rotate(by: th - .pi)
                disc.draw(img, CGFloat(-img.w) / 2, CGFloat(-img.h) / 2)
                dcx.restoreGState()
            }
        }
        // üst bölüm: siyah örtü + çizimler; ibrenin üstünde durur, ölçeğin üst yarısını gizler
        let coverH = 300
        let cover = Bitmap(W, coverH), cc = cover.ctx
        cc.setFillColor(UIColor.black.cgColor); cc.fill(CGRect(x: 0, y: 0, width: W, height: coverH))
        cc.setStrokeColor(white.cgColor); cc.setLineWidth(3); cc.setLineCap(.round); cc.setLineJoin(.round)
        // güneş
        let sun = CGPoint(x: CGFloat(CX), y: 118)
        cc.strokeEllipse(in: CGRect(x: sun.x - 22, y: sun.y - 22, width: 44, height: 44))
        for k in 0..<12 {
            let a = CGFloat(k) * .pi / 6
            cc.move(to: CGPoint(x: sun.x + cos(a) * 30, y: sun.y + sin(a) * 30)); cc.addLine(to: CGPoint(x: sun.x + cos(a) * 42, y: sun.y + sin(a) * 42)); cc.strokePath()
        }
        // bulutlar (çizgi)
        func cloud(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat) {
            let h = w * 0.42
            let pth = CGMutablePath()
            pth.move(to: CGPoint(x: x + h * 0.4, y: y + h))
            pth.addLine(to: CGPoint(x: x + w - h * 0.4, y: y + h))
            pth.addArc(center: CGPoint(x: x + w - h * 0.4, y: y + h * 0.6), radius: h * 0.4, startAngle: .pi / 2, endAngle: -.pi / 2, clockwise: true)
            pth.addArc(center: CGPoint(x: x + w * 0.62, y: y + h * 0.42), radius: h * 0.42, startAngle: 0.1, endAngle: -.pi * 0.95, clockwise: true)
            pth.addArc(center: CGPoint(x: x + w * 0.32, y: y + h * 0.58), radius: h * 0.32, startAngle: -.pi * 0.2, endAngle: -.pi * 1.0, clockwise: true)
            pth.addArc(center: CGPoint(x: x + h * 0.4, y: y + h * 0.6), radius: h * 0.4, startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: true)
            cc.addPath(pth); cc.strokePath()
        }
        cloud(70, 150, 126); cloud(250, 120, 110); cloud(222, 202, 56)
        // dağlar: beyaz dolgu ve gölge kesikleri
        let base: CGFloat = 292
        let m1: [CGPoint] = [CGPoint(x: 60, y: base), CGPoint(x: 120, y: 236), CGPoint(x: 160, y: 214), CGPoint(x: 205, y: 262), CGPoint(x: 236, y: 246),
                             CGPoint(x: 268, y: 258), CGPoint(x: 300, y: 222), CGPoint(x: 350, y: base)]
        cc.setFillColor(white.cgColor)
        cc.move(to: m1[0]); for q in m1.dropFirst() { cc.addLine(to: q) }; cc.closePath(); cc.fillPath()
        cc.setFillColor(UIColor.black.cgColor)
        // gölge kesikleri (dağın sağ yamaçları)
        let cuts: [[CGPoint]] = [
            [CGPoint(x: 160, y: 222), CGPoint(x: 176, y: 238), CGPoint(x: 168, y: 254), CGPoint(x: 196, y: 286), CGPoint(x: 172, y: 286), CGPoint(x: 158, y: 262), CGPoint(x: 164, y: 244)],
            [CGPoint(x: 300, y: 230), CGPoint(x: 314, y: 246), CGPoint(x: 306, y: 262), CGPoint(x: 332, y: 288), CGPoint(x: 308, y: 288), CGPoint(x: 296, y: 266), CGPoint(x: 302, y: 250)],
            [CGPoint(x: 120, y: 244), CGPoint(x: 110, y: 262), CGPoint(x: 92, y: 288), CGPoint(x: 104, y: 288), CGPoint(x: 116, y: 268)],
            [CGPoint(x: 236, y: 252), CGPoint(x: 226, y: 270), CGPoint(x: 214, y: 288), CGPoint(x: 230, y: 288), CGPoint(x: 240, y: 268)],
        ]
        for cut in cuts { cc.move(to: cut[0]); for q in cut.dropFirst() { cc.addLine(to: q) }; cc.closePath(); cc.fillPath() }
        // ayraçlar (üst satır)
        let sep = Renderer.textImage(Renderer.font(2, 30), "|", white)
        cover.draw(sep, 142, 22); cover.draw(sep, 268, 22)

        var L = Renderer.Layout(bg: bg)
        // dönen ölçek (dakika ibresi)
        let cal = Calendar(identifier: .gregorian), m = cal.component(.minute, from: Date())
        let it = Renderer.Item(8, [disc], Int(dc.x), Int(dc.y), type: DataType.handMinute, sample: m * 6)
        it.px = R; it.py = R
        L.items.append(it)
        // örtü: ölçeğin üstünde
        L.items.append(Renderer.Item(4, [cover], 0, 0))
        // kapsül pencere (ölçeğin üstünde; içi boş)
        let pw = 112, py0 = 318
        let pill = Bitmap(pw, H - py0 + 20), pc = pill.ctx
        pc.setStrokeColor(UIColor(white: 0.75, alpha: 1).cgColor); pc.setLineWidth(5)
        pc.addPath(UIBezierPath(roundedRect: CGRect(x: 3, y: 3, width: CGFloat(pw) - 6, height: CGFloat(H - py0) + 40), cornerRadius: CGFloat(pw) / 2 - 3).cgPath); pc.strokePath()
        L.items.append(Renderer.Item(4, [pill], CX - pw / 2, py0))
        // kapsülde saat (24 saat, iki hane)
        let hd = Renderer.digitSet(Renderer.font(2, 54), white, white)
        L.items.append(Renderer.Item(6, hd.imgs, CX, 370 - hd.h / 2, type: DataType.hour, align: Align.center, dw: hd.w, dh: hd.h, sample: 9, pad2: true))
        // üst satır: sıcaklık | gün | tarih
        let f = Renderer.font(2, 30)
        let td = Renderer.digitSet(f, white, white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.08))
        let t = Renderer.Item(6, td.imgs, 92, 24, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 25)
        t.minus = minus
        L.items.append(t)
        L.items.append(Renderer.Item(4, [Renderer.textImage(f, "°C", white)], 94, 24))
        let dw = Renderer.wordSet(f, Renderer.days, white)
        L.items.append(Renderer.Item(5, dw.imgs, 205 - dw.w / 2, 24, type: DataType.weekday, sample: Templates.now().dow))
        L.items.append(Renderer.Item(6, td.imgs, 292, 24, type: DataType.day, dw: td.w, dh: td.h, sample: Templates.now().day))
        // solda adım, sağda pil
        let sd = Renderer.digitSet(Renderer.font(2, 30), white, white)
        L.items.append(Renderer.Item(6, sd.imgs, 18, 196 - sd.h / 2, type: DataType.steps, dw: sd.w, dh: sd.h, sample: 12755))
        Templates.pctNumber(&L, sd, Renderer.textImage(Renderer.font(2, 26), "%", white), W - 40, 196 - sd.h / 2, DataType.battery, 86)
        L.wxTimeY = 300
        L.wxTimeSmall = true
        return L
    }

    // MARK: Etkinlik paneli: adım, gün ve büyük saat; hava kartı, hedef grafiği ve mesafe, sağda üç yay; altta nabız, pil, kalori halkaları

    /// k. yay: tepeden saat yönünde 270°, sol üst çeyrek boş (sayılar orada)
    static func ringFrames(_ size: Int, _ lw: CGFloat, _ colr: UIColor) -> [Bitmap] {
        (0...10).map { i in
            let b = Bitmap(size, size), c = b.ctx, r = CGFloat(size) / 2 - lw / 2 - 1
            let cen = CGPoint(x: CGFloat(size) / 2, y: CGFloat(size) / 2)
            c.setLineCap(.round); c.setLineWidth(lw)
            if i > 0 {
                c.setStrokeColor(colr.cgColor)
                c.addArc(center: cen, radius: r, startAngle: -.pi / 2, endAngle: -.pi / 2 + .pi * 1.5 * CGFloat(i) / 10, clockwise: false); c.strokePath()
            }
            return b
        }
    }

    static func activityPanel(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let red = col(255, 59, 48), green = col(60, 230, 120), cyan = col(40, 200, 230), orange = col(255, 150, 30)
        // sol üst: ayakkabı ve "Adım"
        sym(bg, "shoeprints.fill", 26, orange, cx: 62, cy: 64)
        text(bg, "Adım", 2, 20, .white, cx: 80, cy: 164)
        // hava kartı: gökyüzü + büyük hava çizimi (gönderildiği anki hava)
        let card = CGRect(x: 14, y: 198, width: 140, height: 104)
        c.saveGState()
        c.addPath(UIBezierPath(roundedRect: card, cornerRadius: 14).cgPath); c.clip()
        let sky = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: (e.day ? [col(70, 130, 220), col(240, 170, 110)] : [col(30, 30, 90), col(150, 60, 120)]).map { $0.cgColor } as CFArray, locations: [0, 1])!
        c.drawLinearGradient(sky, start: CGPoint(x: card.midX, y: card.minY), end: CGPoint(x: card.midX, y: card.maxY), options: [])
        c.restoreGState()
        bg.draw(Weather.icon(Weather.iconFor(e.code, e.day), 86), Int(card.midX) - 43, Int(card.midY) - 43)
        text(bg, e.city, 2, 24, .white, cx: 150, cy: 326)
        // hedef grafiği: bugünkü saatlik adımlar (birikimli alan)
        let gR = CGRect(x: 164, y: 204, width: 120, height: 50)
        let cal = Calendar.current, today = cal.startOfDay(for: Date())
        var hours = [Int](repeating: 0, count: 24)
        for r in HealthLog.steps where r.t >= today { hours[min(23, cal.component(.hour, from: r.t))] += r.steps }
        var acc = 0, cum: [Int] = []
        for v in hours { acc += v; cum.append(acc) }
        let goal = max(1, max(acc, UserDefaults.standard.integer(forKey: "stepGoal") > 0 ? UserDefaults.standard.integer(forKey: "stepGoal") : 8000))
        let area = CGMutablePath()
        area.move(to: CGPoint(x: gR.minX, y: gR.maxY))
        let nowH = cal.component(.hour, from: Date())
        for h in 0...nowH { area.addLine(to: CGPoint(x: gR.minX + gR.width * CGFloat(h) / 23, y: gR.maxY - gR.height * CGFloat(cum[h]) / CGFloat(goal))) }
        area.addLine(to: CGPoint(x: gR.minX + gR.width * CGFloat(nowH) / 23, y: gR.maxY)); area.closeSubpath()
        c.saveGState(); c.addPath(area); c.clip()
        let ag = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [col(60, 140, 255).cgColor, col(20, 50, 120).cgColor] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(ag, start: CGPoint(x: 0, y: gR.minY), end: CGPoint(x: 0, y: gR.maxY), options: [])
        c.restoreGState()
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(1.5)
        c.move(to: CGPoint(x: gR.minX, y: gR.minY)); c.addLine(to: CGPoint(x: gR.maxX, y: gR.minY)); c.strokePath()
        leftText(bg, "Hedef", 2, 15, .white, x: gR.minX, cy: gR.minY - 10)
        // mesafe (adımdan, gönderildiği an): büyük tam kısım, küçük ondalık
        let km = Double(acc) * 0.75 / 1000
        let whole = Int(km), frac = Int((km - Double(whole)) * 100)
        let fBig = Renderer.font(2, 64), fSm = Renderer.font(2, 40)
        let wTxt = "\(whole).", x0: CGFloat = 166
        leftText(bg, wTxt, 2, 64, .white, x: x0, cy: 284)
        let xw = x0 + Renderer.advance(fBig, wTxt)
        leftText(bg, String(format: "%02d", frac), 2, 40, UIColor(white: 0.6, alpha: 1), x: xw, cy: 292)
        leftText(bg, "km", 2, 18, .white, x: xw + Renderer.advance(fSm, "00") + 4, cy: 300)
        // sağ yayların izleri
        let rc = CGPoint(x: 350, y: 262)
        for (i, colr) in [red, green, cyan].enumerated() {
            let r = CGFloat(58 - i * 15)
            c.setLineCap(.round); c.setLineWidth(11); c.setStrokeColor(colr.withAlphaComponent(0.22).cgColor)
            c.addArc(center: rc, radius: r, startAngle: -.pi / 2, endAngle: .pi, clockwise: false); c.strokePath()
        }
        // alt halkalar (süs, dolu gradyan) ve etiketler
        let by: CGFloat = 432, br: CGFloat = 54
        let bxs: [CGFloat] = [70, CGFloat(CX), CGFloat(W) - 70]
        let grads: [[UIColor]] = [[col(255, 60, 60), col(255, 160, 60)], [col(30, 220, 160), col(120, 255, 90)], [col(255, 40, 80), col(255, 120, 60)]]
        for (i, x) in bxs.enumerated() {
            let n = 40
            c.setLineCap(.butt); c.setLineWidth(13)
            for k in 0..<n {
                let a0 = -CGFloat.pi / 2 + 0.35 + (2 * .pi - 0.7) * CGFloat(k) / CGFloat(n), a1 = -CGFloat.pi / 2 + 0.35 + (2 * .pi - 0.7) * CGFloat(k + 1) / CGFloat(n) + 0.01
                let t = CGFloat(k) / CGFloat(n - 1)
                var r0: CGFloat = 0, g0: CGFloat = 0, b0: CGFloat = 0, r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, al: CGFloat = 0
                grads[i][0].getRed(&r0, green: &g0, blue: &b0, alpha: &al); grads[i][1].getRed(&r1, green: &g1, blue: &b1, alpha: &al)
                c.setStrokeColor(UIColor(red: r0 + (r1 - r0) * t, green: g0 + (g1 - g0) * t, blue: b0 + (b1 - b0) * t, alpha: 1).cgColor)
                c.addArc(center: CGPoint(x: x, y: by), radius: br, startAngle: a0, endAngle: a1, clockwise: false); c.strokePath()
            }
        }
        text(bg, "Nabız", 2, 15, .white, cx: bxs[0], cy: by - 24)
        text(bg, "Pil", 2, 15, .white, cx: bxs[1], cy: by + 30)
        text(bg, "Kalori", 2, 15, .white, cx: bxs[2], cy: by - 24)
        sym(bg, "heart.fill", 16, red, cx: bxs[0] + 30, cy: by + 4)
        sym(bg, "bolt.circle.fill", 22, green, cx: bxs[1], cy: by - br - 2)
        sym(bg, "flame.fill", 16, red, cx: bxs[2] - 30, cy: by + 4)
        var L = Renderer.Layout(bg: bg)
        // adım
        let sd = Renderer.digitSet(Renderer.font(2, 40), .white, .white)
        L.items.append(Renderer.Item(6, sd.imgs, 80, 120 - sd.h / 2, type: DataType.steps, align: Align.center, dw: sd.w, dh: sd.h, sample: 8948))
        // gün adı (kırmızı) ve gün
        let f = Renderer.font(2, 36)
        let dw = Renderer.wordSet(f, Renderer.days, red), dd = Renderer.digitSet(f, .white, .white)
        L.items.append(Renderer.Item(5, dw.imgs, W - 26 - 2 * dd.w - 12 - dw.w, 18, type: DataType.weekday, sample: Templates.now().dow))
        L.items.append(Renderer.Item(6, dd.imgs, W - 26 - 2 * dd.w, 18, type: DataType.day, dw: dd.w, dh: dd.h, sample: Templates.now().day))
        // büyük saat
        let ck = clk(2, 116, W - 170, .white, .white)
        putClock(&L, ck, 66, x: W - 18 - (4 * ck.dw + ck.cw))
        // sağ yaylar: adım (kırmızı), pil (yeşil), nabız (camgöbeği); sayılar sol üst boşlukta
        for (i, g) in [(Templates.gaugeSteps, red), (Templates.gaugeBattery, green), (Templates.gaugeHeart, cyan)].enumerated() {
            let size = 2 * (58 - i * 15) + 12
            let it = Renderer.Item(5, ringFrames(size, 11, g.1), Int(rc.x) - size / 2, Int(rc.y) - size / 2, type: g.0, sample: 7)
            it.tag = "sabit_halka"
            L.items.append(it)
        }
        let nf = Renderer.font(2, 24)
        for (i, g) in [(DataType.kcal, red, 955), (DataType.battery, green, 68), (DataType.heart, cyan, 72)].enumerated() {
            let nd = Renderer.digitSet(nf, g.1, g.1)
            let it = Renderer.Item(6, nd.imgs, Int(rc.x) - 8, 196 + i * 24, type: g.0, align: Align.right, dw: nd.w, dh: nd.h, sample: g.2)
            it.tag = "sabit_halka"
            L.items.append(it)
        }
        // alt halkaların sayıları
        let bd = Renderer.digitSet(Renderer.font(2, 38), .white, .white)
        for (i, g) in [(DataType.heart, 71), (DataType.battery, 64), (DataType.kcal, 11)].enumerated() {
            let dx = i == 0 ? -8 : (i == 2 ? 10 : 0)
            L.items.append(Renderer.Item(6, bd.imgs, Int(bxs[i]) + dx, Int(by) + (i == 1 ? -4 : 6) - bd.h / 2, type: g.0, align: Align.center, dw: bd.w, dh: bd.h, sample: g.1))
        }
        L.wxTimeY = 340
        L.wxTimeSmall = true
        return L
    }

    // MARK: Tek kart hava: solda alt alta gün / tarih / ay, sağda çentikli daire içinde saat, altta tek mavi hava kartı

    static func singleWeatherCard(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H), c = bg.ctx
        let e = wxExtra()
        // arka plan: bulanık duvar kâğıdı gibi koyu laciverden açık maviye
        let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [col(14, 18, 30).cgColor, col(40, 60, 100).cgColor, col(110, 140, 190).cgColor] as CFArray, locations: [0, 0.55, 1])!
        c.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: CGFloat(W) * 0.3, y: CGFloat(H)), options: [])
        // saat dairesi: 60 çentik
        let cc = CGPoint(x: 296, y: 112), cr: CGFloat = 88
        c.setLineCap(.round)
        for k in 0..<60 {
            let a = CGFloat(k) * .pi / 30, big = k % 5 == 0
            c.setStrokeColor(UIColor(white: 1, alpha: big ? 0.95 : 0.7).cgColor); c.setLineWidth(big ? 3 : 1.6)
            c.move(to: CGPoint(x: cc.x + sin(a) * (cr - (big ? 10 : 6)), y: cc.y - cos(a) * (cr - (big ? 10 : 6))))
            c.addLine(to: CGPoint(x: cc.x + sin(a) * cr, y: cc.y - cos(a) * cr)); c.strokePath()
        }
        // tek hava kartı
        let card = CGRect(x: 14, y: 232, width: CGFloat(W) - 28, height: 236)
        c.saveGState()
        c.addPath(UIBezierPath(roundedRect: card, cornerRadius: 28).cgPath); c.clip()
        let cg = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [col(40, 110, 220).cgColor, col(30, 80, 190).cgColor] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(cg, start: CGPoint(x: card.minX, y: card.minY), end: CGPoint(x: card.maxX, y: card.maxY), options: [])
        c.restoreGState()
        // başlık: konum oku, (canlı sıcaklık), Maks / Min
        sym(bg, "location.fill", 18, .white, cx: 42, cy: 268)
        if e.hasLoHi { leftText(bg, "Maks \(e.hi)°  Min \(e.lo)°", 2, 26, .white, x: 120, cy: 268) }
        // sütunlar: ŞİMDİ (canlı) + 4 gün (gönderildiği anki tahmin)
        let colW = (card.width - 16) / 5
        func cx(_ i: Int) -> CGFloat { card.minX + 8 + colW * (CGFloat(i) + 0.5) }
        text(bg, "ŞİMDİ", 2, 18, .white, cx: cx(0), cy: 432)
        let cal = Calendar.current
        for (k, f) in e.fc.prefix(4).enumerated() where f.count >= 2 {
            let x = cx(k + 1)
            text(bg, "\(f[1])°", 2, 24, .white, cx: x, cy: 316)
            bg.draw(Weather.icon(Weather.iconFor(f[0], true), 46), Int(x) - 23, 350)
            let dnum = cal.component(.day, from: cal.date(byAdding: .day, value: k + 1, to: Date()) ?? Date())
            text(bg, "\(dnum)", 2, 20, .white, cx: x, cy: 432)
        }
        var L = Renderer.Layout(bg: bg)
        // solda alt alta: gün adı, gün, ay (noktalı)
        let f = Renderer.font(2, 50)
        let dw = Renderer.wordSet(f, Renderer.days.map { $0 + "." }, .white)
        let dd = Renderer.digitSet(f, .white, .white)
        let mw = Renderer.wordSet(f, Renderer.months.map { $0 + "." }, .white)
        L.items.append(Renderer.Item(5, dw.imgs, 26, 28, type: DataType.weekday, sample: Templates.now().dow))
        L.items.append(Renderer.Item(6, dd.imgs, 26, 28 + dw.h + 4, type: DataType.day, dw: dd.w, dh: dd.h, sample: Templates.now().day))
        L.items.append(Renderer.Item(5, mw.imgs, 26, 28 + dw.h + dd.h + 8, type: DataType.month, sample: Templates.now().month))
        // dairenin içinde dijital saat
        let ck = clk(2, 50, 140, .white, .white)
        putClock(&L, ck, Int(cc.y) - 25, x: Int(cc.x) - (4 * ck.dw + ck.cw) / 2)
        // canlı sıcaklık: başlıkta ve ŞİMDİ sütununda (aynı rakamlar)
        let n0 = L.items.count
        let td = Renderer.digitSet(Renderer.font(2, 26), .white, .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let t1 = Renderer.Item(6, td.imgs, 92, 268 - td.h / 2, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 27)
        t1.minus = minus
        L.items.append(t1)
        L.items.append(Renderer.Item(4, [Renderer.textImage(Renderer.font(2, 26), "°", .white)], 93, 268 - td.h / 2))
        let t2 = Renderer.Item(6, td.imgs, Int(cx(0)) + 6, 316 - td.h / 2, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 27)
        t2.minus = minus
        L.items.append(t2)
        L.items.append(Renderer.Item(4, [Renderer.textImage(Renderer.font(2, 24), "°", .white)], Int(cx(0)) + 7, 316 - td.h / 2))
        liveIcon(&L, 46, Int(cx(0)) - 23, 350)
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        L.wxTimeY = 474
        L.wxTimeSmall = true
        return L
    }

    /// "HH:mm" saatine kalan süre: (dakika) — geçmişse ertesi gün
    static func minsUntil(_ hm: String) -> Int? {
        let p = hm.split(separator: ":")
        guard p.count == 2, let h = Int(p[0]), let m = Int(p[1]) else { return nil }
        let cal = Calendar.current, now = Date()
        var d = h * 60 + m - (cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now))
        if d < 0 { d += 1440 }
        return d
    }
    static func durText(_ mins: Int) -> String { mins >= 60 ? "\(mins / 60)SA \(mins % 60)DK" : "\(mins)DK" }

    static func liveTemp(_ L: inout Renderer.Layout, _ size: CGFloat, _ colr: UIColor, x: Int, y: Int, align: Int, deg: String? = "°", degSize: CGFloat? = nil) {
        let k = Renderer.coldScale, cold = k < 1
        let td = Renderer.digitSet(Renderer.font(2, size * k), colr, colr)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(colr.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let n0 = L.items.count
        let t = Renderer.Item(6, td.imgs, x, y - td.h / 2, type: Weather.typeTemp, align: align, dw: td.w, dh: td.h, sample: 21)
        t.minus = minus
        L.items.append(t)
        if let d = deg {
            let dx = align == Align.right ? x + 1 : (align == Align.center ? x + (cold ? 3 * td.w / 2 : td.w) + 1 : x + (cold ? 3 : 2) * td.w + 1)
            L.items.append(Renderer.Item(4, [Renderer.textImage(Renderer.font(2, (degSize ?? size) * k), d, colr)], dx, y - td.h / 2))
        }
        for it in L.items[n0...] { it.tag = "sabit_hava" }
    }

    // MARK: İnfograf ajanda: dünya ve büyük saat, ortada ajanda kartı, altta sıcaklık, yerel saat ve UV

    static func infoAgenda(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let blue = col(80, 150, 255), red = col(255, 59, 48)
        // üst ortada kırmızı etkinlik simgesi
        c.setFillColor(red.cgColor); c.fillEllipse(in: CGRect(x: CGFloat(CX) - 14, y: 12, width: 28, height: 28))
        sym(bg, "chart.bar.fill", 13, .white, cx: CGFloat(CX), cy: 26)
        globe(bg, 76, 126, 52)
        // ajanda kartı: Takvim notlarından yaklaşan ilk not; yoksa "Başka etkinlik yok / Günün boş"
        c.setFillColor(col(22, 22, 26).cgColor)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: 14, y: 196, width: CGFloat(W) - 28, height: 128), cornerRadius: 18).cgPath); c.fillPath()
        var l2 = "Başka etkinlik yok", l3 = "Günün boş"
        if let up = CalMarks.upcoming().first {
            let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM EEEE"
            l2 = CalMarks.types[min(up.1, CalMarks.types.count - 1)].name
            l3 = Calendar.current.isDateInToday(up.0) ? "Bugün" : f.string(from: up.0)
        }
        leftText(bg, l2, 2, 30, .white, x: 30, cy: 266)
        leftText(bg, l3, 2, 28, blue, x: 30, cy: 302)
        // alt üçlü: sıcaklık göstergesi, yerel saat kadranı, UV
        let by: CGFloat = 420
        let gx: [CGFloat] = [78, CGFloat(CX), CGFloat(W) - 78]
        rainbowArc(c, CGPoint(x: gx[0], y: by), 40, 8, from: .pi * 0.72, to: .pi * 2.28)
        rainbowArc(c, CGPoint(x: gx[2], y: by), 40, 8, from: .pi * 0.72, to: .pi * 2.28)
        text(bg, e.uv >= 0 ? "\(e.uv)" : "--", 2, 30, .white, cx: gx[2], cy: by - 4)
        sym(bg, "sun.max.fill", 15, .white, cx: gx[2], cy: by + 28)
        let dc = CGPoint(x: gx[1], y: by)
        for k in 0..<60 {
            let a = CGFloat(k) * .pi / 30, big = k % 5 == 0
            c.setStrokeColor(UIColor(white: 1, alpha: big ? 0.95 : 0.5).cgColor); c.setLineWidth(big ? 2.4 : 1)
            c.move(to: CGPoint(x: dc.x + sin(a) * (big ? 34 : 38), y: dc.y - cos(a) * (big ? 34 : 38))); c.addLine(to: CGPoint(x: dc.x + sin(a) * 42, y: dc.y - cos(a) * 42)); c.strokePath()
        }
        let city = String(e.city.uppercased(with: Locale(identifier: "tr_TR")).prefix(3))
        text(bg, city, 2, 15, .white, cx: dc.x, cy: dc.y + 18)
        var L = Renderer.Layout(bg: bg)
        // sağ üst: kırmızı gün adı ve gün
        let f = Renderer.font(2, 30)
        let dw = Renderer.wordSet(f, Renderer.days, red), dd = Renderer.digitSet(f, red, red)
        L.items.append(Renderer.Item(5, dw.imgs, W - 30 - 2 * dd.w - 8 - dw.w, 44, type: DataType.weekday, sample: Templates.now().dow))
        L.items.append(Renderer.Item(6, dd.imgs, W - 30 - 2 * dd.w, 44, type: DataType.day, dw: dd.w, dh: dd.h, sample: Templates.now().day))
        // büyük saat
        let ck = clk(2, 100, W - 170, .white, .white)
        putClock(&L, ck, 80, x: W - 24 - (4 * ck.dw + ck.cw))
        // kartta canlı tarih satırı (mavi): GÜN, gün AY
        let fb = Renderer.font(1, 30)
        let bw = Renderer.wordSet(fb, Renderer.days.map { $0 + "," }, blue), bd = Renderer.digitSet(fb, blue, blue), bm = Renderer.wordSet(fb, Renderer.months, blue)
        L.items.append(Renderer.Item(5, bw.imgs, 30, 230 - bw.h / 2, type: DataType.weekday, sample: Templates.now().dow))
        L.items.append(Renderer.Item(6, bd.imgs, 30 + bw.w + 8, 230 - bd.h / 2, type: DataType.day, dw: bd.w, dh: bd.h, sample: Templates.now().day))
        L.items.append(Renderer.Item(5, bm.imgs, 30 + bw.w + 8 + 2 * bd.w + 8, 230 - bm.h / 2, type: DataType.month, sample: Templates.now().month))
        // sol gösterge: canlı sıcaklık
        liveTemp(&L, 30, .white, x: Int(gx[0]), y: Int(by) - 2, align: Align.center, deg: nil)
        // yerel saat ibreleri (küçük kadranda)
        let hb = Analog.handImage(4, 22, 0, .white, outline: false), mb = Analog.handImage(3, 32, 0, col(255, 160, 40), outline: false)
        let cal = Calendar(identifier: .gregorian), d = Date()
        let h = cal.component(.hour, from: d) % 12, m = cal.component(.minute, from: d)
        for (b, py, ty, a) in [(hb, 22, DataType.handHour, h * 30 + m / 2), (mb, 32, DataType.handMinute, m * 6)] {
            Analog.addHand(&L, b, b.w / 2, py, ty, a)
            L.items.last!.x = Int(dc.x); L.items.last!.y = Int(dc.y)
        }
        L.wxTimeY = 352
        L.wxTimeSmall = true
        return L
    }

    // MARK: İnfograf analog: dakika halkalı analog kadran, köşelerde gün batımı / doğumu, adım çubuğu, ay ve halkalar; içte saat, sıcaklık, UV, rüzgâr

    static func infographAnalog(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let cen = CGPoint(x: CGFloat(CX), y: CGFloat(CY)), orange = col(255, 160, 40)
        // dakika halkası
        for k in 0..<60 {
            let a = CGFloat(k) * .pi / 30, big = k % 5 == 0
            c.setStrokeColor(UIColor(white: 1, alpha: big ? 1 : 0.55).cgColor); c.setLineWidth(big ? 4 : 1.6)
            let r0: CGFloat = big ? 150 : 158
            c.move(to: CGPoint(x: cen.x + sin(a) * r0, y: cen.y - cos(a) * r0)); c.addLine(to: CGPoint(x: cen.x + sin(a) * 166, y: cen.y - cos(a) * 166)); c.strokePath()
        }
        // köşe yazıları (kavisli): gün batımı ve gün doğumu, kalan süre
        if let ms = minsUntil(e.set) {
            arcText(bg, "\(e.set), \(durText(ms))", cx: cen.x, cy: cen.y, r: 186, deg: -142, size: 17, color: orange)
        }
        sym(bg, "sunset.fill", 20, orange, cx: 30, cy: 90)
        if let mr = minsUntil(e.rise) {
            arcText(bg, "\(e.rise), \(durText(mr))", cx: cen.x, cy: cen.y, r: 184, deg: 90, size: 17, color: col(160, 230, 255))
        }
        // ay (sol alt)
        let moon = CGPoint(x: 34, y: CGFloat(H) - 34)
        c.setFillColor(col(225, 225, 220).cgColor); c.fillEllipse(in: CGRect(x: moon.x - 18, y: moon.y - 18, width: 36, height: 36))
        c.setFillColor(col(190, 190, 185).cgColor)
        for (dx, dy, r) in [(-6.0, -5.0, 4.0), (5.0, 3.0, 5.0), (-3.0, 8.0, 3.0)] as [(CGFloat, CGFloat, CGFloat)] { c.fillEllipse(in: CGRect(x: moon.x + dx - r, y: moon.y + dy - r, width: 2 * r, height: 2 * r)) }
        // üst: zamanlayıcı simgesi ve adım çubuğunun izi
        sym(bg, "timer", 20, orange, cx: CGFloat(CX), cy: 20)
        c.setLineCap(.round); c.setLineWidth(9); c.setStrokeColor(orange.withAlphaComponent(0.25).cgColor)
        c.addArc(center: cen, radius: 196, startAngle: -.pi / 2 - 0.42, endAngle: -.pi / 2 + 0.52, clockwise: false); c.strokePath()
        // içteki küçük kadranlar: sıcaklık (gökkuşağı), UV (mavi), rüzgâr (lacivert daire)
        let tc = CGPoint(x: 284, y: 180), uc = CGPoint(x: 140, y: 312), wc = CGPoint(x: 272, y: 324)
        rainbowArc(c, tc, 34, 7, from: .pi * 0.72, to: .pi * 2.28)
        c.setLineCap(.round); c.setLineWidth(7)
        c.setStrokeColor(col(40, 160, 230).withAlphaComponent(0.3).cgColor)
        c.addArc(center: uc, radius: 34, startAngle: .pi * 0.72, endAngle: .pi * 2.28, clockwise: false); c.strokePath()
        if e.uv >= 0 {
            c.setStrokeColor(col(40, 180, 240).cgColor)
            c.addArc(center: uc, radius: 34, startAngle: .pi * 0.72, endAngle: .pi * 0.72 + .pi * 1.56 * min(1, CGFloat(e.uv) / 11), clockwise: false); c.strokePath()
        }
        text(bg, e.uv >= 0 ? "\(e.uv)" : "-", 2, 32, .white, cx: uc.x, cy: uc.y - 2)
        text(bg, "UV", 2, 12, col(40, 180, 240), cx: uc.x, cy: uc.y + 26)
        c.setFillColor(col(20, 30, 60).cgColor); c.fillEllipse(in: CGRect(x: wc.x - 36, y: wc.y - 36, width: 72, height: 72))
        text(bg, e.wdir.isEmpty ? "--" : e.wdir, 2, 15, col(120, 170, 255), cx: wc.x, cy: wc.y - 20)
        text(bg, e.wind >= 0 ? "\(e.wind)" : "-", 2, 28, .white, cx: wc.x, cy: wc.y + 2)
        text(bg, "KM/SA", 2, 11, .white, cx: wc.x, cy: wc.y + 24)
        // sağ alt: halka noktaları (kalori • pil • nabız)
        let dots = CGPoint(x: CGFloat(W) - 96, y: CGFloat(H) - 22)
        c.setFillColor(UIColor(white: 1, alpha: 0.6).cgColor)
        c.fillEllipse(in: CGRect(x: dots.x - 22, y: dots.y - 2, width: 4, height: 4)); c.fillEllipse(in: CGRect(x: dots.x + 18, y: dots.y - 2, width: 4, height: 4))
        var L = Renderer.Layout(bg: bg)
        // adım çubuğu (canlı) ve adım sayısı
        let frames: [Bitmap] = (0...10).map { i in
            let b = Bitmap(W, 90)
            if i > 0 {
                b.ctx.setLineCap(.round); b.ctx.setLineWidth(9); b.ctx.setStrokeColor(orange.cgColor)
                let a0 = -CGFloat.pi / 2 - 0.42, a1 = a0 + 0.94 * CGFloat(i) / 10
                b.ctx.addArc(center: CGPoint(x: cen.x, y: cen.y - 30), radius: 196, startAngle: a0, endAngle: a1, clockwise: false); b.ctx.strokePath()
            }
            return b
        }
        L.items.append(Renderer.Item(5, frames, 0, 30, type: Templates.gaugeSteps, sample: 7))
        let sd = Renderer.digitSet(Renderer.font(2, 20), orange, orange)
        L.items.append(Renderer.Item(6, sd.imgs, 112, 86 - sd.h / 2, type: DataType.steps, align: Align.right, dw: sd.w, dh: sd.h, sample: 1000))
        // içte dijital saat
        let ck = clk(2, 34, 130, .white, .white)
        putClock(&L, ck, 168, x: 84)
        // sıcaklık (gökkuşağı yayında)
        liveTemp(&L, 32, .white, x: Int(tc.x), y: Int(tc.y) - 2, align: Align.center, deg: nil)
        // sağ alt halkalar ve sayılar
        let rc = CGPoint(x: CGFloat(W) - 36, y: CGFloat(H) - 64)
        for (sz, colr, ty) in [(46, col(255, 40, 90), Templates.gaugeSteps), (28, col(150, 255, 0), Templates.gaugeBattery)] {
            let k0 = L.items.count
            L.items.append(Renderer.Item(4, [ringTrack(sz, 7, colr.withAlphaComponent(0.25))], Int(rc.x) - sz / 2, Int(rc.y) - sz / 2))
            L.items.append(Renderer.Item(5, fullRing(sz, 7, colr, .clear), Int(rc.x) - sz / 2, Int(rc.y) - sz / 2, type: ty, sample: 7))
            for it in L.items[k0...] { it.tag = "sabit_halka" }
        }
        let nf = Renderer.font(2, 18)
        for (i, g) in [(DataType.kcal, col(255, 70, 100), 402), (DataType.battery, col(150, 255, 0), 23), (DataType.heart, col(80, 220, 255), 8)].enumerated() {
            let nd = Renderer.digitSet(nf, g.1, g.1)
            L.items.append(Renderer.Item(6, nd.imgs, Int(dots.x) - 40 + i * 40, Int(dots.y) - nd.h / 2, type: g.0, align: Align.center, dw: nd.w, dh: nd.h, sample: g.2))
        }
        // ibreler: beyaz akrep ve yelkovan, kırmızı saniye
        hands(&L, hour: baton(12, 86, 18, .white), hourLen: 86, minute: baton(10, 136, 20, .white), minuteLen: 136,
              second: needle(156, 30, col(255, 59, 48), 2), secondLen: 156, cap: col(255, 59, 48))
        L.wxTimeY = 206
        L.wxTimeSmall = true
        return L
    }

    // MARK: Galata gecesi: kullanıcının fotoğrafı (dolunay önünde Galata Kulesi) arka planda; altın rengi saat ve bilgiler gökyüzünde

    static func galataNight(_ s: Design) -> Renderer.Layout {
        let bg = black()
        if let img = UIImage(named: "galata_bg.png")?.cgImage {
            bg.draw(img, CGRect(x: 0, y: 0, width: W, height: H))
        }
        let gold = col(240, 198, 125), soft = col(225, 205, 170)
        sym(bg, "shoeprints.fill", 16, gold, cx: CGFloat(W) - 22, cy: 470)
        var L = Renderer.Layout(bg: bg)
        // üstte altın saat (kulenin tepesinin üstünde, yıldızlı gökyüzünde)
        let ck = clk(2, 80, 300, gold, gold)
        putClock(&L, ck, 4)
        // sol gökyüzü: gün adı, gün, ay alt alta
        let dw = Renderer.wordSet(Renderer.font(2, 24), Renderer.days, soft)
        let dd = Renderer.digitSet(Renderer.font(2, 46), gold, gold)
        let mw = Renderer.wordSet(Renderer.font(2, 24), Renderer.months, soft)
        L.items.append(Renderer.Item(5, dw.imgs, 16, 170, type: DataType.weekday, sample: Templates.now().dow))
        L.items.append(Renderer.Item(6, dd.imgs, 14, 170 + dw.h + 2, type: DataType.day, dw: dd.w, dh: dd.h, sample: Templates.now().day))
        L.items.append(Renderer.Item(5, mw.imgs, 16, 170 + dw.h + dd.h + 4, type: DataType.month, sample: Templates.now().month))
        // sağ gökyüzü: canlı hava simgesi ve sıcaklık
        let n0 = L.items.count
        liveIcon(&L, 44, W - 62, 170)
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        liveTemp(&L, 32, gold, x: W - 30, y: 244, align: Align.right)
        // altta: solda pil, sağda adım
        let sd = Renderer.digitSet(Renderer.font(2, 22), soft, soft)
        Templates.pctNumber(&L, sd, Renderer.textImage(Renderer.font(2, 18), "%", soft), 16 + 3 * sd.w, 470 - sd.h / 2, DataType.battery, 85)
        L.items.append(Renderer.Item(6, sd.imgs, W - 36, 470 - sd.h / 2, type: DataType.steps, align: Align.right, dw: sd.w, dh: sd.h, sample: 6240))
        L.wxTimeY = 96
        L.wxTimeSmall = true
        return L
    }

    // MARK: Fiorino: kullanıcının aracı (beyaz Fiorino) altta, gece lacivert arka plan; üstte saat, tarih, hava, pil ve adım

    static func fiorinoFace(_ s: Design) -> Renderer.Layout {
        let bg = black()
        if let img = UIImage(named: "fiorino_bg.png")?.cgImage {
            bg.draw(img, CGRect(x: 0, y: 0, width: W, height: H))
        }
        let soft = UIColor(white: 0.85, alpha: 1), green = col(80, 220, 110)
        sym(bg, "bolt.fill", 16, green, cx: CGFloat(W) - 24, cy: 196)
        sym(bg, "shoeprints.fill", 16, soft, cx: CGFloat(CX) - 46, cy: 196)
        var L = Renderer.Layout(bg: bg)
        // büyük saat
        let ck = clk(2, 100, 330, .white, .white)
        putClock(&L, ck, 20)
        // tarih: gün adı, gün, ay (ortalı)
        let f = Renderer.font(2, 26)
        let dw = Renderer.wordSet(f, Renderer.days, soft), dd = Renderer.digitSet(f, .white, .white), mw = Renderer.wordSet(f, Renderer.months, soft)
        let tw = dw.w + 10 + 2 * dd.w + 10 + mw.w, x0 = CX - tw / 2
        L.items.append(Renderer.Item(5, dw.imgs, x0, 132, type: DataType.weekday, sample: Templates.now().dow))
        L.items.append(Renderer.Item(6, dd.imgs, x0 + dw.w + 10, 132 + (dw.h - dd.h) / 2, type: DataType.day, dw: dd.w, dh: dd.h, sample: Templates.now().day))
        L.items.append(Renderer.Item(5, mw.imgs, x0 + dw.w + 20 + 2 * dd.w, 132, type: DataType.month, sample: Templates.now().month))
        // hava (sol), adım (orta), pil (sağ)
        let n0 = L.items.count
        liveIcon(&L, 38, 18, 177)
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        liveTemp(&L, 28, .white, x: 60, y: 196, align: Align.left)
        let sd = Renderer.digitSet(Renderer.font(2, 24), .white, .white)
        L.items.append(Renderer.Item(6, sd.imgs, CX - 32, 196 - sd.h / 2, type: DataType.steps, dw: sd.w, dh: sd.h, sample: 6240))
        Templates.pctNumber(&L, sd, Renderer.textImage(Renderer.font(2, 20), "%", .white), W - 56, 196 - sd.h / 2, DataType.battery, 85)
        L.wxTimeY = 220
        L.wxTimeSmall = true
        return L
    }
}
