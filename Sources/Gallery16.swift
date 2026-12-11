import UIKit

/// Tema galerisi, on altıncı paket: kullanıcının gönderdiği iki örnek kadranın Türkçe, °C uyarlaması. Design: Ali Kıyak
/// Not: saat saniyeyi ve ÖÖ/ÖS'yi sayı olarak gösteremiyor (formatta yok), saat 24 saatlik; o köşe boş bırakılıp saat ortalandı.
extension Gallery {
    static let extra15: [(String, String, Build)] = [
        ("Turuncu çift pil", "Canlı hava", { orangeTwinBattery($0) }),
        ("Mavi halka hava", "Canlı hava", { blueRingWeather($0) }),
        ("Nabız ve halkalar", "Dijital", { pulseRings($0) }),
    ]

    static let fullDaysTitle = ["Pzt,", "Sal,", "Çar,", "Per,", "Cum,", "Cmt,", "Paz,"]
    static let fullMonthsTitle = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]
    static let fullDaysUpper = ["PAZARTESİ,", "SALI,", "ÇARŞAMBA,", "PERŞEMBE,", "CUMA,", "CUMARTESİ,", "PAZAR,"]
    static let fullMonthsUpper = ["OCAK", "ŞUBAT", "MART", "NİSAN", "MAYIS", "HAZİRAN", "TEMMUZ", "AĞUSTOS", "EYLÜL", "EKİM", "KASIM", "ARALIK"]

    /// Kelime seti: hepsi aynı genişlikte, yazı sola (left) ya da sağa dayalı
    static func sideWords(_ f: UIFont, _ words: [String], _ color: UIColor, left: Bool) -> (imgs: [Bitmap], w: Int, h: Int) {
        let gb = Renderer.glyphBounds(f, "ÇĞİŞÜAĞ")
        var mw: CGFloat = 0
        for w in words { mw = max(mw, Renderer.advance(f, w)) }
        let ww = Int(ceil(mw)) + 6, wh = Int(ceil(gb.height)) + 8
        let base = 4 + gb.maxY
        let imgs: [Bitmap] = words.map { w in
            let b = Bitmap(ww, wh)
            Renderer.drawText(b, w, f, left ? 2 : CGFloat(ww) - 2 - Renderer.advance(f, w), base, color)
            return b
        }
        return (imgs, ww, wh)
    }

    /// "Gün, 11 Ay" satırı: gün adı sağa dayalı, gün sayısı ortada, ay sola dayalı; bugünkü haliyle ortalanır
    static func dateLine(_ L: inout Renderer.Layout, days: [String], months: [String], font: Int, size: CGFloat, color: UIColor, cy: Int) {
        let f = Renderer.font(font, size)
        let t = Templates.now()
        let dw = sideWords(f, days, color, left: false)
        let mw = sideWords(f, months, color, left: true)
        let nd = Renderer.digitSet(f, color, color)
        let gap = Int(Renderer.advance(f, " "))
        let dayW = Int(Renderer.advance(f, days[t.dow])), monW = Int(Renderer.advance(f, months[t.month]))
        let numW = t.day < 10 ? nd.w : 2 * nd.w
        let total = dayW + gap + numW + gap + monW
        let numCx = CX - total / 2 + dayW + gap + numW / 2
        L.items.append(Renderer.Item(5, dw.imgs, numCx - nd.w - gap - dw.w + 2, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, nd.imgs, numCx, cy - nd.h / 2, type: DataType.day, align: Align.center, dw: nd.w, dh: nd.h, sample: t.day))
        L.items.append(Renderer.Item(5, mw.imgs, numCx + nd.w + gap - 2, cy - mw.h / 2, type: DataType.month, sample: t.month))
    }

    /// Canlı sıcaklık (sağa dayalı sayı) ve ardından sabit "°C"
    static func liveTempC(_ L: inout Renderer.Layout, font: Int, size: CGFloat, unitSize: CGFloat, color: UIColor, x: Int, cy: Int) {
        let td = Renderer.digitSet(Renderer.font(font, size), color, color)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(color.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let right = x + 2 * td.w
        let t = Renderer.Item(6, td.imgs, right, cy - td.h / 2, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 24)
        t.minus = minus
        L.items.append(t)
        let u = Renderer.textImage(Renderer.font(font, unitSize), "°C", color)
        L.items.append(Renderer.Item(4, [u], right + 1, cy - td.h / 2 + 2))
    }

    /// Dikey pil simgesi: üstte uç, içinde üç bölme (seviyeye göre dolu)
    static func verticalBattery(_ w: Int, _ h: Int, _ color: UIColor, level: CGFloat) -> Bitmap {
        let b = Bitmap(w, h), c = b.ctx
        let capH = CGFloat(h) * 0.1
        let body = CGRect(x: 1.5, y: capH + 1.5, width: CGFloat(w) - 3, height: CGFloat(h) - capH - 3)
        c.setFillColor(color.cgColor)
        c.fill(CGRect(x: CGFloat(w) * 0.3, y: 0.5, width: CGFloat(w) * 0.4, height: capH + 1))
        c.setStrokeColor(color.cgColor); c.setLineWidth(2)
        c.addPath(UIBezierPath(roundedRect: body, cornerRadius: 2.5).cgPath); c.strokePath()
        let n = Int((level * 3).rounded())
        let inner = body.insetBy(dx: 3, dy: 3)
        let segH = (inner.height - 4) / 3
        for k in 0..<max(0, min(3, n)) {
            let y = inner.maxY - CGFloat(k + 1) * segH - CGFloat(k) * 2
            c.fill(CGRect(x: inner.minX, y: y, width: inner.width, height: segH))
        }
        return b
    }

    /// Turuncu ay: turuncu çerçeve, aydınlık kısım turuncu dolu (gönderildiği günün evresi)
    static func orangeMoon(_ size: Int, _ p: Double, _ color: UIColor) -> Bitmap {
        let b = Bitmap(size, size), c = b.ctx
        let r = CGFloat(size) / 2 - 2
        let k = CGFloat(cos(2 * .pi * p))
        c.setFillColor(color.cgColor)
        for yy in 0..<Int(r * 2) {
            let ny = (CGFloat(yy) + 0.5 - r) / r
            let w = sqrt(max(0, 1 - ny * ny))
            let (a, z): (CGFloat, CGFloat) = p < 0.5 ? (w * k, w) : (-w, -w * k)
            if z > a { c.fill(CGRect(x: 2 + r + a * r, y: 2 + CGFloat(yy), width: (z - a) * r, height: 1)) }
        }
        c.setStrokeColor(color.cgColor); c.setLineWidth(2.5)
        c.strokeEllipse(in: CGRect(x: 2, y: 2, width: r * 2, height: r * 2))
        return b
    }

    /// İlk bulunan SF simgesini çizer (eski iOS'ta olmayan simgeler için yedekli)
    static func symAny(_ b: Bitmap, _ names: [String], _ size: CGFloat, _ color: UIColor, cx: CGFloat, cy: CGFloat) {
        for n in names where UIImage(systemName: n) != nil {
            sym(b, n, size, color, cx: cx, cy: cy); return
        }
    }

    // MARK: Turuncu çift pil: üstte hava, telefon ve saat pili ortada ay, dev saat, turuncu tarih

    static func orangeTwinBattery(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let or = col(255, 165, 20)
        let small = Renderer.font(2, 17)
        // telefon pili (gönderirken)
        let pb = phoneBattery()
        bg.draw(verticalBattery(18, 30, .white, level: CGFloat(pb ?? 0) / 100), 84, 157)
        leftText(bg, pb.map { "%\($0)" } ?? "%--", 2, 17, .white, x: 112, cy: 162)
        leftText(bg, "Telefon", 2, 17, .white, x: 112, cy: 184)
        // ay
        bg.draw(orangeMoon(38, moonPhase(), or), CX - 19, 153)
        // saat yazısı
        leftText(bg, "Saat", 2, 17, .white, x: 268, cy: 184)
        var L = Renderer.Layout(bg: bg)
        // hava: canlı simge ve sıcaklık
        let n0 = L.items.count
        liveIcon(&L, 34, 146, 99)
        liveTempC(&L, font: 0, size: 44, unitSize: 40, color: .white, x: 184, cy: 116)
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        // saat pili: canlı dikey simge ve yüzde
        let k0 = L.items.count
        let frames = (0...10).map { i in verticalBattery(18, 30, i <= 2 ? col(255, 70, 60) : .white, level: CGFloat(i) / 10) }
        L.items.append(Renderer.Item(5, frames, 310, 157, type: Templates.gaugeBattery, sample: 7))
        let pct = Renderer.textImage(small, "%", .white)
        let bd = Renderer.digitSet(small, .white, .white)
        L.items.append(Renderer.Item(4, [pct], 266, 162 - pct.h / 2))
        L.items.append(Renderer.Item(6, bd.imgs, 266 + pct.w - 2, 162 - bd.h / 2, type: DataType.battery, align: Align.left, dw: bd.w, dh: bd.h, sample: 66))
        for it in L.items[k0...] { it.tag = "sabit_pil" }
        // dev saat (dar kalın)
        let ck = clk(0, 118, W - 60, .white, .white)
        putClock(&L, ck, 214)
        // turuncu tarih
        dateLine(&L, days: fullDaysTitle, months: fullMonthsTitle, font: 2, size: 28, color: or, cy: 384)
        L.wxTimeY = 430
        L.wxTimeSmall = true
        return L
    }

    // MARK: Mavi halka hava: mavi degrade halka, şehir ve hava, iki çizgi arasında büyük saat ve tarih, altta pil, adım, nabız

    static func blueRingWeather(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let blue = col(110, 160, 255)
        // kenar halkası: soldaki parlak uçtan geriye doğru solan mavi
        let cen = CGPoint(x: CGFloat(CX), y: 251), R: CGFloat = 197, lw: CGFloat = 10
        let start: CGFloat = 215, end: CGFloat = 535, steps = 160
        c.setLineCap(.butt); c.setLineWidth(lw)
        for i in 0..<steps {
            let t = CGFloat(i) / CGFloat(steps - 1)
            let a0 = (start + (end - start) * CGFloat(i) / CGFloat(steps)) * .pi / 180
            let a1 = (start + (end - start) * CGFloat(i + 1) / CGFloat(steps)) * .pi / 180 + 0.004
            let k = pow(t, 1.3)
            c.setStrokeColor(UIColor(red: (20 + 40 * k) / 255, green: (40 + 120 * k) / 255, blue: (90 + 165 * k) / 255, alpha: 0.25 + 0.75 * k).cgColor)
            c.addArc(center: cen, radius: R, startAngle: a0, endAngle: a1, clockwise: false); c.strokePath()
        }
        let ha = end * .pi / 180
        c.setFillColor(col(60, 160, 255).cgColor)
        c.fillEllipse(in: CGRect(x: cen.x + cos(ha) * R - lw / 2, y: cen.y + sin(ha) * R - lw / 2, width: lw, height: lw))
        // şehir
        text(bg, e.city, 2, 17, blue, cx: CGFloat(CX), cy: 86)
        // en yüksek / en düşük (gönderirken)
        if e.hasLoHi {
            leftText(bg, "Yüksek \(e.hi)°C", 2, 16, .white, x: 236, cy: 111)
            leftText(bg, "Düşük \(e.lo)°C", 2, 16, .white, x: 236, cy: 133)
        }
        // çizgiler
        c.setStrokeColor(blue.cgColor); c.setLineWidth(2)
        c.move(to: CGPoint(x: 56, y: 184)); c.addLine(to: CGPoint(x: 354, y: 184)); c.strokePath()
        c.move(to: CGPoint(x: 54, y: 334)); c.addLine(to: CGPoint(x: 352, y: 334)); c.strokePath()
        // alt simgeler: adım ayakkabısı, nabız çizgili kalp
        let xs: [CGFloat] = [125, CGFloat(CX), 287]
        let iy: CGFloat = 364
        symAny(bg, ["shoe.fill", "shoeprints.fill", "figure.walk"], 26, .white, cx: xs[1], cy: iy)
        sym(bg, "heart.fill", 28, .white, cx: xs[2], cy: iy)
        c.setStrokeColor(UIColor.black.cgColor); c.setLineWidth(2.2); c.setLineJoin(.round); c.setLineCap(.round)
        let hx = xs[2], hy = iy - 1
        c.move(to: CGPoint(x: hx - 14, y: hy)); c.addLine(to: CGPoint(x: hx - 5, y: hy)); c.addLine(to: CGPoint(x: hx - 2, y: hy - 7))
        c.addLine(to: CGPoint(x: hx + 2, y: hy + 7)); c.addLine(to: CGPoint(x: hx + 5, y: hy)); c.addLine(to: CGPoint(x: hx + 14, y: hy)); c.strokePath()

        var L = Renderer.Layout(bg: bg)
        // hava: canlı simge, sıcaklık ve durum yazısı
        let n0 = L.items.count
        liveIcon(&L, 52, 96, 114)
        liveTempC(&L, font: 2, size: 26, unitSize: 28, color: .white, x: 160, cy: 128)   // alttaki sayılarla aynı rakamlar: resim sayısı düşük kalsın (fazlası saatte siyah ekran)
        let words = sideWords(Renderer.font(2, 21), Weather.names, blue, left: true)
        L.items.append(Renderer.Item(5, words.imgs, 156, 160 - words.h / 2, type: Weather.typeIcon, sample: 11))
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        // büyük saat
        let ck = clk(2, 80, W - 110, .white, .white)
        putClock(&L, ck, 201)
        // tarih
        dateLine(&L, days: fullDaysUpper, months: fullMonthsUpper, font: 2, size: 21, color: blue, cy: 310)
        // pil: canlı simge (saat pil seviyesine göre dolar) ve yüzde
        let nd = Renderer.digitSet(Renderer.font(2, 26), .white, .white)
        let k0 = L.items.count
        L.items.append(Renderer.Item(4, [Renderer.icon(2, 34, .white)], Int(xs[0]) - 17, Int(iy) - 17))
        let pct = Renderer.textImage(Renderer.font(2, 20), "%", .white)
        let px = Int(xs[0]) - (pct.w + 2 * nd.w) / 2
        L.items.append(Renderer.Item(4, [pct], px, 396 - pct.h / 2))
        L.items.append(Renderer.Item(6, nd.imgs, px + pct.w - 2, 396 - nd.h / 2, type: DataType.battery, align: Align.left, dw: nd.w, dh: nd.h, sample: 100))
        for it in L.items[k0...] { it.tag = "sabit_pil" }
        // adım ve nabız
        L.items.append(Renderer.Item(6, nd.imgs, Int(xs[1]), 396 - nd.h / 2, type: DataType.steps, align: Align.center, dw: nd.w, dh: nd.h, sample: 6240))
        L.items.append(Renderer.Item(6, nd.imgs, Int(xs[2]), 396 - nd.h / 2, type: DataType.heart, align: Align.center, dw: nd.w, dh: nd.h, sample: 91))
        L.wxTimeY = 420
        L.wxTimeSmall = true
        return L
    }

    /// Altı açık halka (sol alttan saat yönünde sağ alta), renk geçişli dolgu: 11 kare
    static func openRingFrames(_ d: Int, _ lw: CGFloat, _ c0: UIColor, _ c1: UIColor, _ track: UIColor) -> [Bitmap] {
        let cen = CGPoint(x: CGFloat(d) / 2, y: CGFloat(d) / 2), r = CGFloat(d) / 2 - lw / 2 - 2
        let a0 = CGFloat.pi * 0.75, span = CGFloat.pi * 1.5
        var r0: CGFloat = 0, g0: CGFloat = 0, b0: CGFloat = 0, r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, al: CGFloat = 0
        c0.getRed(&r0, green: &g0, blue: &b0, alpha: &al); c1.getRed(&r1, green: &g1, blue: &b1, alpha: &al)
        return (0...10).map { f in
            let b = Bitmap(d, d), c = b.ctx
            c.setLineWidth(lw); c.setLineCap(.round)
            c.setStrokeColor(track.cgColor); c.addArc(center: cen, radius: r, startAngle: a0, endAngle: a0 + span, clockwise: false); c.strokePath()
            if f > 0 {
                let end = span * CGFloat(f) / 10, n = 40 * f
                c.setLineCap(.butt)
                for i in 0..<n {
                    let t = CGFloat(i) / CGFloat(max(1, n - 1))
                    let rr: CGFloat = r0 + (r1 - r0) * t
                    let gg: CGFloat = g0 + (g1 - g0) * t
                    let bb: CGFloat = b0 + (b1 - b0) * t
                    c.setStrokeColor(UIColor(red: rr, green: gg, blue: bb, alpha: 1).cgColor)
                    let s0 = a0 + end * CGFloat(i) / CGFloat(n), s1 = a0 + end * CGFloat(i + 1) / CGFloat(n) + 0.01
                    c.addArc(center: cen, radius: r, startAngle: s0, endAngle: s1, clockwise: false); c.strokePath()
                }
                // yuvarlak uçlar
                for (a, cc) in [(a0, c0), (a0 + end, c1)] {
                    c.setFillColor(cc.cgColor)
                    c.fillEllipse(in: CGRect(x: cen.x + cos(a) * r - lw / 2, y: cen.y + sin(a) * r - lw / 2, width: lw, height: lw))
                }
            }
            return b
        }
    }

    // MARK: Nabız ve halkalar: üstte büyük saat ve tarih, ortada büyük kalp ve canlı nabız, altta adım halkası, kalori dairesi, pil halkası

    static func pulseRings(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let red = col(240, 70, 50)
        // ortadaki büyük kalp
        sym(bg, "heart.fill", 70, red, cx: 112, cy: 262)
        leftText(bg, "nabız", 2, 20, col(150, 150, 150), x: 178, cy: 312)
        // altında hafif nabız çizgisi ve eksen (örnekteki grafiğin havası)
        let base: CGFloat = 352
        c.setStrokeColor(UIColor(white: 1, alpha: 0.35).cgColor); c.setLineWidth(1.5)
        c.move(to: CGPoint(x: 24, y: base)); c.addLine(to: CGPoint(x: 386, y: base)); c.strokePath()
        for k in 0...12 {
            let x = 24 + CGFloat(k) * 362 / 12
            c.move(to: CGPoint(x: x, y: base)); c.addLine(to: CGPoint(x: x, y: base + (k % 6 == 0 ? 6 : 3))); c.strokePath()
        }
        var pts: [CGPoint] = []
        var seed: UInt32 = 7
        for i in 0...120 {
            seed = seed &* 1103515245 &+ 12345
            let n = CGFloat((seed >> 16) & 0xFF) / 255
            let x = 24 + CGFloat(i) * 362 / 120
            var y: CGFloat = base - 14 - n * 10
            if (i / 3) % 13 == 0 { y = base - 22 - n * 14 }
            pts.append(CGPoint(x: x, y: y))
        }
        let area = CGMutablePath(); area.move(to: CGPoint(x: 24, y: base)); area.addLines(between: pts); area.addLine(to: CGPoint(x: 386, y: base)); area.closeSubpath()
        c.saveGState(); c.addPath(area); c.clip()
        let gc0: CGColor = col(200, 40, 20).withAlphaComponent(0.55).cgColor
        let gc1: CGColor = col(80, 10, 5).withAlphaComponent(0.2).cgColor
        let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [gc0, gc1] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(grad, start: CGPoint(x: 0, y: base - 40), end: CGPoint(x: 0, y: base), options: [])
        c.restoreGState()
        c.setStrokeColor(col(255, 90, 60).cgColor); c.setLineWidth(1.6); c.setLineJoin(.round)
        c.addLines(between: pts); c.strokePath()
        // alt simgeler ve yazılar
        let xs = [84, CX, 326], ry = 432, d = 96
        c.setFillColor(col(70, 18, 14).cgColor)
        c.fillEllipse(in: CGRect(x: xs[1] - d / 2 + 4, y: ry - d / 2 + 4, width: d - 8, height: d - 8))
        sym(bg, "figure.walk", 18, col(255, 110, 120), cx: CGFloat(xs[0]), cy: CGFloat(ry - 18))
        sym(bg, "flame.fill", 18, col(255, 120, 60), cx: CGFloat(xs[1]), cy: CGFloat(ry - 18))
        sym(bg, "battery.75", 20, col(90, 190, 255), cx: CGFloat(xs[2]), cy: CGFloat(ry - 18))
        text(bg, "adım", 2, 14, col(170, 170, 170), cx: CGFloat(xs[0]), cy: CGFloat(ry + 30))
        text(bg, "kcal", 2, 14, col(170, 170, 170), cx: CGFloat(xs[1]), cy: CGFloat(ry + 30))
        text(bg, "pil", 2, 14, col(170, 170, 170), cx: CGFloat(xs[2]), cy: CGFloat(ry + 30))

        var L = Renderer.Layout(bg: bg)
        // büyük saat ve tarih
        let ck = clk(2, 100, W - 80, .white, .white)
        putClock(&L, ck, 40)
        dateLine(&L, days: fullDaysTitle, months: fullMonthsTitle, font: 2, size: 24, color: col(190, 190, 190), cy: 168)
        // canlı nabız (büyük)
        let hd = Renderer.digitSet(Renderer.font(0, 84), .white, .white)
        L.items.append(Renderer.Item(6, hd.imgs, 172, 262 - hd.h / 2, type: DataType.heart, align: Align.left, dw: hd.w, dh: hd.h, sample: 72))
        // halkalar: adım (kırmızı), pil (mavi)
        let st = Renderer.Item(5, openRingFrames(d, 10, col(255, 80, 110), col(200, 40, 50), col(70, 18, 22)), xs[0] - d / 2, ry - d / 2, type: Templates.gaugeSteps, sample: 7)
        let bt = Renderer.Item(5, openRingFrames(d, 10, col(30, 110, 255), col(60, 200, 240), col(14, 36, 70)), xs[2] - d / 2, ry - d / 2, type: Templates.gaugeBattery, sample: 8)
        st.tag = "sabit_halka"; bt.tag = "sabit_halka"
        L.items.append(st); L.items.append(bt)
        // halkaların içindeki canlı sayılar (tek rakam seti)
        let sd = Renderer.digitSet(Renderer.font(2, 20), .white, .white)
        for (x, ty, smp) in [(xs[0], DataType.steps, 6240), (xs[1], DataType.kcal, 210), (xs[2], DataType.battery, 85)] {
            L.items.append(Renderer.Item(6, sd.imgs, x, ry + 6 - sd.h / 2, type: ty, align: Align.center, dw: sd.w, dh: sd.h, sample: smp))
        }
        return L
    }
}
