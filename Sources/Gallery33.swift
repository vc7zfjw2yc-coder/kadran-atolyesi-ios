import UIKit

/// Tema galerisi, otuz üçüncü paket: "Yeni Apple tarzı 7". Kullanıcının gönderdiği altı Apple Watch kadranının aynısı
/// (yazı SF). Havalı olanlarda güncelleme saati; hepsinde cevapsız çağrı (AppleMissed.manual). Design: Ali Kıyak
extension Gallery {
    static let catNewApple7 = "Yeni Apple tarzı 7"

    static let extra33: [(String, String, Build)] = [
        ("Lacivert kronograf", catNewApple7, { ngChrono($0) }),
        ("Pusulalı modüler", catNewApple7, { ngCompass($0) }),
        ("Köşe yazılı analog", catNewApple7, { ngCorners($0) }),
        ("Rakamlı yardımcı", catNewApple7, { ngUtility($0, numbers: true) }),
        ("Gerçek hava", catNewApple7, { ngCloudy($0) }),
        ("Sade yardımcı", catNewApple7, { ngUtility($0, numbers: false) }),
    ]
    static let extra33Names = extra33.map { $0.0 }

    // MARK: ortak

    /// Daire çevresinde yazı (köşe yazıları). angle: yazının ortasının açısı (0 = üst, saat yönü). Alt yarıda harfler dik okunur.
    static func arcText(_ b: Bitmap, _ t: String, cx: CGFloat, cy: CGFloat, r: CGFloat, angle: CGFloat, size: CGFloat, color: UIColor, spacing: CGFloat = 1.5) {
        let f = Renderer.font(2, size)
        let chars = t.map { String($0) }
        let widths = chars.map { Renderer.advance(f, $0) + spacing }
        let total = widths.reduce(0, +) - spacing
        let bottom = cos(angle * .pi / 180) < 0
        var s = -total / 2
        let c = b.ctx
        for (i, ch) in chars.enumerated() {
            let mid = s + widths[i] / 2 - spacing / 2
            // yay üzerindeki açı: üstte saat yönünde, altta tersine ilerler
            let a = (angle + (bottom ? -1 : 1) * mid / r * 180 / .pi) * .pi / 180
            let px = cx + sin(a) * r, py = cy - cos(a) * r
            c.saveGState()
            c.translateBy(x: px, y: py)
            c.rotate(by: bottom ? a + .pi : a)
            let w = Renderer.advance(f, ch), gb = Renderer.glyphBounds(f, ch)
            Renderer.drawText(b, ch, f, -w / 2, gb.height / 2, color)
            c.restoreGState()
            s += widths[i]
        }
    }

    /// Küçük etkinlik halkaları: dışta canlı adım halkası, içte iki sabit halka
    static func miniActivity(_ L: inout Renderer.Layout, _ bg: Bitmap, cx: Int, cy: Int, r: Int) {
        let c = bg.ctx
        for (i, cl) in [col(166, 255, 0), col(0, 216, 255)].enumerated() {
            let rr = CGFloat(r) - 8 - CGFloat(i) * 7
            c.setStrokeColor(cl.withAlphaComponent(0.25).cgColor); c.setLineWidth(5)
            c.strokeEllipse(in: CGRect(x: CGFloat(cx) - rr, y: CGFloat(cy) - rr, width: 2 * rr, height: 2 * rr))
            c.setStrokeColor(cl.cgColor); c.setLineCap(.round)
            c.addArc(center: CGPoint(x: cx, y: cy), radius: rr, startAngle: -.pi / 2, endAngle: -.pi / 2 + .pi * (i == 0 ? 1.2 : 0.8), clockwise: false)
            c.strokePath()
        }
        let d = 2 * r
        let it = Renderer.Item(5, fullRing(d, 5, col(250, 17, 79), col(250, 17, 79).withAlphaComponent(0.25)), cx - r, cy - r, type: Templates.gaugeSteps, sample: 7)
        it.tag = "halka"
        L.items.append(it)
    }

