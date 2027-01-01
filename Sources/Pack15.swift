import SwiftUI
import UIKit

/// Cam hava (1.1.2027): Ali'nin gönderdiği hava ekranındaki düzen. "Cam hava"da saatlik ve günlük tahmin çizilidir, 3 saatte bir yenilenir;
/// "Cam hava sade"de her şey canlıdır, hava değişince yüklenmez. Ortadaki resim ve hava yazısı ikisinde de canlı. Yönetici: Ali Kıyak
/// Fotoğraflar: bulut Thomas Bresson (CC BY 3.0), Güneş ve Ay NASA, kar Calgary Reviews (CC BY 2.0), şimşek Felix Mittermeier (CC0)
enum GlassWx {
    static let full = "Cam hava", calm = "Cam hava sade", list = [full, calm]
    static func build(_ n: String) -> Renderer.Layout { face(n == full) }

    private static var ud: UserDefaults { .standard }
    private static let white = UIColor.white, soft = UIColor(white: 1, alpha: 0.82)
    private static func sys(_ z: CGFloat, _ w: UIFont.Weight) -> UIFont { PackFace.sys(z, w) }

    // MARK: resimler
    /// Saatin 24 hava resmine karşılık gelenler (Weather.liveNames sırası); aynı resim dosyaya bir kez girer
    private static let live = ["kar", "ay", "bulut", "yagmur", "sis", "yagmur", "kar", "gunes", "firtina", "kar", "bulut", "parcali",
                               "parcaliay", "firtina", "kar", "kar", "kar", "kar", "gunes", "firtina", "firtina", "sis", "firtina", "bulut"]
    /// Yazılar da aynı sekiz hava: az resim, sayaçlara yer kalır
    private static let words: [String: String] = ["kar": "Karlı", "ay": "Açık", "bulut": "Bulutlu", "yagmur": "Yağmurlu", "sis": "Sisli", "gunes": "Güneşli", "firtina": "Fırtına", "parcali": "Parçalı bulutlu", "parcaliay": "Parçalı bulutlu"]
    private static func name(_ code: Int, _ day: Bool) -> String {
        switch code {
        case 0: return day ? "gunes" : "ay"
        case 1, 2: return day ? "parcali" : "parcaliay"
        case 3: return "bulut"
        case 45, 48: return "sis"
        case 71...77, 85, 86: return "kar"
        case 95...99: return "firtina"
        default: return "yagmur"
        }
    }

    // MARK: kadran
    private static func face(_ long: Bool) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, own = FaceLook.ground(), bg = own ?? Bitmap(W, H), c = bg.ctx
        let photo: CGImage? = own == nil ? PicFace.pic("cam_zemin").cgImage : nil
        if let im = photo { bg.draw(im, CGRect(x: 0, y: 0, width: W, height: H)) }
        var L = Renderer.Layout(bg: bg)
        let t = Templates.now(), cx: CGFloat = 205, cy: CGFloat = 212, r: CGFloat = 131
        let dark = UIColor(red: 0.03, green: 0.1, blue: 0.14, alpha: 0.42)

