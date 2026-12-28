import UIKit

/// Resimli kadranlar: Pamuk (Ali'nin kendi çizgi filmi "Pamuk ve Arkadaşları"), çay bardağı, büyüyen ağaç, akvaryum, gezegen saati,
/// tek ibreli saat, plak çalar, kedi saati. Çizimler Resources/Cizim içinde hazır durur; saat, tarih, hava ve pil canlıdır.
/// Saat çok büyük canlı resimleri açamadığı için büyük resimler parçalara bölünür. Design: Ali Kıyak
enum PicFace {
    static let pamuk = "Pamuk hava", friends = "Pamuk ve Arkadaşları", tea = "Çay bardağı", tree = "Büyüyen ağaç", tank = "Akvaryum"
    static let planet = "Gezegen saati", single = "Tek ibreli saat", record = "Plak çalar", cat = "Kedi saati", car = "Araba kartı"
    static let list = [pamuk, friends, tea, tree, tank, planet, single, record, cat, car]
    /// Sonradan eklenenler: listenin en sonuna gelir, eski numaralar değişmez
    static let card = "Hava kartı dijital"
    static let names = Set(list + [card])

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
        return FaceLook.fit(f(cap * 100 / f(100).capHeight))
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
    /// "Mamak 6° · CMT 26 ARA". Semtin sağ ucu sabittir: semt değişince öteki yazılar yerinden oynamaz, kadran yüklenmez
    private static func info(_ L: inout Renderer.Layout, _ w: UIFont.Weight, _ cap: CGFloat, _ base: Int, _ col: UIColor) {
        let f = font(w, cap), x = 168, tw = degreesWidth(f)
        city(&L, w, cap, x, base, col, maxW: 130, 1)
        degrees(&L, f, x + 8 + Glass.cells(temp) * Draw.Digits(f, col).w, base, col)
        Draw.dot(L.bg.ctx, CGFloat(x + 8 + tw + 13), CGFloat(base) - cap / 2, 1.8, 1.8, col)
        date(&L, f, x + 8 + tw + 26, base, col)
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
        case car: return carFace()
        case card: return cardFace()
        default: return catFace()
        }
    }

    // MARK: 1 · Pamuk hava
    /// Pamuk'un kılığı ve havanın adı, hava paketindeki "bugünün en yükseği" sayısıyla seçilir (öteki kadranlarda cevapsız sayısının kanalı).
    /// Böylece ↻ saati de kılık da yükleme ekranı çıkmadan değişir.
    static let wearTag = "sabit_pamuk"
    /// 10 değer: hangi resim, hangi yazı (Turuncu saniye hava'da hi_0…hi_9 simgeleri aynı sırada)
    private static let wears: [(pic: Int, text: String)] = [(0, "Güneşli"), (1, "Bulutlu"), (2, "Yağmurlu"), (3, "Karlı"), (4, "Fırtına"), (5, "Gece"), (1, "Parçalı"), (1, "Sisli"), (5, "Bulutlu"), (5, "Parçalı")]
    static func wear(_ code: Int, _ day: Bool) -> Int {
        switch code {
        case 95...: return 4
        case 71...77, 85, 86: return 3
        case 51...67, 80...82: return 2
        case 45, 48: return 7
        case 0, 1: return day ? 0 : 5
        case 2: return day ? 6 : 9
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
        for j in 0...1 { L.items.append(Renderer.Item(5, (0...10).map { part("ag_\($0)", 0, j, 1, 2) }, 98, 150 + j * 131, type: Templates.gaugeSteps, sample: 10)) }
        time(&L, 76, 118)
        L.items.append(Draw.Digits(round(.bold, 25), .white).item(205, 464, DataType.steps, Align.center, 8030))
        Draw.text(L.bg, "adım", font(.medium, 10.5), 205, 484, Draw.rgb(207, 232, 210))
        let tf = round(.semibold, 18.5), f = font(.medium, 10.8), df = font(.semibold, 13)
        degrees(&L, tf, 28 + Glass.cells(temp) * Draw.Digits(tf, .white).w, 176, .white)
        city(&L, .medium, 11.2, 205, 432, Draw.rgb(207, 232, 210), maxW: 170, 0)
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

    // MARK: 10 · Araba kartı: Ali'nin arabası, son park yeri ve saati. Her parkta kadran bir kez yüklenir
    private static func carFace() -> Renderer.Layout {
        var L = Renderer.Layout(bg: pic("ar_bg").copy())
        let bg = L.bg, c = bg.ctx, t = Templates.now(), ice = Draw.rgb(228, 243, 255), navy = Draw.rgb(52, 73, 140), slate = Draw.rgb(85, 88, 95)

        // solda dijital saat, gün, tarih
        let big = Draw.Digits(font(.semibold, 37.5), .white), gap = 13
        L.items.append(big.item(30, 100, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(big.item(30 + 2 * big.w + gap, 100, DataType.minute, Align.left, t.m, pad2: true))
        for y in [92, 73] as [CGFloat] { Draw.dot(c, CGFloat(30 + 2 * big.w) + CGFloat(gap) / 2, y, 3.4, 3.4, .white) }
        let df = font(.regular, 31), wd = Draw.words(Renderer.days, df, ice, align: -1), mo = Draw.words(Renderer.months, df, ice, align: -1), dd = Draw.Digits(df, ice)
        L.items.append(Renderer.Item(5, wd.imgs, 29, 150 - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(dd.item(31, 198, DataType.day, Align.left, t.day))
        L.items.append(Renderer.Item(5, mo.imgs, 31 + 2 * dd.w + 9, 198 - mo.up, type: DataType.month, sample: t.month))

        // kart: yer, saat, plaka
        func line(_ s: String, _ w: UIFont.Weight, _ cap: CGFloat, _ base: CGFloat) {
            var z = cap
            while z > 9, Renderer.advance(font(w, z), s) > 146 { z -= 0.4 }
            Renderer.drawText(bg, s, font(w, z), 35, base, .white)
        }
        line("Fiorino", .bold, 20.2, 297)
        if let p = Car.last {
            line(p.place, .medium, 18, 330)
            let f = DateFormatter(); f.dateFormat = "HH:mm"
            line(f.string(from: p.at), .medium, 18, 361)
        } else { line("Kayıt yok", .medium, 18, 330) }
        Draw.text(bg, "06 AFZ 992", font(.bold, 13.2), 97, 397, .white)

        // semt, derece, güncelleme saati
        let sf = font(.semibold, 12.2), uf = font(.medium, 11)
        city(&L, .semibold, 12.2, 60, 448, slate, maxW: 124, -1)
        degrees(&L, sf, 192 + Glass.cells(temp) * Draw.Digits(sf, slate).w, 448, slate)
        stamp(&L, uf, 352 - stampWidth(uf), 448, slate)
        // pil
        L.items.append(Renderer.Item(5, (0...10).map { (n: Int) -> Bitmap in
            let b = Bitmap(226, 9)
            for i in 0..<10 { Draw.fill(b.ctx, UIBezierPath(roundedRect: CGRect(x: i * 23, y: 0, width: 18, height: 9), cornerRadius: 4.5), i < n ? Draw.rgb(95, 211, 90) : Draw.rgb(90, 93, 99)) }
            return b
        }, 92, 466, type: Templates.gaugeBattery, sample: 8))

        // ibreli saat
        func stick(_ len: CGFloat) -> Bitmap {
            let b = Bitmap(14, Int(len) + 8), g = b.ctx, y0 = len + 7
            func seg(_ a: CGFloat, _ z: CGFloat, _ w: CGFloat, _ col: UIColor) {
                g.setStrokeColor(col.cgColor); g.setLineWidth(w); g.setLineCap(.round)
                g.move(to: CGPoint(x: 7, y: y0 - a)); g.addLine(to: CGPoint(x: 7, y: y0 - z)); g.strokePath()
            }
            seg(0, 19, 3.4, .white); seg(19, len, 11.5, .white); seg(19, len, 6.5, navy)
            return b
        }
        let sb = Bitmap(5, 112)
        sb.ctx.setStrokeColor(Draw.rgb(243, 246, 250).cgColor); sb.ctx.setLineWidth(2.4); sb.ctx.setLineCap(.round)
        sb.ctx.move(to: CGPoint(x: 2.5, y: 2)); sb.ctx.addLine(to: CGPoint(x: 2.5, y: 109)); sb.ctx.strokePath()
        let sec = Calendar(identifier: .gregorian).component(.second, from: Date())
        for (b, px, py, ty, a) in [(stick(50), 7, 57, DataType.handHour, (t.h % 12) * 30 + t.m / 2), (stick(86), 7, 93, DataType.handMinute, t.m * 6), (sb, 2, 94, DataType.handSecond, sec * 6)] {
            let it = Renderer.Item(8, [b], 298, 135, type: ty, sample: a)
            it.px = px; it.py = py
            L.items.append(it)
        }
        let cap = Bitmap(14, 14)
        Draw.dot(cap.ctx, 7, 7, 6, 6, .white); Draw.dot(cap.ctx, 7, 7, 3, 3, Draw.rgb(42, 47, 60))
        L.items.append(Renderer.Item(4, [cap], 291, 128))
        return L
    }

    // MARK: 11 · Hava kartı dijital: solda tarih ve dijital saat, sağda ibreli saat, altta üst üste kartlar (hava; adım; güncelleme ve pil)
    private static func cardFace() -> Renderer.Layout {
        var L = Renderer.Layout(bg: pic("kt_bg").copy())
        let bg = L.bg, t = Templates.now(), soft = Draw.rgb(185, 186, 192), orange = Draw.rgb(245, 160, 51), strip = Draw.rgb(222, 228, 236)

        // gün, tarih, dijital saat
        let df = font(.regular, 24.5), wd = Draw.words(Renderer.days, df, soft, align: -1), mo = Draw.words(Renderer.months, df, soft, align: -1), dd = Draw.Digits(df, soft)
        L.items.append(Renderer.Item(5, wd.imgs, 28, 92 - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(dd.item(30, 132, DataType.day, Align.left, t.day))
        L.items.append(Renderer.Item(5, mo.imgs, 28 + 2 * dd.w + 9, 132 - mo.up, type: DataType.month, sample: t.month))
        let big = Draw.Digits(font(.medium, 40), .white), gap = 13, bx = 27
        L.items.append(big.item(bx, 202, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(big.item(bx + 2 * big.w + gap, 202, DataType.minute, Align.left, t.m, pad2: true))
        for y in [194, 174] as [CGFloat] { Draw.dot(bg.ctx, CGFloat(bx + 2 * big.w) + CGFloat(gap) / 2, y, 3.4, 3.4, .white) }

        // hava kartı: semt büyük harfle, derece, halkanın içinde canlı simge
        let tr = Locale(identifier: "tr_TR"), names: [String] = LiveText.on ? LiveText.cities : []
        let shown: [String] = (names.isEmpty ? [UserDefaults.standard.string(forKey: "xCity") ?? ""] : names).map { $0.uppercased(with: tr) }
        var cap: CGFloat = 16.7
        while cap > 8, (shown.map { Renderer.advance(font(.semibold, cap), $0) }.max() ?? 0) > 200 { cap -= 0.4 }
        let cf = font(.semibold, cap)
        if names.isEmpty {
            Renderer.drawText(bg, shown[0], cf, 50, 312, orange)
        } else {
            let ws = Draw.words(shown, cf, orange, align: -1)
            let it = Renderer.Item(6, (0..<10).map { (i: Int) -> Bitmap in ws.imgs[i < shown.count ? i : 0] }, 48, 312 - ws.up, type: LiveText.typeCity, align: Align.left, dw: ws.w, dh: ws.h, sample: LiveText.index(names))
            it.tag = "sabit_konum"
            L.items.append(it)
        }
        let tf = font(.medium, 39)
        degrees(&L, tf, 49 + Glass.cells(temp) * Draw.Digits(tf, .white).w, 374, .white)
        let sky = Renderer.Item(6, (0..<10).map { (i: Int) -> Bitmap in pic("hk_\(i)") }, 282, 302, type: LiveText.typeMissed, align: Align.left, dw: 60, dh: 60, sample: wearNow)
        sky.tag = wearTag
        L.items.append(sky)

        // alttaki iki şerit: adım; ↻ saat ve pil. Rakamlar ortak (saatin resim sınırı için)
        let sf = font(.medium, 13.6), sd = Draw.Digits(sf, strip), aw = Int(Renderer.advance(sf, "adım"))
        let sx = 205 + (4 * sd.w - 7 - aw) / 2
        L.items.append(sd.item(sx, 440, DataType.steps, Align.right, 8421))
        Renderer.drawText(bg, "adım", sf, CGFloat(sx + 7), 440, strip)
        let pil = "Pil %", pw = Int(ceil(Renderer.advance(sf, pil))), uw = stampWidth(sf), all = (uw > 0 ? uw + 24 : 0) + pw + 2 * sd.w
        var x = 205 - all / 2
        if uw > 0 {
            stamp(&L, sf, x, 473, strip)
            Draw.dot(bg.ctx, CGFloat(x + uw + 12), 473 - 6.8, 1.9, 1.9, strip)
            x += uw + 24
        }
        Renderer.drawText(bg, pil, sf, CGFloat(x), 473, strip)
        L.items.append(sd.item(x + pw, 473, DataType.battery, Align.left, 71))

        // ibreli saat
        func stick(_ len: CGFloat, _ w: CGFloat) -> Bitmap {
            let b = Bitmap(14, Int(len) + 8), g = b.ctx, y0 = len + 7
            func seg(_ a: CGFloat, _ z: CGFloat, _ w: CGFloat) {
                g.setStrokeColor(UIColor.white.cgColor); g.setLineWidth(w); g.setLineCap(.round)
                g.move(to: CGPoint(x: 7, y: y0 - a)); g.addLine(to: CGPoint(x: 7, y: y0 - z)); g.strokePath()
            }
            seg(0, 18, 3); seg(20, len, w)
            return b
        }
        let sb = Bitmap(5, 100)
        sb.ctx.setStrokeColor(Draw.rgb(201, 202, 208).cgColor); sb.ctx.setLineWidth(1.8); sb.ctx.setLineCap(.round)
        sb.ctx.move(to: CGPoint(x: 2.5, y: 2)); sb.ctx.addLine(to: CGPoint(x: 2.5, y: 98)); sb.ctx.strokePath()
        let sec = Calendar(identifier: .gregorian).component(.second, from: Date())
        let set: [(Bitmap, Int, Int, Int, Int)] = [(stick(48, 8), 7, 55, DataType.handHour, (t.h % 12) * 30 + t.m / 2), (stick(80, 7), 7, 87, DataType.handMinute, t.m * 6), (sb, 2, 82, DataType.handSecond, sec * 6)]
        for h in set {
            let it = Renderer.Item(8, [h.0], 290, 130, type: h.3, sample: h.4)
            it.px = h.1; it.py = h.2
            L.items.append(it)
        }
        let hub = Bitmap(12, 12)
        Draw.dot(hub.ctx, 6, 6, 4.6, 4.6, .white); Draw.dot(hub.ctx, 6, 6, 2, 2, Draw.rgb(26, 26, 28))
        L.items.append(Renderer.Item(4, [hub], 284, 124))
        return L
    }
}