    /// Ekran merkezinde olmayan ibreler (küçük analog kadran)
    static func handsAt(_ L: inout Renderer.Layout, cx: Int, cy: Int, hourLen: Int, minLen: Int, secLen: Int, color: UIColor, second: UIColor) {
        let cal = Calendar(identifier: .gregorian), d = Date()
        let h = cal.component(.hour, from: d) % 12, m = cal.component(.minute, from: d), sc = cal.component(.second, from: d)
        func add(_ b: Bitmap, _ len: Int, _ type: Int, _ angle: Int) {
            let it = Renderer.Item(8, [b], cx, cy, type: type, sample: angle)
            it.px = b.w / 2; it.py = len
            L.items.append(it)
        }
        add(roundBar(9, hourLen, 10, color), hourLen, DataType.handHour, h * 30 + m / 2)
        add(roundBar(7, minLen, 10, color), minLen, DataType.handMinute, m * 6)
        add(needle(secLen, 16, second, 2.5), secLen, DataType.handSecond, sc * 6)
        let cap = Bitmap(12, 12)
        cap.ctx.setFillColor(second.cgColor); cap.ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: 12, height: 12))
        L.items.append(Renderer.Item(4, [cap], cx - 6, cy - 6))
    }

    /// Daire içinde sembol (köşe simgeleri)
    static func roundIcon(_ bg: Bitmap, cx: CGFloat, cy: CGFloat, r: CGFloat, fill: UIColor, symbols: [String], symColor: UIColor, symSize: CGFloat) {
        bg.ctx.setFillColor(fill.cgColor)
        bg.ctx.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
        symAny(bg, symbols, symSize, symColor, cx: cx, cy: cy)
    }

    // MARK: 1 · Lacivert kronograf

    static func ngChrono(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        radialBg(bg, center: CGPoint(x: CGFloat(CX), y: CGFloat(CY)), radius: 280, inner: col(26, 44, 82), outer: col(8, 16, 36))
        ticks(c, 196, 12, 7, .white, col(150, 160, 185), 3, 1.5)
        aRadialText(bg, (1...12).map { ("\($0)", $0 % 12) }, r: 158, font: 2, size: 28) { _ in .white }
        // iki küçük kadran
        func sub(_ cy: CGFloat, _ labels: [(String, CGFloat)]) {
            let r: CGFloat = 46
            c.setFillColor(col(18, 32, 64).cgColor); c.fillEllipse(in: CGRect(x: CGFloat(CX) - r, y: cy - r, width: 2 * r, height: 2 * r))
            c.setStrokeColor(col(70, 90, 130).cgColor); c.setLineWidth(1.5)
            c.strokeEllipse(in: CGRect(x: CGFloat(CX) - r, y: cy - r, width: 2 * r, height: 2 * r))
            c.setStrokeColor(col(170, 180, 205).cgColor); c.setLineWidth(1.5)
            for i in 0..<24 {
                let (dx, dy) = ang(CGFloat(i) * 15)
                let l: CGFloat = i % 2 == 0 ? 6 : 3
                c.move(to: CGPoint(x: CGFloat(CX) + dx * (r - 2), y: cy + dy * (r - 2)))
                c.addLine(to: CGPoint(x: CGFloat(CX) + dx * (r - 2 - l), y: cy + dy * (r - 2 - l)))
                c.strokePath()
            }
            for (t, a) in labels {
                let (dx, dy) = ang(a)
                text(bg, t, 2, 13, .white, cx: CGFloat(CX) + dx * (r - 19), cy: cy + dy * (r - 19))
            }
        }
        sub(CGFloat(CY) - 74, [("30", 0), ("10", 120), ("20", 240)])
        sub(CGFloat(CY) + 76, [("60", 0), ("15", 90), ("30", 180), ("45", 270)])
        // kronograf ibresi (turuncu, 12'yi gösterir)
        c.setStrokeColor(aOrange.cgColor); c.setLineWidth(2)
        c.move(to: CGPoint(x: CGFloat(CX), y: CGFloat(CY) + 26)); c.addLine(to: CGPoint(x: CGFloat(CX), y: CGFloat(CY) - 190)); c.strokePath()
        // köşeler
        symAny(bg, ["sun.max.fill", "sun.max"], 30, .white, cx: 40, cy: 42)
        roundIcon(bg, cx: CGFloat(W) - 40, cy: 42, r: 22, fill: aBlue, symbols: ["timer", "stopwatch.fill"], symColor: .white, symSize: 22)
        roundIcon(bg, cx: 40, cy: CGFloat(H) - 42, r: 22, fill: col(60, 64, 72), symbols: ["camera.macro", "leaf.fill"], symColor: col(150, 215, 230), symSize: 24)
        var L = Renderer.Layout(bg: bg)
        miniActivity(&L, bg, cx: W - 40, cy: H - 42, r: 22)
        aHands(&L, hour: .white, minute: .white, second: aOrange, cap: aOrange)
        return L
    }

    // MARK: 2 · Pusulalı modüler

    static func ngCompass(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let red = col(255, 69, 58)
        roundIcon(bg, cx: 62, cy: 66, r: 40, fill: aTile, symbols: ["music.note"], symColor: .white, symSize: 34)
        roundIcon(bg, cx: 62, cy: 162, r: 40, fill: aTile, symbols: ["figure.run"], symColor: aGreen, symSize: 36)
        // sağ üstte küçük analog kadran
        let ax: CGFloat = 288, ay: CGFloat = 116, ar: CGFloat = 104
        c.setFillColor(col(36, 36, 38).cgColor); c.fillEllipse(in: CGRect(x: ax - ar, y: ay - ar, width: 2 * ar, height: 2 * ar))
        c.setLineCap(.round)
        for i in 0..<60 {
            let (dx, dy) = ang(CGFloat(i) * 6)
            let big = i % 5 == 0
            c.setStrokeColor((big ? UIColor.white : col(120, 120, 125)).cgColor); c.setLineWidth(big ? 4 : 1.5)
            let l: CGFloat = big ? 14 : 6
            c.move(to: CGPoint(x: ax + dx * (ar - 6), y: ay + dy * (ar - 6)))
            c.addLine(to: CGPoint(x: ax + dx * (ar - 6 - l), y: ay + dy * (ar - 6 - l)))
            c.strokePath()
        }
        // pusula şeridi (süs): kırmızı dereceler, beyaz çizgiler, yön harfleri
        let marks: [(String, CGFloat)] = [("270", 36), ("300", 120), ("330", 205), ("0", 290), ("30", 374)]
        for m in marks { text(bg, m.0, 2, 17, red, cx: m.1, cy: 296) }
        for i in 0..<41 {
            let x = 26 + CGFloat(i) * (CGFloat(W) - 52) / 40
            let long = i % 4 == 0
            c.setStrokeColor((long ? UIColor.white : col(130, 130, 135)).cgColor); c.setLineWidth(long ? 3 : 1.5)
            c.move(to: CGPoint(x: x, y: 318)); c.addLine(to: CGPoint(x: x, y: long ? 356 : 342)); c.strokePath()
        }
        c.setFillColor(red.cgColor); c.fill(CGRect(x: CGFloat(CX) - 9, y: 346, width: 18, height: 12))
        for m in [("B", 26.0), ("KB", 120.0), ("K", 290.0), ("KD", 384.0)] as [(String, CGFloat)] { text(bg, m.0, 2, 18, .white, cx: m.1, cy: 384) }
        var L = Renderer.Layout(bg: bg)
        // pusula yönü saate gelmiyor: yerinde aynı kırmızıyla kısa tarih
        dayDate(&L, 26, 254, 24, red, red)
        handsAt(&L, cx: Int(ax), cy: Int(ay), hourLen: 52, minLen: 82, secLen: 88, color: .white, second: aOrange)
        return L
    }

    // MARK: 3 · Köşe yazılı analog

    static func ngCorners(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        ticks(c, 194, 0, 8, .white, col(110, 110, 115), 0, 2)
        c.setFillColor(UIColor.white.cgColor)
        for i in 0..<12 {
            c.saveGState()
            c.translateBy(x: CGFloat(CX), y: CGFloat(CY)); c.rotate(by: CGFloat(i) * .pi / 6)
            c.addPath(UIBezierPath(roundedRect: CGRect(x: -5, y: -182, width: 10, height: 34), cornerRadius: 5).cgPath); c.fillPath()
            c.restoreGState()
        }
        let orange = col(255, 99, 71)
        arcText(bg, "PODCASTLER", cx: CGFloat(CX), cy: CGFloat(CY), r: 214, angle: -42, size: 17, color: orange)
        arcText(bg, "MÜZİK", cx: CGFloat(CX), cy: CGFloat(CY), r: 214, angle: 138, size: 17, color: orange)
        symAny(bg, ["dot.radiowaves.left.and.right", "antenna.radiowaves.left.and.right"], 26, .white, cx: 34, cy: 38)
        roundIcon(bg, cx: CGFloat(W) - 38, cy: 40, r: 24, fill: orange, symbols: ["ellipsis.message.fill", "message.fill"], symColor: .white, symSize: 24)
        symAny(bg, ["figure.run"], 28, orange, cx: 38, cy: CGFloat(H) - 40)
        symAny(bg, ["music.note"], 28, .white, cx: CGFloat(W) - 36, cy: CGFloat(H) - 40)
        var L = Renderer.Layout(bg: bg)
        aHands(&L, hour: .white, minute: .white, second: col(255, 59, 48), cap: col(255, 59, 48))
        return L
    }

    // MARK: 4 ve 6 · Rakamlı / sade yardımcı

    static func ngUtility(_ s: Design, numbers: Bool) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        if numbers {
            ticks(c, 160, 0, 6, .white, col(110, 110, 115), 0, 1.5)
            for i in 1..<12 {
                let (dx, dy) = ang(CGFloat(i) * 30)
                text(bg, "\(i * 5)", 2, 17, col(150, 150, 155), cx: CGFloat(CX) + dx * 182, cy: CGFloat(CY) + dy * 182)
            }
        } else {
            ticks(c, 190, 0, 7, .white, col(110, 110, 115), 0, 1.5)
        }
        c.setFillColor(UIColor.white.cgColor)
        let outer: CGFloat = numbers ? 148 : 178
        for i in 0..<12 {
            c.saveGState()
            c.translateBy(x: CGFloat(CX), y: CGFloat(CY)); c.rotate(by: CGFloat(i) * .pi / 6)
            c.addPath(UIBezierPath(roundedRect: CGRect(x: -4.5, y: -outer, width: 9, height: 32), cornerRadius: 4.5).cgPath); c.fillPath()
            c.restoreGState()
        }
        bg.draw(moonDisk(34, moonPhase()), W - 26 - 34, 24)
        var L = Renderer.Layout(bg: bg)
        // sol üst: canlı derece ve güncelleme saati
        liveTemp(&L, 26, col(200, 200, 205), x: 22, y: 40, align: Align.left)
        updStamp(&L, x: 22, cy: 70, size: 15, color: aGray, align: Align.left)
        // sol alt: etkinlik halkaları
        miniActivity(&L, bg, cx: 46, cy: H - 46, r: 24)
        // sağ alt: canlı saat ve kronometre simgesi
        let ck = clk(2, 22, 86, .white, .white)
        let tw = 4 * ck.dw + ck.cw
        Templates.hhmm(&L, ck, W - 24 - 26 - tw, H - 46 - ck.dh / 2)
        symAny(bg, ["timer", "stopwatch"], 18, .white, cx: CGFloat(W) - 34, cy: CGFloat(H) - 46)
        aHands(&L, hour: .white, minute: .white, second: col(255, 149, 0), cap: col(255, 149, 0))
        return L
    }

    // MARK: 5 · Gerçek hava: arka planda havaya göre gerçek fotoğraf (Commons, kamu malı / CC0)

    /// Şu anki havanın fotoğraf adı (wx_<ad>.jpg, derlemede uygulamaya konur)
    private static var skyForced: String? = nil
    /// denetim: belli bir havanın görünümü; galeride "Saatleri gör" örnek havası (WxPreview)
    static var skyOverride: String? {
        get {
            guard let p = WxPreview.now else { return skyForced }
            if p.twi { return p.code <= 2 ? "alacakaranlik" : "alaca_bulutlu" }
            switch p.code {
            case 0: return p.day ? "gunesli" : "acik_gece"
            case 1, 2: return p.day ? "parcali_gunduz" : "parcali_gece"
            case 3: return p.day ? "bulutlu" : "bulutlu_gece"
            default: return "yagmurlu"
            }
        }
        set { skyForced = newValue }
    }
    static func skyPhotoName() -> String {
        if let o = skyOverride { return o }
        let d = UserDefaults.standard
        let c = d.object(forKey: "cCode") as? Int ?? 2, day = WeatherFetcher.dayNow
        switch c {
        case 0: return day ? "acik_gunduz" : "acik_gece"
        case 1, 2: return day ? "parcali_gunduz" : "parcali_gece"
        case 3: return "bulutlu"
        case 45, 48: return "sisli"
        case 51...67, 80...82: return "yagmurlu"
        case 71...77, 85, 86: return "karli"
        default: return "firtina"
        }
    }
    static func skyPhoto(_ set: String = "wx", alt: Bool = false) -> CGImage? {
        var n = skyPhotoName()
        // örnek hava: manzara fotoğraflarında (Gerçek hava) güneşli ve bulutlu gece ayrı değil
        if set == "wx", WxPreview.now != nil { n = ["gunesli": "acik_gunduz", "bulutlu_gece": "bulutlu", "alacakaranlik": "acik_gece", "alaca_bulutlu": "bulutlu"][n] ?? n }
        // Gökyüzü hava: kapalı, yağmurlu, karlı, sisli havada alacakaranlık
        let covered = ["bulutlu", "yagmurlu", "karli", "sisli", "firtina"].contains(n)
        if set == "wx2", n == "alaca_bulutlu" || (covered && skyOverride == nil && WeatherFetcher.twilightNow), let im = hwOvercastDusk() { return im }
        // Gökyüzü hava: bulutlu gecenin kendi fotoğrafı var
        if set == "wx2", n == "bulutlu", skyOverride == nil, !WeatherFetcher.dayNow { n = "bulutlu_gece" }
        // Gökyüzü hava: açık gündüz güneş parlıyorsa güneşli fotoğraf, parlamıyorsa (sabah, pus) mavi gökyüzü
        if set == "wx2", n == "acik_gunduz", skyOverride == nil, WeatherFetcher.sunnyNow { n = "gunesli" }
        // Gökyüzü hava: gün batımından sonraki / doğumundan önceki bir saat, açık ve parçalı gecede alacakaranlık gökyüzü
        if set == "wx2", ["acik_gece", "parcali_gece"].contains(n), skyOverride == nil, WeatherFetcher.twilightNow { n = "alacakaranlik" }
        // Gökyüzü hava 2: parçalı ve bulutlu gecede ay yerine lacivert bulutlu gece gökyüzü
        if set == "wx2", alt, ["parcali_gece", "bulutlu_gece"].contains(n) { n += "2" }
        guard let u = Bundle.main.url(forResource: set + "_" + n, withExtension: "jpg"),
              let d = try? Data(contentsOf: u), let im = UIImage(data: d)?.cgImage else { return nil }
        return im
    }

    /// sky: true → "Gökyüzü hava": manzara değil doğrudan gökyüzü / hava fotoğrafları (wx2_)
    static func ngCloudy(_ s: Design, moving: Bool = false, sky skyOnly: Bool = false, night2: Bool = false, sky3: Bool = false, live: Bool = false) -> Renderer.Layout {
        let bg = live ? Bitmap(W, H) : black(), c = bg.ctx
        if live {
            // Gökyüzü hava 4: zemin saydam kalır, gökyüzü ayrı canlı öğedir
        } else if sky3 {
            // Gökyüzü hava 3: Sade gökyüzü'nün gökyüzü resimleri (gündüz, akşam, gece); ay derecenin sağında, yazılara binmez
            _ = hwSky(bg, real: true, moon: CGPoint(x: 352, y: 236))
        } else if let img = skyPhoto(skyOnly ? "wx2" : "wx", alt: night2) {
            bg.draw(img, CGRect(x: 0, y: 0, width: W, height: H))
            // yazılar okunsun: üstte ve altta koyulaşma, gece ayrıca biraz daha koyu
            let cs = CGColorSpaceCreateDeviceRGB()
            let night = skyOverride.map { $0.hasSuffix("gece") } ?? !WeatherFetcher.dayNow
            // Gökyüzü hava / güneşli: güneş altta; koyulaşma az olsun ki güneş parlak görünsün
            let sunny = skyOnly && (skyOverride == "gunesli" || (skyOverride == nil && skyPhotoName() == "acik_gunduz" && WeatherFetcher.sunnyNow))
            // alacakaranlık: ufuktaki turuncu kararmasın
            let twi = skyOnly && (skyOverride.map { $0.hasPrefix("alaca") } ?? WeatherFetcher.twilightNow)
            c.setFillColor(UIColor(white: 0, alpha: sunny ? 0.08 : (twi ? 0.12 : (night ? 0.28 : 0.2))).cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
            if let g = CGGradient(colorsSpace: cs, colors: [UIColor(white: 0, alpha: 0.55).cgColor, UIColor(white: 0, alpha: 0).cgColor] as CFArray, locations: [0, 1]) {
                c.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 170), options: [])
            }
            if let g = CGGradient(colorsSpace: cs, colors: [UIColor(white: 0, alpha: 0).cgColor, UIColor(white: 0, alpha: sunny ? 0.15 : (twi ? 0.3 : 0.6)).cgColor] as CFArray, locations: [0, 1]) {
                c.drawLinearGradient(g, start: CGPoint(x: 0, y: 280), end: CGPoint(x: 0, y: CGFloat(H)), options: [])
            }
        } else {
            vgrad(bg, CGRect(x: 0, y: 0, width: W, height: H), [96, 92, 128], [128, 118, 150])
        }
        let e = wxExtra()
        let glass = UIColor(white: 1, alpha: 0.18)
        // sol üst: pil (canlı halka ve yüzde)
        bg.ctx.setFillColor(glass.cgColor)
        bg.ctx.fillEllipse(in: CGRect(x: 26, y: 20, width: 76, height: 76))
        bg.ctx.setFillColor(glass.cgColor)
        if !live { bg.ctx.fillEllipse(in: CGRect(x: CGFloat(W) - 102, y: 20, width: 76, height: 76)) }
        if e.hasLoHi { text(bg, "Y:\(e.hi)° D:\(e.lo)°", 2, 24, .white, cx: CGFloat(CX), cy: 298) }
        // alttaki üç gösterge: UV, rüzgâr, nem (gönderildiği andaki değerler)
        let soft = UIColor(white: 0, alpha: 0.45)
        for (i, cx) in [85, CX, W - 85].enumerated() {
            let r: CGFloat = 40
            c.setFillColor(soft.cgColor); c.fillEllipse(in: CGRect(x: CGFloat(cx) - r, y: 430 - r, width: 2 * r, height: 2 * r))
            c.setLineCap(.round)
            switch i {
            case 0:
                c.setStrokeColor(UIColor(white: 1, alpha: 0.3).cgColor); c.setLineWidth(5)
                c.addArc(center: CGPoint(x: cx, y: 430), radius: r - 7, startAngle: .pi * 0.75, endAngle: .pi * 2.25, clockwise: false); c.strokePath()
                // Gökyüzü hava: o anki UV (gece 0); diğerlerinde günün en yükseği
                let uv = skyOnly ? (!WeatherFetcher.dayNow && skyOverride == nil ? 0 : max(0, UserDefaults.standard.object(forKey: "cUV") as? Int ?? e.uv)) : max(0, e.uv)
                c.setStrokeColor(aGreen.cgColor)
                c.addArc(center: CGPoint(x: cx, y: 430), radius: r - 7, startAngle: .pi * 0.75, endAngle: .pi * (0.75 + 1.5 * min(1, CGFloat(uv) / 11)) + 0.01, clockwise: false); c.strokePath()
                text(bg, "\(uv)", 2, 28, .white, cx: CGFloat(cx), cy: 426)
                text(bg, "UV", 2, 12, .white, cx: CGFloat(cx), cy: 452)
            case 1:
                break   // ortada telefon bağlantı simgesi (canlı)
            default:
                let hum = max(0, e.hum)
                c.setStrokeColor(UIColor(white: 1, alpha: 0.3).cgColor); c.setLineWidth(5)
                c.strokeEllipse(in: CGRect(x: CGFloat(cx) - r + 7, y: 430 - r + 7, width: 2 * r - 14, height: 2 * r - 14))
                c.setStrokeColor(aCyan.cgColor)
                c.addArc(center: CGPoint(x: cx, y: 430), radius: r - 7, startAngle: -.pi / 2, endAngle: -.pi / 2 + 2 * .pi * CGFloat(hum) / 100 + 0.01, clockwise: false); c.strokePath()
                text(bg, "%\(hum)", 2, 22, .white, cx: CGFloat(cx), cy: 425)
                text(bg, "NEM", 2, 12, .white, cx: CGFloat(cx), cy: 452)
            }
        }
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 44, 196, .white, .white)
        putClock(&L, ck, 32)
        if !live { liveIcon(&L, 48, W - 64 - 24, 58 - 24) }
        // sol üst pil: köşenin yuvarlağına girmesin diye içeride ve büyük
        let pr = Renderer.Item(5, fullRing(76, 5, aGreen, UIColor(white: 1, alpha: 0.25)), 26, 20, type: Templates.gaugeBattery, sample: 8)
        pr.tag = "halka"
        L.items.append(pr)
        // pil: rakam ortada, "%" altında küçük (yüzde işareti halkadan taşmasın)
        aNum(&L, DataType.battery, size: 24, color: .white, x: 64, cy: 53, align: Align.center, sample: 85)
        text(bg, "%", 2, 13, .white, cx: 64, cy: 76)
        var li = Renderer.linkIcons(20)
        if li[0].w > 70 { li = Renderer.linkIcons(Int(20 * 70 / CGFloat(li[0].w))) }   // geniş simge stili dairenin içine sığsın
        L.items.append(Renderer.Item(5, li, CX - li[0].w / 2, 430 - li[0].h / 2, type: Renderer.typeLink, sample: 1))
        if live {
            var fs: CGFloat = 30
            while Renderer.advance(Renderer.font(2, fs), e.city) > 300, fs > 16 { fs -= 1 }
            hwText(bg, e.city, Renderer.font(2, fs), CGFloat(CX), 112, .white)
        } else { cityLive(&L, bg, size: 30, color: .white, x: CX, cy: 112, align: Align.center, maxW: 320) }
        if skyOnly {
            // derece işareti rakamın hemen yanında dursun (tek haneli derecede uzakta kalıyordu): rakamlar sağa yaslı, ° hemen sağında
            let dw = Renderer.digitSet(Renderer.font(2, 104), .white, .white).w
            let degW = Renderer.textImage(Renderer.font(2, 80), "°", .white).w
            liveTemp(&L, 104, .white, x: CX + dw - degW / 2, y: 192, align: Align.right, degSize: 80)
        } else {
            liveTemp(&L, 104, .white, x: CX - 6, y: 192, align: Align.center, degSize: 80)
        }
        if !live { wxWords(&L, x: CX, cy: 266, size: 24, color: UIColor(white: 1, alpha: 0.85), align: Align.center) }
        updStamp(&L, x: CX, cy: 328, size: 18, color: UIColor(white: 1, alpha: 0.8), align: Align.center)
        // "Hareketli hava": bulutlu havalarda derecenin arkasında saniyeyle kayan bulutlar
        if moving {
            let sky = skyPhotoName()
            // yağmur / kar en arkada değil bulutların önünde düşsün: önce o eklenir, bulut en başa geçer
            if ["yagmurlu", "firtina"].contains(sky) { fallingLayer(&L, snow: false) }
            if sky == "karli" { fallingLayer(&L, snow: true) }
            // yağmur ve karda yalnız düşen damla / tane (bulutla birlikte dosya saate sığmıyor)
            // Gökyüzü hava / parçalı gündüz: fotoğrafın kendisi bulut dolu; kayan şerit eklenince dosya saate sığmıyor (renkler basamaklanıyordu)
            if ["parcali_gunduz", "parcali_gece", "bulutlu", "sisli"].contains(sky) && !skyOnly {   // Gökyüzü hava: fotoğraf zaten gökyüzü; kayan şeritle saatte dosya sığmıyor, renkler lekeleniyordu
                movingClouds(&L, y: skyOnly ? 118 : 104, h: skyOnly ? 112 : 140, alpha: 0.6)
            }
        }
        return L
    }
}
