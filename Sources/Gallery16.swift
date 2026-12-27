import UIKit

/// Tema galerisi, on altıncı paket: kullanıcının gönderdiği iki örnek kadranın Türkçe, °C uyarlaması. Design: Ali Kıyak
/// Not: saat saniyeyi ve ÖÖ/ÖS'yi sayı olarak gösteremiyor (formatta yok), saat 24 saatlik; o köşe boş bırakılıp saat ortalandı.
extension Gallery {
    static let extra15: [(String, String, Build)] = [
        ("Turuncu çift pil", "Canlı hava", { orangeTwinBattery($0) }),
        ("Mavi halka hava", "Canlı hava", { blueRingWeather($0) }),
        ("Nabız ve halkalar", "Dijital", { pulseRings($0) }),
        ("Analog takvim", "Apple tarzı", { analogCalendar($0) }),
        ("Haftalık ajanda", "Canlı hava", { weekAgenda($0) }),
        ("Birlik ışıkları", "Apple tarzı", { unityLights($0) }),
        ("İnfograf canlı", "Canlı hava", { infographLive($0) }),
        ("Modüler hava grafiği", "Canlı hava", { modWxGraph($0) }),
        ("Modüler ajanda", "Canlı hava", { modAgenda($0) }),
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
        let full = Renderer.digitSet(Renderer.font(font, size), color, color), td = Renderer.cold(full)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(color.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let right = x + 2 * full.w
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
        let xs: [CGFloat] = [106, CGFloat(CX), 296]   // %100 ve 5 haneli adım birbirine binmesin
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
        let words = sideWords(Renderer.font(2, 21), Weather.liveNames, blue, left: true)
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

    // MARK: Nabız ve halkalar: üstte saat ve tarih, ortada günlük nabız grafiği (süs), canlı nabız, altta adım halkası, kalori dairesi, pil halkası

    static func pulseRings(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let red = col(240, 70, 50)
        let gx0: CGFloat = 4, gx1: CGFloat = 378, base: CGFloat = 315
        // bpm -> y (60 = 272, 160 = 186)
        func yOf(_ bpm: CGFloat) -> CGFloat { 272 - (bpm - 60) * 0.86 }
        // kesik yatay çizgiler ve değerleri
        c.setStrokeColor(UIColor(white: 1, alpha: 0.35).cgColor); c.setLineWidth(1.2)
        c.setLineDash(phase: 0, lengths: [5, 5])
        for v in [160, 130, 60] {
            let y = yOf(CGFloat(v))
            c.move(to: CGPoint(x: gx0, y: y)); c.addLine(to: CGPoint(x: gx1, y: y)); c.strokePath()
            leftText(bg, "\(v)", 2, 16, UIColor(white: 0.6, alpha: 1), x: gx1 + 4, cy: y)
        }
        c.setLineDash(phase: 0, lengths: [])
        // zaman ekseni
        c.setStrokeColor(UIColor(white: 1, alpha: 0.6).cgColor); c.setLineWidth(1.5)
        c.move(to: CGPoint(x: gx0, y: base)); c.addLine(to: CGPoint(x: gx1 + 20, y: base)); c.strokePath()
        for k in 0...12 {
            let x = gx0 + 18 + CGFloat(k) * (gx1 - gx0 - 4) / 12
            c.move(to: CGPoint(x: x, y: base)); c.addLine(to: CGPoint(x: x, y: base + (k % 6 == 0 ? 7 : 4))); c.strokePath()
        }
        leftText(bg, "9:00", 2, 17, UIColor(white: 0.7, alpha: 1), x: 6, cy: 340)
        text(bg, "15:00", 2, 17, UIColor(white: 0.7, alpha: 1), cx: 208, cy: 340)
        rightText(bg, "21:00", 2, 17, UIColor(white: 0.7, alpha: 1), right: CGFloat(W) - 4, cy: 340)
        // nabız eğrisi: gürültülü, akşama doğru yükselen, sağda bir tepe
        var pts: [CGPoint] = []
        var seed: UInt32 = 11
        let n = 150
        for i in 0...n {
            seed = seed &* 1103515245 &+ 12345
            let r = CGFloat((seed >> 16) & 0xFF) / 255
            let x = gx0 + CGFloat(i) * (gx1 - gx0) / CGFloat(n)
            var bpm: CGFloat = 72 + r * 18
            if i % 7 == 3 { bpm += 8 }
            if x > 230 && x < 300 { bpm += (x - 230) / 70 * 14 }
            if x >= 300 && x <= 322 { bpm = 146 + r * 12 }
            if x > 322 && x < 330 { bpm = 100 + r * 10 }
            pts.append(CGPoint(x: x, y: yOf(bpm)))
        }
        let area = CGMutablePath()
        area.move(to: CGPoint(x: gx0, y: base)); area.addLines(between: pts); area.addLine(to: CGPoint(x: gx1, y: base)); area.closeSubpath()
        c.saveGState(); c.addPath(area); c.clip()
        let gc0: CGColor = col(210, 50, 25).withAlphaComponent(0.75).cgColor
        let gc1: CGColor = col(90, 15, 8).withAlphaComponent(0.35).cgColor
        let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [gc0, gc1] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(grad, start: CGPoint(x: 0, y: 190), end: CGPoint(x: 0, y: base), options: [])
        c.restoreGState()
        c.setStrokeColor(col(255, 85, 55).cgColor); c.setLineWidth(1.6); c.setLineJoin(.round)
        c.addLines(between: pts); c.strokePath()
        // canlı nabız için küçük kalp
        sym(bg, "heart.fill", 22, red, cx: 20, cy: 207)
        // alttaki orta daire ve yazılar
        let xs = [84, 208, 332], ry = 420, d = 100
        c.setFillColor(col(70, 18, 14).cgColor)
        c.fillEllipse(in: CGRect(x: xs[1] - 48, y: ry - 48, width: 96, height: 96))
        text(bg, "adım", 2, 14, col(170, 170, 170), cx: CGFloat(xs[0]), cy: CGFloat(ry + 38))
        text(bg, "kcal", 2, 14, col(170, 170, 170), cx: CGFloat(xs[1]), cy: CGFloat(ry + 30))
        text(bg, "pil", 2, 14, col(170, 170, 170), cx: CGFloat(xs[2]), cy: CGFloat(ry + 38))

        var L = Renderer.Layout(bg: bg)
        // saat ve tarih (üstteki boş alan)
        let ck = clk(2, 92, W - 90, .white, .white)
        putClock(&L, ck, 18)
        dateLine(&L, days: fullDaysTitle, months: fullMonthsTitle, font: 2, size: 22, color: col(190, 190, 190), cy: 140)
        // canlı nabız
        let hd = Renderer.digitSet(Renderer.font(2, 30), .white, .white)
        L.items.append(Renderer.Item(6, hd.imgs, 36, 207 - hd.h / 2, type: DataType.heart, align: Align.left, dw: hd.w, dh: hd.h, sample: 72))
        // halkalar: adım (kırmızı), pil (mavi)
        let st = Renderer.Item(5, openRingFrames(d, 11, col(255, 80, 110), col(200, 40, 50), col(70, 18, 22)), xs[0] - d / 2, ry - d / 2, type: Templates.gaugeSteps, sample: 7)
        let bt = Renderer.Item(5, openRingFrames(d, 11, col(30, 110, 255), col(60, 200, 240), col(14, 36, 70)), xs[2] - d / 2, ry - d / 2, type: Templates.gaugeBattery, sample: 8)
        st.tag = "sabit_halka"; bt.tag = "sabit_halka"
        L.items.append(st); L.items.append(bt)
        // halkaların içindeki canlı sayılar (tek rakam seti)
        let sd = Renderer.digitSet(Renderer.font(2, 20), .white, .white)
        for (x, ty, smp) in [(xs[0], DataType.steps, 6240), (xs[1], DataType.kcal, 210), (xs[2], DataType.battery, 85)] {
            L.items.append(Renderer.Item(6, sd.imgs, x, ry - sd.h / 2, type: ty, align: Align.center, dw: sd.w, dh: sd.h, sample: smp))
        }
        return L
    }

    /// Apple tarzı ibre: göbekte ince sap, sonra yuvarlak uçlu kalın çubuk (uç yukarıda, pivot altta)
    static func appleHand(_ len: Int, _ width: CGFloat, _ stem: CGFloat, _ color: UIColor) -> Bitmap {
        let w = Int(ceil(width)) + 4
        let b = Bitmap(w, len + 4), c = b.ctx
        let cx = CGFloat(w) / 2, piv = CGFloat(len)
        c.setFillColor(color.cgColor)
        c.fill(CGRect(x: cx - 1.5, y: piv - stem, width: 3, height: stem))
        let bar = CGRect(x: cx - width / 2, y: 2, width: width, height: piv - stem - 2)
        c.addPath(UIBezierPath(roundedRect: bar, cornerRadius: width / 2).cgPath); c.fillPath()
        return b
    }

    // MARK: Analog takvim (iPhone bekleme modu tarzı): üstte rakamlı analog saat, altta ayın takvimi, bugün kırmızı daire içinde

    static func analogCalendar(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let red = col(222, 92, 78), gold = col(232, 160, 60)
        let hc = CGPoint(x: CGFloat(CX), y: 158), R: CGFloat = 146
        // dakika çentikleri: saat başları beyaz ve uzun, diğerleri gri
        c.setLineCap(.butt)
        for i in 0..<60 {
            let (dx, dy) = ang(CGFloat(i) * 6)
            let big = i % 5 == 0
            let r0 = R - (big ? 14 : 10)
            c.setStrokeColor((big ? UIColor.white : UIColor(white: 0.45, alpha: 1)).cgColor)
            c.setLineWidth(big ? 3.5 : 2.5)
            c.move(to: CGPoint(x: hc.x + dx * r0, y: hc.y + dy * r0)); c.addLine(to: CGPoint(x: hc.x + dx * R, y: hc.y + dy * R)); c.strokePath()
        }
        // rakamlar
        for h in 1...12 {
            let (dx, dy) = ang(CGFloat(h) * 30)
            text(bg, "\(h)", 2, 34, .white, cx: hc.x + dx * 108, cy: hc.y + dy * 108)
        }
        // takvim
        let cal = Calendar(identifier: .gregorian), now = Date()
        let comps = cal.dateComponents([.year, .month], from: now)
        let first = cal.date(from: comps)!
        let days = cal.range(of: .day, in: .month, for: now)!.count
        let today = cal.component(.day, from: now)
        let lead = (cal.component(.weekday, from: first) + 5) % 7   // pazartesi = 0
        let month = cal.component(.month, from: now) - 1
        leftText(bg, fullMonthsUpper[month], 2, 24, red, x: 24, cy: 322)
        let x0: CGFloat = 18, cw = (CGFloat(W) - 36) / 7
        for (i, d) in ["P", "S", "Ç", "P", "C", "C", "P"].enumerated() {
            text(bg, d, 2, 20, i >= 5 ? UIColor(white: 0.55, alpha: 1) : .white, cx: x0 + cw * (CGFloat(i) + 0.5), cy: 350)
        }
        let rows = Int(ceil(Double(lead + days) / 7))
        let top: CGFloat = 366, rh = min(27, (CGFloat(H) - 6 - top) / CGFloat(rows))
        for d in 1...days {
            let k = lead + d - 1
            let x = x0 + cw * (CGFloat(k % 7) + 0.5), y = top + rh * (CGFloat(k / 7) + 0.5)
            if d == today {
                let rr = min(rh / 2 + 1, 15)
                c.setFillColor(red.cgColor); c.fillEllipse(in: CGRect(x: x - rr, y: y - rr, width: rr * 2, height: rr * 2))
            }
            text(bg, "\(d)", 2, rh < 25 ? 19 : 21, .white, cx: x, cy: y)
        }

        var L = Renderer.Layout(bg: bg)
        // ibreler: beyaz akrep ve yelkovan, altın renkli ince saniye (kuyruklu)
        let hourB = appleHand(82, 10, 18, .white)
        let minB = appleHand(130, 9, 18, .white)
        let secLen = 140, tail = 24
        let secB = Bitmap(6, secLen + tail)
        secB.ctx.setFillColor(gold.cgColor)
        secB.ctx.fill(CGRect(x: 2, y: 0, width: 2, height: secLen + tail))
        let d = Date()
        let h = cal.component(.hour, from: d) % 12, m = cal.component(.minute, from: d), sc = cal.component(.second, from: d)
        for (b, py, ty, a) in [(hourB, 82, DataType.handHour, h * 30 + m / 2), (minB, 130, DataType.handMinute, m * 6), (secB, secLen, DataType.handSecond, sc * 6)] {
            Analog.addHand(&L, b, b.w / 2, py, ty, a)
            L.items.last!.x = Int(hc.x); L.items.last!.y = Int(hc.y)
        }
        // göbek: altın halka, ortası siyah
        let capB = Bitmap(16, 16)
        capB.ctx.setFillColor(gold.cgColor); capB.ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: 16, height: 16))
        capB.ctx.setFillColor(UIColor.black.cgColor); capB.ctx.fillEllipse(in: CGRect(x: 5, y: 5, width: 6, height: 6))
        L.items.append(Renderer.Item(4, [capB], Int(hc.x) - 8, Int(hc.y) - 8))
        return L
    }

