import UIKit

/// Tema galerisi, otuz dördüncü paket: hareketli bulut denemesi. Saatin kendi kendine değişen değerlerinden biri
/// saniye mi diye bakılır; üç bulut şeridi üç farklı değere bağlıdır, hangisi akıyorsa o değer saniyedir. Design: Ali Kıyak
extension Gallery {
    static let extra34: [(String, String, Build)] = [
        ("Hareket denemesi", "Dijital", { motionProbe($0) }),
        ("Hareketli hava", catNewApple7, { ngCloudy($0, moving: true) }),
        ("Güneş yolu", catNewApple7, { solarPath($0) }),
        ("Modüler sade hava", catNewApple7, { modularWeather($0) }),
        ("Gökyüzü hava", catNewApple7, { ngCloudy($0, moving: true, sky: true) }),
        ("Gökyüzü hava sabit", catNewApple7, { ngCloudy($0, moving: false, sky: true) }),
        ("Gökyüzü hava 2", catNewApple7, { ngCloudy($0, moving: true, sky: true, night2: true) }),
        ("Gökyüzü hava 2 sabit", catNewApple7, { ngCloudy($0, moving: false, sky: true, night2: true) }),
        ("Modüler tahmin", catNewApple7, { modularForecast($0) }),
        ("Harita Pro", "Canlı hava", { mapPro($0) }),
        ("Hava ekranı", catHava, { hwScreen($0) }),
    ]
    static let extra34Names = extra34.map { $0.0 }

    /// Yatayda kendini tekrar eden bulut şeridinin bir karesi (period: tekrar boyu, shift: kayma)
    static func cloudStrip(w: Int, h: Int, period: CGFloat, shift: CGFloat, alpha: CGFloat = 0.92) -> Bitmap {
        let b = Bitmap(w, h), c = b.ctx
        c.setFillColor(UIColor(white: 1, alpha: alpha).cgColor)
        let sx = period / 240, sy = CGFloat(h) / 60   // bulut biçimi 240x60'lık tekrara göre çizildi
        c.saveGState(); c.scaleBy(x: sx, y: sy)
        let w0 = CGFloat(w) / sx, hh: CGFloat = 60, p0: CGFloat = 240, sh = shift / sx
        // tek bir tekrar içindeki bulutlar (düz beyaz: dosya küçük kalır)
        let puffs: [(CGFloat, CGFloat, CGFloat)] = [(20, 0.62, 16), (40, 0.45, 22), (64, 0.55, 18), (84, 0.7, 12),
                                                    (170, 0.6, 13), (186, 0.42, 18), (206, 0.56, 14)]
        // üst üste binen parçalar ayrı ayrı boyanınca yarı saydam bulutta koyu lekeler olur: tek yol olarak doldur
        let path = CGMutablePath()
        var k: CGFloat = -1
        while k * p0 < w0 + p0 {
            for p in puffs {
                let x = k * p0 + p.0 + sh
                path.addEllipse(in: CGRect(x: x - p.2, y: p.1 * hh - p.2, width: 2 * p.2, height: 2 * p.2))
            }
            for (x0, x1) in [(CGFloat(8), CGFloat(100)), (CGFloat(158), CGFloat(222))] {
                path.addRoundedRect(in: CGRect(x: k * p0 + x0 + sh, y: 0.62 * hh, width: x1 - x0, height: 0.22 * hh), cornerWidth: 6, cornerHeight: 6)
            }
            k += 1
        }
        c.addPath(path); c.fillPath(using: .winding)
        c.restoreGState()
        return b
    }

