import UIKit

/// Tema galerisi, on dokuzuncu paket: kullanıcının gönderdiği iki modüler kadranın yerleşimiyle, Türkçe ve °C.
/// Saatin ölçemediği bilgilerin (kat, mesafe, ayakta durma) yerine saatte olanlar kondu. Yönetici: Ali Kıyak
extension Gallery {
    static let extra19: [(String, String, Build)] = [
        ("Halkalar ve değerler", "Apple tarzı", { ringsAndStats($0) }),
        ("Hava ve 3 gün", "Apple tarzı", { weatherThreeDays($0) }),
    ]

    static let trDaysUpper = ["PZT", "SAL", "ÇAR", "PER", "CUM", "CMT", "PAZ"]

    /// Sağ üstte kırmızı gün adı ve beyaz gün (örnekteki "FRI 31" gibi)
    static func topRightDate(_ L: inout Renderer.Layout, nd: (imgs: [Bitmap], w: Int, h: Int), size: CGFloat, right: Int, cy: Int) {
        let t = Templates.now()
        let f = Renderer.font(2, size)
        let dw = sideWords(f, trDaysUpper, col(255, 69, 58), left: false)
        let numW = t.day < 10 ? nd.w : 2 * nd.w
        L.items.append(Renderer.Item(6, nd.imgs, right, cy - nd.h / 2, type: DataType.day, align: Align.right, dw: nd.w, dh: nd.h, sample: t.day))
        L.items.append(Renderer.Item(5, dw.imgs, right - numW - 10 - dw.w, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
    }

    // MARK: Halkalar ve değerler: sol üstte canlı hava, sağda büyük saat; ortada üç iç içe halka (adım, nabız, pil),
    // yanlarda ADIM / NABIZ / NEM / KALORİ; altta gün doğumu-batımı, pil yayı ve semt

    static func ringsAndStats(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra()
        let pink = col(250, 40, 110), green = col(160, 240, 30), cyan = col(20, 225, 215), red = col(255, 80, 70)
        let orange = col(255, 120, 40), purple = col(200, 80, 255)
        // yan etiketler
        leftText(bg, "ADIM", 2, 26, pink, x: 22, cy: 236)
        rightText(bg, "NABIZ", 2, 26, green, right: CGFloat(W - 22), cy: 236)
        leftText(bg, "NEM", 2, 26, cyan, x: 22, cy: 330)
        rightText(bg, "KALORİ", 2, 26, red, right: CGFloat(W - 22), cy: 330)
        // nem (kadran gönderilirken yazılır)
        leftText(bg, e.hum >= 0 ? "%\(e.hum)" : "--", 2, 40, .white, x: 22, cy: 368)
        // alt sol: sıradaki gün doğumu/batımı
        sym(bg, e.nextIsSet ? "sunset.fill" : "sunrise.fill", 22, col(255, 190, 60), cx: 66, cy: 476)
        text(bg, e.nextTime, 2, 30, .white, cx: 66, cy: 440)
        // alt sağ: semt
        var city = e.city
        if let comma = city.firstIndex(of: ",") { city = String(city[city.index(after: comma)...]).trimmingCharacters(in: .whitespaces) }
        if city.count > 9 { city = String(city.prefix(8)) + "…" }
        text(bg, city, 2, 24, .white, cx: CGFloat(W - 72), cy: 440)
        sym(bg, "mappin.circle.fill", 22, purple, cx: CGFloat(W - 72), cy: 476)
        sym(bg, "bolt.fill", 18, orange, cx: CGFloat(CX), cy: 482)
        _ = c

        var L = Renderer.Layout(bg: bg)
        let nd = Renderer.digitSet(Renderer.font(2, 40), .white, .white)
        // sağ üst tarih ve büyük saat
        topRightDate(&L, nd: nd, size: 34, right: W - 20, cy: 32)
        let ck = clk(2, 112, 262, .white, .white)
        putClock(&L, ck, 66, x: W - 16 - (4 * ck.dw + ck.cw))
        // sol üst canlı hava
        let n0 = L.items.count
        liveIcon(&L, 54, 40, 70)
        liveTempC(&L, font: 2, size: 40, unitSize: 22, color: .white, x: 22, cy: 152)
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        // ortadaki iç içe halkalar
        let rc = (x: CX, y: 290)
        L.items.append(Renderer.Item(5, sixFrames(fullRingFrames(160, 20, pink, pink.withAlphaComponent(0.22))), rc.x - 80, rc.y - 80, type: Templates.gaugeSteps, sample: 8))
        L.items.append(Renderer.Item(5, sixFrames(fullRingFrames(114, 20, green, green.withAlphaComponent(0.22))), rc.x - 57, rc.y - 57, type: Templates.gaugeHeart, sample: 6))
        L.items.append(Renderer.Item(5, sixFrames(fullRingFrames(68, 20, cyan, cyan.withAlphaComponent(0.22))), rc.x - 34, rc.y - 34, type: Templates.gaugeBattery, sample: 9))
        // sayılar
        L.items.append(Renderer.Item(6, nd.imgs, 22, 274 - nd.h / 2, type: DataType.steps, align: Align.left, dw: nd.w, dh: nd.h, sample: 4580))
        L.items.append(Renderer.Item(6, nd.imgs, W - 22, 274 - nd.h / 2, type: DataType.heart, align: Align.right, dw: nd.w, dh: nd.h, sample: 115))
        L.items.append(Renderer.Item(6, nd.imgs, W - 22, 368 - nd.h / 2, type: DataType.kcal, align: Align.right, dw: nd.w, dh: nd.h, sample: 458))
        // alt orta: turuncu pil yayı ve yüzde
        func arc() -> [Bitmap] {
            (0...10).map { i -> Bitmap in
                let b = Bitmap(110, 110), bc = b.ctx
                bc.setLineCap(.round); bc.setLineWidth(10)
                bc.setStrokeColor(orange.withAlphaComponent(0.22).cgColor)
                bc.addArc(center: CGPoint(x: 55, y: 55), radius: 48, startAngle: .pi * 0.72, endAngle: .pi * 2.28, clockwise: false); bc.strokePath()
                if i > 0 {
                    bc.setStrokeColor(orange.cgColor)
                    bc.addArc(center: CGPoint(x: 55, y: 55), radius: 48, startAngle: .pi * 0.72, endAngle: .pi * 0.72 + .pi * 1.56 * CGFloat(i) / 10, clockwise: false); bc.strokePath()
                }
                return b
            }
        }
        L.items.append(Renderer.Item(5, sixFrames(arc()), CX - 55, 404, type: Templates.gaugeBattery, sample: 10))
        let bd = Renderer.digitSet(Renderer.font(2, 30), .white, .white)
        L.items.append(Renderer.Item(6, bd.imgs, CX, 456 - bd.h / 2, type: DataType.battery, align: Align.center, dw: bd.w, dh: bd.h, sample: 100))
        L.wxTimeY = 196
        L.wxTimeSmall = true
        return L
    }

    // MARK: Hava ve 3 gün: sol üstte pil halkası, sağda büyük saat; solda canlı sıcaklık, durum ve hissedilen,
    // sağda 3 günlük tahmin; altta basınç, rüzgâr, nem

    static func weatherThreeDays(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let e = wxExtra(), now = nowWeather()
        let d = UserDefaults.standard
        let gray = UIColor(white: 1, alpha: 0.62), green = col(30, 200, 100)
        // durum ve hissedilen
        leftText(bg, now.name, 2, 30, .white, x: 22, cy: 304)
        if d.object(forKey: "xFeel") != nil {
            leftText(bg, "hissedilen", 2, 22, gray, x: 22, cy: 346)
            rightText(bg, "\(d.integer(forKey: "xFeel"))°", 2, 24, gray, right: 196, cy: 346)
        }
        // ayırıcı ve 3 günlük tahmin
        c.setStrokeColor(UIColor(white: 1, alpha: 0.25).cgColor); c.setLineWidth(1.5)
        c.move(to: CGPoint(x: 210, y: 190)); c.addLine(to: CGPoint(x: 210, y: 368)); c.strokePath()
        for (k, f) in e.fc.prefix(3).enumerated() where f.count == 4 {
            let cy = CGFloat(212 + k * 56)
            leftText(bg, trDaysUpper[max(0, min(6, f[3]))], 2, 24, gray, x: 226, cy: cy)
            bg.draw(Weather.icon(Weather.iconFor(f[0], true), 40), 282, cy - 20)
            rightText(bg, "\(f[1])°", 2, 26, .white, right: CGFloat(W - 22), cy: cy)
        }
        // altta üç değer
        let cols: [(String, UIColor, String, String)] = [
            ("gauge.with.dots.needle.33percent", col(230, 40, 90), d.object(forKey: "xPress") != nil ? "\(d.integer(forKey: "xPress"))" : "--", "hPa"),
            ("wind", col(40, 190, 240), e.wind >= 0 ? "\(e.wind)" : "--", "km/sa"),
            ("drop", col(40, 150, 255), e.hum >= 0 ? "\(e.hum)" : "--", "%"),
        ]
        for (k, v) in cols.enumerated() {
            let cx = CGFloat(70 + k * 135)
            symAny(bg, [v.0, "gauge"], 26, v.1, cx: cx, cy: 404)
            text(bg, v.2, 2, 34, .white, cx: cx, cy: 446)
            text(bg, v.3, 2, 17, gray, cx: cx, cy: 478)
        }
        // pil halkasının içindeki yazı
        text(bg, "PİL", 2, 16, gray, cx: 72, cy: 134)

        var L = Renderer.Layout(bg: bg)
        let nd = Renderer.digitSet(Renderer.font(2, 34), .white, .white)
        topRightDate(&L, nd: nd, size: 34, right: W - 20, cy: 32)
        let ck = clk(2, 112, 262, .white, .white)
        putClock(&L, ck, 64, x: W - 16 - (4 * ck.dw + ck.cw))
        // sol üst pil halkası
        L.items.append(Renderer.Item(5, sixFrames(fullRingFrames(112, 9, green, green.withAlphaComponent(0.25))), 16, 64, type: Templates.gaugeBattery, sample: 8))
        L.items.append(Renderer.Item(6, nd.imgs, 72, 108 - nd.h / 2, type: DataType.battery, align: Align.center, dw: nd.w, dh: nd.h, sample: 84))
        // canlı sıcaklık ve simge
        let n0 = L.items.count
        liveTempC(&L, font: 2, size: 62, unitSize: 30, color: .white, x: 18, cy: 236)
        liveIcon(&L, 66, 132, 196)
        for it in L.items[n0...] { it.tag = "sabit_hava" }
        L.wxTimeY = 178
        L.wxTimeSmall = true
        return L
    }
}
