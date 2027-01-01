import UIKit

/// Tema galerisi, yirmi birinci paket: Ks Pro kadran önerilerinden Modüler (2), Klasik analog (3), Hava odaklı (5),
/// Aktivite halkaları (7) ve Fotoğraf + saat (10). Yönetici: Ali Kıyak
extension Gallery {
    static let extra21: [(String, String, Build)] = [
        ("Modüler kutular", "Dijital", { modularBoxes($0) }),
        ("Klasik analog", "Analog", { classicAnalog($0) }),
        ("Hava odaklı", "Canlı hava", { weatherFocus($0) }),
        ("Aktivite halkaları", "Spor", { activityRings($0) }),
        ("Fotoğraf ve saat", "Dijital", { photoClock($0) }),
        ("Veri bulucu (deneme)", "Dijital", { dataProbe($0, probeTypes) }),
        ("Veri bulucu 2 (deneme)", "Dijital", { dataProbe($0, [22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33]) }),
        ("Veri bulucu 3 (deneme)", "Dijital", { dataProbe($0, [34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45]) }),
        ("Veri bulucu 4 (deneme)", "Dijital", { dataProbe($0, [46, 47, 48, 49, 50, 53, 54, 55, 56, 57, 58, 59]) }),
        ("Veri bulucu 5 (deneme)", "Dijital", { dataProbe($0, [60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71]) }),
    ]

    /// SpO2 ve stres gibi verilerin saatteki numarasını bulmak için: her kutuda başka bir numaralı canlı veri
    static let probeTypes = [3, 5, 6, 7, 8, 10, 11, 14, 15, 16, 18, 19]

