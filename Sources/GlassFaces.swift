import UIKit

/// Liquid Glass ailesinin öbür kadranları (Ali'nin numaralarla seçtikleri). Hepsinde havanın güncellendiği saat vardır.
/// 1. parti: 3 saatlik, 4 analog, 7 ızgara, 9 yan panel.
/// Design: Ali Kıyak
extension Glass {
    static let family: [(name: String, dark: Bool, make: (Design, Bool) -> Renderer.Layout)] = [
        ("Liquid Glass saatlik", true, { hourly($0, $1) }),
        ("Liquid Glass analog", false, { analog($0, $1) }),
        ("Liquid Glass ızgara", false, { grid($0, $1) }),
        ("Liquid Glass yan panel", false, { side($0, $1) }),
    ]

    /// Kadran parçaları. Çizili kalacaklar (fixed) canlılardan önce yazılır: altlarında canlı öğe olmayınca zemine gömülürler.
    final class Sheet {
        let bg: Bitmap, s: Design, white = UIColor.white, ud = UserDefaults.standard
        var fixed: [Renderer.Item] = [], live: [Renderer.Item] = [], top: [Renderer.Item] = []
        let now: Int, cells: Int
        /// `open`: camın dışında, doğrudan zemine yazılan yerler. Zemin orada parlaksa (açık renkli fotoğraf) beyaz yazı okunsun diye tamamı koyulaşır.
        init(_ s: Design, dark: Bool, open: [CGRect] = [], scene: ((Bitmap) -> Void)? = nil, tint: UIColor? = nil, _ rects: [(CGRect, CGFloat)]) {
            self.s = s
            let b = scene == nil ? Glass.backdrop(s, dark: dark) : Bitmap(Renderer.W, Renderer.H)
            scene?(b)
            let v = open.map { (r: CGRect) -> CGFloat in
                let m = AppleMissed.bgColor(b, r)
                return 0.299 * m.0 + 0.587 * m.1 + 0.114 * m.2
            }.max() ?? 0
            if v > 0.58 {
                b.ctx.setFillColor(UIColor(white: 0, alpha: min(0.6, 1 - 0.5 / v)).cgColor)
                b.ctx.fill(CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
            }
            Glass.panes(b, rects, dark: dark, tint: tint)
            bg = b
            now = UserDefaults.standard.object(forKey: "cTemp") as? Int ?? (UserDefaults.standard.array(forKey: "hTemp") as? [Int])?.first ?? 21
            cells = Glass.cells(now)
        }
        var layout: Renderer.Layout {
            var L = Renderer.Layout(bg: bg)
            L.items = fixed + live + top
            return L
        }
        func text(_ t: String, _ size: CGFloat, _ x: CGFloat, _ cy: CGFloat, _ align: Int = Align.center, weight: UIFont.Weight = .semibold) {
            Gallery.hwText(bg, t, Gallery.hwSys(size, weight), x, cy, white, align: align)
        }
        func symbol(_ names: [String], _ size: CGFloat, _ color: UIColor, _ cx: Int, _ cy: Int) {
            Gallery.symAny(bg, names, size, color, cx: CGFloat(cx), cy: CGFloat(cy))
        }

        // MARK: saat ve tarih

        func clock(_ size: CGFloat, cx: Int = Renderer.W / 2, cy: Int, maxW: Int) {
            var fs = size
            var d = Glass.digits(Gallery.hwSys(fs, .semibold)), cw = 0
            while true {
                cw = Int(Renderer.advance(Gallery.hwSys(fs, .semibold), ":")) - 2
                if 4 * d.w + cw <= maxW || fs < 40 { break }
                fs -= 2; d = Glass.digits(Gallery.hwSys(fs, .semibold))
            }
            let x = cx - (4 * d.w + cw) / 2, t = Templates.now()
            Gallery.hwText(bg, ":", Gallery.hwSys(fs, .semibold), CGFloat(x + 2 * d.w) + CGFloat(cw) / 2, CGFloat(cy) - fs * 0.07, white)
            live.append(Renderer.Item(6, d.imgs, x, cy - d.h / 2, type: DataType.hour, dw: d.w, dh: d.h, sample: t.h, pad2: true))
            live.append(Renderer.Item(6, d.imgs, x + 2 * d.w + cw, cy - d.h / 2, type: DataType.minute, dw: d.w, dh: d.h, sample: t.m, pad2: true))
        }
        /// Saat üstte, dakika altta
        func stacked(_ size: CGFloat, cx: Int, top y1: Int, bottom y2: Int, maxW: Int) {
            var fs = size
            var d = Glass.digits(Gallery.hwSys(fs, .bold))
            while 2 * d.w > maxW, fs > 40 { fs -= 2; d = Glass.digits(Gallery.hwSys(fs, .bold)) }
            let t = Templates.now()
            live.append(Renderer.Item(6, d.imgs, cx - d.w, y1 - d.h / 2, type: DataType.hour, dw: d.w, dh: d.h, sample: t.h, pad2: true))
            live.append(Renderer.Item(6, d.imgs, cx - d.w, y2 - d.h / 2, type: DataType.minute, dw: d.w, dh: d.h, sample: t.m, pad2: true))
        }
        /// "Cuma 25 Aralık" ya da kısa "Cum 25": bugünkü haliyle ortalanır
        func date(_ size: CGFloat, cx: Int = Renderer.W / 2, cy: Int, short: Bool = false) {
            let f = Gallery.hwSys(size, .semibold), t = Templates.now()
            let days = short ? ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"] : ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"]
            let n = Glass.digits(f), dw = Gallery.sideWords(f, days, white, left: false), gap = Int(size * 0.3)
            let dayW = Int(Renderer.advance(f, days[t.dow])), monW = short ? 0 : Int(Renderer.advance(f, Gallery.monthsTitle[t.month])) + gap
            let nx = cx + (dayW + gap - monW) / 2
            live.append(Renderer.Item(5, dw.imgs, nx - n.w - gap - dw.w + 2, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
            live.append(Renderer.Item(6, n.imgs, nx, cy - n.h / 2, type: DataType.day, align: Align.center, dw: n.w, dh: n.h, sample: t.day))
            guard !short else { return }
            let mw = Gallery.sideWords(f, Gallery.monthsTitle, white, left: true)
            live.append(Renderer.Item(5, mw.imgs, nx + n.w + gap - 2, cy - mw.h / 2, type: DataType.month, sample: t.month))
        }

        // MARK: hava

        func icon(_ size: Int, _ cx: Int, _ cy: Int) {
            let it = Renderer.Item(5, (0..<24).map { Weather.liveIcon($0, size) }, cx - size / 2, cy - size / 2, type: Weather.typeIcon, sample: WxStamp.nowSlot)
            it.tag = "sabit_hava"
            fixed.append(it)
        }
        /// Derece; `right` sayının bittiği yer
        func temp(_ size: CGFloat, right: Int, cy: Int, digits d: (imgs: [Bitmap], w: Int, h: Int)) {
            let minus = Bitmap(d.w, d.h), th = max(3, size * 0.11)
            minus.ctx.setFillColor(white.cgColor)
            minus.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: CGFloat(d.w) * 0.2, y: (CGFloat(d.h) - th) / 2, width: CGFloat(d.w) * 0.64, height: th), cornerRadius: th / 2).cgPath)
            minus.ctx.fillPath()
            let t = Renderer.Item(6, d.imgs, right, cy - d.h / 2, type: Weather.typeTemp, align: Align.right, dw: d.w, dh: d.h, sample: now)
            t.minus = minus; t.tag = "sabit_hava"
            live.append(t)
            bg.draw(Renderer.textImage(Gallery.hwSys(size, .semibold), "°", white), CGFloat(right - 2), CGFloat(cy - d.h / 2 + 3))
        }
        /// Derece, verilen noktaya ortalı
        func temp(_ size: CGFloat, cx: Int, cy: Int) {
            let d = Glass.digits(Gallery.hwSys(size, .semibold)), deg = Renderer.advance(Gallery.hwSys(size, .semibold), "°")
            temp(size, right: cx + (cells * d.w - Int(deg * 0.6)) / 2, cy: cy, digits: d)
        }
        /// Simge ve yanında derece, birlikte ortalı
        func weather(icon iz0: Int, _ size: CGFloat, cx: Int, cy: Int) {
            weatherIconFirst(icon: iz0, size, cx: cx, cy: cy)
        }
        /// Simge zemine gömülecek (fixed) listeye, derece canlıya yazılır; çağrıldığı sıra önemli değildir
        func weatherIconFirst(icon iz0: Int, _ size: CGFloat, cx: Int, cy: Int) {
            let iz = cells == 3 ? iz0 * 7 / 10 : iz0, gap = max(4, iz0 / 9)
            let d = Glass.digits(Gallery.hwSys(size, .semibold)), deg = Int(Renderer.advance(Gallery.hwSys(size, .semibold), "°"))
            let x = cx - (iz + gap + cells * d.w + deg) / 2
            icon(iz, x + iz / 2, cy)
            temp(size, right: x + iz + gap + cells * d.w, cy: cy, digits: d)
        }
        /// Havanın adı ("Bulutlu"); sonuna sabit bir yazı eklenebilir
        func words(_ size: CGFloat, cx: Int, cy: Int, maxW: Int, align: Int = Align.center, suffix: String = "") {
            let h = Int(size * 1.5)
            let imgs = Weather.liveNames.map { (n: String) -> Bitmap in
                let t = n + suffix
                var fs = size
                while fs > 13, Renderer.advance(Gallery.hwSys(fs, .semibold), t) > CGFloat(maxW - 4) { fs -= 0.5 }
                let b = Bitmap(maxW, h)
                Gallery.hwText(b, t, Gallery.hwSys(fs, .semibold), align == Align.right ? CGFloat(maxW) - 2 : CGFloat(maxW) / 2, CGFloat(h) / 2, .white, align: align)
                return b
            }
            let it = Renderer.Item(5, imgs, align == Align.right ? cx - maxW + 2 : cx - maxW / 2, cy - h / 2, type: Weather.typeIcon, sample: WxStamp.nowSlot)
            it.tag = "sabit_hava"
            fixed.append(it)
        }
        func lowHigh(_ size: CGFloat, cx: Int, cy: Int) {
            text("D:\(ud.integer(forKey: "dLo"))° Y:\(ud.integer(forKey: "dHi"))°", size, CGFloat(cx), CGFloat(cy))
        }
        /// Havanın güncellendiği saat
        func stamp(_ size: CGFloat, cx: Int, cy: Int, align: Int = Align.center) {
            var T = Renderer.Layout(bg: bg)
            _ = Gallery.updStamp(&T, x: cx, cy: cy, size: size, color: white, align: align)
            for it in T.items { if it.kind == 4 { fixed.append(it) } else { live.append(it) } }
        }