    /// Saniyeyle kayan bulut şeridi (N14 = saniye, sayı öğesi; onlar basamağı ekranın soluna, görünmeyen yere düşer).
    /// En başa konur ki öteki yazılar bulutların üstünde kalsın.
    static var cloudCache: [String: [Bitmap]] = [:]
    static func movingClouds(_ L: inout Renderer.Layout, y: Int, h: Int, alpha: CGFloat) {
        // Saat her rakamı kendi eninde keser ve iki rakam yan yana ekrana sığmalı: her rakam yarım ekran (205 px).
        // Sağ yarı (birler) her saniye, sol yarı (onlar) 10 saniyede bir kayar. 10 kare, her biri 40 px kaymış 400 px'lik desen.
        let half = W / 2
        let key = "\(h)-\(alpha)"
        let imgs = cloudCache[key] ?? (0..<10).map { softClouds(w: half, h: h, shift: $0 * 25, alpha: alpha, period: 250) }
        cloudCache[key] = imgs   // her çizimde yeniden hesaplanmasın (piksel piksel gürültü yavaş)
        let it = Renderer.Item(6, imgs, W, y, type: 14, align: Align.right, dw: half, dh: h, sample: 13)
        it.tag = "bulut"
        L.items.insert(it, at: 0)
    }

    /// Gerçeğe yakın yumuşak bulut / sis tülü: yatayda kendini tekrar eden gürültü, birkaç saydamlık basamağı
    /// (dosya küçük kalsın), üstü ve altı yavaşça kaybolur (şerit kenarı görünmesin).
    static func softClouds(w: Int, h: Int, shift: Int, alpha: CGFloat, period: Int) -> Bitmap {
        let b = Bitmap(w, h)
        guard let data = b.ctx.data else { return b }
        let px = data.assumingMemoryBound(to: UInt8.self), bpr = b.ctx.bytesPerRow
        // yatayda sarmalanan değer gürültüsü
        func lattice(_ cx: Int, _ cy: Int, _ seed: Int) -> Double {
            var x = UInt64(bitPattern: Int64(cx &* 374761393 &+ cy &* 668265263 &+ seed &* 2147483647))
            x = (x ^ (x >> 13)) &* 1274126177
            return Double((x ^ (x >> 16)) % 10000) / 10000
        }
        func noise(_ fx: Double, _ fy: Double, cellsX: Int, seed: Int) -> Double {
            let x0 = Int(floor(fx)), y0 = Int(floor(fy))
            let tx = fx - Double(x0), ty = fy - Double(y0)
            let sx = tx * tx * (3 - 2 * tx), sy = ty * ty * (3 - 2 * ty)
            func v(_ i: Int, _ j: Int) -> Double { lattice(((i % cellsX) + cellsX) % cellsX, j, seed) }
            let a = v(x0, y0) + (v(x0 + 1, y0) - v(x0, y0)) * sx
            let c = v(x0, y0 + 1) + (v(x0 + 1, y0 + 1) - v(x0, y0 + 1)) * sx
            return a + (c - a) * sy
        }
        let levels: Double = 16   // basamak görünmesin (az basamak harita çizgisi gibi duruyordu)
        for y in 0..<h {
            let fade = pow(sin(Double(y) / Double(h - 1) * .pi), 0.7)   // kenarlarda 0, ortada 1
            for x in 0..<w {
                let u = Double((x + shift) % period) / Double(period)
                let v = Double(y) / Double(h)
                var n = noise(u * 4, v * 1.8, cellsX: 4, seed: 11) * 0.5
                n += noise(u * 9, v * 3.6, cellsX: 9, seed: 29) * 0.3
                n += noise(u * 19, v * 7.2, cellsX: 19, seed: 47) * 0.2
                var a = max(0, (n - 0.34) * 2.0) * fade
                a = min(1, a)
                a = (a * levels).rounded() / levels   // basamaklı saydamlık: aynı renk yan yana uzar, dosya küçük
                let al = UInt8(min(255, a * Double(alpha) * 255))
                let o = y * bpr + x * 4
                // gri-beyaz (parlamasın), önceden çarpılmış BGRA
                let f = Double(al) / 255
                px[o] = UInt8(212 * f); px[o + 1] = UInt8(204 * f); px[o + 2] = UInt8(200 * f); px[o + 3] = al
            }
        }
        return b
    }