    static func dataProbe(_ s: Design, _ types: [Int]) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        text(bg, "Veri bulucu: kutudaki sayıyı", 2, 18, col(160, 160, 170), cx: CGFloat(CX), cy: 30)
        text(bg, "SpO2 ve stres ile karşılaştır", 2, 18, col(160, 160, 170), cx: CGFloat(CX), cy: 54)
        let cw = (W - 40 - 20) / 3, ch = 88
        var L = Renderer.Layout(bg: bg)
        for (k, t) in types.enumerated() {
            let r = CGRect(x: 20 + (k % 3) * (cw + 10), y: 76 + (k / 3) * (ch + 10), width: cw, height: ch)
            card(c, r, col(30, 30, 36), 16)
            text(bg, "N\(t)", 2, 18, col(255, 190, 60), cx: r.midX, cy: r.minY + 20)
            _ = numberItem(&L, 34, .white, Int(r.midX), Int(r.minY) + 40, t, 88, Align.center)
        }
        return L
    }

    /// Önerilerden birebir yapılan kadranlar: üstüne ek öğe konmaz
    static let pureFaces: Set<String> = Set(extra24Names + extra25Names + extra26Names + extra27Names + extra28Names + extra29Names + extra30Names + extra31Names + extra32Names + extra33Names + extra34Names + extra35Names + extra36Names + extra37Names + extra38Names).union(PackFace.list).union(GlassWx.list).union([Gallery.photoTimeName, StepFace.name, WayFace.name, DepthFace.name, MoonFace.name, ReadyFace.name, OwnPicFace.name, CityFace.night, CityFace.dusk, CityFace.castle, CityFace.tomb, PackFace.album, PackFace.days, PackFace.fuel, PackFace.note, PackFace.pay, PackFace.ram, PackFace.home, PackFace.saying, PackFace.jobs, PackFace.water, PackFace.bill, PackFace.week, PackFace.year, PackFace.night, PackFace.month, PackFace.memory, PackFace.exit, "Takvim yaprağı", "Modüler kutular", "Klasik analog", "Hava odaklı", "Aktivite halkaları", "Fotoğraf ve saat", "Veri bulucu (deneme)", "Veri bulucu 2 (deneme)", "Veri bulucu 3 (deneme)", "Veri bulucu 4 (deneme)", "Veri bulucu 5 (deneme)", "Sağlık panosu", "Kalp ritmi", "Dört halka", "Sağlık şeridi", "Analog sağlık", "Stres ölçer", "İnce çizgi", "Pil halkası", "Büyük tarih", "Dört köşe", "Dikey bilgiler", "Turuncu analog", "Hava ve 3 halka", "Güneş saati"])

    /// Kullanıcının seçtiği fotoğrafı kullanan kadranlar ("Fotoğraf seç" düğmesi bunlarda çıkar)
    static func usesPhoto(_ t: Int) -> Bool { ["Fotoğraflı hava", "Fotoğraf ve saat", "Modüler tahmin", "Liquid Glass modüler tahmin", photoTimeName, DepthFace.name].contains(name(t) ?? "") }

    /// Canlı cevapsız sayısı: "0", 1, 2, 3, "4+" (sola dayalı). Canlı olamıyorsa gönderildiği andaki sayı yazılır.
    static func missedNumber(_ L: inout Renderer.Layout, _ s: Design, _ size: CGFloat, _ color: UIColor, x: Int, y: Int) {
        let words = ["0", "1", "2", "3", "4+"]
        let f = Renderer.font(2, size)
        guard LiveText.missedOK(s) else {
            let n = MissedCalls.count
            L.items.append(Renderer.Item(4, [Renderer.textImage(f, n <= 0 ? "0" : (n > 4 ? "4+" : String(n)), color)], x, y))
            return
        }
        let ws = Renderer.wordSet(f, words, color)
        let left = words.enumerated().map { i, t -> Bitmap in
            let b = Bitmap(ws.w, ws.h)
            b.draw(ws.imgs[i], -(CGFloat(ws.w) - Renderer.advance(f, t)) / 2, 0)
            return b
        }
        let empty = Bitmap(ws.w, ws.h)
        // onlar basamağı hep 1 (boş resim); birler: 0 yok, 6…9 → 1…4+
        let imgs = [left[0]] + [Bitmap](repeating: empty, count: 5) + Array(left[1...4])
        let it = Renderer.Item(6, imgs, x - ws.w, y, type: LiveText.typeMissed, align: Align.left, dw: ws.w, dh: ws.h, sample: LiveText.value(MissedCalls.count))
        it.tag = "cevapsiz"
        L.items.append(it)
    }

    /// Fotoğrafı verilen dikdörtgene sığdırıp keser (yoksa yer tutucu)
    static func photoInto(_ b: Bitmap, _ r: CGRect) {
        let c = b.ctx
        c.saveGState(); c.clip(to: r)
        if let ph = photo, let cg = ph.cgImage {
            let pw = CGFloat(cg.width), phh = CGFloat(cg.height)
            let sc = max(r.width / pw, r.height / phh)
            b.draw(cg, CGRect(x: r.midX - pw * sc / 2, y: r.midY - phh * sc / 2, width: pw * sc, height: phh * sc))
        } else {
            c.setFillColor(col(42, 52, 66).cgColor); c.fill(r)
            sym(b, "photo", 44, col(184, 196, 212), cx: r.midX, cy: r.midY - 22)
            text(b, "Aşağıdan \"Fotoğraf seç\"", 2, 20, col(184, 196, 212), cx: r.midX, cy: r.midY + 30)
        }
        c.restoreGState()
    }

    /// Yuvarlak uçlu düz ibre; dönme noktası (w/2, len)
    static func roundBar(_ w: Int, _ len: Int, _ tail: Int, _ color: UIColor) -> Bitmap {
        let b = Bitmap(w, len + tail)
        b.ctx.setFillColor(color.cgColor)
        b.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: w, height: len + tail), cornerRadius: CGFloat(w) / 2).cgPath)
        b.ctx.fillPath()
        return b
    }

    // MARK: 2 · Modüler kutular: üstte gün ve saat, hava kartı (semt, sıcaklık), dört kutu: adım, nabız, pil, cevapsız

    static func modularBoxes(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let box = col(26, 26, 32)
        let red = col(255, 92, 122), blue = col(143, 211, 255), green = col(126, 224, 138), yellow = col(255, 211, 77), purple = col(177, 140, 255)
        let wx = CGRect(x: 18, y: 104, width: W - 36, height: 104)
        card(c, wx, box, 24)
        let cw = (W - 36 - 14) / 2
        let cells = (0..<4).map { k in CGRect(x: 18 + (k % 2) * (cw + 14), y: 222 + (k / 2) * 122, width: cw, height: 108) }
        let labels: [(String, UIColor)] = [("ADIM", green), ("NABIZ", red), ("PİL", yellow), ("CEVAPSIZ", purple)]
        for (k, r) in cells.enumerated() {
            card(c, r, box, 24)
            leftText(bg, labels[k].0, 2, 19, labels[k].1, x: r.minX + 20, cy: r.minY + 26)
        }
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, 28, 44, 26, red, red)
        let ck = clk(2, 58, 230, .white, .white)
        putClock(&L, ck, 30, x: W - 26 - (4 * ck.dw + ck.cw))
        // hava kartı: semt (canlı), sıcaklık, simge
        let e = wxExtra()
        if !LiveText.addCity(&L, 22, blue, x: Int(wx.minX) + 18, cy: Int(wx.minY) + 28, maxW: 250) {
            leftText(bg, e.city.uppercased(with: Locale(identifier: "tr")), 2, 20, blue, x: wx.minX + 20, cy: wx.minY + 28)
        }
        liveTempC(&L, font: 2, size: 46, unitSize: 24, color: .white, x: Int(wx.minX) + 20, cy: Int(wx.minY) + 70)
        for it in L.items.suffix(2) { it.tag = "sabit_hava" }
        liveIcon(&L, 72, Int(wx.maxX) - 92, Int(wx.midY) - 36)
        // kutulardaki değerler
        let vy = [Int(cells[0].minY) + 52, Int(cells[2].minY) + 52]
        _ = numberItem(&L, 38, .white, Int(cells[0].minX) + 20, vy[0], DataType.steps, 6240, Align.left)
        _ = numberItem(&L, 38, .white, Int(cells[1].minX) + 20, vy[0], DataType.heart, 72, Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 38), .white, .white)
        let pctImg = Renderer.textImage(Renderer.font(2, 24), "%", .white)
        Templates.pctNumber(&L, nd, pctImg, Int(cells[2].minX) + 20 + 3 * nd.w, vy[1], DataType.battery, 85)
        missedNumber(&L, s, 38, .white, x: Int(cells[3].minX) + 20, y: vy[1])
        return L
    }

    // MARK: 3 · Klasik analog: ince halka, dört çentik, akrep yelkovan; köşelerde adım ve pil halkası, altta hava ve gün

    static func classicAnalog(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let orange = col(255, 159, 10), green = col(126, 224, 138), yellow = col(255, 211, 77), blue = col(143, 211, 255)
        let r: CGFloat = 148
        c.setStrokeColor(col(38, 38, 44).cgColor); c.setLineWidth(3)
        c.strokeEllipse(in: CGRect(x: CGFloat(CX) - r, y: CGFloat(CY) - r, width: 2 * r, height: 2 * r))
        c.setStrokeColor(col(217, 217, 224).cgColor); c.setLineWidth(5); c.setLineCap(.round)
        for k in 0..<4 {
            let (dx, dy) = ang(CGFloat(k) * 90)
            c.move(to: CGPoint(x: CGFloat(CX) + dx * (r - 2), y: CGFloat(CY) + dy * (r - 2)))
            c.addLine(to: CGPoint(x: CGFloat(CX) + dx * (r + 18), y: CGFloat(CY) + dy * (r + 18)))
            c.strokePath()
        }
        // köşe halkaları
        let rs = 66, p1 = (x: 62, y: 62), p2 = (x: W - 62, y: 62)
        text(bg, "ADIM", 2, 15, green, cx: CGFloat(p1.x), cy: CGFloat(p1.y))
        var L = Renderer.Layout(bg: bg)
        let g1 = Renderer.Item(5, fullRing(rs, 7, green, green.withAlphaComponent(0.2)), p1.x - rs / 2, p1.y - rs / 2, type: Templates.gaugeSteps, sample: 7)
        let g2 = Renderer.Item(5, fullRing(rs, 7, yellow, yellow.withAlphaComponent(0.2)), p2.x - rs / 2, p2.y - rs / 2, type: Templates.gaugeBattery, sample: 8)
        g1.tag = "halka"; g2.tag = "halka"
        L.items.append(g1); L.items.append(g2)
        let nd = Renderer.digitSet(Renderer.font(2, 17), yellow, yellow)
        let pctImg = Renderer.textImage(Renderer.font(2, 12), "%", yellow)
        Templates.pctNumber(&L, nd, pctImg, p2.x + (3 * nd.w + pctImg.w) / 2 - pctImg.w, p2.y - nd.h / 2, DataType.battery, 85)
        // altta: solda hava, sağda gün
        let by = H - 56
        liveIcon(&L, 40, 30, by - 20)
        liveTemp(&L, 26, blue, x: 74, y: by, align: Align.left)
        dayDate(&L, W - 150, by - 14, 26, orange, orange)
        // ibreler
        hands(&L, hour: roundBar(14, 92, 16, .white), hourLen: 92, minute: roundBar(10, 136, 16, .white), minuteLen: 136,
              second: needle(140, 26, orange, 3), secondLen: 140, cap: orange)
        return L
    }

    // MARK: 5 · Hava odaklı: koyu mavi zemin, semt ve saat üstte, büyük simge ve sıcaklık, durum ve en yüksek/düşük

    static func weatherFocus(_ s: Design) -> Renderer.Layout {
        let bg = rows([12, 46, 82], [7, 28, 52])
        let light = col(207, 230, 255), soft = col(156, 199, 240)
        let e = wxExtra()
        sym(bg, "location.fill", 20, light, cx: 40, cy: 56)
        if e.hasLoHi {
            leftText(bg, "En yüksek \(e.hi)° · En düşük \(e.lo)°", 2, 24, soft, x: 36, cy: 440)
        }
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 40, 150, .white, .white)
        putClock(&L, ck, 36, x: W - 32 - (4 * ck.dw + ck.cw))
        if !LiveText.addCity(&L, 24, light, x: 56, cy: 56, maxW: W - 56 - (4 * ck.dw + ck.cw) - 50) {
            leftText(bg, e.city, 2, 24, light, x: 58, cy: 56)
        }
        liveIcon(&L, 130, 28, 150)
        liveTemp(&L, 130, .white, x: 176, y: 216, align: Align.left, degSize: 80)
        let wf = Renderer.font(2, 34)
        let words = Renderer.wordSet(wf, Weather.liveNames, .white)
        // sola dayalı (hazır resimler ortalı çizilir)
        let leftWords = Weather.liveNames.enumerated().map { i, n -> Bitmap in
            let b = Bitmap(words.w, words.h); b.draw(words.imgs[i], -(CGFloat(words.w) - Renderer.advance(wf, n)) / 2, 0); return b
        }
        let wi = Renderer.Item(5, leftWords, 36, 392 - words.h / 2, type: Weather.typeIcon, sample: 11)
        wi.tag = "sabit_hava"
        L.items.append(wi)
        return L
    }

    // MARK: 7 · Aktivite halkaları: iç içe üç renkli halka (adım, nabız, pil), altında büyük saat ve bilgi satırı

    static func activityRings(_ s: Design) -> Renderer.Layout {
        let bg = black()
        var L = Renderer.Layout(bg: bg)
        let cy = 192, lw: CGFloat = 26
        let rings: [(Int, UIColor, UIColor, Int, Int)] = [
            (117, col(250, 17, 79), col(58, 13, 22), Templates.gaugeSteps, 7),
            (85, col(166, 255, 0), col(29, 58, 10), Templates.gaugeHeart, 6),
            (53, col(0, 216, 255), col(10, 42, 51), Templates.gaugeBattery, 8),
        ]
        for rg in rings {
            let size = 2 * rg.0 + Int(lw) + 2
            let it = Renderer.Item(5, fullRing(size, lw, rg.1, rg.2), CX - size / 2, cy - size / 2, type: rg.3, sample: rg.4)
            it.tag = "halka"
            L.items.append(it)
        }
        let ck = clk(2, 76, W - 110, .white, .white)
        putClock(&L, ck, 348)
        // "6248 adım · %86"
        let gray = col(163, 163, 173)
        let unit = Renderer.textImage(Renderer.font(2, 22), "adım ·", gray)
        bg.draw(unit, CX - unit.w / 2 + 6, 458)
        _ = numberItem(&L, 22, gray, CX - unit.w / 2, 458, DataType.steps, 6240, Align.right)
        let nd = Renderer.digitSet(Renderer.font(2, 22), gray, gray)
        let pctImg = Renderer.textImage(Renderer.font(2, 15), "%", gray)
        Templates.pctNumber(&L, nd, pctImg, CX + unit.w / 2 + 12 + 3 * nd.w, 458, DataType.battery, 85)
        return L
    }

    // MARK: 10 · Fotoğraf ve saat: üstte kendi fotoğrafın, altta büyük saat ve gün · hava · pil

    static func photoClock(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let gray = col(163, 163, 173)
        photoInto(bg, CGRect(x: 0, y: 0, width: W, height: 276))
        var L = Renderer.Layout(bg: bg)
        let ck = clk(2, 92, 300, .white, .white)
        putClock(&L, ck, 300, x: 36)
        let iy = 300 + ck.dh + 22
        dayDate(&L, 38, iy, 26, gray, gray)
        liveIcon(&L, 36, 176, iy - 4)
        liveTemp(&L, 26, gray, x: 216, y: iy + 15, align: Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 26), gray, gray)
        let pctImg = Renderer.textImage(Renderer.font(2, 17), "%", gray)
        Templates.pctNumber(&L, nd, pctImg, W - 40 - pctImg.w, iy, DataType.battery, 85)
        return L
    }
}
