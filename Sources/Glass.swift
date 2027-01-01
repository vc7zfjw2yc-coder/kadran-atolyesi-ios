import SwiftUI
import PhotosUI
import UIKit
import CoreImage

/// Liquid Glass (renkli) ve Liquid Glass koyu: buzlu cam kartlar. Arka planı kullanıcı seçer (hazır renkler ya da kendi fotoğrafı).
/// Canlı 14 öğe: semt, bağlantı, gün adı, gün, ay, saat, dakika, derece, güncelleme saati (2), pil halkası, pil, adım, cevapsız.
/// Hava simgesi ve yazısı güncelleme saatiyle aynı kanalı kullandığı için çizilidir, hava değişince kadran yenilenir (WxStamp).
/// Yönetici: Ali Kıyak
enum Glass {
    static let names = ["Liquid Glass", "Liquid Glass koyu"] + family.map { $0.name } + family2.map { $0.name }
    /// Kendi rengi koyu olan kadranlar
    static func isDark(_ name: String) -> Bool { name.hasSuffix("koyu") || (family + family2).contains { $0.name == name && $0.dark } }
    static func isGlass(_ t: Int) -> Bool { names.contains(Gallery.name(t) ?? "") }
    static let photoId = 9

    struct Pal { let name: String; let base: UInt32; let glow: [UInt32]; let orb: [UInt32] }
    static let bright = Pal(name: "Kadranın rengi", base: 0x5A35C8, glow: [0xFF8A5C, 0xFF4FA0, 0x2F7BFF, 0x18C7B4], orb: [0xFFD166, 0xFF5E7E, 0x4FD8FF, 0x7DFFB0])
    static let night = Pal(name: "Kadranın rengi", base: 0x0A0D18, glow: [0x274B9C, 0x5A2A86, 0x14306E, 0x0D5C66], orb: [0x3F7BFF, 0x9A4DFF, 0x17A0A0, 0x2B56C8])
    /// Seçilebilen renkler (1…)
    static let pals: [Pal] = [
        Pal(name: "Gün batımı", base: 0x7A2E4F, glow: [0xFF9A4D, 0xFF5A5F, 0xB03A8C, 0xFF7A3C], orb: [0xFFD27A, 0xFF6F91, 0xFFB15C, 0xD65DB1]),
        Pal(name: "Okyanus", base: 0x0A4A8F, glow: [0x26B3FF, 0x1D6FE0, 0x0FC2B8, 0x0B3FA8], orb: [0x7FE9FF, 0x3F8CFF, 0x4FF0D0, 0x2AA7FF]),
        Pal(name: "Orman", base: 0x14543F, glow: [0x5ECB6B, 0x1C8F6A, 0xA6C94A, 0x0F6F72], orb: [0xC9F27A, 0x3FD39A, 0xFFE07A, 0x58E08A]),
        Pal(name: "Mor gece", base: 0x2B1A5E, glow: [0x6A3DF0, 0xB04AE0, 0x2B3FB8, 0x4A1F8F], orb: [0xB08CFF, 0xFF7AD9, 0x6A8CFF, 0x8F5BFF]),
        Pal(name: "Pembe", base: 0xB03A78, glow: [0xFF8FB8, 0xFF5F9E, 0xD96BFF, 0xFF9A8B], orb: [0xFFD0E0, 0xFFB3D1, 0xE6A8FF, 0xFFC2A8]),
        Pal(name: "Gri", base: 0x3A3F4A, glow: [0x8A93A5, 0x5D6677, 0x6F7A8C, 0x2F3440], orb: [0xC4CCD9, 0x98A3B5, 0xAAB4C4, 0x7D889B]),
    ]
    static func color(_ v: UInt32, _ a: CGFloat = 1) -> UIColor {
        UIColor(red: CGFloat((v >> 16) & 0xff) / 255, green: CGFloat((v >> 8) & 0xff) / 255, blue: CGFloat(v & 0xff) / 255, alpha: a)
    }