    /// Saniyeyle düşen yağmur ya da kar (bulut şeridiyle aynı yol: N14 sayı öğesi, onlar basamağı ekran dışında)
    static func fallingLayer(_ L: inout Renderer.Layout, snow: Bool) {
        // dosya küçük kalsın: kenar yumuşatma yok (tek renk), az damla, alçak şerit
        let frames = 10, h = 220, period: CGFloat = 220, top = 110, half = W / 2
        var rng: UInt64 = snow ? 7 : 3
        func rnd() -> CGFloat { rng = rng &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((rng >> 33) % 10000) / 10000 }
        // kar: az ve farklı boylarda, yumuşak kenarlı taneler (çok küçük sert noktalar çizik film gibi duruyordu)
        let drops = (0..<(snow ? 9 : 16)).map { _ in (x: 12 + rnd() * CGFloat(half - 24), y: rnd() * period, s: snow ? 0.5 + rnd() * 1.0 : 0.6 + rnd() * 0.7) }
        let imgs: [Bitmap] = (0..<frames).map { f in
            let b = Bitmap(half, h), c = b.ctx
            c.setShouldAntialias(false)
            let dy = CGFloat(f) * period / CGFloat(frames)
            for d in drops {
                for rep in [-1, 0] {   // dikeyde kendini tekrar eden desen
                    let y = (d.y + dy).truncatingRemainder(dividingBy: period) + CGFloat(rep) * period + period
                    let yy = y.truncatingRemainder(dividingBy: period * 2) - (period - CGFloat(h)) / 2
                    guard yy > -30, yy < CGFloat(h) + 30 else { continue }
                    if snow {
                        let sway = sin((d.y + dy) / 40 + d.x) * 6
                        let r = 4.5 * d.s + 1.5   // 3,7 … 8 piksel
                        c.setShouldAntialias(true)
                        for (k, al) in [(1.0, 0.18), (0.75, 0.38), (0.5, 0.95)] as [(CGFloat, CGFloat)] {   // dışı saydam, ortası beyaz: yumuşak tane
                            let rr = r * k
                            c.setFillColor(UIColor(white: 1, alpha: al).cgColor)
                            c.fillEllipse(in: CGRect(x: d.x + sway - rr, y: yy - rr, width: 2 * rr, height: 2 * rr))
                        }
                        c.setShouldAntialias(false)
                    } else {
                        c.setStrokeColor(UIColor(white: 1, alpha: 0.55).cgColor); c.setLineWidth(2); c.setLineCap(.round)
                        let len = 14 * d.s + 8
                        c.move(to: CGPoint(x: d.x, y: yy)); c.addLine(to: CGPoint(x: d.x - len * 0.25, y: yy + len)); c.strokePath()
                    }
                }
            }
            return b
        }
        let it = Renderer.Item(6, imgs, W, top, type: 14, align: Align.right, dw: half, dh: h, sample: 14)
        it.tag = "bulut"
        L.items.insert(it, at: 0)
    }

    static func motionProbe(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        vgrad(bg, CGRect(x: 0, y: 0, width: W, height: H), [30, 80, 170], [90, 150, 220])
        text(bg, "Hareket denemesi", 2, 22, .white, cx: CGFloat(CX), cy: 30)
        text(bg, "Bulut şeritleri saniyede bir kayıyor mu?", 2, 16, UIColor(white: 1, alpha: 0.85), cx: CGFloat(CX), cy: 56)
        var L = Renderer.Layout(bg: bg)
        // üstte altı değer: hangisi 0–59 arası saniye gibi sayıyor
        let types = [14, 15, 16, 4, 20, 21]
        let cw = (W - 40 - 20) / 3, ch = 70
        for (k, t) in types.enumerated() {
            let r = CGRect(x: 20 + (k % 3) * (cw + 10), y: 76 + (k / 3) * (ch + 8), width: cw, height: ch)
            card(c, r, UIColor(white: 0, alpha: 0.35), 14)
            text(bg, "N\(t)", 2, 16, col(255, 210, 90), cx: r.midX, cy: r.minY + 16)
            _ = numberItem(&L, 28, .white, Int(r.midX), Int(r.minY) + 30, t, 37, Align.center)
        }
        // bulut şeridi saniyeye (N14) bağlı bir SAYI öğesi: her basamak bir bulut karesi. Sağa dayalı ve basamak eni
        // şerit eni kadar olduğu için birler basamağı şeridin yerine, onlar basamağı ekranın soluna, görünmeyen yere düşer.
        let period: CGFloat = 330, frames = 10, sw = 330
        for (k, sh) in [(0, 60), (1, 80)].enumerated() {
            let y = 262 + k * 100
            text(bg, k == 0 ? "1" : "2", 2, 18, col(255, 210, 90), cx: 34, cy: CGFloat(y + sh.1 / 2))
            let imgs = (0..<frames).map { cloudStrip(w: sw, h: sh.1, period: period, shift: CGFloat($0) * period / CGFloat(frames)) }
            L.items.append(Renderer.Item(6, imgs, 62 + sw, y, type: 14, align: Align.right, dw: sw, dh: sh.1, sample: 7))
        }
        return L
    }

