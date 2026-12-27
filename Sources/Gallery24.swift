import UIKit

/// Tema galerisi, yirmi dördüncü paket: "Hava saatli" bölümü (öneri 85–96). Hepsinde canlı hava, semt ve
/// havanın güncellendiği saat (↻ 19:10) var. Design: Ali Kıyak
extension Gallery {
    static let catWxTime = "Hava saatli"

    static let extra24: [(String, String, Build)] = [
        ("Hava merkezi", catWxTime, { htCenter($0) }),
        ("Saat ve hava yarım", catWxTime, { htHalf($0) }),
        ("Analog hava", catWxTime, { htAnalog($0) }),
        ("Sıcaklık dev", catWxTime, { htBigTemp($0) }),
        ("Hava ve gün kartı", catWxTime, { htDayCards($0) }),
        ("Gece havası", catWxTime, { htNight($0) }),
        ("Hava şeritli dijital", catWxTime, { htStripDigital($0) }),
        ("Yağmurlu gün", catWxTime, { htRainy($0) }),
        ("Hava pusulası", catWxTime, { htCompass($0) }),
        ("Pastel hava", catWxTime, { htPastel($0) }),
        ("Sıcaklık halkası", catWxTime, { htTempRing($0) }),
        ("Hava ve sağlık", catWxTime, { htHealth($0) }),
    ]
    static let extra24Names = extra24.map { $0.0 }
    static let monthsTitle = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]

    // MARK: yardımcılar

    /// Havanın güncellendiği saat "↻ 19:10" (canlı). align: sol/orta/sağ, x o kenar ya da orta. Genişliği döner.
    @discardableResult
    static func updStamp(_ L: inout Renderer.Layout, x: Int, cy: Int, size: CGFloat, color: UIColor, align: Int) -> Int {
        let f = Renderer.font(2, size)
        let az = Int(size * 0.95)
        let arrow = Bitmap(az, az)
        symAny(arrow, ["arrow.clockwise"], size * 0.72, color, cx: CGFloat(az) / 2, cy: CGFloat(az) / 2)
        guard let at = UserDefaults.standard.object(forKey: "xAt") as? Date else {
            let img = Renderer.textImage(f, "--:--", color)
            let w = az + 2 + img.w
            let x0 = align == Align.left ? x : (align == Align.right ? x - w : x - w / 2)
            L.items.append(Renderer.Item(4, [arrow], x0, cy - az / 2))
            L.items.append(Renderer.Item(4, [img], x0 + az + 2, cy - img.h / 2))
            return w
        }
        let ws = WxStamp.timeParts(f, color, split: true)
        let w = az + 2 + ws.w
        let x0 = align == Align.left ? x : (align == Align.right ? x - w : x - w / 2)
        let a = Renderer.Item(4, [arrow], x0, cy - az / 2)
        a.tag = "havakisa"
        L.items.append(a)
        for p in ws.parts {
            let b = Renderer.Item(5, p.imgs, x0 + az + 2 + p.dx, cy - ws.h / 2, type: Weather.typeIcon, sample: WxStamp.slotAt(at, WxStamp.layoutStart))
            b.tag = "havakisa"
            L.items.append(b)
        }
        return w
    }

    /// Canlı semt adı (sol, orta ya da sağa dayalı). Canlı olamıyorsa gönderildiği andaki semt zemine yazılır.
    @discardableResult
    static func cityLive(_ L: inout Renderer.Layout, _ bg: Bitmap, size: CGFloat, color: UIColor, x: Int, cy: Int, align: Int, maxW: Int) -> Int {
        let list = LiveText.cities
        if LiveText.on, !list.isEmpty {
            var fs = size
            func make() -> (imgs: [Bitmap], w: Int, h: Int) {
                let f = Renderer.font(2, fs)
                return align == Align.center ? Renderer.wordSet(f, list, color) : sideWords(f, list, color, left: align == Align.left)
            }
            var ws = make()
            while ws.w > maxW, fs > 14 { fs -= 1; ws = make() }
            if ws.w <= maxW {
                let x0 = align == Align.left ? x : (align == Align.right ? x - ws.w : x - ws.w / 2)
                let it = Renderer.Item(6, (0..<10).map { ws.imgs[$0 < list.count ? $0 : 0] }, x0, cy - ws.h / 2, type: LiveText.typeCity,
                                       align: Align.left, dw: ws.w, dh: ws.h, sample: LiveText.index(list))
                it.tag = "sabit_konum"
                L.items.append(it)
                return ws.w
            }
        }
        let name = wxExtra().city
        let f = Renderer.font(2, size)
        let w = Int(Renderer.advance(f, name))
        let x0 = align == Align.left ? x : (align == Align.right ? x - w : x - w / 2)
        leftText(bg, name, 2, size, color, x: CGFloat(x0), cy: CGFloat(cy))
        return w
    }

    /// Canlı hava durumu yazısı ("Parçalı bulutlu")
    static func wxWords(_ L: inout Renderer.Layout, x: Int, cy: Int, size: CGFloat, color: UIColor, align: Int) {
        let f = Renderer.font(2, size)
        let ws = align == Align.center ? Renderer.wordSet(f, Weather.liveNames, color) : sideWords(f, Weather.liveNames, color, left: align == Align.left)
        let x0 = align == Align.left ? x : (align == Align.right ? x - ws.w : x - ws.w / 2)
        let it = Renderer.Item(5, ws.imgs, x0, cy - ws.h / 2, type: Weather.typeIcon, sample: 11)
        it.tag = "sabit_hava"
        L.items.append(it)
    }

    /// Dikey renk geçişi
    static func vgrad(_ b: Bitmap, _ r: CGRect, _ top: [Double], _ bot: [Double]) {
        let c = b.ctx
        for y in Int(r.minY)..<Int(r.maxY) {
            let t = Double(y - Int(r.minY)) / max(1, Double(r.height))
            c.setFillColor(col(top[0] + (bot[0] - top[0]) * t, top[1] + (bot[1] - top[1]) * t, top[2] + (bot[2] - top[2]) * t).cgColor)
            c.fill(CGRect(x: r.minX, y: CGFloat(y), width: r.width, height: 1))
        }
    }

    static func whiteClock(_ h: Int, _ maxW: Int, _ color: UIColor = .white) -> Templates.Clock { clk(2, h, maxW, color, color) }

    // MARK: 85 · Hava merkezi

    static func htCenter(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        vgrad(bg, CGRect(x: 0, y: 0, width: W, height: H), [15, 42, 77], [8, 26, 51])
        let blue = col(147, 197, 253), gray = col(148, 163, 184)
        sym(bg, "location.fill", 16, blue, cx: 46, cy: 52)
        var L = Renderer.Layout(bg: bg)
        let ck = whiteClock(34, 130)
        putClock(&L, ck, 36, x: W - 38 - (4 * ck.dw + ck.cw))
        cityLive(&L, bg, size: 22, color: blue, x: 58, cy: 52, align: Align.left, maxW: 190)
        liveIcon(&L, 130, CX - 65, 110)
        liveTemp(&L, 100, .white, x: CX, y: 298, align: Align.center)
        wxWords(&L, x: CX, cy: 392, size: 26, color: col(226, 232, 240), align: Align.center)
        updStamp(&L, x: CX, cy: 444, size: 20, color: gray, align: Align.center)
        return L
    }

    // MARK: 86 · Saat ve hava yarım

    static func htHalf(_ s: Design) -> Renderer.Layout {
        let bg = black()
        vgrad(bg, CGRect(x: 0, y: 244, width: W, height: H - 244), [2, 132, 199], [79, 70, 229])
        let light = col(224, 242, 254)
        var L = Renderer.Layout(bg: bg)
        dayDate(&L, CX - 52, 54, 22, hGray, hGray)
        let ck = whiteClock(82, 300)
        putClock(&L, ck, 92)
        liveIcon(&L, 88, 40, 278)
        liveTemp(&L, 74, .white, x: 172, y: 318, align: Align.left)
        wxWords(&L, x: 176, cy: 380, size: 20, color: light, align: Align.left)
        cityLive(&L, bg, size: 20, color: light, x: CX - 10, cy: 444, align: Align.right, maxW: 150)
        updStamp(&L, x: CX + 10, cy: 444, size: 20, color: light, align: Align.left)
        return L
    }

    // MARK: 87 · Analog hava

    static func htAnalog(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let r: CGFloat = 128
        // ibreler ekranın ortasında döner, kadran da orada
        let dc = CGPoint(x: CGFloat(CX), y: CGFloat(CY))
        c.setStrokeColor(col(51, 65, 85).cgColor); c.setLineWidth(3)
        c.strokeEllipse(in: CGRect(x: dc.x - r, y: dc.y - r, width: 2 * r, height: 2 * r))
        c.setStrokeColor(col(226, 232, 240).cgColor); c.setLineWidth(5); c.setLineCap(.round)
        for i in 0..<12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            c.move(to: CGPoint(x: dc.x + dx * r, y: dc.y + dy * r))
            c.addLine(to: CGPoint(x: dc.x + dx * (r - 18), y: dc.y + dy * (r - 18)))
            c.strokePath()
        }
        let pill = CGRect(x: 72, y: 404, width: W - 144, height: 64)
        card(c, pill, col(12, 74, 110), 22)
        var L = Renderer.Layout(bg: bg)
        liveIcon(&L, 36, Int(pill.minX) + 20, Int(pill.midY) - 18)
        liveTemp(&L, 30, .white, x: Int(pill.minX) + 62, y: Int(pill.midY), align: Align.left)
        updStamp(&L, x: Int(pill.maxX) - 18, cy: Int(pill.midY), size: 18, color: col(186, 230, 253), align: Align.right)
        hands(&L, hour: roundBar(12, 72, 14, .white), hourLen: 72, minute: roundBar(8, 108, 14, .white), minuteLen: 108,
              second: nil, secondLen: 0, cap: hBlue)
        return L
    }

    // MARK: 88 · Sıcaklık dev

    static func htBigTemp(_ s: Design) -> Renderer.Layout {
        let bg = black()
        let amber = col(253, 230, 138)
        var L = Renderer.Layout(bg: bg)
        let ck = whiteClock(44, 170)
        putClock(&L, ck, 34, x: 40)
        liveIcon(&L, 60, W - 100, 22)
        let td = Renderer.digitSet(Renderer.font(0, 290 * Renderer.coldScale), amber, amber), cells = Renderer.coldScale < 1 ? 3 : 2
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(amber.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(td.w) * 0.18, y: CGFloat(td.h) * 0.46, width: CGFloat(td.w) * 0.64, height: CGFloat(td.h) * 0.09))
        let t = Renderer.Item(6, td.imgs, 24, 104, type: Weather.typeTemp, align: Align.left, dw: td.w, dh: td.h, sample: 4)
        t.minus = minus; t.tag = "sabit_hava"
        L.items.append(t)
        let deg = Renderer.textImage(Renderer.font(0, 170 * Renderer.coldScale), "°", amber)
        let d = Renderer.Item(4, [deg], 24 + cells * td.w + 2, 104)
        d.tag = "sabit_hava"
        L.items.append(d)
        wxWords(&L, x: 44, cy: 412, size: 24, color: .white, align: Align.left)
        cityLive(&L, bg, size: 20, color: hGray, x: 44, cy: 452, align: Align.left, maxW: 170)
        updStamp(&L, x: W - 44, cy: 452, size: 20, color: hGray, align: Align.right)
        return L
    }

    // MARK: 89 · Hava ve gün kartı

    static func htDayCards(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let left = CGRect(x: 30, y: 196, width: 165, height: 207), right = CGRect(x: W - 30 - 165, y: 196, width: 165, height: 207)
        card(c, left, col(39, 39, 42), 40)
        card(c, right, col(23, 37, 84), 40)
        let blue = col(147, 197, 253)
        var L = Renderer.Layout(bg: bg)
        let ck = whiteClock(74, 300)
        putClock(&L, ck, 48)
        let t = Templates.now()
        let dw = Renderer.wordSet(Renderer.font(2, 22), Renderer.days, col(248, 113, 113))
        L.items.append(Renderer.Item(5, dw.imgs, Int(left.midX) - dw.w / 2, Int(left.minY) + 26, type: DataType.weekday, sample: t.dow))
        _ = numberItem(&L, 74, .white, Int(left.midX), Int(left.minY) + 64, DataType.day, t.day, Align.center)
        let mw = Renderer.wordSet(Renderer.font(2, 20), monthsTitle, hGray)
        L.items.append(Renderer.Item(5, mw.imgs, Int(left.midX) - mw.w / 2, Int(left.maxY) - 26 - mw.h / 2, type: DataType.month, sample: t.month))
        liveIcon(&L, 60, Int(right.midX) - 30, Int(right.minY) + 18)
        liveTemp(&L, 54, .white, x: Int(right.midX), y: Int(right.minY) + 116, align: Align.center)
        updStamp(&L, x: Int(right.midX), cy: Int(right.maxY) - 26, size: 18, color: blue, align: Align.center)
        cityLive(&L, bg, size: 20, color: blue, x: CX, cy: 444, align: Align.center, maxW: 300)
        return L
    }

    // MARK: 90 · Gece havası

    static func htNight(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H), c = bg.ctx
        c.setFillColor(col(11, 20, 55).cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        c.setFillColor(UIColor.white.cgColor)
        for p in [(56, 75), (113, 38), (188, 94), (75, 188), (368, 207), (38, 320), (357, 357)] {
            c.fillEllipse(in: CGRect(x: p.0 - 2, y: p.1 - 2, width: 4, height: 4))
        }
        c.setFillColor(col(254, 249, 195).cgColor); c.fillEllipse(in: CGRect(x: 301 - 41, y: 102 - 41, width: 82, height: 82))
        c.setFillColor(col(11, 20, 55).cgColor); c.fillEllipse(in: CGRect(x: 320 - 38, y: 90 - 38, width: 76, height: 76))
        let lav = col(199, 210, 254)
        var L = Renderer.Layout(bg: bg)
        let ck = whiteClock(80, 300, col(224, 231, 255))
        putClock(&L, ck, 160)
        liveIcon(&L, 34, CX - 120, 300 - 17)
        liveTemp(&L, 26, lav, x: CX - 80, y: 300, align: Align.left)
        wxWords(&L, x: CX - 10, cy: 300, size: 26, color: lav, align: Align.left)
        cityLive(&L, bg, size: 20, color: col(165, 180, 252), x: CX, cy: 344, align: Align.center, maxW: 320)
        updStamp(&L, x: CX, cy: 448, size: 20, color: col(129, 140, 248), align: Align.center)
        return L
    }

    // MARK: 91 · Hava şeritli dijital

    static func htStripDigital(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let pill = CGRect(x: 30, y: 34, width: W - 60, height: 82)
        card(c, pill, col(14, 116, 144), 41)
        let cyan = col(207, 250, 254)
        sym(bg, "heart.fill", 20, col(251, 113, 133), cx: CGFloat(CX) - 96, cy: 432)
        var L = Renderer.Layout(bg: bg)
        liveIcon(&L, 44, Int(pill.minX) + 18, Int(pill.midY) - 22)
        liveTemp(&L, 30, .white, x: Int(pill.minX) + 68, y: Int(pill.midY), align: Align.left)
        let sw = updStamp(&L, x: Int(pill.maxX) - 22, cy: Int(pill.midY), size: 18, color: cyan, align: Align.right)
        cityLive(&L, bg, size: 22, color: .white, x: Int(pill.minX) + 128, cy: Int(pill.midY), align: Align.left, maxW: Int(pill.width) - 128 - 22 - sw - 12)
        let ck = whiteClock(92, 330)
        putClock(&L, ck, 170)
        dateLine(&L, days: trDaysFull, months: monthsTitle, font: 2, size: 24, color: hGray, cy: 324)
        _ = numberItem(&L, 24, hGray, CX - 80, 432 - 12, DataType.heart, 72, Align.left)
        let nd = Renderer.digitSet(Renderer.font(2, 24), hGray, hGray)
        let pctImg = Renderer.textImage(Renderer.font(2, 16), "%", hGray)
        Templates.pctNumber(&L, nd, pctImg, CX + 30 + 3 * nd.w, 432 - nd.h / 2, DataType.battery, 85)
        return L
    }

    // MARK: 92 · Yağmurlu gün

    static func htRainy(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H), c = bg.ctx
        c.setFillColor(col(30, 41, 59).cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        c.setFillColor(col(100, 116, 139).cgColor); c.fillEllipse(in: CGRect(x: 150 - 94, y: 113 - 41, width: 188, height: 82))
        c.setFillColor(col(148, 163, 184).cgColor); c.fillEllipse(in: CGRect(x: 244 - 83, y: 98 - 45, width: 166, height: 90))
        c.setStrokeColor(col(125, 211, 252).cgColor); c.setLineWidth(4); c.setLineCap(.round)
        for p in [(60, 92), (84, 100), (108, 90), (132, 102), (156, 92), (72, 118), (120, 120)] {
            let x = CGFloat(p.0) * 1.88, y = CGFloat(p.1) * 1.88
            c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x - 7, y: y + 22)); c.strokePath()
        }
        let soft = col(203, 213, 225), gray = col(148, 163, 184)
        var L = Renderer.Layout(bg: bg)
        let ck = whiteClock(76, 280)
        putClock(&L, ck, 256)
        liveIcon(&L, 34, CX - 120, 384 - 17)
        liveTemp(&L, 26, soft, x: CX - 80, y: 384, align: Align.left)
        wxWords(&L, x: CX - 10, cy: 384, size: 24, color: soft, align: Align.left)
        cityLive(&L, bg, size: 20, color: gray, x: CX - 8, cy: 438, align: Align.right, maxW: 160)
        updStamp(&L, x: CX + 8, cy: 438, size: 20, color: gray, align: Align.left)
        return L
    }

    // MARK: 93 · Hava pusulası

    static func htCompass(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let orange = col(249, 115, 22)
        let r: CGFloat = 180
        c.setStrokeColor(orange.cgColor); c.setLineWidth(3)
        c.strokeEllipse(in: CGRect(x: CGFloat(CX) - r, y: CGFloat(CY) - r, width: 2 * r, height: 2 * r))
        ticks(c, r - 2, 18, 9, .white, col(87, 83, 78), 4, 2)
        var L = Renderer.Layout(bg: bg)
        liveIcon(&L, 34, CX - 52, CY - 120 - 17)
        liveTemp(&L, 28, .white, x: CX - 12, y: CY - 120, align: Align.left)
        cityLive(&L, bg, size: 20, color: col(253, 186, 116), x: CX, cy: CY + 82, align: Align.center, maxW: 240)
        updStamp(&L, x: CX, cy: CY + 112, size: 18, color: col(168, 162, 158), align: Align.center)
        hands(&L, hour: roundBar(12, 86, 14, .white), hourLen: 86, minute: roundBar(8, 136, 14, orange), minuteLen: 136,
              second: nil, secondLen: 0, cap: orange)
        return L
    }

    // MARK: 94 · Pastel hava

    static func htPastel(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H), c = bg.ctx
        c.setFillColor(col(219, 234, 254).cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        let cardR = CGRect(x: 34, y: 233, width: W - 68, height: 180)
        card(c, cardR, .white, 45)
        let navy = col(30, 58, 138), gray = col(100, 116, 139)
        var L = Renderer.Layout(bg: bg)
        let ck = whiteClock(74, 300, navy)
        putClock(&L, ck, 56)
        dayNumCentered(&L, trDaysFull, size: 22, color: col(59, 130, 246), cy: 186)
        liveIcon(&L, 78, Int(cardR.minX) + 24, Int(cardR.midY) - 39)
        liveTemp(&L, 46, navy, x: Int(cardR.minX) + 120, y: Int(cardR.minY) + 50, align: Align.left)
        wxWords(&L, x: Int(cardR.minX) + 122, cy: Int(cardR.minY) + 96, size: 18, color: navy, align: Align.left)
        cityLive(&L, bg, size: 17, color: gray, x: Int(cardR.minX) + 122, cy: Int(cardR.minY) + 126, align: Align.left, maxW: Int(cardR.width) - 140)
        updStamp(&L, x: Int(cardR.minX) + 122, cy: Int(cardR.minY) + 154, size: 17, color: gray, align: Align.left)
        return L
    }

    // MARK: 95 · Sıcaklık halkası

    static func htTempRing(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let cen = CGPoint(x: CGFloat(CX), y: 282), rr: CGFloat = 132
        let n = 90
        c.setLineWidth(22)
        for i in 0..<n {
            let t0 = CGFloat(i) / CGFloat(n), t1 = CGFloat(i + 1) / CGFloat(n)
            // soldan sağa maviden turuncuya (x konumuna göre)
            let am = -CGFloat.pi / 2 + (t0 + t1) * .pi
            let u = Double((cos(am) + 1) / 2)
            c.setStrokeColor(col(56 + (249 - 56) * u, 189 + (115 - 189) * u, 248 + (22 - 248) * u).cgColor)
            c.addArc(center: cen, radius: rr, startAngle: -.pi / 2 + t0 * 2 * .pi - 0.01, endAngle: -.pi / 2 + t1 * 2 * .pi + 0.01, clockwise: false)
            c.strokePath()
        }
        var L = Renderer.Layout(bg: bg)
        let ck = whiteClock(50, 200)
        putClock(&L, ck, 40)
        liveIcon(&L, 56, CX - 28, 196)
        liveTemp(&L, 70, .white, x: CX, y: 296, align: Align.center)
        cityLive(&L, bg, size: 20, color: hGray, x: CX - 8, cy: 452, align: Align.right, maxW: 160)
        updStamp(&L, x: CX + 8, cy: 452, size: 20, color: hGray, align: Align.left)
        return L
    }

    // MARK: 96 · Hava ve sağlık

    static func htHealth(_ s: Design) -> Renderer.Layout {
        let bg = black(), c = bg.ctx
        let wxR = CGRect(x: 30, y: 162, width: W - 60, height: 135)
        card(c, wxR, col(23, 37, 84), 38)
        let boxes = [CGRect(x: 30, y: 323, width: 169, height: 92), CGRect(x: 211, y: 323, width: 169, height: 92)]
        card(c, boxes[0], col(59, 10, 20), 30)
        card(c, boxes[1], col(59, 42, 6), 30)
        text(bg, "NABIZ", 2, 17, col(251, 113, 133), cx: boxes[0].midX, cy: boxes[0].minY + 22)
        text(bg, "STRES", 2, 17, col(251, 191, 36), cx: boxes[1].midX, cy: boxes[1].minY + 22)
        let blue = col(147, 197, 253)
        var L = Renderer.Layout(bg: bg)
        let ck = whiteClock(64, 260)
        putClock(&L, ck, 36)
        liveIcon(&L, 64, Int(wxR.minX) + 24, Int(wxR.midY) - 32)
        liveTemp(&L, 44, .white, x: Int(wxR.maxX) - 50, y: Int(wxR.minY) + 50, align: Align.right)
        let sw = updStamp(&L, x: Int(wxR.maxX) - 26, cy: Int(wxR.maxY) - 34, size: 17, color: blue, align: Align.right)
        cityLive(&L, bg, size: 17, color: blue, x: Int(wxR.maxX) - 26 - sw - 10, cy: Int(wxR.maxY) - 34, align: Align.right, maxW: 150)
        _ = numberItem(&L, 34, .white, Int(boxes[0].midX), Int(boxes[0].minY) + 40, DataType.heart, 72, Align.center)
        _ = numberItem(&L, 34, .white, Int(boxes[1].midX), Int(boxes[1].minY) + 40, typeStress, 28, Align.center)
        return L
    }
}