        /// Çizili altı saatlik tahmin: saat, simge, derece
        func hours(x x0: CGFloat, step: CGFloat, y: (CGFloat, CGFloat, CGFloat), hour hs: CGFloat, icon iz: Int, temp ts: CGFloat) {
            let codes = ud.array(forKey: "hCodes") as? [Int] ?? [], hdays = ud.array(forKey: "hDay") as? [Int] ?? [], temps = ud.array(forKey: "hTemp") as? [Int] ?? []
            let start = ud.integer(forKey: "hStart")
            var off = (Calendar.current.component(.hour, from: Date()) - start + 24) % 24
            if off > 11 { off = 0 }
            for n in 0..<6 {
                let i = off + 1 + n, x = x0 + CGFloat(n) * step
                text(String(format: "%02d", (start + i) % 24), hs, x, y.0)
                if i < codes.count {
                    let day = i < hdays.count ? hdays[i] == 1 : WeatherFetcher.dayNow
                    bg.draw(Weather.icon(Weather.iconFor(codes[i], day), iz), x - CGFloat(iz) / 2, y.1 - CGFloat(iz) / 2)
                }
                text(i < temps.count ? "\(temps[i])°" : "--", ts, x + (i < temps.count ? 3 : 0), y.2)
            }
        }
        /// Çizili üç günlük tahmin: gün, simge, en düşük, çubuk, en yüksek
        func daily(y y0: CGFloat, step: CGFloat, size: CGFloat, icon iz: Int, day xd: CGFloat, iconX: CGFloat, lowX: CGFloat, bar: (CGFloat, CGFloat), highX: CGFloat) {
            var fc = ((ud.array(forKey: "xFc") as? [[Int]]) ?? []).filter { $0.count >= 4 }
            let today = Templates.now().dow
            if let i = fc.firstIndex(where: { $0[3] == today }), i > 0 { fc = Array(fc[i...]) }
            let lo = fc.map { $0[2] }.min() ?? 0, hi = fc.map { $0[1] }.max() ?? 1, c = bg.ctx, x0 = bar.0, x1 = bar.1
            func px(_ t: Int) -> CGFloat { x0 + (x1 - x0) * CGFloat(t - lo) / CGFloat(max(1, hi - lo)) }
            for (n, r) in fc.prefix(3).enumerated() {
                let y = y0 + CGFloat(n) * step
                text(n == 0 ? "Bugün" : ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"][((r[3] % 7) + 7) % 7], size, xd, y, Align.left)
                bg.draw(Weather.icon(Weather.iconFor(r[0], true), iz), iconX - CGFloat(iz) / 2, y - CGFloat(iz) / 2)
                text("\(r[2])°", size, lowX, y, Align.right)
                c.setFillColor(UIColor(white: 1, alpha: 0.22).cgColor)
                c.addPath(UIBezierPath(roundedRect: CGRect(x: x0, y: y - 3, width: x1 - x0, height: 6), cornerRadius: 3).cgPath); c.fillPath()
                let a = min(px(r[2]), x1 - 8), b = max(px(r[1]), a + 8)
                c.setFillColor(Glass.color(0xFFD166).cgColor)
                c.addPath(UIBezierPath(roundedRect: CGRect(x: a, y: y - 3, width: b - a, height: 6), cornerRadius: 3).cgPath); c.fillPath()
                text("\(r[1])°", size, highX, y, Align.right)
            }
        }

        // MARK: öbür bilgiler

        func city(_ size: CGFloat, cx: Int, cy: Int, maxW: Int) {
            let list = LiveText.cities
            if LiveText.on, !list.isEmpty {
                var fs = size
                var w = Renderer.wordSet(Gallery.hwSys(fs, .semibold), list, white)
                while w.w > maxW, fs > 14 { fs -= 1; w = Renderer.wordSet(Gallery.hwSys(fs, .semibold), list, white) }
                if w.w <= maxW + 12 {
                    let it = Renderer.Item(6, (0..<10).map { w.imgs[$0 < list.count ? $0 : 0] }, cx - w.w / 2, cy - w.h / 2,
                                           type: LiveText.typeCity, align: Align.left, dw: w.w, dh: w.h, sample: LiveText.index(list))
                    it.tag = "sabit_konum"
                    live.append(it)
                    return
                }
            }
            let t = Gallery.wxExtra().city
            var fs = size
            while fs > 13, Renderer.advance(Gallery.hwSys(fs, .semibold), t) > CGFloat(maxW) { fs -= 1 }
            text(t, fs, CGFloat(cx), CGFloat(cy))
        }
        func link(_ size: Int, cx: Int, cy: Int, maxW: Int = 34) {
            var li = Renderer.linkIcons(size)
            let k = min(1, CGFloat(maxW) / CGFloat(max(1, li[0].w)))
            if k < 1 { li = li.map { $0.scaled(max(1, Int(CGFloat($0.w) * k)), max(1, Int(CGFloat($0.h) * k))) } }
            Renderer.tint(li[li.count - 1], white, white)
            live.append(Renderer.Item(5, li, cx - li[0].w / 2, cy - li[0].h / 2, type: Renderer.typeLink, sample: 1))
        }
        /// Saat ya da dakika tek başına, iki haneli
        func pair(_ type: Int, _ size: CGFloat, cx: Int, cy: Int, sample: Int, maxW: Int) {
            var fs = size
            var d = Glass.digits(Gallery.hwSys(fs, .bold))
            while 2 * d.w > maxW, fs > 40 { fs -= 2; d = Glass.digits(Gallery.hwSys(fs, .bold)) }
            live.append(Renderer.Item(6, d.imgs, cx - d.w, cy - d.h / 2, type: type, dw: d.w, dh: d.h, sample: sample, pad2: true))
        }
        func number(_ type: Int, _ size: CGFloat, cx: Int, cy: Int, sample: Int) {
            let d = Glass.digits(Gallery.hwSys(size, .semibold))
            live.append(Renderer.Item(6, d.imgs, cx, cy - d.h / 2, type: type, align: Align.center, dw: d.w, dh: d.h, sample: sample))
        }
        /// Pil halkası ve ortasında yüzde
        func ring(_ d: Int, _ lw: CGFloat, _ size: CGFloat, cx: Int, cy: Int) {
            live.append(Renderer.Item(5, Gallery.fullRing(d, lw, UIColor(red: 0.29, green: 0.89, blue: 0.48, alpha: 1), UIColor(white: 1, alpha: 0.25)),
                                      cx - d / 2, cy - d / 2, type: Templates.gaugeBattery, sample: 8))
            number(DataType.battery, size, cx: cx, cy: cy, sample: 80)
        }
        /// Yatay pil: çerçeve çizili, dolgusu canlı
        func pill(_ w: Int, cx: Int, cy: Int) {
            let h = w / 2, r = CGRect(x: cx - w / 2, y: cy - h / 2, width: w, height: h), c = bg.ctx
            c.setStrokeColor(white.cgColor); c.setLineWidth(2.5)
            c.addPath(UIBezierPath(roundedRect: r.insetBy(dx: 1.25, dy: 1.25), cornerRadius: CGFloat(w) / 6).cgPath); c.strokePath()
            let fw = w - 11, fh = h - 11
            let fills = (0...10).map { (i: Int) -> Bitmap in
                let b = Bitmap(fw, fh)
                if i > 0 {
                    b.ctx.setFillColor(UIColor(red: 0.29, green: 0.89, blue: 0.48, alpha: 1).cgColor)
                    b.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: max(5, CGFloat(fw) * CGFloat(i) / 10), height: CGFloat(fh)), cornerRadius: 3).cgPath)
                    b.ctx.fillPath()
                }
                return b
            }
            live.append(Renderer.Item(5, fills, Int(r.minX) + 5, Int(r.minY) + 5, type: Templates.gaugeBattery, sample: 8))
        }
        func missed(_ size: CGFloat, cx: Int, cy: Int) {
            func count(_ n: Int) -> String { n > 3 ? "4+" : String(n) }
            let f = Gallery.hwSys(size, .semibold)
            guard LiveText.missedOK(s) else { text(count(max(0, MissedCalls.count)), size, CGFloat(cx), CGFloat(cy)); return }
            let w = Int(size * 1.6), h = Int(ceil(Renderer.glyphHeight(f, "0"))) + 8
            func num(_ n: Int) -> Bitmap {
                let b = Bitmap(w, h)
                Gallery.hwText(b, count(n), f, CGFloat(w) / 2, CGFloat(h) / 2, .white)
                return b
            }
            // iki basamak gelir: ilki hep 1 (boş), ikincisi 0 ya da 6…9 (1…4+). İlk basamak ekranın dışına taşmasın.
            let empty = Bitmap(w, h)
            let it = Renderer.Item(6, [num(0)] + [Bitmap](repeating: empty, count: 5) + (1...4).map(num), cx - w / 2 - w, cy - h / 2,
                                   type: LiveText.typeMissed, align: Align.left, dw: w, dh: h, sample: LiveText.value(MissedCalls.count))
            it.tag = "cevapsiz"
            live.append(it)
        }
        static let shoe = ["shoe.fill", "figure.walk"], yellow = Glass.color(0xFFD166)
    }

    // MARK: 3 · Saatlik hava

    static func hourly(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let box = CGRect(x: 18, y: 238, width: 374, height: 144)
        let k = Sheet(s, dark: dark, open: [CGRect(x: 40, y: 80, width: 330, height: 135)], [(CGRect(x: 82, y: 20, width: 196, height: 46), 23), (CGRect(x: 288, y: 20, width: 46, height: 46), 23), (box, 38),
                                      (CGRect(x: 46, y: 394, width: 84, height: 84), 42), (CGRect(x: 140, y: 394, width: 130, height: 84), 42), (CGRect(x: 280, y: 394, width: 84, height: 84), 42)])
        // altı saatlik tahmin çizilidir, 3 saatte bir kadran yenilenir (SkyAuto.hoursOld)
        k.hours(x: 60, step: 58, y: (263, 306, 353), hour: 20, icon: 42, temp: 23)
        k.city(24, cx: 180, cy: 43, maxW: 178)
        k.link(19, cx: 311, cy: 43)
        k.date(25, cy: 91)
        k.clock(122, cy: 166, maxW: 350)
        k.ring(74, 7, 24, cx: 88, cy: 436)
        k.temp(36, cx: 205, cy: 422)
        k.stamp(18, cx: 205, cy: 456)
        k.symbol(["phone.fill"], 21, AppleMissed.red, 322, 421)
        k.missed(24, cx: 322, cy: 453)
        return k.layout
    }

    // MARK: 4 · Analog

    static func analog(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let cx = 205, cy = 251, R: CGFloat = 163
        let k = Sheet(s, dark: dark, [(CGRect(x: CGFloat(cx) - R, y: CGFloat(cy) - R, width: 2 * R, height: 2 * R), R),
                                      (CGRect(x: 18, y: 22, width: 82, height: 82), 41), (CGRect(x: 310, y: 22, width: 82, height: 82), 41),
                                      (CGRect(x: 18, y: 398, width: 82, height: 82), 41), (CGRect(x: 310, y: 398, width: 82, height: 82), 41),
                                      (CGRect(x: 112, y: 432, width: 186, height: 44), 22)])
        let c = k.bg.ctx
        c.setLineCap(.round)
        for i in 0..<60 where i % 15 != 0 {
            let a = CGFloat(i) * .pi / 30, big = i % 5 == 0, r0: CGFloat = big ? 136 : 144
            c.setStrokeColor(UIColor(white: 1, alpha: big ? 0.95 : 0.45).cgColor); c.setLineWidth(big ? 5 : 2)
            c.move(to: CGPoint(x: CGFloat(cx) + r0 * sin(a), y: CGFloat(cy) - r0 * cos(a)))
            c.addLine(to: CGPoint(x: CGFloat(cx) + 150 * sin(a), y: CGFloat(cy) - 150 * cos(a)))
            c.strokePath()
        }
        for (t, x, y) in [("12", 205, 118), ("3", 341, 251), ("6", 205, 384), ("9", 69, 251)] { k.text(t, 33, CGFloat(x), CGFloat(y)) }
        k.icon(36, 351, 47)
        k.stamp(20, cx: cx, cy: 316)
        k.date(23, cx: cx, cy: 188, short: true)
        k.temp(k.cells == 3 ? 20 : 24, cx: 350, cy: 80)
        k.ring(72, 7, 23, cx: 59, cy: 63)
        k.symbol(["phone.fill"], 21, AppleMissed.red, 59, 424)
        k.missed(24, cx: 59, cy: 456)
        k.link(24, cx: 351, cy: 439, maxW: 46)
        k.city(23, cx: cx, cy: 454, maxW: 168)

        // ibreler: ince sap, kalın yuvarlak uç
        let cal = Calendar(identifier: .gregorian), now = Date()
        let h = cal.component(.hour, from: now) % 12, m = cal.component(.minute, from: now), sc = cal.component(.second, from: now)
        func bar(_ w: Int, _ len: Int) -> Bitmap {
            let b = Bitmap(w, len + 4), g = b.ctx
            g.setFillColor(UIColor.white.cgColor)
            g.fill(CGRect(x: CGFloat(w) / 2 - 2.5, y: CGFloat(len) - 26, width: 5, height: 28))
            g.addPath(UIBezierPath(roundedRect: CGRect(x: 1, y: 1, width: CGFloat(w) - 2, height: CGFloat(len) - 20), cornerRadius: CGFloat(w) / 2 - 1).cgPath); g.fillPath()
            return b
        }
        let orange = color(0xFF9F3C)
        let sec = Bitmap(6, 168)
        sec.ctx.setFillColor(orange.cgColor)
        sec.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 1.5, y: 0, width: 3, height: 168), cornerRadius: 1.5).cgPath); sec.ctx.fillPath()
        var H = Renderer.Layout(bg: k.bg)
        let hb = bar(17, 88), mb = bar(13, 128)
        Analog.addHand(&H, hb, hb.w / 2, 88, DataType.handHour, h * 30 + m / 2)
        Analog.addHand(&H, mb, mb.w / 2, 128, DataType.handMinute, m * 6)
        Analog.addHand(&H, sec, 3, 140, DataType.handSecond, sc * 6)
        let cap = Bitmap(18, 18)
        cap.ctx.setFillColor(orange.cgColor); cap.ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: 18, height: 18))
        cap.ctx.setFillColor(UIColor(white: 0.12, alpha: 1).cgColor); cap.ctx.fillEllipse(in: CGRect(x: 6, y: 6, width: 6, height: 6))
        k.top = H.items + [Renderer.Item(4, [cap], cx - 9, cy - 9)]
        return k.layout
    }

    // MARK: 7 · Izgara

    static func grid(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, [(CGRect(x: 18, y: 18, width: 374, height: 150), 46),
                                      (CGRect(x: 18, y: 178, width: 182, height: 150), 40), (CGRect(x: 210, y: 178, width: 182, height: 150), 40),
                                      (CGRect(x: 18, y: 338, width: 182, height: 146), 40), (CGRect(x: 210, y: 338, width: 182, height: 146), 40)])
        k.weather(icon: 54, 44, cx: 109, cy: 216)
        k.lowHigh(20, cx: 109, cy: 264)
        k.stamp(20, cx: 109, cy: 298)
        k.date(24, cy: 48)
        k.clock(104, cy: 109, maxW: 320)
        k.ring(120, 8, 40, cx: 301, cy: 253)
        k.symbol(["phone.fill"], 30, AppleMissed.red, 109, 372)
        k.missed(34, cx: 109, cy: 415)
        k.text("Cevapsız", 19, 109, 454)
        k.symbol(Sheet.shoe, 32, Sheet.yellow, 301, 372)
        k.number(DataType.steps, 34, cx: 301, cy: 415, sample: 7998)
        k.text("Adım", 19, 301, 454)
        return k.layout
    }

    // MARK: 9 · Yan panel

    static func side(_ s: Design, _ dark: Bool) -> Renderer.Layout {
        let k = Sheet(s, dark: dark, open: [CGRect(x: 25, y: 50, width: 245, height: 190), CGRect(x: 25, y: 255, width: 245, height: 190)], [(CGRect(x: 288, y: 34, width: 98, height: 434), 48)])
        let x = 337
        k.icon(48, x, 76)
        k.stamp(18, cx: x, cy: 144)
        k.temp(30, cx: x, cy: 116)
        k.pill(46, cx: x, cy: 187)
        k.number(DataType.battery, 25, cx: x, cy: 219, sample: 80)
        k.symbol(["phone.fill"], 26, AppleMissed.red, x, 266)
        k.missed(25, cx: x, cy: 300)
        k.symbol(Sheet.shoe, 26, Sheet.yellow, x, 346)
        k.number(DataType.steps, 22, cx: x, cy: 378, sample: 7998)
        k.link(20, cx: x, cy: 428)
        k.date(22, cx: 146, cy: 62)
        k.stacked(196, cx: 146, top: 165, bottom: 333, maxW: 262)
        k.city(23, cx: 146, cy: 436, maxW: 200)
        return k.layout
    }
}