    // MARK: Güneş yolu (Apple "Güneş" kadranının aynısı)

    static func hm(_ k: String) -> Double? {
        guard let t = (UserDefaults.standard.stringArray(forKey: k) ?? []).first else { return nil }
        let p = t.split(separator: ":").compactMap { Double($0) }
        return p.count == 2 ? p[0] + p[1] / 60 : nil
    }

    static func solarPath(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let rise = hm("xRise") ?? 7, set = hm("xSet") ?? 17
        let noon = (rise + set) / 2
        let cal = Calendar.current, now = Date()
        let t = Double(cal.component(.hour, from: now)) + Double(cal.component(.minute, from: now)) / 60
        let hy: CGFloat = 290, amp: CGFloat = 88, x0: CGFloat = 34, x1: CGFloat = CGFloat(W) - 34
        let base = cos(2 * .pi * (rise - noon) / 24)
        func pt(_ tt: Double) -> CGPoint {
            // gün ortası ekranın ortasında; ufuk çizgisini doğuş ve batış saatinde keser
            let x = x0 + (x1 - x0) * CGFloat((tt - noon + 12) / 24)
            let y = hy - amp * CGFloat((cos(2 * .pi * (tt - noon) / 24) - base) / (1 - base) * 0.75)
            return CGPoint(x: x, y: y)
        }
        let sun = pt(((t - noon + 12).truncatingRemainder(dividingBy: 24) + 24).truncatingRemainder(dividingBy: 24) + noon - 12)
        let up = sun.y < hy
        // güneşin çevresinde mavi ışıma (gece sönük)
        let cs = CGColorSpaceCreateDeviceRGB()
        if let g = CGGradient(colorsSpace: cs, colors: [col(90, 160, 255).withAlphaComponent(up ? 0.55 : 0.12).cgColor, UIColor.clear.cgColor] as CFArray, locations: [0, 1]) {
            c.drawRadialGradient(g, startCenter: sun, startRadius: 0, endCenter: sun, endRadius: up ? 150 : 90, options: [])
        }
        // ufuk
        c.setStrokeColor(col(70, 70, 74).cgColor); c.setLineWidth(1.5)
        c.move(to: CGPoint(x: 26, y: hy)); c.addLine(to: CGPoint(x: CGFloat(W) - 26, y: hy)); c.strokePath()
        // güneşin günlük yolu
        c.setStrokeColor(col(150, 150, 155).cgColor); c.setLineWidth(1.6)
        var first = true
        for k in 0...200 {
            let p = pt(noon - 12 + 24 * Double(k) / 200)
            if first { c.move(to: p); first = false } else { c.addLine(to: p) }
        }
        c.strokePath()
        // güneş
        c.setFillColor((up ? UIColor.white : col(150, 170, 200)).cgColor)
        c.fillEllipse(in: CGRect(x: sun.x - 9, y: sun.y - 9, width: 18, height: 18))
        // batış / doğuş saati
        let blue = col(64, 156, 255)
        let next = (t > rise && t < set) ? ("BATIŞ", set) : ("DOĞUŞ", rise)
        let label = String(format: "%@ %d:%02d", next.0, Int(next.1), Int((next.1 - floor(next.1)) * 60 + 0.5))
        let f = Renderer.font(2, 24)
        let lw = Renderer.advance(f, label)
        symAny(bg, ["timer", "stopwatch"], 22, blue, cx: CGFloat(W) - 44, cy: CGFloat(H) - 54)
        Renderer.drawText(bg, label, f, CGFloat(W) - 62 - lw, CGFloat(H) - 54 + Renderer.glyphBounds(f, "0").height / 2, blue)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(3, 84, 230, .white, .white)
        putClock(&L, ck, 52, x: W - 34 - (4 * ck.dw + ck.cw))
        return L
    }

