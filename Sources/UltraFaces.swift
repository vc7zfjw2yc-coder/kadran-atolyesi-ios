import UIKit

/// Ali'nin gönderdiği üç saatin düzeninde üç kadran; simgeler kendi çizimimiz. Design: Ali Kıyak
enum UltraFace {
    static let edge = "Kenar çizgili", night = "Kırmızı gece", compass = "Pusula halkası"
    static let names: Set<String> = [edge, night, compass]
    private typealias P = CGPoint
    private static let gray = Draw.rgb(150, 150, 155), panel = Draw.rgb(30, 30, 32), blue = Draw.rgb(120, 190, 255)

    /// Büyük harf yüksekliği cap olan iPhone yazısı
    static func font(_ w: UIFont.Weight, _ cap: CGFloat) -> UIFont {
        let f = UIFont.systemFont(ofSize: 100, weight: w)
        return UIFont.systemFont(ofSize: cap * 100 / f.capHeight, weight: w)
    }
    private static func left(_ b: Bitmap, _ t: String, _ f: UIFont, _ x: CGFloat, _ y: CGFloat, _ c: UIColor) { Renderer.drawText(b, t, f, x, y, c) }
    /// a: tepeden saat yönünde derece
    private static func at(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ a: CGFloat) -> P { P(x: x + r * sin(a * .pi / 180), y: y - r * cos(a * .pi / 180)) }
    private static func line(_ c: CGContext, _ a: P, _ b: P, _ w: CGFloat, _ col: UIColor, round: Bool = true) {
        c.setStrokeColor(col.cgColor); c.setLineWidth(w); c.setLineCap(round ? .round : .butt); c.move(to: a); c.addLine(to: b); c.strokePath()
    }
    private static func blend(_ s: [[CGFloat]], _ t: CGFloat) -> UIColor {
        let u = t * CGFloat(s.count - 1), k = min(Int(u), s.count - 2), f = u - CGFloat(k)
        return Draw.rgb(s[k][0] + (s[k + 1][0] - s[k][0]) * f, s[k][1] + (s[k + 1][1] - s[k][1]) * f, s[k][2] + (s[k + 1][2] - s[k][2]) * f)
    }
    /// Renk geçişli yay
    private static func arc(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ a: CGFloat, _ b: CGFloat, _ w: CGFloat, _ s: [[CGFloat]]) {
        for i in 0..<60 {
            let t = CGFloat(i) / 60
            line(c, at(x, y, r, a + (b - a) * t), at(x, y, r, a + (b - a) * (t + 1 / 60)), w, blend(s, t))
        }
    }
    /// Yay üstünde yazı; r yazı çizgisinin yarıçapı, inv: altta düz okunan yazı
    private static func curved(_ b: Bitmap, _ t: String, _ f: UIFont, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ mid: CGFloat, _ col: UIColor, inv: Bool = false) {
        let ch = t.map { String($0) }, ws = ch.map { Renderer.advance(f, $0) + 0.6 }, d: CGFloat = inv ? -1 : 1
        var a = mid - d * ws.reduce(0, +) / r * 180 / .pi / 2
        for (i, q) in ch.enumerated() {
            let step = d * ws[i] / r * 180 / .pi, m = a + step / 2, p = at(x, y, r, m)
            a += step
            b.ctx.saveGState(); b.ctx.translateBy(x: p.x, y: p.y); b.ctx.rotate(by: (m + (inv ? 180 : 0)) * .pi / 180)
            Renderer.drawText(b, q, f, -Renderer.advance(f, q) / 2, 0, col)
            b.ctx.restoreGState()
        }
    }
    private static func sun(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ col: UIColor) {
        c.saveGState(); c.clip(to: CGRect(x: x - 10 * k, y: y - 10 * k, width: 20 * k, height: 10 * k)); Draw.dot(c, x, y, 9 * k, 9 * k, col); c.restoreGState()
        line(c, P(x: x - 15 * k, y: y + 2 * k), P(x: x + 15 * k, y: y + 2 * k), 2.4 * k, col)
        for a in [-60, -20, 20, 60] as [CGFloat] { line(c, at(x, y, 13 * k, a), at(x, y, 17.5 * k, a), 2.2 * k, col) }
    }
    /// Üç halka: dıştan içe adım, nabız, pil
    private static func rings(_ L: inout Renderer.Layout, _ x: Int, _ y: Int, _ d: [Int], _ w: CGFloat, _ cols: [UIColor], _ dark: [UIColor]) {
        for (i, t) in [Templates.gaugeSteps, Templates.gaugeHeart, Templates.gaugeBattery].enumerated() {
            L.items.append(Renderer.Item(5, Gallery.fullRing(d[i], w, cols[i], dark[i]), x - d[i] / 2, y - d[i] / 2, type: t, sample: [8, 6, 8][i]))
        }
    }
    private static let ringCols = [Draw.rgb(250, 40, 90), Draw.rgb(160, 240, 60), Draw.rgb(60, 220, 230)]
    private static let ringDark = [Draw.rgb(50, 8, 18), Draw.rgb(32, 48, 12), Draw.rgb(12, 44, 46)]
    private static func time(_ L: inout Renderer.Layout, _ d: Draw.Digits, _ f: UIFont, _ x: Int, _ y: Int) {
        let t = Templates.now(), colon = Int(ceil(Renderer.advance(f, ":")))
        L.items.append(d.item(x, y, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(d.item(x + 2 * d.w + colon, y, DataType.minute, Align.left, t.m, pad2: true))
        Draw.text(L.bg, ":", f, CGFloat(x + 2 * d.w) + CGFloat(colon) / 2, CGFloat(y) - f.capHeight * 0.09, .white)
    }
    private static func temp(_ L: inout Renderer.Layout, _ d: Draw.Digits, _ f: UIFont, _ cx: Int, _ y: Int) {
        let now = UserDefaults.standard.object(forKey: "cTemp") as? Int ?? 21, right = cx + (Glass.cells(now) * d.w - Int(Renderer.advance(f, "°") * 0.35)) / 2
        let it = d.item(right, y, Weather.typeTemp, Align.right, now)
        it.tag = "sabit_hava"
        L.items.append(it)
        left(L.bg, "°", f, CGFloat(right), CGFloat(y), .white)
    }
    private static func black() -> Bitmap {
        let b = Bitmap(Renderer.W, Renderer.H)
        b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
        return b
    }
    private static var hasStamp: Bool { UserDefaults.standard.object(forKey: "xAt") != nil }
    private static func first(_ k: String) -> String { (UserDefaults.standard.stringArray(forKey: k) ?? []).first ?? "--:--" }

    // MARK: Kenar çizgili

    /// Yuvarlak köşeli kenarın t (0…1, üst ortadan saat yönünde) noktası ve dışa bakan yönü
    private static func rim(_ t: CGFloat, _ inset: CGFloat) -> (P, CGFloat, CGFloat) {
        let W: CGFloat = 410, H: CGFloat = 502, r = 92 - inset, w = W - 2 * inset, h = H - 2 * inset, q = CGFloat.pi * r / 2
        let seg = [w / 2 - r, q, h - 2 * r, q, w - 2 * r, q, h - 2 * r, q, w / 2 - r]
        var d = t * seg.reduce(0, +)
        for (i, l) in seg.enumerated() {
            if d > l, i < 8 { d -= l; continue }
            func corner(_ x: CGFloat, _ y: CGFloat, _ from: CGFloat) -> (P, CGFloat, CGFloat) {
                let a = from + d / r * 180 / .pi
                return (at(x, y, r, a), sin(a * .pi / 180), -cos(a * .pi / 180))
            }
            switch i {
            case 0: return (P(x: W / 2 + d, y: inset), 0, -1)
            case 1: return corner(W - inset - r, inset + r, 0)
            case 2: return (P(x: W - inset, y: inset + r + d), 1, 0)
            case 3: return corner(W - inset - r, H - inset - r, 90)
            case 4: return (P(x: W - inset - r - d, y: H - inset), 0, 1)
            case 5: return corner(inset + r, H - inset - r, 180)
            case 6: return (P(x: inset, y: H - inset - r - d), -1, 0)
            case 7: return corner(inset + r, inset + r, 270)
            default: return (P(x: inset + r + d, y: inset), 0, -1)
            }
        }
        return (P(x: W / 2, y: inset), 0, -1)
    }
    static func edgeFace(_ s: Design) -> Renderer.Layout {
        let ud = UserDefaults.standard, bg = black(), c = bg.ctx, t = Templates.now(), white = UIColor.white
        var L = Renderer.Layout(bg: bg)
        for i in 0..<120 {
            let (p, nx, ny) = rim(CGFloat(i) / 120, 11), big = i % 10 == 0, l: CGFloat = big ? 17 : 13
            line(c, p, P(x: p.x - nx * l, y: p.y - ny * l), big ? 2.6 : 2, big ? white : gray)
        }
        for (x, y) in [(97, 104), (205, 104), (205, 398)] as [(CGFloat, CGFloat)] { Draw.dot(c, x, y, 40, 40, panel) }
        Gallery.symAny(bg, [CreamFace.symbols[WxStamp.nowSlot], "cloud.fill"], 38, blue, cx: 97, cy: 104)
        // tarih
        let wd = Draw.words(Renderer.days, font(.bold, 14), Draw.rgb(250, 60, 70), align: 0)
        L.items.append(Renderer.Item(5, wd.imgs, 205 - wd.w / 2, 98 - wd.up, type: DataType.weekday, sample: t.dow))
        let mf = font(.semibold, 21), md = Draw.Digits(mf, white)
        L.items.append(md.item(205, 127, DataType.day, Align.center, t.day))
        // derece, günün en düşüğü ve en yükseği
        arc(c, 313, 104, 36, -125, 125, 7, [[90, 210, 120], [230, 220, 80], [255, 170, 60]])
        // üç haneli eksi derece yayın içine sığsın diye küçülür
        let tc = Glass.cells(UserDefaults.standard.object(forKey: "cTemp") as? Int ?? 21) == 3
        let gf = tc ? font(.semibold, 14.5) : mf
        temp(&L, tc ? Draw.Digits(gf, white) : md, gf, tc ? 311 : 313, tc ? 110 : 113)
        Draw.text(bg, "\(ud.integer(forKey: "dLo"))", font(.semibold, 10), 298, 141, Draw.rgb(90, 210, 120))
        Draw.text(bg, "\(ud.integer(forKey: "dHi"))", font(.semibold, 10), 328, 141, Draw.rgb(255, 170, 60))
        // saat ve havanın güncellendiği saat
        let tf = font(.medium, 51)
        time(&L, Draw.Digits(tf, white), tf, 50, 218)
        if hasStamp {
            let f = font(.medium, 13.5)
            Gallery.symAny(bg, ["arrow.clockwise"], 18, gray, cx: 330, cy: 186)
            Draw.stamp(&L, f, gray, 330 - Draw.stampWidth(f, gray) / 2, 210)
        }
        // güneşin yolu: gündüz 2 saatte bir ilerler
        func curve(_ u: CGFloat) -> P { P(x: 212 + 142 * u, y: 328 - 66 * pow(u, 1.9)) }
        let path = UIBezierPath(); path.move(to: curve(0)); for i in 1...80 { path.addLine(to: curve(CGFloat(i) / 80)) }
        c.saveGState(); c.setShadow(offset: .zero, blur: 26, color: Draw.rgb(96, 60, 250).cgColor)
        c.setStrokeColor(Draw.rgb(70, 40, 190).cgColor); c.setLineWidth(5); c.setLineCap(.round)
        for _ in 0..<2 { c.addPath(path.cgPath); c.strokePath() }
        c.restoreGState()
        for i in 0..<80 {
            let u = CGFloat(i) / 79
            line(c, curve(CGFloat(i) / 80), curve(CGFloat(i + 1) / 80), 3 + 3 * u, blend([[90, 60, 220], [255, 205, 150]], pow(u, 1.5)))
        }
        func mins(_ k: String) -> CGFloat? { let p = first(k).split(separator: ":").compactMap { Int($0) }; return p.count == 2 ? CGFloat(p[0] * 60 + p[1]) : nil }
        if let a = mins("xRise"), let b = mins("xSet"), b > a {
            let u = min(1, max(0, (CGFloat(FaceSame.sunNow) - a) / (b - a))), p = curve(0.03 + 0.94 * u)
            Draw.dot(c, p.x, p.y, 8.5, 8.5, .black); Draw.dot(c, p.x, p.y, 6.5, 6.5, Draw.rgb(255, 226, 150))
        }
        left(bg, "Gün batımı", font(.semibold, 15.5), 48, 265, Draw.rgb(255, 214, 130))
        left(bg, first("xSet"), font(.semibold, 13.5), 48, 288, Draw.rgb(225, 190, 120))
        Draw.city(&L, { font(.medium, $0) }, 12.5, 48, 311, gray, maxW: 160, left: true)
        let rain = "Yağış %\(ud.integer(forKey: "xPop"))  Nem %\(ud.integer(forKey: "xHum"))"
        var rc: CGFloat = 11.5
        while rc > 8, Renderer.advance(font(.semibold, rc), rain) > 146 { rc -= 0.5 }
        left(bg, rain, font(.semibold, rc), 48, 340, blue)
        // alt sıra
        rings(&L, 97, 398, [80, 61, 42], 8, ringCols, ringDark)
        sun(c, 205, 392, 1, Draw.rgb(255, 190, 70))
        Draw.text(bg, first("xRise"), font(.semibold, 13), 205, 419, white)
        arc(c, 313, 398, 36, -125, 125, 7, [[130, 90, 240], [230, 60, 120], [255, 70, 60]])
        Draw.fill(c, Draw.curve(293, 402, 0.5, Draw.heart), white)
        L.items.append(Draw.Digits(font(.semibold, 17), white).item(324, 406, DataType.heart, Align.center, 72))
        Draw.text(bg, "nabız", font(.medium, 9.5), 313, 434, Draw.rgb(200, 120, 140))
        return L
    }

    // MARK: Kırmızı gece

    /// Bugünden sonraki ilk evre. q: 0 yeniay, 1 ilk dördün, 2 dolunay, 3 son dördün (Meeus'un kısaltılmış hesabı, birkaç dakika doğru)
    static func nextMoon(_ q: Int, after: Date) -> Date {
        let days = after.timeIntervalSince1970 / 86400 + 2440587.5
        var n = floor((days - 2451550.1) / 29.530588861) - 1
        while true {
            let k = n + Double(q) / 4, r = Double.pi / 180
            let M = (2.5534 + 29.10535670 * k) * r, A = (201.5643 + 385.81693528 * k) * r, F = (160.7108 + 390.67050284 * k) * r
            var j = 2451550.09766 + 29.530588861 * k
            if q % 2 == 0 {
                j += (q == 0 ? -0.40720 : -0.40614) * sin(A) + (q == 0 ? 0.17241 : 0.17302) * sin(M)
                j += 0.01610 * sin(2 * A) + 0.01041 * sin(2 * F) + 0.00737 * sin(A - M) - 0.00515 * sin(A + M)
            } else {
                j += -0.62801 * sin(A) + 0.17172 * sin(M) - 0.01183 * sin(A + M) + 0.00862 * sin(2 * A)
                j += 0.00804 * sin(2 * F) + 0.00454 * sin(A - M)
                j += (q == 1 ? 1 : -1) * (0.00306 - 0.00038 * cos(M) + 0.00026 * cos(A))
            }
            let d = Date(timeIntervalSince1970: (j - 2440587.5) * 86400 - 70)
            if d >= after { return d }
            n += 1
        }
    }
    static func nightFace(_ s: Design) -> Renderer.Layout {
        let ud = UserDefaults.standard, bg = black(), c = bg.ctx, r1 = Draw.rgb(235, 45, 60), r3 = Draw.rgb(70, 14, 20), rt = Draw.rgb(200, 70, 82), pale = Draw.rgb(235, 190, 195)
        var L = Renderer.Layout(bg: bg)
        rings(&L, 82, 96, [90, 66, 42], 8.5, [r1, r1, r1], [r3, r3, r3])
        let tf = font(.medium, 57), td = Draw.Digits(tf, .white)
        time(&L, td, tf, 374 - 4 * td.w - Int(ceil(Renderer.advance(tf, ":"))), 126)
        // ayın sıradaki dört evresi
        let cal = Calendar.current, today = cal.startOfDay(for: Date()), mon = ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]
        for (i, m) in [("Dolunay", 2), ("Son d.", 3), ("Yeniay", 0), ("İlk d.", 1)].enumerated() {
            let x = CGFloat(62 + i * 96), d = nextMoon(m.1, after: today)
            Draw.text(bg, m.0, font(.medium, 14.5), x, 198, pale)
            Draw.dot(c, x, 228, 16, 16, m.1 == 2 ? r1 : r3)
            if m.1 % 2 == 1 {
                c.saveGState(); c.clip(to: CGRect(x: m.1 == 1 ? x : x - 16, y: 212, width: 16, height: 32)); Draw.dot(c, x, 228, 16, 16, r1); c.restoreGState()
            }
            Draw.text(bg, "\(cal.component(.day, from: d)) \(mon[cal.component(.month, from: d) - 1])", font(.medium, 12), x, 268, rt)
            if i > 0 { line(c, P(x: x - 48, y: 184), P(x: x - 48, y: 270), 1.2, Draw.rgb(60, 14, 20)) }
        }
        // UV: bugün ve sonraki 6 gün
        let all = ud.array(forKey: "dUV") as? [Int] ?? [], from = ud.object(forKey: "dUVat") as? Date ?? today
        let skip = max(0, cal.dateComponents([.day], from: cal.startOfDay(for: from), to: today).day ?? 0)
        let uv = Array(all.dropFirst(skip).prefix(7)), now = uv.first ?? ud.integer(forKey: "xUV"), uf = font(.semibold, 16.5)
        left(bg, "UV \(now)", uf, 40, 326, r1)
        left(bg, now < 3 ? "DÜŞÜK" : now < 6 ? "ORTA" : now < 8 ? "YÜKSEK" : now < 11 ? "ÇOK YÜKSEK" : "AŞIRI", uf, 40 + Renderer.advance(uf, "UV \(now) "), 326, .white)
        if hasStamp {
            let f = font(.medium, 13), x = 366 - Draw.stampWidth(f, rt)
            Gallery.symAny(bg, ["arrow.clockwise"], 16, rt, cx: CGFloat(x - 13), cy: 319)
            Draw.stamp(&L, f, rt, x, 319)
        }
        let sf = font(.medium, 11.5)
        left(bg, "11", sf, 50 - Renderer.advance(sf, "11"), 358, rt); left(bg, "0", sf, 50 - Renderer.advance(sf, "0"), 420, rt)
        let dow = Templates.now().dow, names = ["Pt", "Sa", "Ça", "Pe", "Cu", "Ct", "Pz"]
        for i in 0..<7 {
            let x = CGFloat(78 + i * 46)
            for y in 348..<420 {
                let k = CGFloat(y - 348) / 72
                c.setFillColor(Draw.rgb(30 + 50 * k, 6 + 8 * k, 9 + 12 * k).cgColor); c.fill(CGRect(x: x - 6, y: CGFloat(y), width: 12, height: 1))
            }
            if i < uv.count {
                let h = max(12, 72 * CGFloat(min(11, uv[i])) / 11)
                Draw.fill(c, UIBezierPath(roundedRect: CGRect(x: x - 6, y: 420 - h, width: 12, height: h), cornerRadius: 6), i == 0 ? .white : r1)
            }
            Draw.text(bg, names[(dow + i) % 7], font(.semibold, 13), x, 443, i == 0 ? .white : Draw.rgb(225, 120, 130))
        }
        return L
    }

    // MARK: Pusula halkası

    static func compassFace(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx, X: CGFloat = 205, Y: CGFloat = 251, white = UIColor.white, or = Draw.rgb(240, 78, 24), dark = Draw.rgb(24, 24, 26)
        var L = Renderer.Layout(bg: bg)
        Draw.dot(c, X, Y, 172, 172, Draw.rgb(244, 242, 236)); Draw.dot(c, X, Y, 130, 130, or); Draw.dot(c, X, Y, 104, 104, .black)
        for i in 0..<72 { line(c, at(X, Y, 171, CGFloat(i * 5)), at(X, Y, i % 2 == 0 ? 159 : 164, CGFloat(i * 5)), 1.8, Draw.rgb(214, 140, 110), round: false) }
        for i in 0..<12 {
            let n = [0: "K", 3: "D", 6: "G", 9: "B"][i]
            curved(bg, n ?? "\(i * 30)", font(.semibold, n == nil ? 13 : 15), X, Y, 137.5, CGFloat(i * 30), i == 0 ? Draw.rgb(200, 40, 20) : dark)
            line(c, at(X, Y, 100, CGFloat(i * 30)), at(X, Y, i % 3 == 0 ? 86 : 91, CGFloat(i * 30)), 2.4, white)
        }
        let bf = font(.bold, 12), ink = Draw.rgb(40, 12, 4)
        curved(bg, "GÜN DOĞUMU " + first("xRise"), bf, X, Y, 111, 0, ink); curved(bg, "GÜN BATIMI " + first("xSet"), bf, X, Y, 123.5, 180, ink, inv: true)
        // iç: semt, hava, gün batımı, cevapsız arama
        Draw.city(&L, { font(.semibold, $0) }, 14, 205, 199, white, maxW: 118)
        Draw.dot(c, 147, 251, 25, 25, panel)
        Gallery.symAny(bg, [CreamFace.symbols[WxStamp.nowSlot], "cloud.fill"], 27, blue, cx: 147, cy: 251)
        sun(c, 263, 243, 0.95, Draw.rgb(255, 200, 70)); Draw.text(bg, first("xSet"), font(.semibold, 11.5), 263, 267, white)
        Draw.dot(c, 205, 308, 27, 27, panel)
        let mf = font(.semibold, 21)
        if LiveText.missedOK(s) {
            func n(_ t: String) -> Bitmap { let b = Bitmap(44, 32); Draw.text(b, t, mf, 22, 26, white); return b }
            let it = Renderer.Item(6, [n("0")] + [Bitmap](repeating: Bitmap(44, 32), count: 5) + ["1", "2", "3", "4+"].map(n), 205 - 22 - 44, 318 - 26, type: LiveText.typeMissed, align: Align.left, dw: 44, dh: 32, sample: LiveText.value(MissedCalls.count))
            it.tag = "cevapsiz"
            L.items.append(it)
        } else { Draw.text(bg, String(MissedCalls.count), mf, 205, 318, white) }
        // köşeler: derece, nabız, pil, halkalar
        let cf = font(.semibold, 20.5), cd = Draw.Digits(cf, white)
        temp(&L, cd, cf, 54, 64)
        curved(bg, Weather.liveNames[WxStamp.nowSlot].uppercased(with: Locale(identifier: "tr_TR")), font(.bold, 13.5), X, Y, 180, -41, Draw.rgb(150, 110, 250))
        Draw.fill(c, Draw.curve(326, 60, 0.62, Draw.heart), white)
        L.items.append(cd.item(340, 64, DataType.heart, Align.left, 72))
        arc(c, X, Y, 186, 24, 60, 8, [[130, 90, 240], [200, 60, 140], [255, 60, 60]])
        arc(c, X, Y, 186, 206, 242, 8, [[255, 160, 60], [230, 220, 80], [90, 210, 120]])
        L.items.append(cd.item(50, 456, DataType.battery, Align.center, 80)); Draw.text(bg, "pil", font(.medium, 10), 50, 476, gray)
        rings(&L, 362, 446, [56, 41, 26], 6, ringCols, ringDark)
        if hasStamp {
            let f = font(.medium, 13.5), w = Draw.stampWidth(f, gray), x = 205 - (w + 22) / 2
            Gallery.symAny(bg, ["arrow.clockwise"], 16, gray, cx: CGFloat(x + 8), cy: 456)
            Draw.stamp(&L, f, gray, x + 22, 456)
        }
        // ibreler: içi siyah, beyaz çerçeveli; saniye turuncu
        let t = Templates.now(), sec = Calendar(identifier: .gregorian).component(.second, from: Date())
        func bar(_ b: Bitmap, _ w: CGFloat, _ y1: CGFloat, _ y2: CGFloat, _ col: UIColor) {
            Draw.fill(b.ctx, UIBezierPath(roundedRect: CGRect(x: CGFloat(b.w) / 2 - w / 2, y: y1, width: w, height: y2 - y1), cornerRadius: w / 2), col)
        }
        func add(_ b: Bitmap, _ py: Int, _ type: Int, _ angle: Int) {
            let it = Renderer.Item(8, [b], 205, 251, type: type, sample: angle)
            it.px = b.w / 2; it.py = py
            L.items.append(it)
        }
        func hand(_ len: Int, _ type: Int, _ angle: Int) {
            let b = Bitmap(16, len + 10), o = CGFloat(len + 7)
            bar(b, 4, o - 20, o + 2, white); bar(b, 12, 1, o - 12, white); bar(b, 7, 3.5, o - 14.5, .black)
            add(b, len + 7, type, angle)
        }
        hand(62, DataType.handHour, (t.h % 12) * 30 + t.m / 2); hand(92, DataType.handMinute, t.m * 6)
        let sb = Bitmap(14, 118)
        bar(sb, 2.4, 1, 116, or); Draw.dot(sb.ctx, 7, 100, 5.5, 5.5, or); Draw.dot(sb.ctx, 7, 100, 2.4, 2.4, .black)
        add(sb, 100, DataType.handSecond, sec * 6)
        return L
    }
}
