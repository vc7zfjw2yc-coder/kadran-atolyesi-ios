import UIKit

/// Resimli kadranlar: Pamuk (Ali'nin kendi çizgi filmi "Pamuk ve Arkadaşları"), çay bardağı, büyüyen ağaç, akvaryum, gezegen saati,
/// tek ibreli saat, plak çalar, kedi saati. Çizimler Resources/Cizim içinde hazır durur; saat, tarih, hava ve pil canlıdır.
/// Saat çok büyük canlı resimleri açamadığı için büyük resimler parçalara bölünür. Design: Ali Kıyak
enum PicFace {
    static let pamuk = "Pamuk hava", friends = "Pamuk ve Arkadaşları", tea = "Çay bardağı", tree = "Büyüyen ağaç", tank = "Akvaryum"
    static let planet = "Gezegen saati", single = "Tek ibreli saat", record = "Plak çalar", cat = "Kedi saati"
    static let list = [pamuk, friends, tea, tree, tank, planet, single, record, cat]
    static let names = Set(list)

    // MARK: çizimler
    private static var made: [String: Bitmap] = [:]
    private static let lock = NSLock()
    static func pic(_ n: String) -> Bitmap {
        lock.lock(); defer { lock.unlock() }
        if let b = made[n] { return b }
        guard let u = Bundle.main.url(forResource: n, withExtension: "png"), let im = UIImage(contentsOfFile: u.path)?.cgImage else { return Bitmap(8, 8) }
        let b = Bitmap(im.width, im.height)
        b.ctx.interpolationQuality = .none
        b.draw(im, CGRect(x: 0, y: 0, width: im.width, height: im.height))
        made[n] = b
        return b
    }
    /// Resmin cols x rows parçasından (i, j) olanı
    private static func part(_ n: String, _ i: Int, _ j: Int, _ cols: Int, _ rows: Int) -> Bitmap {
        let b = pic(n), w = b.w / cols, h = b.h / rows
        return Gallery.crop(b, CGRect(x: i * w, y: j * h, width: w, height: h))
    }

