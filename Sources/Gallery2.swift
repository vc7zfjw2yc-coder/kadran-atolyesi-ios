import UIKit

/// Tema galerisi, ikinci paket: her kategoriye yeni ve birbirinden farklı temalar. Design: Ali Kıyak
extension Gallery {
    typealias Build = (Design) -> Renderer.Layout

    /// Şablon numarası 117 + sıra
    static let extra: [(String, String, Build)] = [
        // Dijital
        ("Synthwave", "Dijital", { synthwave($0) }),
        ("Kağıt", "Dijital", { paper($0) }),
        ("Üst üste", "Dijital", { stacked($0) }),
        ("İkiye bölünmüş", "Dijital", { split($0) }),
        ("Cam kart", "Dijital", { glass($0) }),
        ("Pastel", "Dijital", { pastel($0) }),
        ("Kontrast", "Dijital", { contrast($0) }),
        ("Dikey şerit", "Dijital", { stripes($0) }),
        ("Matris", "Dijital", { matrix($0) }),
        // Analog
        ("Krem klasik", "Analog", { analogSpec($0, A(bg: [236, 228, 210], bg2: [214, 204, 182], index: 3, idx: [30, 30, 34], hand: 0, handC: [24, 40, 120], sec: [180, 30, 30], label: "KLASİK", labelC: [90, 80, 70])) }),
        ("Beyaz minimal", "Analog", { analogSpec($0, A(bg: [248, 248, 248], bg2: [228, 228, 230], index: 4, idx: [30, 30, 30], hand: 2, handC: [20, 20, 20], sec: [230, 80, 40], ticks: false)) }),
        ("Yeşil spor", "Analog", { analogSpec($0, A(bg: [20, 70, 50], bg2: [6, 30, 20], index: 0, idx: [230, 240, 220], hand: 0, handC: [230, 235, 225], sec: [250, 200, 40], lume: true, label: "SPOR", labelC: [200, 230, 200])) }),
        ("Okyanus mavisi", "Analog", { analogSpec($0, A(bg: [20, 80, 170], bg2: [6, 24, 70], index: 5, idx: [225, 230, 240], hand: 1, handC: [225, 230, 240], sec: [255, 255, 255], ring: [200, 210, 230])) }),
        ("Bauhaus", "Analog", { bauhaus($0) }),
        ("Gece mavisi", "Analog", { analogSpec($0, A(bg: [16, 24, 60], bg2: [6, 8, 24], index: 1, idx: [226, 186, 110], hand: 1, handC: [226, 186, 110], sec: [226, 186, 110], label: "GECE", labelC: [200, 170, 110])) }),
        ("Bordo", "Analog", { analogSpec($0, A(bg: [110, 20, 36], bg2: [50, 6, 14], index: 2, idx: [240, 200, 180], hand: 0, handC: [240, 200, 180], sec: [255, 230, 210])) }),
        ("Kırmızı yarış", "Analog", { analogSpec($0, A(bg: [26, 26, 28], bg2: [10, 10, 12], index: 2, idx: [255, 255, 255], hand: 0, handC: [240, 240, 240], sec: [240, 40, 40], ring: [240, 40, 40], label: "YARIŞ", labelC: [240, 40, 40])) }),
        ("Radar", "Analog", { radar($0) }),
        // Araba
        ("Plaka", "Araba", { plate($0) }),
        ("Klasik otomobil", "Araba", { analogSpec($0, A(bg: [240, 232, 210], bg2: [200, 190, 166], index: 2, idx: [40, 30, 30], hand: 2, handC: [30, 30, 30], sec: [200, 40, 30], ring: [150, 150, 160], label: "km/s", labelC: [90, 80, 70])) }),
        ("Kontrol paneli", "Araba", { dashboard($0) }),
        ("Vites", "Araba", { gear($0) }),
        ("Karbon", "Araba", { carbon($0) }),
        // Doğa
        ("Lavanta", "Doğa", { lavender($0) }),
        ("Sonbahar", "Doğa", { autumn($0) }),
        ("Kiraz çiçeği", "Doğa", { sakura($0) }),
        ("Göl yansıması", "Doğa", { lake($0) }),
        ("Tropik", "Doğa", { tropic($0) }),
        ("Kamp", "Doğa", { camp($0) }),
        // Uzay
        ("Nebula", "Uzay", { nebula($0) }),
        ("Satürn", "Uzay", { saturn($0) }),
        ("Tutulma", "Uzay", { eclipse($0) }),
        ("Mars", "Uzay", { mars($0) }),
        // Canlı hava
        ("Hava minimal", "Canlı hava", { wxMinimal($0) }),
        ("Hava şeridi", "Canlı hava", { wxStrip($0) }),
        ("Hava gece", "Canlı hava", { wxNight($0) }),
    ]

    static func rnd(_ seed: inout UInt64) -> CGFloat {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((seed >> 33) % 10000) / 10000
    }

    static func uc(_ c: [Double], _ a: CGFloat = 1) -> UIColor { col(c[0], c[1], c[2], a) }

    // MARK: Dijital