        // üstte tarih ve saat
        PackFace.box(bg, CGRect(x: 80, y: 20, width: 250, height: 42), 21, dark)
        let hf = sys(28, .bold), hd = Draw.Digits(hf, white), cw = Int(ceil(Renderer.advance(hf, ":"))) + 1, hx = 314 - 4 * hd.w - cw
        L.items.append(hd.item(hx, 51, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(hd.item(hx + 2 * hd.w + cw, 51, DataType.minute, Align.left, t.m, pad2: true))
        Renderer.drawText(bg, ":", hf, CGFloat(hx + 2 * hd.w), 49, white)
        let df = sys(18, .medium), dd = Draw.Digits(df, white), sp = Int(ceil(Renderer.advance(df, " "))) + 1
        let days = Gallery.trDaysFull.map { ["Çarşamba": "Çar", "Perşembe": "Per", "Pazartesi": "Pzt", "Cumartesi": "Cmt"][$0] ?? String($0.prefix(3)) }
        let wd = Draw.words(days, df, white, align: -1), mo = Draw.words(Gallery.monthsTitle.map { String($0.prefix(3)) }, df, white, align: -1)
        let nx = 98 + Int(ceil(Renderer.advance(df, days[t.dow]))) + sp
        L.items.append(Renderer.Item(5, wd.imgs, 96, 47 - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(dd.item(nx, 47, DataType.day, Align.left, t.day, pad2: true))
        let ax = nx + 2 * dd.w + sp
        // sade kadranda ay adı çizilidir: sayaç ve uyarılara bir öğelik yer kalır, ay değişince bir kez yüklenir (Glass.tick)
        if long { L.items.append(Renderer.Item(5, mo.imgs, ax - 2, 47 - mo.up, type: DataType.month, sample: t.month)) }
        else { Renderer.drawText(bg, String(Gallery.monthsTitle[t.month].prefix(3)), df, CGFloat(ax), 47, white) }

        // cam daire
        let ring = CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r)
        c.saveGState()
        c.addEllipse(in: ring); c.clip()
        if let im = photo {
            // camın içi: aynı zemin ters çevrilmiş
            c.saveGState(); c.translateBy(x: 0, y: 2 * cy); c.scaleBy(x: 1, y: -1)
            bg.draw(im, CGRect(x: cx - 150, y: cy - 155, width: 300, height: 310))
            c.restoreGState()
        }
        c.setFillColor(UIColor(red: 0.66, green: 0.74, blue: 0.8, alpha: 0.22).cgColor); c.fillBox(ring)
        c.restoreGState()
        c.saveGState()
        c.addPath(CGPath(ellipseIn: ring.insetBy(dx: -4, dy: -4), transform: nil).copy(strokingWithWidth: 8, lineCap: .butt, lineJoin: .round, miterLimit: 1)); c.clip()
        Renderer.linear(c, [UIColor(red: 0.85, green: 0.94, blue: 1, alpha: 0.55), UIColor(red: 0.62, green: 0.77, blue: 0.85, alpha: 0.3)], [0, 1], CGPoint(x: 90, y: 90), CGPoint(x: 320, y: 340))
        c.restoreGState()
        c.setStrokeColor(UIColor(white: 1, alpha: 0.32).cgColor); c.setLineWidth(1.2); c.strokePart(UIBezierPath(ovalIn: ring))

        // derece
        let now = ud.object(forKey: "cTemp") as? Int ?? 21, n = String(now).count, tf = sys(n > 2 ? 52 : 62, .bold), td = Draw.Digits(tf, white), uf = sys(25, .regular)
        let uw = Int(Renderer.advance(uf, "°C")), right = 205 + (n * td.w - uw) / 2 + 2
        let it = td.item(right, 146, Weather.typeTemp, Align.right, now), m = Bitmap(td.w, td.h), th: CGFloat = 6
        m.ctx.setFillColor(white.cgColor)
        m.ctx.fillBox(CGRect(x: CGFloat(td.w) * 0.3, y: CGFloat(td.up) - tf.capHeight * 0.42 - th / 2, width: CGFloat(td.w) * 0.6, height: th))
        it.minus = m; it.tag = "sabit_hava"
        L.items.append(it)
        Renderer.drawText(bg, "°C", uf, CGFloat(right) + 2, 122, white)

        // ortadaki resim ve hava yazısı canlı
        let wf = sys(23, .bold)
        if long {
            let pics = live.map { PicFace.pic("cam_" + $0) }
            L.items.append(Renderer.Item(5, pics, 152, 160, type: Weather.typeIcon, sample: WxStamp.nowSlot))
            let all = Array(Set(words.values)).sorted(), ws = Draw.words(all, wf, white, align: 0)
            let said = live.map { ws.imgs[all.firstIndex(of: words[$0] ?? "Bulutlu") ?? 0] }
            L.items.append(Renderer.Item(5, said, 205 - ws.w / 2, 284 - ws.up, type: Weather.typeIcon, sample: WxStamp.nowSlot))
        } else {
            // resim ve yazı tek öğe: arabanın yön okuna da yer kalır
            let wide = Int(ceil(words.values.map { Renderer.advance(wf, $0) }.max() ?? 150)) + 6
            var both: [String: Bitmap] = [:]
            for (n, w) in words {
                let im = PicFace.pic("cam_" + n + "_b"), b = Bitmap(wide, 130)
                b.draw(im.cgImage, CGRect(x: (wide - im.w) / 2, y: 0, width: im.w, height: im.h))
                PackFace.mid(b, w, wf, CGFloat(wide) / 2, 120, white)
                both[n] = b
            }
            let pics: [Bitmap] = live.compactMap { both[$0] }
            L.items.append(Renderer.Item(5, pics, 205 - wide / 2, 156, type: Weather.typeIcon, sample: WxStamp.nowSlot))
        }

        if long { forecast(bg, t.dow) } else {
            Draw.city(&L, { sys($0, .medium) }, 18, 205, 306, soft, maxW: 150)
            let lf = sys(15, .medium), vf = sys(23, .bold), vd = Draw.Digits(vf, white)
            for (i, s) in ["Pil", "Adım", "Nabız"].enumerated() {
                let x: CGFloat = 54 + CGFloat(i) * 104
                PackFace.box(bg, CGRect(x: x, y: 376, width: 94, height: 86), 30, dark)
                PackFace.mid(bg, s, lf, x + 47, 405, soft)
            }
            let p = Renderer.advance(vf, "%"), a: CGFloat = 101 - (p + CGFloat(2 * vd.w)) / 2
            Renderer.drawText(bg, "%", vf, a, 439, white)
            L.items.append(vd.item(Int(a + p), 439, DataType.battery, Align.left, 84))
            L.items.append(vd.item(205, 439, DataType.steps, Align.center, 6240))
            L.items.append(vd.item(309, 439, DataType.heart, Align.center, 72))
        }
        return L
    }
    /// Çizili bilgiler: maks/min, rüzgâr, yağış, hissedilen, iki gün ve on saat
    private static func forecast(_ bg: Bitmap, _ dow: Int) {
        let c = bg.ctx, lf = sys(14, .regular), vf = sys(20, .bold), sf = sys(13.5, .semibold)
        func num(_ k: String, _ unit: String, _ front: String = "") -> String { (ud.object(forKey: k) as? Int).map { front + "\($0)" + unit } ?? "--" }
        func pair(_ a: String, _ b: String, _ x: CGFloat) {
            Renderer.drawText(bg, a, lf, x, 202, soft); Renderer.drawText(bg, b, vf, x + Renderer.advance(lf, a) + 4, 202, white)
        }
        pair("Maks", num("dHi", "°"), 80)
        pair("Min", num("dLo", "°"), 268)
        Gallery.symAny(bg, ["wind"], 18, white, cx: 89, cy: 226)
        let wind = PackFace.fit(num("xWind", ud.integer(forKey: "xWind") > 99 ? " km" : " km/sa"), 13.5, .semibold, 50, least: 10)
        Renderer.drawText(bg, wind.1, wind.0, 101, 231, white)
        Gallery.symAny(bg, ["umbrella.fill"], 18, white, cx: 279, cy: 226); Renderer.drawText(bg, num("xPop", "", "%"), sf, 293, 231, white)
        let hf = sys(16, .regular), feel = num("xFeel", "°"), a = "Hissedilen ", w = Renderer.advance(hf, a) + Renderer.advance(vf, feel)
        Renderer.drawText(bg, a, hf, 205 - w / 2, 314, soft); Renderer.drawText(bg, feel, vf, 205 - w / 2 + Renderer.advance(hf, a), 314, white)

        // günler
        c.setFillColor(UIColor(white: 1, alpha: 0.28).cgColor); c.fillBox(CGRect(x: 0, y: 385, width: 410, height: 1.2))
        let bf = sys(17, .semibold), gf = sys(16.5, .regular)
        Renderer.drawText(bg, "Bugün", bf, 62, 376, white)
        PackFace.box(bg, CGRect(x: 62, y: 384, width: Renderer.advance(bf, "Bugün"), height: 3.2), 1.6, white)
        var fc = ((ud.array(forKey: "xFc") as? [[Int]]) ?? []).filter { $0.count >= 4 }
        if let i = fc.firstIndex(where: { $0[3] == dow }), i > 0 { fc = Array(fc[i...]) }
        let short = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]
        for k in 1...2 {
            let d = short[(dow + k) % 7], v = k < fc.count ? " \(fc[k][1])° / \(fc[k][2])°" : " --"
            let z = PackFace.fit(d + v, 16.5, .regular, 112)
            PackFace.mid(bg, z.1, k < fc.count ? z.0 : gf, k == 1 ? 188 : 308, 376, soft)
        }
        // iki saatte bir, beş kutu
        let h = TrioFace.hours(), start = ud.integer(forKey: "hStart"), temps = ud.array(forKey: "hTemp") as? [Int] ?? [], off = (h.hour - start + 24) % 24
        for k in 0..<5 {
            let x: CGFloat = 34 + 70 * CGFloat(k), i = 2 * (k + 1), mid = x + 31
            PackFace.box(bg, CGRect(x: x, y: 396, width: 62, height: 92), 31, UIColor(red: 0.02, green: 0.08, blue: 0.11, alpha: 0.36))
            PackFace.mid(bg, String(format: "%02d:00", (h.hour + i) % 24), sys(13.5, .medium), mid, 420, soft)
            let day = i < h.days.count ? h.days[i] == 1 : WeatherFetcher.dayNow
            if i < h.codes.count {
                let p = PicFace.pic("cam_" + name(h.codes[i], day) + "_b")
                bg.draw(p.cgImage, CGRect(x: mid - 22, y: 424, width: 44, height: 44 * 2 / 3))
            }
            let ok = !h.codes.isEmpty && off + i < temps.count
            PackFace.mid(bg, ok ? "\(temps[off + i])°" : "--", sys(18, .semibold), mid + (ok ? 2 : 0), 473, white)
        }
    }
}

extension FaceCheck {
    static func pack15(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        phoneAlarms(&lines)
        let ud = UserDefaults.standard, h = Calendar.current.component(.hour, from: Date()), dow = Templates.now().dow
        func set(_ code: Int, _ temp: Int, _ codes: [Int], _ temps: [Int]) {
            ud.set(code, forKey: "cCode"); ud.set(temp, forKey: "cTemp"); ud.set(codes, forKey: "hCodes"); ud.set(temps, forKey: "hTemp"); ud.set(h, forKey: "hStart")
            ud.set((0..<12).map { (h + $0) % 24 >= 8 && (h + $0) % 24 < 18 ? 1 : 0 }, forKey: "hDay")
            ud.set((0..<5).map { [[3, 0, 61, 73, 2][$0], temp + $0, temp - 6 - $0, (dow + $0) % 7] }, forKey: "xFc")
        }
        ud.set(6, forKey: "dHi"); ud.set(-2, forKey: "dLo"); ud.set(2, forKey: "xWind"); ud.set(10, forKey: "xPop"); ud.set(1, forKey: "xFeel"); ud.set("Mamak", forKey: "xCity")
        set(3, 5, [3, 3, 3, 3, 2, 2, 0, 0, 0, 0, 2, 2], [5, 5, 4, 3, 2, 1, 0, 0, -1, -2, -2, -2])
        for n in GlassWx.list { one(n, "a", nil, Look1()) }
        ud.set(-11, forKey: "dHi"); ud.set(-18, forKey: "dLo"); ud.set(104, forKey: "xWind"); ud.set(100, forKey: "xPop"); ud.set(-21, forKey: "xFeel")
        set(73, -12, [73, 73, 95, 95, 61, 61, 45, 45, 71, 71, 3, 3], (0..<12).map { -12 - $0 })
        for n in GlassWx.list { one(n, "b-eksi", nil, Look1()) }
        for (c, tag) in [(0, "c-gunes"), (2, "d-parcali"), (61, "e-yagmur"), (95, "f-firtina"), (45, "g-sis")] { set(c, 24, [Int](repeating: c, count: 12), [Int](repeating: 24, count: 12)); one(GlassWx.calm, tag, nil, Look1()) }
    }
}