    // MARK: Modüler sade hava (Apple Modüler Kompakt / Infograf'ın aynısı)

    static func modularWeather(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let blue = col(90, 200, 250), red = col(255, 59, 48)
        // alttaki üç simge
        for (cx, syms, colr) in [(85, ["apple.meditate", "camera.macro"], col(74, 210, 190)), (CX, ["book"], UIColor.white), (W - 85, ["heart"], red)] as [(Int, [String], UIColor)] {
            symAny(bg, syms, 48, colr, cx: CGFloat(cx), cy: 410)
        }
        symAny(bg, ["location.fill"], 22, blue, cx: 44, cy: 232)
        var L = Renderer.Layout(bg: bg)
        // sol üst: gün adı (kırmızı) ve gün (beyaz)
        let t = Templates.now()
        let dayW = Renderer.wordSet(Renderer.font(2, 22), Renderer.days, red)
        L.items.append(Renderer.Item(5, dayW.imgs, 34, 58, type: DataType.weekday, sample: t.dow))
        _ = numberItem(&L, 38, .white, 34, 86, DataType.day, t.day, Align.left)
        // sağ üst: büyük saat
        let ck = clk(2, 76, 230, .white, .white)
        putClock(&L, ck, 60, x: W - 30 - (4 * ck.dw + ck.cw))
        // konum (mavi), derece ve hava yazısı (beyaz), güncelleme saati
        cityLive(&L, bg, size: 30, color: blue, x: 64, cy: 232, align: Align.left, maxW: 320)
        liveTemp(&L, 30, .white, x: 110, y: 274, align: Align.right)
        wxWords(&L, x: 124, cy: 274, size: 30, color: .white, align: Align.left)
        updStamp(&L, x: 34, cy: 312, size: 17, color: aGray, align: Align.left)
        return L
    }