    /// Derecenin kapladığı basamak: 6 → 1, 12 ve -4 → 2, -12 → 3
    static func cells(_ t: Int) -> Int { (abs(t) > 9 ? 2 : 1) + (t < 0 ? 1 : 0) }
    static var cellsNow: Int { cells(UserDefaults.standard.object(forKey: "cTemp") as? Int ?? 21) }

    /// Dakikalık kontrol: derecenin basamağı arttıysa sayı simgenin üstüne biner, kadran bir kez yenilenir.
    /// Azaldıysa yalnız boşluk kalır: 9 ile 10 arasında gidip gelirken durmadan yüklemesin diye son yüklemeden 1 saat sonra.
    static func tick() {
        let ud = UserDefaults.standard, t = Model.shared.d.template
        guard ud.object(forKey: "faceTpl") as? Int == t, !ud.bool(forKey: "facePending") else { return }
        // hafta şeridi, ay evresi ve günlük tahmin çizilidir: gün değişince kadran bir kez yenilenir
        if ["Liquid Glass hafta", "Liquid Glass ay", "Liquid Glass büyük hava", CardFace.daysName, UltraFace.night, CityFace.dusk, CityFace.castle, CityFace.tomb, GlassWx.full].contains(Gallery.name(t) ?? ""), let last = ud.object(forKey: "lastFace") as? Date,
           !Calendar.current.isDateInToday(last) {
            Model.keepLog("Gün değişti: kadran yenilenecek")
            ud.set(true, forKey: "facePending")
            return
        }
        if Gallery.name(t) == GlassWx.calm, let last = ud.object(forKey: "lastFace") as? Date, !Calendar.current.isDate(last, equalTo: Date(), toGranularity: .month) {
            Model.keepLog("Ay değişti: kadran yenilenecek")
            ud.set(true, forKey: "facePending")
            return
        }
        // Renkli şerit: ayın şekli zemine çizili, birkaç günde bir değişir
        if StripeFace.list.contains(Gallery.name(t) ?? ""), let last = ud.object(forKey: "lastFace") as? Date, StripeFace.moonOld(last) {
            Model.keepLog("Ayın şekli değişti: kadran yenilenecek")
            ud.set(true, forKey: "facePending")
            return
        }
        let was = ud.integer(forKey: "faceCells"), now = cellsNow
        guard was > 0, now != was else { return }
        if now < was, Date().timeIntervalSince(ud.object(forKey: "lastFace") as? Date ?? .distantPast) < 3600 { return }
        FaceSame.pend("Derecenin basamağı değişti: kadran yenilenecek", geo: true) { ud.set(now, forKey: "faceCells") }
    }

    // MARK: arka plan