    static func synthwave(_ s: Design) -> Renderer.Layout {
        let bg = rows([20, 6, 50], [255, 60, 150], 300)
        let c = bg.ctx
        // çizgili güneş
        let sc = CGPoint(x: CX, y: 250), sr: CGFloat = 110
        c.saveGState()
        c.addEllipse(in: CGRect(x: sc.x - sr, y: sc.y - sr, width: 2 * sr, height: 2 * sr)); c.clip()
        for y in Int(sc.y - sr)..<Int(sc.y + sr) {
            let k = CGFloat(y - Int(sc.y - sr)) / (2 * sr)
            let gap = k > 0.45 && Int((k - 0.45) * 40) % 3 == 0
            c.setFillColor((gap ? UIColor.clear : col(255, 230 - 160 * Double(k), 80 + 40 * Double(k))).cgColor)
            if !gap { c.fill(CGRect(x: sc.x - sr, y: CGFloat(y), width: 2 * sr, height: 1)) }
        }
        c.restoreGState()
        // ızgara zemin
        c.setFillColor(col(20, 4, 40).cgColor); c.fill(CGRect(x: 0, y: 300, width: W, height: H - 300))
        c.setStrokeColor(col(255, 60, 200).cgColor); c.setLineWidth(2)
        for i in -10...10 { c.move(to: CGPoint(x: CGFloat(CX) + CGFloat(i) * 6, y: 300)); c.addLine(to: CGPoint(x: CGFloat(CX) + CGFloat(i) * 90, y: CGFloat(H))); c.strokePath() }
        var y: CGFloat = 304, d: CGFloat = 6
        while y < CGFloat(H) { c.move(to: CGPoint(x: 0, y: y)); c.addLine(to: CGPoint(x: CGFloat(W), y: y)); c.strokePath(); y += d; d *= 1.35 }
        var L = Renderer.Layout(bg: bg)
        let ck = clk(0, max(100, min(140, s.size)), W - 60, col(120, 240, 255), col(255, 120, 230), glow: col(255, 60, 200))
        putClock(&L, ck, 30)
        date(&L, s, 30 + ck.dh + 6, col(120, 240, 255))
        battery(&L, s, CX - 46, H - 60, col(120, 240, 255))
        return L
    }

    static func paper(_ s: Design) -> Renderer.Layout {
        let bg = rows([246, 241, 230], [232, 224, 206])
        let c = bg.ctx
        c.setStrokeColor(col(200, 60, 50, 0.7).cgColor); c.setLineWidth(2)
        c.move(to: CGPoint(x: 54, y: 0)); c.addLine(to: CGPoint(x: 54, y: H)); c.strokePath()
        c.setStrokeColor(col(150, 180, 220, 0.5).cgColor); c.setLineWidth(1)
        var y = 60
        while y < H { c.move(to: CGPoint(x: 0, y: y)); c.addLine(to: CGPoint(x: W, y: y)); c.strokePath(); y += 34 }
        var L = Renderer.Layout(bg: bg)
        let ink = col(30, 34, 60)
        let ck = clk(5, max(110, min(160, s.size)), W - 90, ink, ink)
        putClock(&L, ck, (H - ck.dh) / 2 - 20, x: 54 + (W - 54 - (4 * ck.dw + ck.cw)) / 2)
        if s.date { Templates.date(&L, s, 5, (W + 54) / 2, (H + ck.dh) / 2, 24, center: true, dayColor: col(200, 60, 50)) }
        battery(&L, s, W - 110, 18, ink)
        return L
    }

    static func stacked(_ s: Design) -> Renderer.Layout {
        let bg = rows([12, 12, 16], [4, 4, 6])
        var L = Renderer.Layout(bg: bg)
        let acc = Renderer.ui(s)
        let hc = clk(0, 210, W - 60, .white, col(220, 220, 230))
        let mc = clk(0, 210, W - 60, acc, acc)
        let t = Templates.now()
        let x = (W - 2 * hc.dw) / 2
        L.items.append(Renderer.Item(6, hc.hd, x, 18, type: DataType.hour, dw: hc.dw, dh: hc.dh, sample: t.h, pad2: true))
        L.items.append(Renderer.Item(6, mc.hd, x, 18 + hc.dh - 10, type: DataType.minute, dw: mc.dw, dh: mc.dh, sample: t.m, pad2: true))
        battery(&L, s, W - 104, H - 44)
        if s.date { Templates.date(&L, s, Templates.smallFont(s), 24, H - 86, 22, center: false) }
        return L
    }