    /// Modüler tahmin (Apple Modüler kadranının aynısı): sol üstte etkinlik halkaları, sağ üstte gün ve büyük saat,
    /// konum ve derece, 5 saatlik tahmin, altta nabız, ortada kendi fotoğrafın, sağda rüzgâr. Hava güncelleme saati eklendi.
    static func modularForecast(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let c = bg.ctx
        // saat beyaz; kırmızılar saat ekranında koyu kalıyordu, açıldı
        let red = col(255, 96, 118), blue = col(64, 156, 255), clockC = UIColor.white, gray = col(142, 142, 150)
        let d = UserDefaults.standard

        // saatlik tahmin: 5 sütun (sıcaklık, simge, saat), aralarında ince çizgi
        let codes = d.array(forKey: "hCodes") as? [Int] ?? []
        let days = d.array(forKey: "hDay") as? [Int] ?? []
        let temps = d.array(forKey: "hTemp") as? [Int] ?? []
        let start = d.integer(forKey: "hStart")
        let gx = 30, gw = W - 60, colW = gw / 5, gTop = 214
        c.setFillColor(col(58, 58, 64).cgColor)
        for k in 1..<5 { c.fill(CGRect(x: gx + colW * k, y: gTop, width: 2, height: 118)) }
        for k in 0..<5 {
            let cx = CGFloat(gx + colW * k + colW / 2)
            let t = k < temps.count ? "\(temps[k])°" : "--"
            text(bg, t, 2, 21, gray, cx: cx, cy: CGFloat(gTop + 14))
            if k < codes.count {
                let ic = Weather.icon(Weather.iconFor(codes[k], k < days.count ? days[k] == 1 : true), 44)
                bg.draw(ic, Int(cx) - 22, gTop + 36)
            }
            let lab = k == 0 ? "ŞİMDİ" : String(format: "%02d", (start + k) % 24)
            text(bg, lab, 2, 19, gray, cx: cx, cy: CGFloat(gTop + 104))
        }

        // altta: nabız (sol), kendi fotoğrafın (orta), rüzgâr (sağ)
        let by: CGFloat = 418, br: CGFloat = 44
        c.setFillColor(col(96, 20, 34).cgColor)
        c.fillEllipse(in: CGRect(x: 88 - br, y: by - br, width: 2 * br, height: 2 * br))
        symAny(bg, ["heart"], 40, red, cx: 88, cy: by)
        c.saveGState()
        c.addEllipse(in: CGRect(x: CGFloat(CX) - br, y: by - br, width: 2 * br, height: 2 * br)); c.clip()
        photoInto(bg, CGRect(x: CGFloat(CX) - br, y: by - br, width: 2 * br, height: 2 * br))
        c.restoreGState()
        c.setStrokeColor(UIColor(white: 1, alpha: 0.85).cgColor); c.setLineWidth(3)
        c.strokeEllipse(in: CGRect(x: CGFloat(CX) - br, y: by - br, width: 2 * br, height: 2 * br))
        // rüzgâr pusulası: çevrede mavi çentikler, ortada hız, altında yön
        let wx = CGFloat(W - 88)
        c.setStrokeColor(blue.cgColor)
        for k in 0..<24 {
            let a = CGFloat(k) * .pi / 12
            let r1: CGFloat = k % 6 == 0 ? br - 10 : br - 6
            c.setLineWidth(k % 6 == 0 ? 3 : 1.5)
            c.move(to: CGPoint(x: wx + sin(a) * r1, y: by - cos(a) * r1)); c.addLine(to: CGPoint(x: wx + sin(a) * br, y: by - cos(a) * br)); c.strokePath()
        }
        text(bg, "\(d.integer(forKey: "xWind"))", 2, 28, .white, cx: wx, cy: by - 4)
        text(bg, d.string(forKey: "xWdir") ?? "K", 2, 15, blue, cx: wx, cy: by + 20)

        symAny(bg, ["location.fill"], 20, blue, cx: 42, cy: 176)
        var L = Renderer.Layout(bg: bg)

        // sol üst: etkinlik halkaları
        let rings: [(Int, UIColor, UIColor, Int, Int)] = [
            (36, col(250, 17, 79), col(58, 13, 22), Templates.gaugeSteps, 7),
            (24, col(166, 255, 0), col(29, 58, 10), Templates.gaugeHeart, 6),
            (12, col(0, 216, 255), col(10, 42, 51), Templates.gaugeBattery, 8),
        ]
        for rg in rings {
            let size = 2 * rg.0 + 11
            let it = Renderer.Item(5, fullRing(size, 10, rg.1, rg.2), 74 - size / 2, 84 - size / 2, type: rg.3, sample: rg.4)
            it.tag = "halka"
            L.items.append(it)
        }
        // sağ üst: gün adı ve gün (kırmızı), büyük saat
        let t = Templates.now()
        let dayW = Renderer.wordSet(Renderer.font(2, 26), Renderer.days, red)
        let dn = Renderer.digitSet(Renderer.font(2, 26), red, red)
        L.items.append(Renderer.Item(6, dn.imgs, W - 30, 30, type: DataType.day, align: Align.right, dw: dn.w, dh: dn.h, sample: t.day))
        L.items.append(Renderer.Item(5, dayW.imgs, W - 30 - 2 * dn.w - 8 - (dayW.imgs.map { $0.w }.max() ?? 60), 30, type: DataType.weekday, sample: t.dow))
        let ck = clk(2, 84, 250, clockC, clockC)
        putClock(&L, ck, 66, x: W - 30 - (4 * ck.dw + ck.cw))
        // konum (mavi), derece, güncelleme saati
        cityLive(&L, bg, size: 26, color: blue, x: 60, cy: 176, align: Align.left, maxW: 240)
        liveTemp(&L, 26, blue, x: W - 46, y: 176, align: Align.right)
        updStamp(&L, x: W - 30, cy: 201, size: 15, color: gray, align: Align.right)
        return L
    }