    // MARK: yazılar
    private static func round(_ w: UIFont.Weight, _ cap: CGFloat) -> UIFont {
        func f(_ z: CGFloat) -> UIFont {
            let u = UIFont.systemFont(ofSize: z, weight: w)
            return u.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: z) } ?? u
        }
        return f(cap * 100 / f(100).capHeight)
    }
    private static func font(_ w: UIFont.Weight, _ cap: CGFloat) -> UIFont { UltraFace.font(w, cap) }
    private static let gray = Draw.rgb(154, 160, 173)
    private static var temp: Int { UserDefaults.standard.object(forKey: "cTemp") as? Int ?? 21 }
    private static var hasStamp: Bool { UserDefaults.standard.object(forKey: "xAt") != nil }

    /// Ortalı "10:08"
    private static func time(_ L: inout Renderer.Layout, _ cap: CGFloat, _ base: Int, _ col: UIColor = .white, _ make: ((CGFloat) -> UIFont)? = nil) {
        let f = make?(cap) ?? round(.bold, cap), d = Draw.Digits(f, col), t = Templates.now(), gap = Int(cap * 0.36), x = 205 - (4 * d.w + gap) / 2
        L.items.append(d.item(x, base, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(d.item(x + 2 * d.w + gap, base, DataType.minute, Align.left, t.m, pad2: true))
        let r = cap * 0.1, cx = CGFloat(x + 2 * d.w) + CGFloat(gap) / 2
        for k in [0.2, 0.66] as [CGFloat] { Draw.dot(L.bg.ctx, cx, CGFloat(base) - cap * k, r, r, col) }
    }
    /// Derece: sayının sağ ucu `right`, ° işareti ondan sonra
    private static func degrees(_ L: inout Renderer.Layout, _ f: UIFont, _ right: Int, _ base: Int, _ col: UIColor) {
        let it = Draw.Digits(f, col).item(right, base, Weather.typeTemp, Align.right, temp)
        it.tag = "sabit_hava"
        L.items.append(it)
        Renderer.drawText(L.bg, "°", f, CGFloat(right), CGFloat(base), col)
    }
    private static func degreesWidth(_ f: UIFont) -> Int { Glass.cells(temp) * Draw.Digits(f, .white).w + Int(ceil(Renderer.advance(f, "°"))) }
    /// "CMT 26 ARA" bugünkü genişliği
    private static func dateWidth(_ f: UIFont, month: Bool = true) -> Int {
        let t = Templates.now(), sp = Int(f.capHeight * 0.4)
        return Int(Renderer.advance(f, Renderer.days[t.dow])) + sp + 2 * Draw.Digits(f, .white).w + (month ? sp + Int(Renderer.advance(f, Renderer.months[t.month])) : 0)
    }
    private static func date(_ L: inout Renderer.Layout, _ f: UIFont, _ x: Int, _ base: Int, _ col: UIColor, month: Bool = true) {
        let t = Templates.now(), sp = Int(f.capHeight * 0.4), wd = Draw.words(Renderer.days, f, col, align: 1), dd = Draw.Digits(f, col)
        let x1 = x + Int(Renderer.advance(f, Renderer.days[t.dow])) + sp, x2 = x1 + 2 * dd.w + sp
        L.items.append(Renderer.Item(5, wd.imgs, max(0, x1 - sp + 2 - wd.w), base - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(dd.item(x1, base, DataType.day, Align.left, t.day))
        guard month else { return }
        let mo = Draw.words(Renderer.months, f, col, align: -1)
        L.items.append(Renderer.Item(5, mo.imgs, x2 - 2, base - mo.up, type: DataType.month, sample: t.month))
    }
    private static func stampWidth(_ f: UIFont) -> Int { hasStamp ? 20 + Draw.stampWidth(f, .white) : 0 }
    /// ↻ 10:00, x solda
    private static func stamp(_ L: inout Renderer.Layout, _ f: UIFont, _ x: Int, _ base: Int, _ col: UIColor) {
        guard hasStamp else { return }
        let cy = base - Int(f.capHeight / 2)
        Gallery.symAny(L.bg, ["arrow.clockwise"], 16, col, cx: CGFloat(x + 8), cy: CGFloat(cy))
        Draw.stamp(&L, f, col, x + 20, cy)
    }
    /// Semt; al: -1 x solda, 0 x ortada, 1 x sağda
    private static func city(_ L: inout Renderer.Layout, _ w: UIFont.Weight, _ cap: CGFloat, _ x: Int, _ base: Int, _ col: UIColor, maxW: CGFloat, _ al: Int) {
        let names = LiveText.on ? LiveText.cities : [], now = UserDefaults.standard.string(forKey: "xCity") ?? "", all = names.isEmpty ? [now] : names
        let f = cityFont(w, cap, all, maxW)
        guard !names.isEmpty else {
            let a = Renderer.advance(f, now)
            Renderer.drawText(L.bg, now, f, CGFloat(x) - (al < 0 ? 0 : al == 0 ? a / 2 : a), CGFloat(base), col)
            return
        }
        let ws = Draw.words(names, f, col, align: al)
        let it = Renderer.Item(6, (0..<10).map { ws.imgs[$0 < names.count ? $0 : 0] }, al < 0 ? x - 2 : al == 0 ? x - ws.w / 2 : x - ws.w + 2, base - ws.up, type: LiveText.typeCity, align: Align.left, dw: ws.w, dh: ws.h, sample: LiveText.index(names))
        it.tag = "sabit_konum"
        L.items.append(it)
    }
    private static func cityFont(_ w: UIFont.Weight, _ cap: CGFloat, _ all: [String], _ maxW: CGFloat) -> UIFont {
        var c = cap
        while c > 7, (all.map { Renderer.advance(font(w, c), $0) }.max() ?? 0) > maxW { c -= 0.4 }
        return font(w, c)
    }
    /// Ortalı "Mamak 6° · CMT 26 ARA"
    private static func info(_ L: inout Renderer.Layout, _ w: UIFont.Weight, _ cap: CGFloat, _ base: Int, _ col: UIColor) {
        let f = font(w, cap), names = LiveText.on ? LiveText.cities : [], now = UserDefaults.standard.string(forKey: "xCity") ?? ""
        let cf = cityFont(w, cap, names.isEmpty ? [now] : names, 130), shown = names.isEmpty ? now : names[max(0, min(names.count - 1, LiveText.index(names)))]
        let cw = Int(Renderer.advance(cf, shown)), tw = degreesWidth(f), dw = dateWidth(f), x = 205 - (cw + 8 + tw + 26 + dw) / 2
        city(&L, w, cap, x, base, col, maxW: 130, -1)
        degrees(&L, f, x + cw + 8 + Glass.cells(temp) * Draw.Digits(f, col).w, base, col)
        Draw.dot(L.bg.ctx, CGFloat(x + cw + 8 + tw + 13), CGFloat(base) - cap / 2, 1.8, 1.8, col)
        date(&L, f, x + cw + 8 + tw + 26, base, col)
    }
    private static func black() -> Bitmap {
        let b = Bitmap(Renderer.W, Renderer.H)
        b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
        return b
    }
    private static func hand(_ L: inout Renderer.Layout, _ n: String, _ px: Int, _ py: Int, _ cx: Int, _ cy: Int, _ type: Int) {
        let t = Templates.now(), sec = Calendar(identifier: .gregorian).component(.second, from: Date())
        let it = Renderer.Item(8, [pic(n)], cx, cy, type: type, sample: type == DataType.handHour ? (t.h % 12) * 30 + t.m / 2 : type == DataType.handMinute ? t.m * 6 : sec * 6)
        it.px = px; it.py = py
        L.items.append(it)
    }

    static func build(_ n: String) -> Renderer.Layout {
        switch n {
        case pamuk: return pamukFace()
        case friends: return friendsFace()
        case tea: return teaFace()
        case tree: return treeFace()
        case tank: return tankFace()
        case planet: return planetFace()
        case single: return singleFace()
        case record: return recordFace()
        default: return catFace()
        }
    }

    // MARK: 1 · Pamuk hava
    /// Pamuk'un kılığı ve havanın adı, hava paketindeki "bugünün en yükseği" sayısıyla seçilir (öteki kadranlarda cevapsız sayısının kanalı).
    /// Böylece ↻ saati de kılık da yükleme ekranı çıkmadan değişir.
    static let wearTag = "sabit_pamuk"
    /// 10 değer: hangi resim, hangi yazı
    private static let wears: [(pic: Int, text: String)] = [(0, "Güneşli"), (1, "Bulutlu"), (2, "Yağmurlu"), (3, "Karlı"), (4, "Fırtına"), (5, "Gece"), (1, "Parçalı"), (1, "Sisli"), (5, "Bulutlu"), (1, "Bulutlu")]
    static func wear(_ code: Int, _ day: Bool) -> Int {
        switch code {
        case 95...: return 4
        case 71...77, 85, 86: return 3
        case 51...67, 80...82: return 2
        case 45, 48: return 7
        case 0, 1: return day ? 0 : 5
        case 2: return day ? 6 : 5
        default: return day ? 1 : 8
        }
    }
    static var wearNow: Int {
        let p = WxPreview.now
        return wear(p?.code ?? (UserDefaults.standard.object(forKey: "cCode") as? Int ?? 3), p?.day ?? WeatherFetcher.dayNow)
    }
    private static func pamukFace() -> Renderer.Layout {
        var L = Renderer.Layout(bg: black())
        let pink = Draw.rgb(255, 180, 198), pale = Draw.rgb(255, 217, 227), green = Draw.rgb(95, 211, 122), k = wearNow
        for j in 0...1 {
            let it = Renderer.Item(6, wears.map { part("pm_\($0.pic)", 0, j, 1, 2) }, 4, 140 + j * 170, type: LiveText.typeMissed, align: Align.left, dw: 280, dh: 170, sample: k)
            it.tag = wearTag
            L.items.append(it)
        }
        time(&L, 90, 128)
        let tf = round(.semibold, 43)
        degrees(&L, tf, 386 - Int(Renderer.advance(tf, "°")), 268, pale)
        let w = Draw.words(wears.map { $0.text }, font(.semibold, 14.5), pink, align: 1)
        let wi = Renderer.Item(6, w.imgs, 386 - w.w, 302 - w.up, type: LiveText.typeMissed, align: Align.left, dw: w.w, dh: w.h, sample: k)
        wi.tag = wearTag
        L.items.append(wi)
        let f = font(.medium, 13), uf = font(.medium, 11.5)
        date(&L, f, 384 - dateWidth(f), 366, gray)
        city(&L, .medium, 13, 384, 392, gray, maxW: 104, 1)
        stamp(&L, uf, 384 - stampWidth(uf), 418, gray)
        battery(L.bg.ctx, 318, 438, green)
        L.items.append(Draw.Digits(font(.semibold, 12.5), green).item(384, 451, DataType.battery, Align.right, 71))
        return L
    }
    private static func battery(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ col: UIColor) {
        c.setStrokeColor(col.cgColor); c.setLineWidth(2)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: x, y: y, width: 25, height: 13), cornerRadius: 4).cgPath); c.strokePath()
        c.setFillColor(col.cgColor); c.fill(CGRect(x: x + 3, y: y + 3, width: 15, height: 7)); c.fill(CGRect(x: x + 27, y: y + 4, width: 2, height: 5))
    }

    // MARK: 2 · Pamuk ve Arkadaşları: günün adı hangi karakterin çıkacağını seçer
    private static func friendsFace() -> Renderer.Layout {
        var L = Renderer.Layout(bg: black())
        let t = Templates.now(), day = [0, 1, 2, 3, 4, 5, 5]
        for j in 0...1 { for i in 0...1 {
            let six = (0...5).map { part("wk_\($0)", i, j, 2, 2) }
            let it = Renderer.Item(5, day.map { six[$0] }, i * 205, 184 + j * 159, type: DataType.weekday, sample: t.dow)
            it.tag = "sabit_arkadas"
            L.items.append(it)
        } }
        time(&L, 76, 120)
        let f = font(.semibold, 13.8)
        date(&L, f, 30, 172, .white)
        let dw = Int(Renderer.advance(f, "°")), right = 380 - dw, cells = Glass.cells(temp) * Draw.Digits(f, .white).w
        degrees(&L, f, right, 172, .white)
        city(&L, .semibold, 13.8, right - cells - 8, 172, .white, maxW: 130, 1)
        return L
    }

    // MARK: 3 · Çay bardağı: çay saatin pilidir
    private static func teaFace() -> Renderer.Layout {
        var L = Renderer.Layout(bg: pic("cy_bg").copy())
        let or = Draw.rgb(255, 154, 92), f = font(.medium, 11.5), pf = round(.bold, 24)
        L.items.append(Renderer.Item(5, (0...10).map { pic("cy_\($0)") }, 130, 128, type: Templates.gaugeBattery, sample: 7))
        time(&L, 76, 118)
        let pw = Int(ceil(Renderer.advance(pf, "%"))), pd = Draw.Digits(pf, or), px = 68 - (pw + 2 * pd.w) / 2
        Renderer.drawText(L.bg, "%", pf, CGFloat(px), 300, or)
        L.items.append(pd.item(px + pw, 300, DataType.battery, Align.left, 71))
        Draw.text(L.bg, "pil", f, 68, 324, gray)
        let tf = round(.semibold, 27), w = degreesWidth(tf)
        degrees(&L, tf, 344 - w / 2 + Glass.cells(temp) * Draw.Digits(tf, .white).w, 300, .white)
        city(&L, .medium, 11.5, 338, 324, gray, maxW: 108, 0)
        let dw = dateWidth(f), sw = stampWidth(f), x = 205 - (dw + (sw > 0 ? 28 + sw : 0)) / 2
        date(&L, f, x, 474, gray)
        stamp(&L, f, x + dw + 28, 474, gray)
        return L
    }

    // MARK: 4 · Büyüyen ağaç: günlük adım hedefine yaklaştıkça büyür
    private static func treeFace() -> Renderer.Layout {
        var L = Renderer.Layout(bg: pic("ag_bg").copy())
        for j in 0...1 { L.items.append(Renderer.Item(5, (0...10).map { part("ag_\($0)", 0, j, 1, 2) }, 88, 150 + j * 131, type: Templates.gaugeSteps, sample: 10)) }
        time(&L, 76, 118)
        L.items.append(Draw.Digits(round(.bold, 25), .white).item(205, 464, DataType.steps, Align.center, 8030))
        Draw.text(L.bg, "adım", font(.medium, 10.5), 205, 484, Draw.rgb(207, 232, 210))
        let tf = round(.semibold, 18.5), f = font(.medium, 10.8), df = font(.semibold, 13)
        degrees(&L, tf, 28 + Glass.cells(temp) * Draw.Digits(tf, .white).w, 176, .white)
        city(&L, .medium, 10.8, 28, 198, gray, maxW: 62, -1)
        date(&L, df, 382 - dateWidth(df, month: false), 176, .white, month: false)
        stamp(&L, f, 382 - stampWidth(f), 198, gray)
        return L
    }

    // MARK: 5 · Akvaryum: su saatin pilidir. Zeminde dolu akvaryum durur, üstündeki siyah parçalar suyu alçaltır
    private static func tankFace() -> Renderer.Layout {
        var L = Renderer.Layout(bg: pic("ak_bg").copy())
        for (k, y) in [("u", 48), ("d", 256)] { for x in [0, 205] {
            let it = Renderer.Item(5, (0...10).map { pic("ak_\(k)\($0)") }, x, y, type: Templates.gaugeBattery, sample: 8)
            it.tag = "sabit_su"
            L.items.append(it)
        } }
        // sudaki yazılar ayrı katman: siyah parçaların altında kalmasın
        var T = Renderer.Layout(bg: Bitmap(Renderer.W, Renderer.H))
        time(&T, 83, 186)
        info(&T, .semibold, 13, 226, .white)
        for r in [CGRect(x: 180, y: 90, width: 50, height: 104), CGRect(x: 20, y: 206, width: 370, height: 28)] {
            let it = Renderer.Item(4, [Gallery.crop(T.bg, r)], Int(r.minX), Int(r.minY))
            it.tag = "sabit_yazi"
            L.items.append(it)
        }
        L.items += T.items
        let brown = Draw.rgb(90, 61, 16), pf = round(.bold, 15.5), pw = Int(ceil(Renderer.advance(pf, "%"))), pd = Draw.Digits(pf, brown), px = 205 - (pw + 2 * pd.w) / 2
        Renderer.drawText(L.bg, "%", pf, CGFloat(px), 487, brown)
        L.items.append(pd.item(px + pw, 487, DataType.battery, Align.left, 80))
        return L
    }

    // MARK: 6 · Gezegen saati: Dünya akrep, Ay yelkovan
    private static func planetFace() -> Renderer.Layout {
        var L = Renderer.Layout(bg: pic("pl_bg").copy())
        corners(&L, 31, Draw.rgb(170, 182, 204), month: true)
        hand(&L, "pl_m", 14, 190, 205, 238, DataType.handMinute)
        hand(&L, "pl_e", 22, 125, 205, 238, DataType.handHour)
        return L
    }
    /// Alt satırlar: solda tarih ve semt, ortada saat, sağda derece ve ↻
    private static func corners(_ L: inout Renderer.Layout, _ cap: CGFloat, _ col: UIColor, month: Bool) {
        time(&L, cap, 475)
        let f = font(.medium, 10.9), tf = font(.semibold, 14.5)
        date(&L, f, 28, 450, col, month: month)
        city(&L, .medium, 10.9, 28, 474, col, maxW: 100, -1)
        degrees(&L, tf, 384 - Int(Renderer.advance(tf, "°")), 450, .white)
        stamp(&L, f, 384 - stampWidth(f), 474, col)
    }

    // MARK: 7 · Tek ibreli saat
    private static func singleFace() -> Renderer.Layout {
        var L = Renderer.Layout(bg: pic("ti_bg").copy())
        let cream = Draw.rgb(244, 239, 230), soft = Draw.rgb(164, 159, 151), f = font(.medium, 11.5), tf = font(.semibold, 16), bf = font(.medium, 13)
        time(&L, 21.8, 330, cream) { font(.semibold, $0) }
        let df = font(.medium, 10.2)
        date(&L, df, 205 - dateWidth(df) / 2, 196, soft)
        degrees(&L, tf, 26 + Glass.cells(temp) * Draw.Digits(tf, cream).w, 42, cream)
        let pw = Int(ceil(Renderer.advance(bf, "%")))
        L.items.append(Draw.Digits(bf, soft).item(384 - pw, 42, DataType.battery, Align.right, 71))
        Renderer.drawText(L.bg, "%", bf, CGFloat(384 - pw), 42, soft)
        city(&L, .medium, 11.5, 26, 478, soft, maxW: 150, -1)
        stamp(&L, f, 384 - stampWidth(f), 478, soft)
        hand(&L, "ti_h", 11, 187, 205, 251, DataType.handHour)
        return L
    }

    // MARK: 8 · Plak çalar: etiket saniyeyle döner
    private static func recordFace() -> Renderer.Layout {
        var L = Renderer.Layout(bg: pic("pk_bg").copy())
        time(&L, 62, 92)
        info(&L, .medium, 12.3, 470, gray)
        hand(&L, "pk_l", 61, 61, 205, 276, DataType.handSecond)
        return L
    }

    // MARK: 9 · Kedi saati: kuyruk akrep, pati yelkovan
    private static func catFace() -> Renderer.Layout {
        var L = Renderer.Layout(bg: pic("kd_bg").copy())
        corners(&L, 32, gray, month: false)
        func still(_ n: String, _ x: Int, _ y: Int) { let it = Renderer.Item(4, [pic(n)], x, y); it.tag = "sabit_kedi"; L.items.append(it) }
        hand(&L, "kd_t", 45, 122, 205, 226, DataType.handHour)
        still("kd_b", 140, 206)
        hand(&L, "kd_p", 22, 160, 205, 226, DataType.handMinute)
        still("kd_h", 146, 142)
        return L
    }
}