    private static func radial(_ b: Bitmap, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ colors: [UIColor], _ at: [CGFloat], focus: CGPoint? = nil) {
        guard let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors.map { $0.cgColor } as CFArray, locations: at) else { return }
        b.ctx.drawRadialGradient(g, startCenter: focus ?? CGPoint(x: cx, y: cy), startRadius: 0, endCenter: CGPoint(x: cx, y: cy), endRadius: r, options: [])
    }

    static func backdrop(_ s: Design, dark: Bool) -> Bitmap {
        let W = Renderer.W, H = Renderer.H
        let b = Bitmap(W, H), c = b.ctx, pick = s.glass ?? 0
        let full = CGRect(x: 0, y: 0, width: W, height: H)
        if pick == photoId, let im = Gallery.photo?.cgImage, im.width > 0, im.height > 0 {
            let k = max(CGFloat(W) / CGFloat(im.width), CGFloat(H) / CGFloat(im.height))
            let w = CGFloat(im.width) * k, h = CGFloat(im.height) * k
            b.draw(im, CGRect(x: (CGFloat(W) - w) / 2, y: (CGFloat(H) - h) / 2, width: w, height: h))
            if dark { c.setFillColor(UIColor(white: 0, alpha: 0.45).cgColor); c.fill(full) }
            return b
        }
        let own = pick < 1 || pick > pals.count
        let p = own ? (dark ? night : bright) : pals[pick - 1]
        c.setFillColor(color(p.base).cgColor); c.fill(full)
        let spots: [(CGFloat, CGFloat, CGFloat)] = [(361, 442, 270), (41, 351, 290), (377, 110, 260), (50, 60, 240)]
        for (i, q) in spots.enumerated() {
            let v = p.glow[[3, 2, 1, 0][i]]
            radial(b, q.0, q.1, q.2, [color(v), color(v, 0)], [0, 1])
        }
        let orbs: [(CGFloat, CGFloat, CGFloat)] = [(310, 100, 60), (35, 255, 65), (360, 285, 70), (185, 455, 55)]
        for (i, q) in orbs.enumerated() {
            c.saveGState()
            c.addEllipse(in: CGRect(x: q.0 - q.2, y: q.1 - q.2, width: 2 * q.2, height: 2 * q.2)); c.clip()
            radial(b, q.0, q.1, q.2 * 1.6, [color(p.orb[i]), color(p.orb[i], 0.33), color(p.orb[i], 0.33)], [0, 0.8, 1], focus: CGPoint(x: q.0 - q.2 * 0.3, y: q.1 - q.2 * 0.4))
            c.restoreGState()
        }
        if dark && !own { c.setFillColor(UIColor(white: 0, alpha: 0.5).cgColor); c.fill(full) }
        return b
    }

    private static let ci = CIContext(options: nil)
    private static func blur(_ b: Bitmap, _ sigma: Double, saturation: Double = 1) -> CGImage? {
        var im = CIImage(cgImage: b.cgImage).clampedToExtent().applyingGaussianBlur(sigma: sigma)
        if saturation != 1 { im = im.applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: saturation]) }
        return ci.createCGImage(im, from: CGRect(x: 0, y: 0, width: b.w, height: b.h))
    }

    // MARK: cam

    /// Kartları arka planın üstüne cam gibi çizer
    static func panes(_ b: Bitmap, _ rects: [(CGRect, CGFloat)], dark: Bool, tint shade2: UIColor? = nil) {
        let W = CGFloat(b.w), H = CGFloat(b.h), c = b.ctx
        guard let frost = blur(b, 8, saturation: 1.4) else { return }
        // kartların altındaki yumuşak gölge
        let sh = Bitmap(b.w, b.h)
        sh.ctx.setFillColor(UIColor(white: 0, alpha: 0.30).cgColor)
        for (r, rad) in rects { sh.ctx.addPath(UIBezierPath(roundedRect: r.offsetBy(dx: 0, dy: 6), cornerRadius: rad).cgPath) }
        sh.ctx.fillPath()
        // saydam kenarlı katman: sınır tekrarlanmaz
        let soft = CIImage(cgImage: sh.cgImage).applyingGaussianBlur(sigma: 8)
        if let im = ci.createCGImage(soft, from: CGRect(x: 0, y: 0, width: b.w, height: b.h)) { b.draw(im, CGRect(x: 0, y: 0, width: W, height: H)) }

        let tint: [CGFloat] = dark ? [0.15, 0.03, 0.08] : [0.22, 0.05, 0.12]
        let cs = CGColorSpaceCreateDeviceRGB()
        func grad(_ a: [CGFloat]) -> CGGradient? { CGGradient(colorsSpace: cs, colors: a.map { UIColor(white: 1, alpha: $0).cgColor } as CFArray, locations: [0, 0.45, 1]) }
        for (r, rad) in rects {
            let path = UIBezierPath(roundedRect: r, cornerRadius: rad).cgPath
            let a = CGPoint(x: r.minX, y: r.minY), z = CGPoint(x: r.maxX, y: r.maxY)
            c.saveGState()
            c.addPath(path); c.clip()
            // cam arkasını biraz büyütür
            let k: CGFloat = 1.08
            b.draw(frost, CGRect(x: r.midX - r.midX * k, y: r.midY - r.midY * k, width: W * k, height: H * k))
            // açık renkli arka planda beyaz yazı okunsun: kart parlaksa koyulaşır
            let m = AppleMissed.bgColor(b, r.insetBy(dx: r.width * 0.12, dy: r.height * 0.12))
            let v = 0.299 * m.0 + 0.587 * m.1 + 0.114 * m.2
            let shade = max(0.05, min(0.6, 1 - 0.44 / max(0.01, v)))
            c.setFillColor(UIColor(white: 0, alpha: shade).cgColor); c.fill(r)
            if let t2 = shade2 { c.setFillColor(t2.cgColor); c.fill(r) }
            if let g = grad(tint) { c.drawLinearGradient(g, start: a, end: z, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]) }
            // kenarın içindeki ışıma
            for w: CGFloat in [16, 9, 4] {
                c.setStrokeColor(UIColor(white: 1, alpha: 0.05).cgColor); c.setLineWidth(w)
                c.addPath(path); c.strokePath()
            }
            c.restoreGState()
            // parlak kenar çizgisi: sol üstte ve sağ altta güçlü
            c.saveGState()
            c.addPath(UIBezierPath(roundedRect: r.insetBy(dx: 1, dy: 1), cornerRadius: rad - 1).cgPath)
            c.setLineWidth(1.8); c.replacePathWithStrokedPath(); c.clip()
            if let g = grad([0.85, 0.28, 0.6]) { c.drawLinearGradient(g, start: a, end: z, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]) }
            c.restoreGState()
        }
    }

    // MARK: kadran

    static let city = CGRect(x: 82, y: 20, width: 196, height: 46), link = CGRect(x: 288, y: 20, width: 46, height: 46)
    static let clockCard = CGRect(x: 24, y: 78, width: 362, height: 172), wxCard = CGRect(x: 24, y: 262, width: 362, height: 108)
    static func circle(_ i: Int) -> CGRect { CGRect(x: 46 + 111 * i, y: 382, width: 96, height: 96) }

    /// Havanın 24 adı, verilen genişliğe sığacak boyda ve sağa dayalı
    private static func names24(_ size: CGFloat, _ maxW: Int) -> [Bitmap] {
        let h = Int(size * 1.5)
        return Weather.liveNames.map { (t: String) -> Bitmap in
            var fs = size
            while fs > 13, Renderer.advance(Gallery.hwSys(fs, .semibold), t) > CGFloat(maxW - 4) { fs -= 0.5 }
            let b = Bitmap(maxW, h)
            Gallery.hwText(b, t, Gallery.hwSys(fs, .semibold), CGFloat(maxW) - 2, CGFloat(h) / 2, .white, align: Align.right)
            return b
        }
    }

    /// Rakamlar: hücre yazının kendi genişliğinde (hazır setler 4 piksel açık durur)
    static func digits(_ f: UIFont, cell: Int? = nil) -> (imgs: [Bitmap], w: Int, h: Int) {
        let mw = (0..<10).map { Renderer.advance(f, String($0)) }.max() ?? 10
        let w = cell ?? Int(ceil(mw)) + 1, h = Int(ceil(Renderer.glyphHeight(f, "0"))) + 8
        return ((0..<10).map { (i: Int) -> Bitmap in
            let b = Bitmap(w, h)
            Gallery.hwText(b, String(i), f, CGFloat(w) / 2, CGFloat(h) / 2, .white)
            return b
        }, w, h)
    }

    static func layout(_ s: Design, dark: Bool) -> Renderer.Layout {
        let bg = backdrop(s, dark: dark), white = UIColor.white, ud = UserDefaults.standard
        panes(bg, [(city, 23), (link, 23), (clockCard, 44), (wxCard, 38), (circle(0), 48), (circle(1), 48), (circle(2), 48)], dark: dark)
        var L = Renderer.Layout(bg: bg)

        // Hava simgesi, yazısı ve ok önce gelir: altlarında canlı öğe olmazsa zemine gömülür, 15 öğe sınırına sayılmaz.
        // Derece simgenin hemen yanında durur. Yeri gönderildiği andaki basamak sayısına göredir; sayı genişlerse kadran yenilenir (tick).
        let now = ud.object(forKey: "cTemp") as? Int ?? (ud.array(forKey: "hTemp") as? [Int])?.first ?? 21
        let cells = Glass.cells(now), ty = Int(wxCard.midY)
        let iz = cells == 3 ? 46 : 66, icx = cells == 3 ? 62 : cells == 2 ? 80 : 86, icons = (0..<24).map { Weather.liveIcon($0, iz) }
        let ic = Renderer.Item(5, icons, icx - iz / 2, ty - iz / 2, type: Weather.typeIcon, sample: WxStamp.nowSlot)
        ic.tag = "sabit_hava"
        L.items.append(ic)
        let edge = Int(wxCard.maxX) - 22, words = names24(25, 128)
        let wi = Renderer.Item(5, words, edge - words[0].w + 2, 289 - words[0].h / 2, type: Weather.typeIcon, sample: WxStamp.nowSlot)
        wi.tag = "sabit_hava"
        L.items.append(wi)
        Gallery.hwText(bg, "D:\(ud.integer(forKey: "dLo"))°  Y:\(ud.integer(forKey: "dHi"))°", Gallery.hwSys(20, .medium), CGFloat(edge), 317, white, align: Align.right)
        _ = Gallery.updStamp(&L, x: edge + 3, cy: 345, size: 21, color: white, align: Align.right)

        // semt
        let list = LiveText.cities, maxW = Int(city.width) - 18
        var placed = false
        if LiveText.on, !list.isEmpty {
            var fs: CGFloat = 24
            var ws = Renderer.wordSet(Gallery.hwSys(fs, .semibold), list, white)
            while ws.w > maxW, fs > 15 { fs -= 1; ws = Renderer.wordSet(Gallery.hwSys(fs, .semibold), list, white) }
            if ws.w <= maxW + 12 {
                let it = Renderer.Item(6, (0..<10).map { ws.imgs[$0 < list.count ? $0 : 0] }, Int(city.midX) - ws.w / 2, Int(city.midY) - ws.h / 2,
                                       type: LiveText.typeCity, align: Align.left, dw: ws.w, dh: ws.h, sample: LiveText.index(list))
                it.tag = "sabit_konum"
                L.items.append(it); placed = true
            }
        }
        if !placed {
            let t = Gallery.wxExtra().city
            var fs: CGFloat = 24
            while fs > 13, Renderer.advance(Gallery.hwSys(fs, .semibold), t) > CGFloat(maxW) { fs -= 1 }
            Gallery.hwText(bg, t, Gallery.hwSys(fs, .semibold), city.midX, city.midY, white)
        }

        // bağlantı (geniş simge biçimi dairenin içine sığacak kadar küçülür)
        var li = Renderer.linkIcons(19)
        let lk = min(1, 34 / CGFloat(max(1, li[0].w)))
        if lk < 1 { li = li.map { $0.scaled(max(1, Int(CGFloat($0.w) * lk)), max(1, Int(CGFloat($0.h) * lk))) } }
        Renderer.tint(li[li.count - 1], white, white)   // camın üstünde her arka planda okunsun; kopunca gri kalır
        L.items.append(Renderer.Item(5, li, Int(link.midX) - li[0].w / 2, Int(link.midY) - li[0].h / 2, type: Renderer.typeLink, sample: 1))

        // tarih ve saat
        let tm = Templates.now(), df = Gallery.hwSys(26, .semibold), days = ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"]
        let dn = digits(df), dw = Gallery.sideWords(df, days, white, left: false), mw = Gallery.sideWords(df, Gallery.monthsTitle, white, left: true)
        let gap = 8, dayW = Int(Renderer.advance(df, days[tm.dow])), monW = Int(Renderer.advance(df, Gallery.monthsTitle[tm.month]))
        let numCx = Renderer.W / 2 + (dayW - monW) / 2   // bugünkü tarih ortalanır
        L.items.append(Renderer.Item(5, dw.imgs, numCx - dn.w - gap - dw.w + 2, 106 - dw.h / 2, type: DataType.weekday, sample: tm.dow))
        L.items.append(Renderer.Item(6, dn.imgs, numCx, 106 - dn.h / 2, type: DataType.day, align: Align.center, dw: dn.w, dh: dn.h, sample: tm.day))
        L.items.append(Renderer.Item(5, mw.imgs, numCx + dn.w + gap - 2, 106 - mw.h / 2, type: DataType.month, sample: tm.month))
        var cs: CGFloat = 118
        var cd = digits(Gallery.hwSys(cs, .semibold)), cw = 0
        while true {
            cw = Int(Renderer.advance(Gallery.hwSys(cs, .semibold), ":")) - 2
            if 4 * cd.w + cw <= 336 || cs < 60 { break }
            cs -= 2; cd = digits(Gallery.hwSys(cs, .semibold))
        }
        let cx0 = (Renderer.W - 4 * cd.w - cw) / 2, cy = 184
        Gallery.hwText(bg, ":", Gallery.hwSys(cs, .semibold), CGFloat(cx0 + 2 * cd.w) + CGFloat(cw) / 2, CGFloat(cy) - cs * 0.07, white)
        L.items.append(Renderer.Item(6, cd.imgs, cx0, cy - cd.h / 2, type: DataType.hour, dw: cd.w, dh: cd.h, sample: tm.h, pad2: true))
        L.items.append(Renderer.Item(6, cd.imgs, cx0 + 2 * cd.w + cw, cy - cd.h / 2, type: DataType.minute, dw: cd.w, dh: cd.h, sample: tm.m, pad2: true))

        // derece
        let td = digits(Gallery.hwSys(62, .semibold))
        let right = icx + iz / 2 + (cells == 3 ? 3 : 8) + cells * td.w
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(white.cgColor)
        minus.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: CGFloat(td.w) * 0.24, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.62, height: 7), cornerRadius: 3.5).cgPath)
        minus.ctx.fillPath()
        let t = Renderer.Item(6, td.imgs, right, ty - td.h / 2, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: now)
        t.minus = minus; t.tag = "sabit_hava"
        L.items.append(t)
        let deg = Renderer.textImage(Gallery.hwSys(62, .semibold), "°", white)
        bg.draw(deg, CGFloat(right - 2), CGFloat(ty - td.h / 2 + 3))

        // pil halkası, adım, cevapsız
        let nd = dn   // tarihle aynı rakamlar: dosyaya bir kez girer
        let p = circle(0), rs = 84
        L.items.append(Renderer.Item(5, Gallery.fullRing(rs, 7, UIColor(red: 0.29, green: 0.89, blue: 0.48, alpha: 1), UIColor(white: 1, alpha: 0.25)),
                                     Int(p.midX) - rs / 2, Int(p.midY) - rs / 2, type: Templates.gaugeBattery, sample: 8))
        L.items.append(Renderer.Item(6, nd.imgs, Int(p.midX), Int(p.midY) - nd.h / 2, type: DataType.battery, align: Align.center, dw: nd.w, dh: nd.h, sample: 80))

        let q = circle(1), sd = digits(Gallery.hwSys(24, .semibold))
        Gallery.symAny(bg, ["shoe.fill", "figure.walk"], 24, color(0xFFD166), cx: q.midX, cy: q.minY + 32)
        L.items.append(Renderer.Item(6, sd.imgs, Int(q.midX), Int(q.minY) + 62 - sd.h / 2, type: DataType.steps, align: Align.center, dw: sd.w, dh: sd.h, sample: 7998))

        let m = circle(2), mf = Gallery.hwSys(24, .semibold)
        Gallery.symAny(bg, ["phone.fill"], 23, AppleMissed.red, cx: m.midX, cy: m.minY + 32)
        func count(_ n: Int) -> String { n > 3 ? "4+" : String(n) }
        if LiveText.missedOK(s) {
            let w = 40, h = nd.h
            func num(_ n: Int) -> Bitmap {
                let b = Bitmap(w, h)
                Gallery.hwText(b, count(n), mf, CGFloat(w) / 2, CGFloat(h) / 2, white)
                return b
            }
            // iki basamak gelir: ilki hep 1 (boş), ikincisi 0 ya da 6…9 (1…4+)
            let empty = Bitmap(w, h)
            let it = Renderer.Item(6, [num(0)] + [Bitmap](repeating: empty, count: 5) + (1...4).map(num), Int(m.midX) - w / 2 - w, Int(m.minY) + 62 - h / 2,
                                   type: LiveText.typeMissed, align: Align.left, dw: w, dh: h, sample: LiveText.value(MissedCalls.count))
            it.tag = "cevapsiz"
            L.items.append(it)
        } else {
            Gallery.hwText(bg, count(max(0, MissedCalls.count)), mf, m.midX, m.minY + 62, white)
        }
        return L
    }
}