    // MARK: Haftalık ajanda: üstte hava ve en yüksek/düşük, kişi, telefon ve müzik düğmeleri, kartta tarih ve bugünden başlayan hafta, altta bugünün işareti

    static func weekAgenda(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H), c = bg.ctx
        // arka plan: puslu gri-yeşil
        let g0: CGColor = col(62, 84, 86).cgColor, g1: CGColor = col(92, 110, 102).cgColor
        let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [g0, g1] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(grad, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: CGFloat(H)), options: [])
        let e = wxExtra()
        let soft = UIColor(white: 1, alpha: 0.78)
        // en yüksek / en düşük (gönderirken)
        if e.hasLoHi { leftText(bg, "\(e.hi)°/\(e.lo)°", 2, 30, soft, x: 252, cy: 52) }
        // kişi düğmesi
        c.setFillColor(col(60, 120, 230).cgColor); c.fillEllipse(in: CGRect(x: 58, y: 89, width: 72, height: 72))
        c.setStrokeColor(col(150, 190, 255).cgColor); c.setLineWidth(4); c.strokeEllipse(in: CGRect(x: 60, y: 91, width: 68, height: 68))
        sym(bg, "person.fill", 30, .white, cx: 94, cy: 125)
        // telefon düğmesi
        c.setFillColor(col(70, 200, 80).cgColor); c.fillEllipse(in: CGRect(x: 148, y: 89, width: 72, height: 72))
        sym(bg, "phone.fill", 30, .white, cx: 184, cy: 125)
        // müzik kartı
        let pill = CGRect(x: 236, y: 98, width: 160, height: 54)
        c.setFillColor(UIColor(white: 1, alpha: 0.16).cgColor)
        c.addPath(UIBezierPath(roundedRect: pill, cornerRadius: 27).cgPath); c.fillPath()
        leftText(bg, "Müzik", 2, 16, .white, x: 250, cy: 116)
        leftText(bg, "Çalmıyor", 2, 15, soft, x: 250, cy: 136)
        c.setFillColor(col(232, 80, 95).cgColor); c.fillEllipse(in: CGRect(x: 342, y: 99, width: 52, height: 52))
        c.setFillColor(UIColor.white.cgColor)
        c.move(to: CGPoint(x: 362, y: 113)); c.addLine(to: CGPoint(x: 380, y: 125)); c.addLine(to: CGPoint(x: 362, y: 137)); c.closePath(); c.fillPath()
        // tarih ve hafta kartı
        let card = CGRect(x: 14, y: 172, width: CGFloat(W) - 28, height: 196)
        c.setFillColor(UIColor(white: 1, alpha: 0.13).cgColor)
        c.addPath(UIBezierPath(roundedRect: card, cornerRadius: 30).cgPath); c.fillPath()
        let cal = Calendar(identifier: .gregorian), now = Date()
        let t = Templates.now()
        text(bg, "\(t.day) \(fullMonthsTitle[t.month]) \(cal.component(.year, from: now))", 1, 28, .white, cx: CGFloat(CX), cy: 204)
        let short = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]
        let cw = (card.width - 16) / 7
        for i in 0..<7 {
            let d = cal.date(byAdding: .day, value: i, to: now)!
            let x = card.minX + 8 + cw * (CGFloat(i) + 0.5)
            text(bg, short[(t.dow + i) % 7], 2, 16, soft, cx: x, cy: 244)
            if i == 0 {
                c.setStrokeColor(col(70, 150, 255).cgColor); c.setLineWidth(3)
                c.strokeEllipse(in: CGRect(x: x - 23, y: 255, width: 46, height: 46))
            }
            text(bg, "\(cal.component(.day, from: d))", 1, 27, .white, cx: x, cy: 278)
            let dot: UIColor = CalMarks.get(d).map { CalMarks.uiColor($0) } ?? col(70, 150, 255)
            c.setFillColor(dot.cgColor); c.fillEllipse(in: CGRect(x: x - 4, y: 318, width: 8, height: 8))
        }
        // alt: bugünün işareti (Takvim işaretlerinden), yoksa boş gün
        let mark = CalMarks.get(now).map { CalMarks.types[min($0, CalMarks.types.count - 1)].name }
        text(bg, "Tüm gün", 1, 30, .white, cx: CGFloat(CX), cy: 408)
        text(bg, mark ?? "Etkinlik yok", 2, 28, soft, cx: CGFloat(CX), cy: 448)

        var L = Renderer.Layout(bg: bg)
        // hava: canlı simge ve sıcaklık
        let n0 = L.items.count
        liveIcon(&L, 40, 112, 32)
        let td = Renderer.digitSet(Renderer.font(1, 34), .white, .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let right = 156 + 2 * td.w
        let tt = Renderer.Item(6, td.imgs, right, 52 - td.h / 2, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 3)
        tt.minus = minus
        L.items.append(tt)
        L.items.append(Renderer.Item(4, [Renderer.textImage(Renderer.font(1, 34), "°", .white)], right + 1, 52 - td.h / 2))
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        L.wxTimeY = 476
        L.wxTimeSmall = true
        return L
    }

    /// Koyu geniş ibre, kenarlarında renkli parıltı (uç yukarıda, pivot altta, pay kenarda)
    static func glowBlade(_ len: Int, _ glow: UIColor) -> (Bitmap, Int) {
        let m = 12, bw = 30
        let w = bw + 2 * m, piv = len + m
        let b = Bitmap(w, piv + 8), c = b.ctx
        let cx = CGFloat(w) / 2, pv = CGFloat(piv), top = CGFloat(m), hw = CGFloat(bw) / 2
        let p = CGMutablePath()
        p.move(to: CGPoint(x: cx - 4, y: pv))
        p.addLine(to: CGPoint(x: cx - hw, y: pv - 30))
        p.addLine(to: CGPoint(x: cx - hw, y: top + 16))
        p.addLine(to: CGPoint(x: cx, y: top))
        p.addLine(to: CGPoint(x: cx + hw, y: top + 16))
        p.addLine(to: CGPoint(x: cx + hw, y: pv - 30))
        p.addLine(to: CGPoint(x: cx + 4, y: pv))
        p.closeSubpath()
        // parıltı
        c.saveGState()
        c.setShadow(offset: .zero, blur: 10, color: glow.cgColor)
        c.setStrokeColor(glow.withAlphaComponent(0.9).cgColor); c.setLineWidth(3); c.setLineJoin(.round)
        c.addPath(p); c.strokePath()
        c.restoreGState()
        c.setStrokeColor(UIColor(white: 1, alpha: 0.85).cgColor); c.setLineWidth(1.4)
        c.addPath(p); c.strokePath()
        // koyu gövde
        c.setFillColor(col(24, 24, 26).cgColor)
        c.addPath(p); c.fillPath()
        return (b, piv)
    }

    // MARK: Birlik ışıkları (Apple Unity Lights tarzı): siyah üstünde yeşil, turuncu ve kırmızı ışık, koyu ibreler parlak kenarlı, sarı saniye

    static func unityLights(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let ctr = CGPoint(x: CGFloat(CX), y: CGFloat(CY))
        let space = CGColorSpaceCreateDeviceRGB()
        // ışık lekeleri (üst yarıda, merkeze doğru toplanır)
        c.saveGState()
        c.clip(to: CGRect(x: 0, y: 0, width: CGFloat(W), height: ctr.y + 30))
        let blobs: [(CGPoint, CGFloat, UIColor, CGFloat)] = [
            (CGPoint(x: 90, y: 150), 230, col(70, 200, 80), 0.75),
            (CGPoint(x: 205, y: 40), 230, col(200, 140, 40), 0.6),
            (CGPoint(x: 330, y: 140), 230, col(230, 60, 70), 0.75),
        ]
        c.setBlendMode(.screen)
        for (p, r, cl, a) in blobs {
            let g0: CGColor = cl.withAlphaComponent(a).cgColor, g1: CGColor = cl.withAlphaComponent(0).cgColor
            let g = CGGradient(colorsSpace: space, colors: [g0, g1] as CFArray, locations: [0, 1])!
            c.drawRadialGradient(g, startCenter: p, startRadius: 0, endCenter: p, endRadius: r, options: [])
        }
        // merkezde hafif beyaz ışık
        let w0: CGColor = UIColor(white: 1, alpha: 0.35).cgColor, w1: CGColor = UIColor(white: 1, alpha: 0).cgColor
        let wg = CGGradient(colorsSpace: space, colors: [w0, w1] as CFArray, locations: [0, 1])!
        c.drawRadialGradient(wg, startCenter: ctr, startRadius: 0, endCenter: ctr, endRadius: 90, options: [])
        c.restoreGState()
        // alt kenara doğru kararma
        let d0: CGColor = UIColor(white: 0, alpha: 0).cgColor, d1: CGColor = UIColor(white: 0, alpha: 1).cgColor
        let dg = CGGradient(colorsSpace: space, colors: [d0, d1] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(dg, start: CGPoint(x: 0, y: ctr.y - 40), end: CGPoint(x: 0, y: ctr.y + 30), options: [])

        var L = Renderer.Layout(bg: bg)
        let (hourB, hp) = glowBlade(96, col(120, 255, 130))
        let (minB, mp) = glowBlade(160, col(255, 120, 140))
        let yel = col(240, 230, 40)
        let secLen = 165, tail = 22
        let secB = Bitmap(6, secLen + tail)
        secB.ctx.setFillColor(yel.cgColor)
        secB.ctx.fill(CGRect(x: 2, y: 0, width: 2, height: secLen + tail))
        let cal = Calendar(identifier: .gregorian), d = Date()
        let h = cal.component(.hour, from: d) % 12, m = cal.component(.minute, from: d), sc = cal.component(.second, from: d)
        Analog.addHand(&L, hourB, hourB.w / 2, hp, DataType.handHour, h * 30 + m / 2)
        Analog.addHand(&L, minB, minB.w / 2, mp, DataType.handMinute, m * 6)
        Analog.addHand(&L, secB, secB.w / 2, secLen, DataType.handSecond, sc * 6)
        // göbek: sarı halka, ortası siyah
        let capB = Bitmap(14, 14)
        capB.ctx.setFillColor(yel.cgColor); capB.ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: 14, height: 14))
        capB.ctx.setFillColor(UIColor.black.cgColor); capB.ctx.fillEllipse(in: CGRect(x: 4, y: 4, width: 6, height: 6))
        L.items.append(Renderer.Item(4, [capB], CX - 7, CY - 7))
        return L
    }

    /// Ekran merkezine göre çember yayı göstergesi (üstte pil yayı): 11 kare, bitmap konumu ile birlikte
    static func topArcFrames(_ R: CGFloat, _ a0: CGFloat, _ a1: CGFloat, _ lw: CGFloat, _ color: UIColor, _ track: UIColor) -> ([Bitmap], Int, Int) {
        let cen = CGPoint(x: CGFloat(CX), y: CGFloat(CY))
        var minX = CGFloat.greatestFiniteMagnitude, minY = minX, maxX = -minX, maxY = -minX
        for k in 0...40 {
            let a = (a0 + (a1 - a0) * CGFloat(k) / 40) * .pi / 180
            let x = cen.x + cos(a) * R, y = cen.y + sin(a) * R
            minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
        }
        let ox = Int(floor(minX - lw)), oy = Int(floor(minY - lw))
        let w = Int(ceil(maxX - minX + 2 * lw)) + 2, h = Int(ceil(maxY - minY + 2 * lw)) + 2
        let lc = CGPoint(x: cen.x - CGFloat(ox), y: cen.y - CGFloat(oy))
        let frames: [Bitmap] = (0...10).map { f in
            let b = Bitmap(w, h), c = b.ctx
            c.setLineWidth(lw); c.setLineCap(.round)
            c.setStrokeColor(track.cgColor)
            c.addArc(center: lc, radius: R, startAngle: a0 * .pi / 180, endAngle: a1 * .pi / 180, clockwise: false); c.strokePath()
            if f > 0 {
                let e = a0 + (a1 - a0) * CGFloat(f) / 10
                c.setStrokeColor(color.cgColor)
                c.addArc(center: lc, radius: R, startAngle: a0 * .pi / 180, endAngle: e * .pi / 180, clockwise: false); c.strokePath()
            }
            return b
        }
        return (frames, ox, oy)
    }

    // MARK: İnfograf canlı (Apple Infograph tarzı): yuvarlak çentik halkası, üstte pil yayı, köşelerde güneş ve ay, içeride dijital saat, gökkuşağı sıcaklık, mavi adım halkası, rüzgâr dairesi

    static func infographLive(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let orange = col(255, 170, 60), cyan = col(120, 230, 230)
        let ctr = CGPoint(x: CGFloat(CX), y: CGFloat(CY))
        // yuvarlak çentik halkası
        c.setLineCap(.butt)
        for i in 0..<120 {
            let (dx, dy) = ang(CGFloat(i) * 3)
            let big = i % 10 == 0
            let R: CGFloat = 186, l: CGFloat = big ? 14 : 8
            c.setStrokeColor((big ? UIColor.white : UIColor(white: 1, alpha: 0.55)).cgColor)
            c.setLineWidth(big ? 3.5 : 1.3)
            c.move(to: CGPoint(x: ctr.x + dx * R, y: ctr.y + dy * R)); c.addLine(to: CGPoint(x: ctr.x + dx * (R - l), y: ctr.y + dy * (R - l))); c.strokePath()
        }
        // üstte pil simgesi
        sym(bg, "battery.75", 22, orange, cx: ctr.x, cy: 18)
        // sol üst köşe: gün batımı
        sym(bg, "sunset.fill", 24, orange, cx: 40, cy: 76)
        leftText(bg, e.set, 2, 21, orange, x: 18, cy: 106)
        // sol alt köşe: ay evresi; alt: gün doğumu
        bg.draw(moonDisk(40, moonPhase()), 20, H - 62)
        text(bg, "Doğuş " + e.rise, 2, 21, cyan, cx: ctr.x, cy: CGFloat(H) - 30)
        // sağ alt köşe: etkinlik halkaları simgesi
        for (k, cl) in [col(250, 50, 90), col(160, 250, 20), col(30, 220, 230)].enumerated() {
            let r = CGFloat(16 - k * 5)
            c.setStrokeColor(cl.withAlphaComponent(0.3).cgColor); c.setLineWidth(4)
            c.strokeEllipse(in: CGRect(x: CGFloat(W) - 40 - r, y: CGFloat(H) - 40 - r, width: 2 * r, height: 2 * r))
            c.setStrokeColor(cl.cgColor); c.setLineCap(.round)
            c.addArc(center: CGPoint(x: CGFloat(W) - 40, y: CGFloat(H) - 40), radius: r, startAngle: -.pi / 2, endAngle: -.pi / 2 + .pi * (1.5 - CGFloat(k) * 0.3), clockwise: false); c.strokePath()
        }
        // sağ üst alt kadran: gökkuşağı halka (sıcaklık)
        let tc = CGPoint(x: 286, y: 168), tr: CGFloat = 38
        let span = CGFloat.pi * 1.5, st = CGFloat.pi * 0.75
        c.setLineWidth(7); c.setLineCap(.butt)
        for i in 0..<60 {
            let t = CGFloat(i) / 59
            c.setStrokeColor(UIColor(hue: 0.62 - 0.62 * t, saturation: 0.85, brightness: 1, alpha: 1).cgColor)
            c.addArc(center: tc, radius: tr, startAngle: st + span * CGFloat(i) / 60, endAngle: st + span * CGFloat(i + 1) / 60 + 0.01, clockwise: false); c.strokePath()
        }
        // sağ alt alt kadran: rüzgâr
        let wc = CGPoint(x: 286, y: 334)
        c.setFillColor(col(38, 40, 46).cgColor); c.fillEllipse(in: CGRect(x: wc.x - 44, y: wc.y - 44, width: 88, height: 88))
        text(bg, e.wdir.isEmpty ? "RÜZGÂR" : e.wdir, 2, 15, cyan, cx: wc.x, cy: wc.y - 24)
        text(bg, e.wind >= 0 ? "\(e.wind)" : "-", 1, 30, .white, cx: wc.x, cy: wc.y + 2)
        text(bg, "KM/SA", 1, 12, .white, cx: wc.x, cy: wc.y + 26)

        var L = Renderer.Layout(bg: bg)
        // dijital saat
        let ck = clk(2, 34, 130, .white, .white)
        putClock(&L, ck, 150, x: 66)
        // canlı sıcaklık (gökkuşağı halkanın içinde)
        let n0 = L.items.count
        let td = Renderer.digitSet(Renderer.font(1, 28), .white, .white)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(UIColor.white.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let tt = Renderer.Item(6, td.imgs, Int(tc.x), Int(tc.y) - td.h / 2, type: Weather.typeTemp, align: Align.center, dw: td.w, dh: td.h, sample: 21)
        tt.minus = minus
        L.items.append(tt)
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        // sol alt: mavi adım halkası ve adım
        let sc = CGPoint(x: 124, y: 334)
        let ring = openRingFrames(90, 8, col(40, 170, 255), col(90, 210, 255), col(20, 50, 80))
        let ri = Renderer.Item(5, ring, Int(sc.x) - 45, Int(sc.y) - 45, type: Templates.gaugeSteps, sample: 6)
        ri.tag = "sabit_halka"
        L.items.append(ri)
        let sd = Renderer.digitSet(Renderer.font(2, 18), .white, .white)
        L.items.append(Renderer.Item(6, sd.imgs, Int(sc.x), Int(sc.y) - sd.h / 2, type: DataType.steps, align: Align.center, dw: sd.w, dh: sd.h, sample: 6240))
        // üst: pil yayı ve yüzde
        let (bf, bx, by) = topArcFrames(214, 250, 290, 7, orange, orange.withAlphaComponent(0.25))
        let bi = Renderer.Item(5, bf, bx, by, type: Templates.gaugeBattery, sample: 8)
        bi.tag = "sabit_pil"
        L.items.append(bi)
        let od = Renderer.digitSet(Renderer.font(2, 18), orange, orange)
        let pct = Renderer.textImage(Renderer.font(2, 18), "%", orange)
        L.items.append(Renderer.Item(4, [pct], bx - 64, 44 - pct.h / 2))
        L.items.append(Renderer.Item(6, od.imgs, bx - 64 + pct.w - 2, 44 - od.h / 2, type: DataType.battery, align: Align.left, dw: od.w, dh: od.h, sample: 85))
        // sağ kenar: kalori (kırmızı)
        let kd = Renderer.digitSet(Renderer.font(2, 18), col(250, 70, 100), col(250, 70, 100))
        L.items.append(Renderer.Item(6, kd.imgs, W - 72, H - 40 - kd.h / 2, type: DataType.kcal, align: Align.right, dw: kd.w, dh: kd.h, sample: 402))
        // ibreler: beyaz akrep ve yelkovan, kırmızı saniye
        let red = col(250, 60, 50)
        let hourB = appleHand(96, 10, 18, .white)
        let minB = appleHand(160, 9, 18, .white)
        let secLen = 172, tail = 24
        let secB = Bitmap(6, secLen + tail)
        secB.ctx.setFillColor(red.cgColor)
        secB.ctx.fill(CGRect(x: 2, y: 0, width: 2, height: secLen + tail))
        let cal = Calendar(identifier: .gregorian), d = Date()
        let h = cal.component(.hour, from: d) % 12, m = cal.component(.minute, from: d), sec = cal.component(.second, from: d)
        Analog.addHand(&L, hourB, hourB.w / 2, 96, DataType.handHour, h * 30 + m / 2)
        Analog.addHand(&L, minB, minB.w / 2, 160, DataType.handMinute, m * 6)
        Analog.addHand(&L, secB, secB.w / 2, secLen, DataType.handSecond, sec * 6)
        let capB = Bitmap(16, 16)
        capB.ctx.setFillColor(UIColor.white.cgColor); capB.ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: 16, height: 16))
        capB.ctx.setFillColor(red.cgColor); capB.ctx.fillEllipse(in: CGRect(x: 5, y: 5, width: 6, height: 6))
        L.items.append(Renderer.Item(4, [capB], CX - 8, CY - 8))
        return L
    }

    /// Küçük dünya küresi: gece (koyu, konum noktası) ya da gündüz (mavi okyanus, yeşil kıtalar)
    static func globe(_ bg: Bitmap, _ cen: CGPoint, _ r: CGFloat, night: Bool) {
        let c = bg.ctx, space = CGColorSpaceCreateDeviceRGB()
        c.saveGState()
        c.addEllipse(in: CGRect(x: cen.x - r, y: cen.y - r, width: 2 * r, height: 2 * r)); c.clip()
        let a: CGColor = night ? col(40, 60, 110).cgColor : col(70, 140, 255).cgColor
        let b: CGColor = night ? col(4, 6, 14).cgColor : col(10, 30, 110).cgColor
        let g = CGGradient(colorsSpace: space, colors: [a, b] as CFArray, locations: [0, 1])!
        let hl = CGPoint(x: cen.x - r * 0.45, y: cen.y - r * 0.3)
        c.drawRadialGradient(g, startCenter: hl, startRadius: 0, endCenter: cen, endRadius: r * 1.1, options: [.drawsAfterEndLocation])
        // kıtalar
        let land: UIColor = night ? col(60, 70, 80).withAlphaComponent(0.6) : col(60, 150, 70)
        c.setFillColor(land.cgColor)
        let blobs: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [(-0.55, -0.45, 0.5, 0.35), (-0.25, -0.1, 0.35, 0.55), (0.15, -0.55, 0.6, 0.3), (0.3, 0.1, 0.35, 0.45), (-0.6, 0.35, 0.3, 0.25)]
        for (x, y, w, h) in blobs {
            c.fillEllipse(in: CGRect(x: cen.x + x * r, y: cen.y + y * r, width: w * r, height: h * r))
        }
        if !night {
            c.setFillColor(UIColor(white: 1, alpha: 0.55).cgColor)
            c.fillEllipse(in: CGRect(x: cen.x - 0.2 * r, y: cen.y - 0.95 * r, width: 0.5 * r, height: 0.18 * r))
            c.fillEllipse(in: CGRect(x: cen.x + 0.1 * r, y: cen.y + 0.55 * r, width: 0.45 * r, height: 0.15 * r))
        }
        c.restoreGState()
        if night {
            c.setFillColor(col(80, 230, 230).cgColor)
            c.fillEllipse(in: CGRect(x: cen.x + r + 2, y: cen.y - 3, width: 6, height: 6))
        }
    }

    /// Gökkuşağı yarım halka (altı açık); mark 0...1 verilirse üstünde beyaz işaret
    static func rainbowGauge(_ bg: Bitmap, _ cen: CGPoint, _ r: CGFloat, _ lw: CGFloat, hue0: CGFloat, hue1: CGFloat, mark: CGFloat? = nil) {
        let c = bg.ctx
        let st = CGFloat.pi * 0.75, span = CGFloat.pi * 1.5
        c.setLineWidth(lw); c.setLineCap(.butt)
        for i in 0..<60 {
            let t = CGFloat(i) / 59
            c.setStrokeColor(UIColor(hue: hue0 + (hue1 - hue0) * t, saturation: 0.85, brightness: 1, alpha: 1).cgColor)
            c.addArc(center: cen, radius: r, startAngle: st + span * CGFloat(i) / 60, endAngle: st + span * CGFloat(i + 1) / 60 + 0.01, clockwise: false); c.strokePath()
        }
        if let m = mark {
            let a = st + span * max(0, min(1, m))
            let p = CGPoint(x: cen.x + cos(a) * r, y: cen.y + sin(a) * r)
            c.setFillColor(UIColor.black.cgColor); c.fillEllipse(in: CGRect(x: p.x - lw * 0.8, y: p.y - lw * 0.8, width: lw * 1.6, height: lw * 1.6))
            c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(2)
            c.strokeEllipse(in: CGRect(x: p.x - lw * 0.6, y: p.y - lw * 0.6, width: lw * 1.2, height: lw * 1.2))
        }
    }

    /// Sağ üstte kırmızı "CUM 11": gün adı ve gün sayısı, sağa dayalı
    static func redDayNum(_ L: inout Renderer.Layout, _ color: UIColor, right: Int, cy: Int) {
        let f = Renderer.font(2, 24)
        let t = Templates.now()
        let nd = Renderer.digitSet(f, color, color)
        let dw = sideWords(f, Renderer.days, color, left: false)
        L.items.append(Renderer.Item(6, nd.imgs, right, cy - nd.h / 2, type: DataType.day, align: Align.right, dw: nd.w, dh: nd.h, sample: t.day))
        let numW = t.day < 10 ? nd.w : 2 * nd.w
        L.items.append(Renderer.Item(5, dw.imgs, right - numW - 4 - dw.w, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
    }

    /// Canlı sıcaklık sayısı (ortalı) ve ardından küçük "°"
    static func centerTemp(_ L: inout Renderer.Layout, _ font: Int, _ size: CGFloat, _ color: UIColor, cx: Int, cy: Int, tag: String = "sabit_hava") {
        let td = Renderer.digitSet(Renderer.font(font, size), color, color)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(color.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let it = Renderer.Item(6, td.imgs, cx, cy - td.h / 2, type: Weather.typeTemp, align: Align.center, dw: td.w, dh: td.h, sample: 21)
        it.minus = minus; it.tag = tag
        L.items.append(it)
    }

    // MARK: Modüler hava grafiği (Infograph Modular, hava): OLED siyah, sağ üstte kırmızı gün ve büyük saat, solda gece küresi, hava satırı ve sütunlar, altta etkinlik halkaları, pusula, sıcaklık göstergesi

    static func modWxGraph(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let red = col(250, 70, 60), cyan = col(90, 210, 240)
        // üst ortada kırmızı nokta
        c.setFillColor(red.cgColor); c.fillEllipse(in: CGRect(x: CGFloat(CX) - 5, y: 10, width: 10, height: 10))
        // gece küresi
        globe(bg, CGPoint(x: 58, y: 110), 34, night: true)
        // hava satırı: en yüksek / en düşük
        if e.hasLoHi { leftText(bg, "Y:\(e.hi)° D:\(e.lo)°", 2, 24, .white, x: 74, cy: 180) }
        // sütunlar: dikey ince çizgiler
        c.setStrokeColor(UIColor(white: 1, alpha: 0.22).cgColor); c.setLineWidth(1.2)
        for x in stride(from: 166, through: 390, by: 56) {
            c.move(to: CGPoint(x: x, y: 204)); c.addLine(to: CGPoint(x: x, y: 330)); c.strokePath()
        }
        c.setStrokeColor(UIColor(white: 1, alpha: 0.3).cgColor)
        c.move(to: CGPoint(x: 96, y: 204)); c.addLine(to: CGPoint(x: 96, y: 330)); c.strokePath()
        text(bg, "ŞİMDİ", 2, 17, .white, cx: 56, cy: 296)
        // ikinci sütun: yarının tahmini (gönderirken)
        let today = (Calendar(identifier: .gregorian).component(.weekday, from: Date()) + 5) % 7
        if let f = e.fc.first(where: { $0.count == 4 && $0[3] != today }) {
            bg.draw(Weather.icon(Weather.iconFor(f[0], true), 40), 110, 238)
            text(bg, "\(f[1])°", 2, 17, cyan, cx: 130, cy: 220)
            text(bg, Renderer.days[f[3] % 7], 2, 17, .white, cx: 130, cy: 296)
        }
        // alt sıra: etkinlik halkaları (dış: adım, orta: pil, iç: sabit), pusula, sıcaklık göstergesi
        let ry: CGFloat = 420
        let inner = CGPoint(x: 70, y: ry)
        for (r, cl, frac) in [(CGFloat(15), col(30, 220, 230), CGFloat(0.6))] {
            c.setLineWidth(9); c.setLineCap(.round)
            c.setStrokeColor(cl.withAlphaComponent(0.25).cgColor); c.strokeEllipse(in: CGRect(x: inner.x - r, y: inner.y - r, width: 2 * r, height: 2 * r))
            c.setStrokeColor(cl.cgColor)
            c.addArc(center: inner, radius: r, startAngle: -.pi / 2, endAngle: -.pi / 2 + 2 * .pi * frac, clockwise: false); c.strokePath()
        }
        // pusula (rüzgâr yönü)
        let pc = CGPoint(x: CGFloat(CX), y: ry)
        c.setFillColor(col(30, 32, 36).cgColor); c.fillEllipse(in: CGRect(x: pc.x - 46, y: pc.y - 46, width: 92, height: 92))
        c.setStrokeColor(UIColor(white: 1, alpha: 0.6).cgColor); c.setLineWidth(1.2)
        for i in 0..<36 {
            let (dx, dy) = ang(CGFloat(i) * 10)
            let l: CGFloat = i % 9 == 0 ? 8 : 4
            c.move(to: CGPoint(x: pc.x + dx * 44, y: pc.y + dy * 44)); c.addLine(to: CGPoint(x: pc.x + dx * (44 - l), y: pc.y + dy * (44 - l))); c.strokePath()
        }
        c.setFillColor(red.cgColor)
        c.move(to: CGPoint(x: pc.x, y: pc.y - 44)); c.addLine(to: CGPoint(x: pc.x - 6, y: pc.y - 32)); c.addLine(to: CGPoint(x: pc.x + 6, y: pc.y - 32)); c.closePath(); c.fillPath()
        text(bg, e.wind >= 0 ? "\(e.wind) km" : "--", 2, 15, red, cx: pc.x, cy: pc.y - 12)
        text(bg, e.wdir.isEmpty ? "-" : e.wdir, 1, 24, .white, cx: pc.x, cy: pc.y + 12)
        // sıcaklık göstergesi
        let gc = CGPoint(x: 340, y: ry)
        var mk: CGFloat? = nil
        if e.hasLoHi && e.hi > e.lo { mk = 0.5 }
        rainbowGauge(bg, gc, 38, 6, hue0: 0.55, hue1: 0.0, mark: mk)
        if e.hasLoHi {
            text(bg, "\(e.lo)", 2, 16, col(120, 230, 120), cx: gc.x - 22, cy: gc.y + 38)
            text(bg, "\(e.hi)", 2, 16, col(255, 170, 60), cx: gc.x + 22, cy: gc.y + 38)
        }

        var L = Renderer.Layout(bg: bg)
        redDayNum(&L, red, right: W - 18, cy: 42)
        let ck = clk(2, 84, 250, col(225, 240, 248), col(225, 240, 248))
        putClock(&L, ck, 66, x: W - 16 - (4 * ck.dw + ck.cw))
        // canlı hava: küçük sıcaklık (camgöbeği), şimdi simgesi, gösterge içindeki sıcaklık
        let td = Renderer.digitSet(Renderer.font(2, 24), cyan, cyan)
        let tm = Bitmap(td.w, td.h)
        tm.ctx.setFillColor(cyan.cgColor)
        tm.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let t1 = Renderer.Item(6, td.imgs, 20 + 2 * td.w, 180 - td.h / 2, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 21)
        t1.minus = tm; t1.tag = "sabit_hava"
        L.items.append(t1)
        let deg = Renderer.Item(4, [Renderer.textImage(Renderer.font(2, 24), "°", cyan)], 20 + 2 * td.w, 180 - td.h / 2)
        deg.tag = "sabit_hava"
        L.items.append(deg)
        let n0 = L.items.count
        liveIcon(&L, 40, 36, 238)
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        centerTemp(&L, 2, 26, .white, cx: Int(gc.x), cy: Int(gc.y))
        // etkinlik halkaları: dış kırmızı adım, orta yeşil pil (canlı)
        let o = Renderer.Item(5, fullRingFrames(90, 9, col(250, 50, 90), col(250, 50, 90).withAlphaComponent(0.25)), Int(inner.x) - 45, Int(ry) - 45, type: Templates.gaugeSteps, sample: 7)
        let m = Renderer.Item(5, fullRingFrames(62, 9, col(160, 250, 20), col(160, 250, 20).withAlphaComponent(0.25)), Int(inner.x) - 31, Int(ry) - 31, type: Templates.gaugeBattery, sample: 8)
        o.tag = "sabit_halka"; m.tag = "sabit_halka"
        L.items.append(o); L.items.append(m)
        return L
    }

    /// Tam halka (tepeden saat yönünde dolar), yuvarlak uç: 11 kare
    static func fullRingFrames(_ d: Int, _ lw: CGFloat, _ color: UIColor, _ track: UIColor) -> [Bitmap] {
        let cen = CGPoint(x: CGFloat(d) / 2, y: CGFloat(d) / 2), r = CGFloat(d) / 2 - lw / 2 - 1
        return (0...10).map { (f: Int) -> Bitmap in
            let b = Bitmap(d, d), c = b.ctx
            c.setLineWidth(lw); c.setLineCap(.round)
            c.setStrokeColor(track.cgColor); c.strokeEllipse(in: CGRect(x: cen.x - r, y: cen.y - r, width: 2 * r, height: 2 * r))
            if f > 0 {
                c.setStrokeColor(color.cgColor)
                let start: CGFloat = -CGFloat.pi / 2
                let sweep: CGFloat = 2 * CGFloat.pi * CGFloat(f) / 10
                let gap: CGFloat = f == 10 ? 0.001 : 0
                c.addArc(center: cen, radius: r, startAngle: start, endAngle: start + sweep - gap, clockwise: false); c.strokePath()
            }
            return b
        }
    }

    // MARK: Modüler ajanda (Infograph Modular, takvim): OLED siyah, sağ üstte kırmızı gün ve büyük saat, solda dünya, takvim kartı, altta sıcaklık göstergesi, New York saati, UV göstergesi

    static func modAgenda(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let red = col(250, 70, 60), blue = col(110, 170, 255)
        // üst ortada kırmızı nokta
        c.setFillColor(red.cgColor); c.fillEllipse(in: CGRect(x: CGFloat(CX) - 9, y: 6, width: 18, height: 18))
        c.setFillColor(UIColor.white.cgColor)
        for (k, hgt) in [CGFloat(5), 8, 6].enumerated() { c.fill(CGRect(x: CGFloat(CX) - 4.5 + CGFloat(k) * 3.2, y: 19 - hgt, width: 2, height: hgt)) }
        // gündüz küresi
        globe(bg, CGPoint(x: 60, y: 108), 38, night: false)
        // takvim kartı
        let card = CGRect(x: 10, y: 168, width: CGFloat(W) - 20, height: 168)
        c.setFillColor(col(26, 26, 30).cgColor)
        c.addPath(UIBezierPath(roundedRect: card, cornerRadius: 24).cgPath); c.fillPath()
        let mark = CalMarks.get(Date()).map { CalMarks.types[min($0, CalMarks.types.count - 1)].name }
        leftText(bg, mark ?? "Başka etkinlik yok", 2, 27, .white, x: 26, cy: 252)
        leftText(bg, mark == nil ? "Günün boş" : "Tüm gün", 2, 27, blue, x: 26, cy: 294)
        // alt sıra: sol sıcaklık göstergesi, orta New York saati, sağ UV
        let ry: CGFloat = 424
        let lc = CGPoint(x: 70, y: ry)
        rainbowGauge(bg, lc, 38, 6, hue0: 0.33, hue1: 0.0)
        let nc = CGPoint(x: CGFloat(CX), y: ry)
        c.setFillColor(col(14, 20, 40).cgColor); c.fillEllipse(in: CGRect(x: nc.x - 46, y: nc.y - 46, width: 92, height: 92))
        c.setStrokeColor(blue.cgColor); c.setLineCap(.round)
        for i in 0..<12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            c.setLineWidth(i % 3 == 0 ? 3 : 2)
            c.move(to: CGPoint(x: nc.x + dx * 42, y: nc.y + dy * 42)); c.addLine(to: CGPoint(x: nc.x + dx * 35, y: nc.y + dy * 35)); c.strokePath()
        }
        text(bg, "NYC", 1, 14, .white, cx: nc.x, cy: nc.y + 20)
        let uc = CGPoint(x: 340, y: ry)
        rainbowGauge(bg, uc, 38, 6, hue0: 0.33, hue1: 0.78, mark: e.uv >= 0 ? CGFloat(e.uv) / 11 : nil)
        text(bg, e.uv >= 0 ? "\(e.uv)" : "--", 1, 26, .white, cx: uc.x, cy: uc.y - 4)
        sym(bg, "sun.max.fill", 16, .white, cx: uc.x, cy: uc.y + 28)

        var L = Renderer.Layout(bg: bg)
        redDayNum(&L, red, right: W - 18, cy: 42)
        let ck = clk(2, 84, 250, .white, .white)
        putClock(&L, ck, 66, x: W - 16 - (4 * ck.dw + ck.cw))
        // kart başlığı: "CUM, 11 ARA" (canlı)
        let f = Renderer.font(1, 24)
        let t = Templates.now()
        let dw = sideWords(f, Renderer.days.map { $0 + "," }, .white, left: true)
        let nd = Renderer.digitSet(f, .white, .white)
        let mw = sideWords(f, Renderer.months, .white, left: true)
        let x0 = 24, cy = 206
        let dayW = Int(Renderer.advance(f, Renderer.days[t.dow] + ",")) + 10
        L.items.append(Renderer.Item(5, dw.imgs, x0 - 2, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
        L.items.append(Renderer.Item(6, nd.imgs, x0 + dayW, cy - nd.h / 2, type: DataType.day, align: Align.left, dw: nd.w, dh: nd.h, sample: t.day))
        L.items.append(Renderer.Item(5, mw.imgs, x0 + dayW + 2 * nd.w + 6, cy - mw.h / 2, type: DataType.month, sample: t.month))
        // sol gösterge: canlı sıcaklık
        centerTemp(&L, 1, 26, .white, cx: Int(lc.x), cy: Int(lc.y))
        // New York saati: İstanbul'dan 8 saat geri; akrep resmi önceden döndürülür, saat kendi saatine göre çevirir
        let gold = col(240, 180, 60)
        let len: CGFloat = 26, side = Int(len * 2 + 8)
        let hb = Bitmap(side, side), hc = hb.ctx
        let pc = CGPoint(x: CGFloat(side) / 2, y: CGFloat(side) / 2)
        let a = -8.0 * 30.0 * Double.pi / 180   // -240°
        let tip = CGPoint(x: pc.x + CGFloat(sin(a)) * len, y: pc.y - CGFloat(cos(a)) * len)
        hc.setStrokeColor(gold.cgColor); hc.setLineWidth(3.5); hc.setLineCap(.round)
        hc.move(to: pc); hc.addLine(to: tip); hc.strokePath()
        let mb = Bitmap(6, 40)
        mb.ctx.setFillColor(UIColor.white.cgColor); mb.ctx.fill(CGRect(x: 2, y: 0, width: 2, height: 40))
        let cal = Calendar(identifier: .gregorian), d = Date()
        let h = cal.component(.hour, from: d) % 12, m = cal.component(.minute, from: d)
        Analog.addHand(&L, hb, side / 2, side / 2, DataType.handHour, h * 30 + m / 2)
        L.items.last!.x = Int(nc.x); L.items.last!.y = Int(nc.y)
        Analog.addHand(&L, mb, 3, 40, DataType.handMinute, m * 6)
        L.items.last!.x = Int(nc.x); L.items.last!.y = Int(nc.y)
        let capB = Bitmap(8, 8)
        capB.ctx.setFillColor(gold.cgColor); capB.ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: 8, height: 8))
        L.items.append(Renderer.Item(4, [capB], Int(nc.x) - 4, Int(nc.y) - 4))
        return L
    }
}