    /// Harita Pro: tam ekran harita, ortada yön oklu mavi konum noktası, üstte büyük saat, köşelerde hava ve pil,
    /// altta cadde ve semt adı. Yakınlaştırma ayarlardan (mahalle / ilçe / şehir). Design: Ali Kıyak
    static func mapPro(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let c = bg.ctx
        let d = UserDefaults.standard
        if !mapInto(bg) {
            c.setFillColor(col(30, 34, 40).cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
            text(bg, "Harita için kadranı gönder", 2, 17, .white, cx: CGFloat(CX), cy: CGFloat(CY) + 60)
        }
        // üst ve altta yazılar okunsun diye koyulaşma
        let sp = CGColorSpaceCreateDeviceRGB()
        if let g = CGGradient(colorsSpace: sp, colors: [UIColor(white: 0, alpha: 0.8).cgColor, UIColor(white: 0, alpha: 0).cgColor] as CFArray, locations: [0, 1]) {
            c.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 170), options: [])
        }
        if let g = CGGradient(colorsSpace: sp, colors: [UIColor(white: 0, alpha: 0).cgColor, UIColor(white: 0, alpha: 0.85).cgColor] as CFArray, locations: [0, 1]) {
            c.drawLinearGradient(g, start: CGPoint(x: 0, y: 360), end: CGPoint(x: 0, y: H), options: [])
        }
        // konum noktası ve gidiş yönü (son 5 dakikada hareket varsa)
        let blue = col(10, 132, 255)
        let cx = CGFloat(CX), cy = CGFloat(CY) + 10
        let course = d.object(forKey: "mapCourse") as? Double ?? -1
        let fresh = (d.object(forKey: "mapCourseAt") as? Date).map { Date().timeIntervalSince($0) < 300 } ?? false
        if course >= 0 && fresh {
            let a = CGFloat(course) * .pi / 180
            c.saveGState(); c.translateBy(x: cx, y: cy); c.rotate(by: a)
            if let g = CGGradient(colorsSpace: sp, colors: [blue.withAlphaComponent(0.7).cgColor, blue.withAlphaComponent(0).cgColor] as CFArray, locations: [0, 1]) {
                c.move(to: .zero); c.addArc(center: .zero, radius: 70, startAngle: -.pi / 2 - 0.5, endAngle: -.pi / 2 + 0.5, clockwise: false); c.closePath()
                c.clip(); c.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 70, options: [])
            }
            c.restoreGState()
        }
        c.setFillColor(blue.withAlphaComponent(0.22).cgColor); c.fillEllipse(in: CGRect(x: cx - 30, y: cy - 30, width: 60, height: 60))
        c.setFillColor(UIColor.white.cgColor); c.fillEllipse(in: CGRect(x: cx - 13, y: cy - 13, width: 26, height: 26))
        c.setFillColor(blue.cgColor); c.fillEllipse(in: CGRect(x: cx - 9, y: cy - 9, width: 18, height: 18))
        // altta cadde ve semt
        let street = d.string(forKey: "mapStreet") ?? ""
        if !street.isEmpty { text(bg, street, 2, 24, .white, cx: cx, cy: 420) }
        var L = Renderer.Layout(bg: bg)
        // üstte büyük saat
        let ck = clk(2, 80, W - 70, .white, .white)
        putClock(&L, ck, 18)
        // köşeler: sol hava, sağ pil
        liveIcon(&L, 34, 26, 112)
        liveTemp(&L, 26, .white, x: 66, y: 129, align: Align.left)
        var t = s; t.date = false; t.steps = false; t.heart = false
        battery(&L, t, W - 150, 116)
        cityLive(&L, bg, size: 18, color: col(200, 210, 225), x: CX, cy: 452, align: Align.center, maxW: 340)
        updStamp(&L, x: CX, cy: 478, size: 14, color: col(150, 156, 166), align: Align.center)
        return L
    }
}