/// "Kadranda görünenler" sayfasında arka plan seçimi (yalnız Liquid Glass kadranlarında)
extension ContentView {
    var glassCard: AnyView { AnyView(glassCardBody) }
    private var glassCardBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            group("Arka plan")
            card {
                VStack(alignment: .leading, spacing: 14) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 14) {
                        glassDot(0, Glass.isDark(Gallery.name(m.d.template) ?? "") ? Glass.night : Glass.bright)
                        ForEach(Glass.pals.indices, id: \.self) { i in glassDot(i + 1, Glass.pals[i]) }
                        if let ph = m.photo { glassPhoto(ph) }
                    }
                    PhotosPicker(selection: $pick, matching: .images) {
                        Label(m.photo == nil ? "Kendi fotoğrafını seç" : "Başka fotoğraf seç", systemImage: "photo")
                    }
                    .onChange(of: pick) { item in
                        Task {
                            if let data = try? await item?.loadTransferable(type: Data.self), let img = UIImage(data: data) {
                                await MainActor.run { m.photo = img.downsized(maxSide: 1200); m.d.glass = Glass.photoId }
                            }
                        }
                    }
                    hint("Seçtiğin arka plan önizlemede hemen görünür. Saate geçmesi için Saate gönder'e bas.")
                }
                .padding(14)
            }
        }
    }
    private func glassLabel(_ t: String, _ on: Bool) -> some View {
        Text(t).font(.system(size: 12, weight: on ? .semibold : .regular)).lineLimit(1).minimumScaleFactor(0.7)
            .foregroundColor(on ? ContentView.violet : Color.uiInk)
    }
    private func glassDot(_ i: Int, _ p: Glass.Pal) -> some View {
        let on = (m.d.glass ?? 0) == i
        return Button { m.d.glass = i == 0 ? nil : i } label: {
            VStack(spacing: 5) {
                Circle().fill(LinearGradient(colors: [p.glow[0], p.glow[1], p.glow[2]].map { Color(uiColor: Glass.color($0)) }, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 44, height: 44)
                    .padding(4).overlay(Circle().stroke(on ? ContentView.violet : Color.clear, lineWidth: 3))
                glassLabel(p.name, on)
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
    }
    private func glassPhoto(_ ph: UIImage) -> some View {
        let on = m.d.glass == Glass.photoId
        return Button { m.d.glass = Glass.photoId } label: {
            VStack(spacing: 5) {
                Image(uiImage: ph).resizable().scaledToFill().frame(width: 44, height: 44).clipShape(Circle())
                    .padding(4).overlay(Circle().stroke(on ? ContentView.violet : Color.clear, lineWidth: 3))
                glassLabel("Fotoğrafım", on)
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Kadran denetimi: iki kadran, bütün renkler ve örnek fotoğrafla
extension FaceCheck {
    static func glass(_ lines: inout [String], _ dir: URL) {
        LiveText.building = ["Mamak, Misket", "Mamak", "Mamak, Ege", "Mamak, Kutlu", "Çankaya, Kızılay", "Çankaya", "Mamak, Şahintepe", "Keçiören"]
        defer { LiveText.building = nil; MissedCalls.count = 0 }
        let ud = UserDefaults.standard
        ud.set(3, forKey: "cCode"); ud.set(1, forKey: "dLo"); ud.set(7, forKey: "dHi")
        ud.set([3, 3, 2, 1, 61, 61, 3, 3, 0, 0, 0, 0], forKey: "hCodes"); ud.set([Int](repeating: 1, count: 12), forKey: "hDay")
        ud.set([6, 6, 7, 9, 11, 12, 13, 12, 10, 8, 7, 7], forKey: "hTemp"); ud.set(Calendar.current.component(.hour, from: Date()), forKey: "hStart")
        // örnek fotoğraf: parlak gökyüzü, güneş, çimen
        let ph = Bitmap(900, 1200)
        Gallery.hwGrad(ph, [(0, Glass.color(0x8FC7F5)), (1, Glass.color(0xF6FAFF))])
        ph.ctx.setFillColor(UIColor.white.cgColor); ph.ctx.fillDot(in: CGRect(x: 560, y: 120, width: 220, height: 220))
        ph.ctx.setFillColor(Glass.color(0x4F9A3C).cgColor); ph.ctx.fillDot(in: CGRect(x: -300, y: 720, width: 1500, height: 900))
        let photo = UIImage(cgImage: ph.cgImage), dow = Templates.now().dow
        ud.set([[61, 13, 4, dow], [61, 9, 2, (dow + 1) % 7], [2, 8, 3, (dow + 2) % 7]], forKey: "xFc")
        ud.set(["08:04"], forKey: "xRise"); ud.set(["17:26"], forKey: "xSet")
        for (k, n) in Glass.names.enumerated() {
            guard let t = Gallery.all.first(where: { $0.name == n })?.template else { lines.append("CAM|\(n)|YOK"); continue }
            // bu turda yalnız değişen kadran çizilir; öbürleri 25.12.2026'da denetlendi
            if !["Liquid Glass hava ekranı"].contains(n) { continue }
            if SkyHours.kind(n) != nil {
                let demos: [(Int, Bool, Bool)] = [(0, true, false), (2, true, false), (3, true, false), (63, true, false), (73, true, false), (45, true, false), (95, true, false),
                                                  (0, false, true), (2, false, true), (3, false, true), (0, false, false), (2, false, false), (3, false, false)]
                for (i, q) in demos.enumerated() {
                    // kar, sis ve fırtına örnek havada ayrı değil: fotoğrafın adı doğrudan verilir
                    let own = [73: "karli", 45: "sisli", 95: "firtina"][q.0]
                    WxPreview.now = own == nil ? Gallery.HwDemo(code: q.0, day: q.1, twi: q.2, text: "") : nil
                    Gallery.skyOverride = own
                    ud.set(q.0, forKey: "cCode"); ud.set(i == 6 ? -12 : i == 0 ? 24 : 6, forKey: "cTemp")
                    var d = Design(); d.template = t; d.showMissed = true; d.showWxTime = false; d.linkStyle = 1
                    let L = Renderer.layout(d, photo: nil), size = Renderer.buildFile(d, photo: nil).count
                    lines.append("CAM|\(n)|hava=\(q)|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped.joined(separator: ","))|\(Renderer.lastBreakdown)")
                    if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-hava\(k)-\(i).png")) }
                }
                WxPreview.now = nil; Gallery.skyOverride = nil
                continue
            }
            for g in k < 6 ? [0] : Glass.scenes.contains(n) ? [0, 2] : [0, 2, Glass.photoId] {
                var d = Design(); d.template = t; d.showMissed = true; d.showWxTime = false; d.glass = g == 0 ? nil : g; d.linkStyle = g % 2
                ud.set(g == 2 ? -12 : g == 3 ? 24 : g == 4 ? -4 : 6, forKey: "cTemp")
                MissedCalls.count = g % 3 == 0 ? 0 : 5
                let L = Renderer.layout(d, photo: photo), b = Renderer.bakeSet(L)
                let live = L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }
                let size = Renderer.buildFile(d, photo: photo).count
                var over: [String] = []
                for it in live {
                    let r = Renderer.box(it)
                    if r.minX < 0 || r.minY < 0 || r.maxX > CGFloat(Renderer.W) || r.maxY > CGFloat(Renderer.H) { over.append(Renderer.itemName(it)) }
                }
                lines.append("CAM|\(n)|renk=\(g)|öğe=\(live.count)|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped.joined(separator: ","))|taşan=\(over.joined(separator: ","))|\(Renderer.lastBreakdown)")
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-cam\(k)-\(g).png")) }
            }
        }
    }
}