    static func split(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let acc = Renderer.ui(s)
        bg.ctx.setFillColor(acc.cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H / 2))
        bg.ctx.setFillColor(col(14, 14, 18).cgColor); bg.ctx.fill(CGRect(x: 0, y: H / 2, width: W, height: H - H / 2))
        var L = Renderer.Layout(bg: bg)
        let top = clk(1, 150, W - 60, col(14, 14, 18), col(14, 14, 18))
        let bot = clk(1, 150, W - 60, .white, .white)
        let t = Templates.now()
        let x = (W - 2 * top.dw) / 2
        L.items.append(Renderer.Item(6, top.hd, x, H / 2 - top.dh - 14, type: DataType.hour, dw: top.dw, dh: top.dh, sample: t.h, pad2: true))
        L.items.append(Renderer.Item(6, bot.hd, x, H / 2 + 14, type: DataType.minute, dw: bot.dw, dh: bot.dh, sample: t.m, pad2: true))
        battery(&L, s, W - 104, H - 44)
        return L
    }

    static func glass(_ s: Design) -> Renderer.Layout {
        let b = Bitmap(W, H)
        let n = Themes.Fbm(220, 2, 131)
        let a = Renderer.colors[min(s.color, Renderer.colors.count - 1)].map { Double($0) }
        Themes.paint(b) { x, y in
            let v = n.at(x, y)
            return Themes.lerp([a[0] * 0.5, a[1] * 0.5, a[2] * 0.5], [255 - a[0] * 0.3, 160, a[2]], v)
        }
        let card = CGRect(x: 30, y: 130, width: W - 60, height: 230)
        b.ctx.setFillColor(UIColor(white: 1, alpha: 0.16).cgColor)
        b.ctx.addPath(UIBezierPath(roundedRect: card, cornerRadius: 34).cgPath); b.ctx.fillPath()
        b.ctx.setStrokeColor(UIColor(white: 1, alpha: 0.45).cgColor); b.ctx.setLineWidth(2)
        b.ctx.addPath(UIBezierPath(roundedRect: card, cornerRadius: 34).cgPath); b.ctx.strokePath()
        var L = Renderer.Layout(bg: b)
        let ck = clk(s.font, 120, Int(card.width) - 40, .white, UIColor(white: 0.92, alpha: 1))
        putClock(&L, ck, Int(card.midY) - ck.dh / 2 - 18)
        date(&L, s, Int(card.midY) + ck.dh / 2 - 6, .white)
        battery(&L, s, CX - 46, H - 70)
        return L
    }

    static func pastel(_ s: Design) -> Renderer.Layout {
        let b = Bitmap(W, H)
        let n = Themes.Fbm(160, 2, 141), m = Themes.Fbm(140, 2, 142)
        Themes.paint(b) { x, y in
            let p = Themes.lerp([255, 214, 224], [200, 220, 255], n.at(x, y))
            return Themes.lerp(p, [214, 255, 230], m.at(x, y) * 0.6)
        }
        var L = Renderer.Layout(bg: b)
        let ink = col(70, 60, 90)
        let ck = clk(2, max(110, min(160, s.size)), W - 60, ink, col(110, 90, 140))
        putClock(&L, ck, (H - ck.dh) / 2 - 20)
        date(&L, s, (H + ck.dh) / 2 + 2, col(200, 90, 130))
        battery(&L, s, CX - 46, H - 64, ink)
        return L
    }

    static func contrast(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(col(255, 214, 0).cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        bg.ctx.setFillColor(UIColor.black.cgColor)
        poly(bg.ctx, [(0, CGFloat(H) * 0.62), (CGFloat(W), CGFloat(H) * 0.44), (CGFloat(W), CGFloat(H)), (0, CGFloat(H))], .black)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(1, 140, W - 50, .black, .black)
        putClock(&L, ck, 70)
        if s.date { Templates.date(&L, s, 1, W / 2, H - 120, 28, center: true, dayColor: col(255, 214, 0)) }
        battery(&L, s, CX - 46, H - 60, col(255, 214, 0))
        return L
    }

    static func stripes(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        let cols: [[Double]] = [[255, 90, 90], [255, 170, 60], [250, 220, 80], [90, 210, 140], [70, 160, 255], [150, 110, 255]]
        let sw = W / cols.count + 1
        for (i, cc) in cols.enumerated() { bg.ctx.setFillColor(uc(cc).cgColor); bg.ctx.fill(CGRect(x: i * sw, y: 0, width: sw, height: H)) }
        bg.ctx.setFillColor(UIColor(white: 0, alpha: 0.55).cgColor); bg.ctx.fill(CGRect(x: 0, y: 150, width: W, height: 200))
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, 130, W - 50, .white, .white)
        putClock(&L, ck, 250 - ck.dh / 2 - 12)
        date(&L, s, 250 + ck.dh / 2 - 8, .white)
        battery(&L, s, CX - 46, H - 50)
        return L
    }

    static func matrix(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        let f = Renderer.font(4, 16)
        var seed: UInt64 = 77
        let glyphs = Array("01アイウエオカキクケコ0123456789ABCDEF")
        var x: CGFloat = 4
        while x < CGFloat(W) {
            let len = Int(6 + rnd(&seed) * 22), y0 = rnd(&seed) * CGFloat(H) * 0.6
            for k in 0..<len {
                let a = CGFloat(k) / CGFloat(len)
                let g = String(glyphs[Int(rnd(&seed) * CGFloat(glyphs.count)) % glyphs.count])
                Renderer.drawText(bg, g, f, x, y0 + CGFloat(k) * 18, k == len - 1 ? col(200, 255, 200) : col(30, 200, 80, 0.25 + 0.6 * a))
            }
            x += 18
        }
        bg.ctx.setFillColor(UIColor(white: 0, alpha: 0.7).cgColor); bg.ctx.fill(CGRect(x: 0, y: 170, width: W, height: 170))
        var L = Renderer.Layout(bg: bg)
        let ck = clk(4, 120, W - 50, col(120, 255, 150), col(40, 200, 90), glow: col(0, 255, 80))
        putClock(&L, ck, 255 - ck.dh / 2 - 12)
        date(&L, s, 255 + ck.dh / 2 - 8, col(120, 255, 150), font: 4)
        return L
    }

    // MARK: Analog (parametreli)

    struct A {
        var bg: [Double], bg2: [Double]
        var index: Int          // 0 çubuk, 1 nokta, 2 rakam, 3 Roma, 4 yok, 5 çift çubuk
        var idx: [Double]
        var hand: Int           // 0 kılıç, 1 çubuk, 2 ince
        var handC: [Double]
        var sec: [Double]?
        var ticks = true
        var lume = false
        var ring: [Double]? = nil
        var label: String? = nil
        var labelC: [Double] = [200, 200, 200]
    }

    static func baton(_ w: Int, _ len: Int, _ tail: Int, _ c: UIColor) -> Bitmap {
        let b = Bitmap(w, len + tail)
        b.ctx.setFillColor(c.cgColor)
        b.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: w, height: len + tail), cornerRadius: CGFloat(w) / 2).cgPath); b.ctx.fillPath()
        return b
    }

    static func analogSpec(_ s: Design, _ a: A) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        for y in 0..<H {
            let d = abs(Double(y) - Double(CY)) / Double(CY)
            bg.ctx.setFillColor(uc(Themes.lerp(a.bg, a.bg2, d)).cgColor); bg.ctx.fill(CGRect(x: 0, y: y, width: W, height: 1))
        }
        let c = bg.ctx
        let ic = uc(a.idx)
        if let r = a.ring { c.setStrokeColor(uc(r).cgColor); c.setLineWidth(3); c.addEllipse(in: CGRect(x: CX - 196, y: CY - 196, width: 392, height: 392)); c.strokePath() }
        if a.ticks { ticks(c, 190, a.index == 4 ? 16 : 0, 7, ic, uc(a.idx, 0.5), 4, 1.5) }
        for i in 0..<12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            let x = CGFloat(CX) + dx * 160, y = CGFloat(CY) + dy * 160
            switch a.index {
            case 0, 5:
                let offs: [CGFloat] = a.index == 5 && i % 3 == 0 ? [-5, 5] : [0]
                for o in offs {
                    c.setStrokeColor(ic.cgColor); c.setLineWidth(i % 3 == 0 ? 7 : 5); c.setLineCap(.round)
                    c.move(to: CGPoint(x: CGFloat(CX) + dx * 182 - dy * o, y: CGFloat(CY) + dy * 182 + dx * o))
                    c.addLine(to: CGPoint(x: CGFloat(CX) + dx * (i % 3 == 0 ? 146 : 156) - dy * o, y: CGFloat(CY) + dy * (i % 3 == 0 ? 146 : 156) + dx * o)); c.strokePath()
                }
                if a.lume { c.setFillColor(col(230, 245, 210).cgColor); c.fillEllipse(in: CGRect(x: CGFloat(CX) + dx * 136 - 5, y: CGFloat(CY) + dy * 136 - 5, width: 10, height: 10)) }
            case 1: c.setFillColor(ic.cgColor); let r: CGFloat = i % 3 == 0 ? 11 : 7; c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
            case 2: text(bg, "\(i == 0 ? 12 : i)", 1, 38, ic, cx: CGFloat(CX) + dx * 150, cy: CGFloat(CY) + dy * 150)
            case 3:
                let rom = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
                text(bg, rom[i], 5, 34, ic, cx: CGFloat(CX) + dx * 150, cy: CGFloat(CY) + dy * 150)
            default: break
            }
        }
        if let l = a.label { text(bg, l, 2, 16, uc(a.labelC), cx: CGFloat(CX), cy: CGFloat(CY) - 64) }
        var L = Renderer.Layout(bg: bg)
        if s.date { Analog.dateWindow(&L, s, CX - 60, CY + 54) }
        let hc = uc(a.handC)
        let lume = a.lume ? col(230, 245, 210) : nil
        let hour: Bitmap, minute: Bitmap
        switch a.hand {
        case 1: hour = baton(12, 104, 18, hc); minute = baton(10, 160, 22, hc)
        case 2: hour = baton(6, 100, 14, hc); minute = baton(4, 166, 18, hc)
        default: hour = sword(22, 104, 20, hc, lume: lume); minute = sword(18, 158, 24, hc, lume: lume)
        }
        hands(&L, hour: hour, hourLen: 104 - (a.hand == 2 ? 4 : 0), minute: minute, minuteLen: a.hand == 2 ? 166 : (a.hand == 1 ? 160 : 158),
              second: a.sec.map { needle(168, 34, uc($0), 2) }, secondLen: 168, cap: uc(a.sec ?? a.handC))
        battery(&L, s, CX - 46, H - 40, uc(a.idx))
        return L
    }

    static func bauhaus(_ s: Design) -> Renderer.Layout {
        let bg = rows([236, 232, 224], [214, 208, 198])
        let c = bg.ctx
        let cs: [UIColor] = [col(220, 50, 40), col(30, 70, 160), col(240, 190, 30)]
        for i in 0..<12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            let x = CGFloat(CX) + dx * 160, y = CGFloat(CY) + dy * 160
            c.setFillColor(cs[i % 3].cgColor)
            if i % 3 == 0 { c.fill(CGRect(x: x - 12, y: y - 12, width: 24, height: 24)) } else { c.fillEllipse(in: CGRect(x: x - 9, y: y - 9, width: 18, height: 18)) }
        }
        poly(c, [(60, CGFloat(H) - 40), (140, CGFloat(H) - 40), (100, CGFloat(H) - 110)], cs[2])
        c.setFillColor(cs[1].cgColor); c.fill(CGRect(x: W - 120, y: 40, width: 80, height: 18))
        var L = Renderer.Layout(bg: bg)
        if s.date { Analog.dateWindow(&L, s, CX - 60, CY + 54) }
        hands(&L, hour: baton(14, 100, 16, col(20, 20, 24)), hourLen: 100, minute: baton(10, 160, 20, col(20, 20, 24)), minuteLen: 160,
              second: needle(168, 30, cs[0], 3), secondLen: 168, cap: cs[0])
        battery(&L, s, CX - 46, H - 40, col(30, 30, 34))
        return L
    }

    static func radar(_ s: Design) -> Renderer.Layout {
        let bg = rows([4, 20, 10], [0, 8, 4])
        let c = bg.ctx
        let g = col(60, 255, 120)
        c.setStrokeColor(g.withAlphaComponent(0.35).cgColor); c.setLineWidth(1.5)
        for r in stride(from: 50, through: 190, by: 35) { c.addEllipse(in: CGRect(x: CGFloat(CX - r), y: CGFloat(CY - r), width: CGFloat(2 * r), height: CGFloat(2 * r))); c.strokePath() }
        c.move(to: CGPoint(x: CX - 190, y: CY)); c.addLine(to: CGPoint(x: CX + 190, y: CY)); c.strokePath()
        c.move(to: CGPoint(x: CX, y: CY - 190)); c.addLine(to: CGPoint(x: CX, y: CY + 190)); c.strokePath()
        ticks(c, 190, 12, 5, g, g.withAlphaComponent(0.5), 3, 1)
        var seed: UInt64 = 9
        for _ in 0..<6 { let r = 40 + rnd(&seed) * 140, a = rnd(&seed) * 6.28; c.setFillColor(g.cgColor); c.fillEllipse(in: CGRect(x: CGFloat(CX) + cos(a) * r - 4, y: CGFloat(CY) + sin(a) * r - 4, width: 8, height: 8)) }
        var L = Renderer.Layout(bg: bg)
        let sweep = Bitmap(40, 190)
        for k in 0..<20 { sweep.ctx.setFillColor(g.withAlphaComponent(0.05 + CGFloat(k) * 0.02).cgColor); poly(sweep.ctx, [(20, 190), (CGFloat(k) * 1.0, 0), (CGFloat(k) * 1.0 + 2, 0)], g.withAlphaComponent(0.04 + CGFloat(k) * 0.025)) }
        hands(&L, hour: baton(8, 100, 10, g), hourLen: 100, minute: sweep, minuteLen: 190, second: nil, secondLen: 0, cap: g)
        battery(&L, s, CX - 46, H - 40, col(60, 255, 120))
        return L
    }

    // MARK: Araba

    static func plate(_ s: Design) -> Renderer.Layout {
        let bg = rows([40, 44, 52], [14, 16, 20])
        let c = bg.ctx
        let p = CGRect(x: 18, y: 160, width: W - 36, height: 150)
        c.setFillColor(UIColor.white.cgColor); c.addPath(UIBezierPath(roundedRect: p, cornerRadius: 14).cgPath); c.fillPath()
        c.setStrokeColor(UIColor.black.cgColor); c.setLineWidth(5); c.addPath(UIBezierPath(roundedRect: p.insetBy(dx: 5, dy: 5), cornerRadius: 10).cgPath); c.strokePath()
        c.setFillColor(col(20, 60, 170).cgColor); c.fill(CGRect(x: p.minX + 8, y: p.minY + 8, width: 46, height: p.height - 16))
        text(bg, "TR", 1, 22, .white, cx: p.minX + 31, cy: p.maxY - 34)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(1, 96, Int(p.width) - 100, .black, .black)
        putClock(&L, ck, Int(p.midY) - ck.dh / 2, x: Int(p.minX) + 62 + (Int(p.width) - 62 - (4 * ck.dw + ck.cw)) / 2)
        date(&L, s, Int(p.maxY) + 30, .white)
        battery(&L, s, CX - 46, 70)
        return L
    }

    static func dashboard(_ s: Design) -> Renderer.Layout {
        let bg = rows([24, 26, 32], [8, 8, 12])
        let c = bg.ctx
        var L = Renderer.Layout(bg: bg)
        let acc = col(60, 200, 255)
        let ck = clk(4, 70, W - 120, acc, acc, glow: acc.withAlphaComponent(0.7))
        putClock(&L, ck, 40)
        date(&L, s, 40 + ck.dh + 6, UIColor(white: 1, alpha: 0.8))
        // iki gösterge: pil ve nabız (seviye halkaları)
        for (i, (gauge, t, colr)) in [(Templates.gaugeBattery, 2, col(80, 220, 120)), (Templates.gaugeHeart, 1, col(255, 80, 90))].enumerated() {
            let size = 170, cx = i == 0 ? CX - 98 : CX + 98, cy = H - 140
            c.setFillColor(col(6, 6, 10).cgColor); c.fillEllipse(in: CGRect(x: cx - size / 2 - 6, y: cy - size / 2 - 6, width: size + 12, height: size + 12))
            L.items.append(Renderer.Item(5, Templates.ring(size, colr, UIColor(white: 1, alpha: 0.15)), cx - size / 2, cy - size / 2, type: gauge, sample: 7))
            L.items.append(Renderer.Item(4, [Renderer.icon(t, 30, colr)], cx - 15, cy - 26))
            let nd = Renderer.digitSet(Renderer.font(2, 26), .white, .white)
            L.items.append(Renderer.Item(6, nd.imgs, cx, cy + 10, type: t == 2 ? DataType.battery : DataType.heart, align: Align.center, dw: nd.w, dh: nd.h, sample: t == 2 ? 85 : 72))
        }
        if s.steps {
            let nd = Renderer.digitSet(Renderer.font(2, 22), .white, .white)
            L.items.append(Renderer.Item(4, [Renderer.icon(0, 22, col(60, 200, 255))], CX - 60, H - 36))
            L.items.append(Renderer.Item(6, nd.imgs, CX - 32, H - 36 + (22 - nd.h) / 2, type: DataType.steps, align: Align.left, dw: nd.w, dh: nd.h, sample: 6240))
        }
        return L
    }

    static func gear(_ s: Design) -> Renderer.Layout {
        let bg = rows([30, 30, 34], [10, 10, 12])
        let c = bg.ctx
        // vites topuzu deseni (H şeması)
        let ox: CGFloat = CGFloat(CX), oy: CGFloat = 360
        c.setStrokeColor(UIColor(white: 0.75, alpha: 1).cgColor); c.setLineWidth(8); c.setLineCap(.round)
        for x in [-70, 0, 70] as [CGFloat] { c.move(to: CGPoint(x: ox + x, y: oy - 60)); c.addLine(to: CGPoint(x: ox + x, y: oy + 60)); c.strokePath() }
        c.move(to: CGPoint(x: ox - 70, y: oy)); c.addLine(to: CGPoint(x: ox + 70, y: oy)); c.strokePath()
        let labels: [(String, CGFloat, CGFloat)] = [("1", -70, -84), ("2", -70, 84), ("3", 0, -84), ("4", 0, 84), ("5", 70, -84), ("R", 70, 84)]
        for l in labels { text(bg, l.0, 1, 26, l.0 == "R" ? col(240, 60, 50) : .white, cx: ox + l.1, cy: oy + l.2) }
        c.setFillColor(col(240, 60, 50).cgColor); c.fillEllipse(in: CGRect(x: ox - 12, y: oy - 12, width: 24, height: 24))
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, max(90, min(130, s.size)), W - 60, .white, col(210, 210, 220))
        putClock(&L, ck, 40)
        date(&L, s, 40 + ck.dh + 6, col(240, 60, 50))
        battery(&L, s, W - 110, H - 40)
        return L
    }

    static func carbon(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        for y in 0..<H {
            let v: Double = (y / 4) % 2 == 0 ? 26 : 18
            bg.ctx.setFillColor(col(v, v, v + 2).cgColor); bg.ctx.fill(CGRect(x: 0, y: y, width: W, height: 1))
        }
        let c = bg.ctx
        let red = col(230, 40, 40)
        c.setFillColor(red.cgColor); c.fill(CGRect(x: 0, y: 120, width: W, height: 6)); c.fill(CGRect(x: 0, y: H - 126, width: W, height: 6))
        var L = Renderer.Layout(bg: bg)
        let ck = clk(0, max(120, min(180, s.size + 20)), W - 40, .white, col(200, 200, 205), glow: red.withAlphaComponent(0.6))
        putClock(&L, ck, (H - ck.dh) / 2 - 10)
        date(&L, s, 132, red)
        battery(&L, s, CX - 46, H - 100)
        return L
    }

    // MARK: Doğa

    static func lavender(_ s: Design) -> Renderer.Layout {
        let bg = rows([120, 140, 220], [255, 200, 180], 280)
        let c = bg.ctx
        c.setFillColor(col(110, 80, 150).cgColor); c.fill(CGRect(x: 0, y: 280, width: W, height: H - 280))
        for i in -14...14 {
            let x0 = CGFloat(CX) + CGFloat(i) * 8, x1 = CGFloat(CX) + CGFloat(i) * 120
            poly(c, [(x0 - 2, 280), (x0 + 2, 280), (x1 + 26, CGFloat(H)), (x1 - 26, CGFloat(H))], col(150, 110, 210))
        }
        c.setFillColor(col(255, 240, 200).cgColor); c.fillEllipse(in: CGRect(x: 280, y: 200, width: 60, height: 60))
        return sceneFace(s, bg, clockY: 40, top: .white, bottom: col(250, 240, 255), dayCol: .white)
    }

    static func autumn(_ s: Design) -> Renderer.Layout {
        let bg = rows([255, 200, 140], [180, 90, 50])
        let c = bg.ctx
        var seed: UInt64 = 151
        c.setFillColor(col(70, 40, 30).cgColor)
        poly(c, [(CGFloat(CX) - 18, CGFloat(H)), (CGFloat(CX) + 18, CGFloat(H)), (CGFloat(CX) + 8, 300), (CGFloat(CX) - 8, 300)], col(70, 40, 30))
        let leaves: [UIColor] = [col(230, 90, 30), col(250, 160, 40), col(200, 50, 30), col(240, 200, 60)]
        for _ in 0..<220 {
            let a = rnd(&seed) * 6.28, r = rnd(&seed) * 170
            let x = CGFloat(CX) + cos(a) * r, y = 250 + sin(a) * r * 0.7
            c.setFillColor(leaves[Int(rnd(&seed) * 4) % 4].withAlphaComponent(0.9).cgColor)
            c.fillEllipse(in: CGRect(x: x - 9, y: y - 6, width: 18, height: 12))
        }
        for _ in 0..<40 { c.setFillColor(leaves[Int(rnd(&seed) * 4) % 4].cgColor); c.fillEllipse(in: CGRect(x: rnd(&seed) * CGFloat(W), y: 420 + rnd(&seed) * 80, width: 14, height: 8)) }
        return sceneFace(s, bg, clockY: 30, top: .white, bottom: col(255, 240, 220), dayCol: .white)
    }

    static func sakura(_ s: Design) -> Renderer.Layout {
        let bg = rows([250, 220, 230], [200, 220, 250])
        let c = bg.ctx
        var seed: UInt64 = 161
        c.setStrokeColor(col(80, 50, 50).cgColor); c.setLineCap(.round)
        func branch(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ l: CGFloat, _ w: CGFloat, _ d: Int) {
            let x2 = x + cos(a) * l, y2 = y + sin(a) * l
            c.setLineWidth(w); c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x2, y: y2)); c.strokePath()
            if d == 0 {
                for _ in 0..<5 { c.setFillColor(col(255, 170 + 40 * Double(rnd(&seed)), 200, 0.9).cgColor); c.fillEllipse(in: CGRect(x: x2 + rnd(&seed) * 30 - 15, y: y2 + rnd(&seed) * 30 - 15, width: 14, height: 14)) }
                return
            }
            branch(x2, y2, a - 0.4 - rnd(&seed) * 0.3, l * 0.72, w * 0.68, d - 1)
            branch(x2, y2, a + 0.3 + rnd(&seed) * 0.3, l * 0.68, w * 0.68, d - 1)
        }
        branch(CGFloat(W) + 10, 40, .pi * 0.85, 120, 16, 5)
        for _ in 0..<30 { c.setFillColor(col(255, 180, 210, 0.8).cgColor); c.fillEllipse(in: CGRect(x: rnd(&seed) * CGFloat(W), y: 250 + rnd(&seed) * 250, width: 10, height: 7)) }
        var L = Renderer.Layout(bg: bg)
        let ink = col(90, 50, 70)
        let ck = clk(5, max(100, min(150, s.size)), W - 60, ink, col(160, 70, 110))
        putClock(&L, ck, H - ck.dh - 90)
        date(&L, s, H - 80, col(200, 80, 130))
        battery(&L, s, 24, 20, ink)
        return L
    }

    static func lake(_ s: Design) -> Renderer.Layout {
        let b = Bitmap(W, H)
        let m = Themes.Fbm(90, 4, 171), w = Themes.Fbm(30, 2, 172)
        let horizon = 280.0
        let ridge = (0..<W).map { 190 + 110 * (m.at(Double($0), 0) - 0.5) }
        Themes.paint(b) { x, y in
            func sky(_ yy: Double) -> [Double] { Themes.lerp([30, 50, 110], [240, 150, 120], min(1, yy / horizon)) }
            let xi = Int(x)
            if y <= horizon { return y > ridge[xi] ? Themes.lerp([40, 40, 70], [24, 24, 44], (y - ridge[xi]) / 90) : sky(y) }
            let my = 2 * horizon - y + 6 * (w.at(x, y * 4) - 0.5)
            var c2 = my > ridge[xi] ? [36.0, 36, 64] : sky(max(0, my))
            c2 = [c2[0] * 0.78, c2[1] * 0.8, c2[2] * 0.88]
            return c2
        }
        return sceneFace(s, b, clockY: 30, top: .white, bottom: col(255, 230, 210), dayCol: .white)
    }

    static func tropic(_ s: Design) -> Renderer.Layout {
        let bg = layered([255, 110, 90], [255, 210, 120], skyH: 330, layers: [(340, 4, 60, [40, 120, 160], 181), (400, 6, 60, [20, 80, 120], 182)], sun: (205, 320, 60, [255, 240, 180]))
        let c = bg.ctx
        func palm(_ x: CGFloat, _ h: CGFloat, _ lean: CGFloat) {
            c.setStrokeColor(col(30, 20, 30).cgColor); c.setLineWidth(10); c.setLineCap(.round)
            let top = CGPoint(x: x + lean, y: CGFloat(H) - h)
            c.move(to: CGPoint(x: x, y: CGFloat(H))); c.addQuadCurve(to: top, control: CGPoint(x: x + lean * 0.2, y: CGFloat(H) - h * 0.5)); c.strokePath()
            for k in 0..<7 {
                let a = CGFloat(k) / 6 * .pi + .pi
                c.setLineWidth(7)
                c.move(to: top); c.addQuadCurve(to: CGPoint(x: top.x + cos(a) * 90, y: top.y + sin(a) * 40 + 30), control: CGPoint(x: top.x + cos(a) * 50, y: top.y + sin(a) * 50 - 10)); c.strokePath()
            }
        }
        palm(40, 320, 40); palm(370, 260, -30)
        return sceneFace(s, bg, clockY: 40, top: .white, bottom: col(255, 240, 220), dayCol: .white)
    }

    static func camp(_ s: Design) -> Renderer.Layout {
        let bg = rows([4, 8, 30], [30, 40, 80], 380)
        let c = bg.ctx
        Themes.stars(bg, 120, 191, maxY: 0.7)
        c.setFillColor(col(10, 14, 24).cgColor)
        poly(c, [(0, 390), (120, 330), (230, 380), (330, 320), (CGFloat(W), 370), (CGFloat(W), CGFloat(H)), (0, CGFloat(H))], col(10, 14, 24))
        poly(c, [(150, 460), (230, 360), (310, 460)], col(255, 160, 60))
        poly(c, [(205, 460), (230, 400), (255, 460)], col(255, 220, 140))
        c.setFillColor(col(255, 200, 80, 0.15).cgColor); c.fillEllipse(in: CGRect(x: 120, y: 380, width: 220, height: 120))
        return sceneFace(s, bg, clockY: 40, top: .white, bottom: col(220, 230, 255), dayCol: col(255, 190, 110))
    }

    // MARK: Uzay

    static func nebula(_ s: Design) -> Renderer.Layout {
        let b = Bitmap(W, H)
        let n = Themes.Fbm(150, 4, 201), m = Themes.Fbm(110, 4, 202), k = Themes.Fbm(200, 3, 203)
        Themes.paint(b) { x, y in
            let v = pow(Themes.cl((n.at(x, y) - 0.38) / 0.4), 1.4)
            let c1 = Themes.lerp([255, 60, 120], [60, 200, 255], m.at(x, y))
            let c2 = Themes.lerp(c1, [255, 200, 90], pow(k.at(x, y), 3))
            return [6 + c2[0] * v, 4 + c2[1] * v, 14 + c2[2] * v]
        }
        Themes.stars(b, 130, 204)
        return sceneFace(s, b, clockY: (H - 140) / 2, top: .white, bottom: col(240, 220, 255), dayCol: col(255, 180, 220))
    }

    static func saturn(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(col(2, 2, 8).cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        Themes.stars(bg, 120, 211)
        let c = bg.ctx
        let pc = CGPoint(x: 205, y: 330), pr: CGFloat = 95
        func ring(_ front: Bool) {
            c.saveGState()
            c.translateBy(x: pc.x, y: pc.y); c.rotate(by: -0.35); c.scaleBy(x: 1, y: 0.28)
            if front { c.clip(to: CGRect(x: -400, y: 0, width: 800, height: 400)) } else { c.clip(to: CGRect(x: -400, y: -400, width: 800, height: 400)) }
            for (r, a) in [(190.0, 0.5), (170.0, 0.8), (150.0, 0.6)] as [(CGFloat, CGFloat)] {
                c.setStrokeColor(col(230, 200, 150, a).cgColor); c.setLineWidth(16)
                c.addEllipse(in: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)); c.strokePath()
            }
            c.restoreGState()
        }
        ring(false)
        c.saveGState()
        c.addEllipse(in: CGRect(x: pc.x - pr, y: pc.y - pr, width: 2 * pr, height: 2 * pr)); c.clip()
        for y in Int(pc.y - pr)..<Int(pc.y + pr) {
            let k = Double(y - Int(pc.y - pr)) / Double(2 * pr)
            let band = 0.85 + 0.15 * sin(k * 40)
            c.setFillColor(col((220 - 60 * k) * band, (180 - 60 * k) * band, (120 - 40 * k) * band).cgColor)
            c.fill(CGRect(x: pc.x - pr, y: CGFloat(y), width: 2 * pr, height: 1))
        }
        c.restoreGState()
        ring(true)
        return sceneFace(s, bg, clockY: 40, top: .white, bottom: col(240, 220, 190), dayCol: col(230, 200, 150))
    }

    static func eclipse(_ s: Design) -> Renderer.Layout {
        let b = Bitmap(W, H)
        let n = Themes.Fbm(30, 3, 221)
        let cx = 205.0, cy = 220.0, r = 92.0
        Themes.paint(b) { x, y in
            let d = hypot(x - cx, y - cy)
            if d < r { return [2, 2, 4] }
            let a = atan2(y - cy, x - cx)
            let flare = 0.6 + 0.6 * n.at(cos(a) * 60 + 100, sin(a) * 60 + 100)
            let g = pow(Themes.cl(1 - (d - r) / (70 * flare)), 1.6)
            let ring = d < r + 4 ? 1.0 : 0
            let v = max(g, ring)
            return [4 + 250 * v, 4 + 230 * v, 10 + 200 * v * 0.9]
        }
        Themes.stars(b, 60, 222) { x, y in hypot(x - cx, y - cy) < 200 }
        return sceneFace(s, b, clockY: 340, top: .white, bottom: col(255, 230, 190), dayCol: col(255, 220, 160))
    }

    static func mars(_ s: Design) -> Renderer.Layout {
        let b = Bitmap(W, H)
        let n = Themes.Fbm(80, 4, 231), r = Themes.Fbm(60, 4, 232)
        let ridge = (0..<W).map { 330 + 50 * (r.at(Double($0), 0) - 0.5) }
        Themes.paint(b) { x, y in
            if y > ridge[Int(x)] {
                let v = n.at(x, y)
                return Themes.lerp([200, 90, 50], [110, 40, 24], min(1, (y - ridge[Int(x)]) / 150 + v * 0.4))
            }
            return Themes.lerp([60, 30, 30], [230, 150, 110], y / 330)
        }
        b.ctx.setFillColor(col(200, 210, 230).cgColor); b.ctx.fillEllipse(in: CGRect(x: 300, y: 70, width: 26, height: 26))
        return sceneFace(s, b, clockY: 40, top: .white, bottom: col(255, 220, 200), dayCol: col(255, 200, 170))
    }

    // MARK: Canlı hava (simge, sıcaklık ve durum yazısı saatin verisinden)

    static func wxParts(_ L: inout Renderer.Layout, _ s: Design, iconSize: Int, ix: Int, iy: Int, tempSize: CGFloat, tx: Int, ty: Int, wordSize: CGFloat, wx: Int?, wy: Int, color: UIColor = .white) {
        L.items.append(Renderer.Item(5, (0..<24).map { Weather.liveIcon($0, iconSize) }, ix, iy, type: Weather.typeIcon, sample: 11))
        let sf = Templates.smallFont(s)
        let td = Renderer.digitSet(Renderer.font(sf, tempSize), color, color)
        let units = Renderer.wordSet(Renderer.font(sf, tempSize * 0.5), ["°C", "°F"], color)
        let minus = Bitmap(td.w, td.h)
        minus.ctx.setFillColor(color.cgColor)
        minus.ctx.fill(CGRect(x: CGFloat(minus.w) * 0.15, y: CGFloat(td.h) * 0.46, width: CGFloat(minus.w) * 0.7, height: CGFloat(td.h) * 0.1))
        let temp = Renderer.Item(6, td.imgs, tx, ty, type: Weather.typeTemp, align: Align.right, dw: td.w, dh: td.h, sample: 24)
        temp.minus = minus
        L.items.append(temp)
        L.items.append(Renderer.Item(5, units.imgs, tx + 2, ty + 4, type: Weather.typeUnit, sample: 0))
        if let wxx = wx {
            let words = Renderer.wordSet(Renderer.font(sf, wordSize), Weather.liveNames, color)
            L.items.append(Renderer.Item(5, words.imgs, wxx - words.w / 2, wy, type: Weather.typeIcon, sample: 11))
        }
    }

    static func wxMinimal(_ s: Design) -> Renderer.Layout {
        let bg = rows([10, 10, 14], [0, 0, 0])
        var L = Renderer.Layout(bg: bg)
        wxParts(&L, s, iconSize: 150, ix: CX - 75, iy: 30, tempSize: 60, tx: CX + 30, ty: 190, wordSize: 26, wx: CX, wy: 262)
        let ck = clk(s.font, max(90, min(120, s.size)), W - 80, .white, UIColor(white: 0.85, alpha: 1))
        putClock(&L, ck, 310)
        date(&L, s, 310 + ck.dh + 6, Renderer.ui(s))
        battery(&L, s, CX - 46, H - 40)
        return L
    }

    static func wxStrip(_ s: Design) -> Renderer.Layout {
        let bg = rows([30, 40, 70], [10, 12, 24])
        bg.ctx.setFillColor(UIColor(white: 1, alpha: 0.1).cgColor)
        bg.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 16, y: H - 130, width: W - 32, height: 110), cornerRadius: 26).cgPath); bg.ctx.fillPath()
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, max(120, min(190, s.size + 30)), W - 40, .white, col(200, 220, 255))
        putClock(&L, ck, 70)
        date(&L, s, 70 + ck.dh + 10, col(150, 200, 255))
        wxParts(&L, s, iconSize: 80, ix: 30, iy: H - 120, tempSize: 46, tx: 230, ty: H - 108, wordSize: 22, wx: 310, wy: H - 112)
        battery(&L, s, W - 110, 16)
        return L
    }

    static func wxNight(_ s: Design) -> Renderer.Layout {
        let bg = rows([6, 10, 34], [20, 26, 60])
        Themes.stars(bg, 90, 251)
        var L = Renderer.Layout(bg: bg)
        wxParts(&L, s, iconSize: 90, ix: 24, iy: 24, tempSize: 54, tx: W - 70, ty: 40, wordSize: 22, wx: W - 110, wy: 108, color: col(220, 230, 255))
        let ck = clk(3, max(110, min(160, s.size)), W - 50, .white, col(180, 200, 255), glow: col(90, 120, 255))
        putClock(&L, ck, (H - ck.dh) / 2 + 20)
        date(&L, s, (H + ck.dh) / 2 + 26, col(180, 200, 255))
        battery(&L, s, CX - 46, H - 50, col(180, 200, 255))
        return L
    }
}
