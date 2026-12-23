import UIKit

/// Tema galerisi: kategorilere ayrılmış hazır kadranlar (eski şablonlar + yeni temalar). Design: Ali Kıyak
enum Gallery {
    static let W = FaceBuilder.W, H = FaceBuilder.H, CX = FaceBuilder.W / 2, CY = FaceBuilder.H / 2

    struct T: Identifiable { let name: String; let cat: String; let template: Int; var id: Int { template } }

    static let cats = ["Dijital", "Analog", "Canlı hava", "Hava saatli", "Hava tarzı", "Hava denemesi", "Sade gökyüzü", "Yeni Apple tarzı", "Yeni Apple tarzı 2", "Yeni Apple tarzı 3", "Yeni Apple tarzı 4", "Yeni Apple tarzı 5", "Yeni Apple tarzı 6", "Yeni Apple tarzı 7", "Çelik kordon", "Apple tarzı", "Huawei tarzı", "Samsung tarzı", "Garmin tarzı", "Amazfit tarzı", "Xiaomi tarzı", "Fitbit tarzı", "Spor", "Araba", "Doğa", "Uzay"]
    /// Yeni temalar: şablon numarası 100 + sıra
    static let newNames = ["Neon tabela", "Terminal", "Retro LCD", "Dalgıç", "Lüks altın", "Pilot",
                           "Hız göstergesi", "Devir saati", "Yarış", "Gece sürüşü", "Yakıt",
                           "Okyanus", "Orman", "Çöl", "Karlı dağ", "Ay", "Galaksi"]

    static let all: [T] = base + (extra + extra2 + extra3 + extra4 + extra5 + extra6 + extra7 + extra8 + extra9 + extra10 + extra11 + extra12 + extra13 + extra14 + extra15 + extra16 + extra17 + extra18 + extra19 + extra20 + extra21 + extra22 + extra23 + extra24 + extra25 + extra26 + extra27 + extra28 + extra29 + extra30 + extra31 + extra32 + extra33 + extra34 + extra35 + extra36 + extra37 + extra38).enumerated().map { T(name: $0.element.0, cat: $0.element.1, template: 117 + $0.offset) }
    static let base: [T] = [
        T(name: "Neon tabela", cat: "Dijital", template: 100), T(name: "Terminal", cat: "Dijital", template: 101),
        T(name: "Retro LCD", cat: "Dijital", template: 102), T(name: "Mermer", cat: "Dijital", template: 16),
        T(name: "Klasik", cat: "Dijital", template: 0), T(name: "Modüler", cat: "Dijital", template: 1),
        T(name: "Dev rakam", cat: "Dijital", template: 2), T(name: "Halka", cat: "Dijital", template: 3),
        T(name: "Minimal", cat: "Dijital", template: 4), T(name: "Gradyan rakam", cat: "Dijital", template: 8),
        T(name: "Dalgıç", cat: "Analog", template: 103), T(name: "Lüks altın", cat: "Analog", template: 104),
        T(name: "Pilot", cat: "Analog", template: 105), T(name: "Analog", cat: "Analog", template: 5),
        T(name: "Analog spor", cat: "Analog", template: 6), T(name: "Karma", cat: "Analog", template: 7),
        T(name: "Canlı bulut", cat: "Canlı hava", template: 13), T(name: "Gökyüzü", cat: "Canlı hava", template: 10),
        T(name: "Hava kadranı", cat: "Canlı hava", template: 12), T(name: "Süper Hava", cat: "Canlı hava", template: 11),
        T(name: "Hava durumu", cat: "Canlı hava", template: 9),
        T(name: "Hız göstergesi", cat: "Araba", template: 106), T(name: "Devir saati", cat: "Araba", template: 107),
        T(name: "Yarış", cat: "Araba", template: 108), T(name: "Gece sürüşü", cat: "Araba", template: 109),
        T(name: "Yakıt", cat: "Araba", template: 110),
        T(name: "Okyanus", cat: "Doğa", template: 111), T(name: "Orman", cat: "Doğa", template: 112),
        T(name: "Çöl", cat: "Doğa", template: 113), T(name: "Karlı dağ", cat: "Doğa", template: 114),
        T(name: "Kutup ışıkları", cat: "Doğa", template: 14), T(name: "Gün batımı", cat: "Doğa", template: 15),
        T(name: "Kozmos", cat: "Uzay", template: 17), T(name: "Ay", cat: "Uzay", template: 115),
        T(name: "Galaksi", cat: "Uzay", template: 116)]

    static func name(_ template: Int) -> String? { all.first { $0.template == template }?.name }

    // MARK: yardımcılar

    static func col(_ r: Double, _ g: Double, _ b: Double, _ a: CGFloat = 1) -> UIColor { UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: a) }

    static func rows(_ top: [Double], _ bot: [Double], _ h: Int = FaceBuilder.H) -> Bitmap {
        let b = Bitmap(W, H)
        for y in 0..<H {
            let k = min(1, Double(y) / Double(max(1, h - 1)))
            b.ctx.setFillColor(col(top[0] + (bot[0] - top[0]) * k, top[1] + (bot[1] - top[1]) * k, top[2] + (bot[2] - top[2]) * k).cgColor)
            b.ctx.fill(CGRect(x: 0, y: y, width: W, height: 1))
        }
        return b
    }

    static func poly(_ c: CGContext, _ pts: [(CGFloat, CGFloat)], _ color: UIColor) {
        guard let f = pts.first else { return }
        c.setFillColor(color.cgColor)
        c.move(to: CGPoint(x: f.0, y: f.1))
        for p in pts.dropFirst() { c.addLine(to: CGPoint(x: p.0, y: p.1)) }
        c.closePath(); c.fillPath()
    }

    /// Belirli renkli (isteğe bağlı parlamalı) saat rakamları
    static func clk(_ fontIdx: Int, _ targetH: Int, _ maxW: Int, _ top: UIColor, _ bottom: UIColor, glow: UIColor? = nil, colon: UIColor? = nil) -> Templates.Clock {
        var f = Renderer.font(fontIdx, 100)
        var ts = 100 * CGFloat(targetH) * 0.92 / max(1, Renderer.glyphHeight(f, "0"))
        let g = glow == nil ? 0 : 8
        for _ in 0..<6 {
            f = Renderer.font(fontIdx, ts)
            var mw: CGFloat = 0
            for i in 0..<10 { mw = max(mw, Renderer.advance(f, String(i))) }
            let dw = ceil(mw) + 4 + CGFloat(2 * g), cw = ceil(Renderer.advance(f, ":")) + 10
            if 4 * dw + cw <= CGFloat(maxW) { break }
            ts *= CGFloat(maxW) / (4 * dw + cw)
        }
        f = Renderer.font(fontIdx, ts)
        let zh = Renderer.glyphHeight(f, "0")
        var mw: CGFloat = 0
        for i in 0..<10 { mw = max(mw, Renderer.advance(f, String(i))) }
        let dw = Int(ceil(mw)) + 4 + 2 * g, dh = Int(ceil(zh)) + 8 + 2 * g
        let base = (CGFloat(dh) + zh) / 2
        func glyph(_ t: String, _ w: Int, _ c1: UIColor, _ c2: UIColor, _ yAdj: CGFloat = 0) -> Bitmap {
            let b = Bitmap(w, dh)
            if let gl = glow {
                b.ctx.setShadow(offset: .zero, blur: 10, color: gl.cgColor)
                Renderer.drawText(b, t, f, (CGFloat(w) - Renderer.advance(f, t)) / 2, base + yAdj, c1)
                b.ctx.setShadow(offset: .zero, blur: 0, color: nil)
            }
            let o = Bitmap(w, dh)
            Renderer.drawText(o, t, f, (CGFloat(w) - Renderer.advance(f, t)) / 2, base + yAdj, .white)
            Renderer.tint(o, c1, c2)
            b.draw(o, 0, 0)
            return b
        }
        let digits = (0..<10).map { glyph(String($0), dw, top, bottom) }
        let cw = Int(ceil(Renderer.advance(f, ":"))) + 10 + 2 * g
        let cc = colon ?? top
        let colonImg = glyph(":", cw, cc, colon ?? bottom, -CGFloat(dh) * 0.04)
        return Templates.Clock(hd: digits, md: digits, colon: colonImg, dw: dw, dh: dh, cw: cw)
    }

    static func putClock(_ L: inout Renderer.Layout, _ c: Templates.Clock, _ y: Int, x: Int? = nil) {
        Templates.hhmm(&L, c, x ?? (W - (4 * c.dw + c.cw)) / 2, y)
    }

    /// Bilgi satırı: ayarlarda açık olan adım, nabız ve pil yan yana. x, y: eski pil konumu (satır onun ortasına hizalanır)
    static func battery(_ L: inout Renderer.Layout, _ s: Design, _ x: Int, _ y: Int, _ color: UIColor = .white) {
        let sf = Templates.smallFont(s)
        var parts: [(icon: Int, type: Int, digits: Int, sample: Int)] = []
        if s.steps { parts.append((0, DataType.steps, 5, 6240)) }
        if s.heart { parts.append((1, DataType.heart, 3, 72)) }
        if s.battery { parts.append((2, DataType.battery, 3, 85)) }
        // köşeler yuvarlak: üst ve alt kenara yakın satırları içeri çek
        let edge = (y < 90 || y > H - 110) ? 40 : 8
        // sığan en büyük boyutu seç
        var size: CGFloat = 30
        var nd = Renderer.digitSet(Renderer.font(sf, size), color, color)
        var pct = Renderer.textImage(Renderer.font(sf, size * 0.75), "%", color)
        var iconW = 28, gap = 5, sep = 14, linkH = 20
        let addWx = s.showWeather && !hasWeather(L)
        func total() -> Int {
            let w = parts.map { iconW + gap + $0.digits * nd.w + ($0.icon == 2 ? pct.w : 0) }.reduce(0, +)
            let wxW = addWx ? Int(size * 1.35) + 4 + 2 * nd.w + Int(size * 0.9) + sep : 0
            return w + sep * max(0, parts.count - 1) + (s.showLink ? Renderer.linkIcons(linkH)[0].w + sep : 0) + wxW
        }
        while size > 20 && total() > W - 2 * edge {
            size -= 2
            nd = Renderer.digitSet(Renderer.font(sf, size), color, color)
            pct = Renderer.textImage(Renderer.font(sf, size * 0.75), "%", color)
            iconW = Int(size * 0.92); linkH = Int(size * 0.66); sep = size > 24 ? 14 : 12
        }
        let linkIc = Renderer.linkIcons(linkH)
        guard !parts.isEmpty else {
            if s.showLink { L.items.append(Renderer.Item(5, linkIc, x + 46 - linkIc[0].w / 2, y + 4, type: Renderer.typeLink, sample: 1)) }
            return
        }
        let widths = parts.map { iconW + gap + $0.digits * nd.w + ($0.icon == 2 ? pct.w : 0) }
        let tot = total()
        // satırın dikey ortası eskisiyle aynı kalsın
        let yy = y + 11 - nd.h / 2
        var px = min(max(edge, x + 46 - tot / 2), W - edge - tot)
        if s.showLink {
            L.items.append(Renderer.Item(5, linkIc, px, yy + (nd.h - linkIc[0].h) / 2, type: Renderer.typeLink, sample: 1))
            px += linkIc[0].w + sep
        }
        if addWx {
            let iz = Int(size * 1.35)
            let w = weatherChip(&L, right: px + iz + 4 + 2 * nd.w, y: yy, size: size, color: color)
            px += w + sep
        }
        for (i, p) in parts.enumerated() {
            let ic = p.icon == 1 ? col(255, 90, 100) : color
            L.items.append(Renderer.Item(4, [Renderer.icon(p.icon, iconW, ic)], px, yy + (nd.h - iconW) / 2))
            let nx = px + iconW + gap
            if p.icon == 2 {
                Templates.pctNumber(&L, nd, pct, nx + p.digits * nd.w, yy, p.type, p.sample)
            } else {
                L.items.append(Renderer.Item(6, nd.imgs, nx, yy, type: p.type, align: Align.left, dw: nd.w, dh: nd.h, sample: p.sample))
            }
            px += widths[i] + sep
        }
    }

    static func date(_ L: inout Renderer.Layout, _ s: Design, _ y: Int, _ day: UIColor, size: CGFloat = 24, font: Int? = nil) {
        guard s.date else { return }
        Templates.date(&L, s, font ?? Templates.smallFont(s), W / 2, y, size, center: true, dayColor: day)
    }

    /// Kılıç biçimli ibre; dönme noktası (w/2, len)
    static func sword(_ w: Int, _ len: Int, _ tail: Int, _ color: UIColor, lume: UIColor? = nil) -> Bitmap {
        let b = Bitmap(w, len + tail)
        let fw = CGFloat(w), fl = CGFloat(len)
        poly(b.ctx, [(fw / 2, 0), (fw, fl * 0.18), (fw * 0.78, fl), (fw * 0.5, fl + CGFloat(tail)), (fw * 0.22, fl), (0, fl * 0.18)], color)
        if let l = lume { poly(b.ctx, [(fw / 2, fl * 0.12), (fw * 0.72, fl * 0.24), (fw * 0.6, fl * 0.8), (fw * 0.4, fl * 0.8), (fw * 0.28, fl * 0.24)], l) }
        return b
    }

    static func needle(_ len: Int, _ tail: Int, _ color: UIColor, _ w: CGFloat = 6) -> Bitmap {
        let b = Bitmap(Int(w) + 4, len + tail)
        let fw = CGFloat(b.w)
        poly(b.ctx, [(fw / 2, 0), (fw / 2 + w / 2, CGFloat(len)), (fw / 2 + w / 2, CGFloat(len + tail)), (fw / 2 - w / 2, CGFloat(len + tail)), (fw / 2 - w / 2, CGFloat(len))], color)
        return b
    }

    static func hands(_ L: inout Renderer.Layout, hour: Bitmap, hourLen: Int, minute: Bitmap, minuteLen: Int, second: Bitmap?, secondLen: Int, cap: UIColor) {
        let cal = Calendar(identifier: .gregorian), d = Date()
        let h = cal.component(.hour, from: d) % 12, m = cal.component(.minute, from: d), sc = cal.component(.second, from: d)
        Analog.addHand(&L, hour, hour.w / 2, hourLen, DataType.handHour, h * 30 + m / 2)
        Analog.addHand(&L, minute, minute.w / 2, minuteLen, DataType.handMinute, m * 6)
        if let s2 = second { Analog.addHand(&L, s2, s2.w / 2, secondLen, DataType.handSecond, sc * 6) }
        let capB = Bitmap(20, 20)
        capB.ctx.setFillColor(cap.cgColor); capB.ctx.fillEllipse(in: CGRect(x: 0, y: 0, width: 20, height: 20))
        capB.ctx.setFillColor(UIColor(white: 0.1, alpha: 1).cgColor); capB.ctx.fillEllipse(in: CGRect(x: 7, y: 7, width: 6, height: 6))
        L.items.append(Renderer.Item(4, [capB], CX - 10, CY - 10))
    }

    static func ang(_ deg: CGFloat) -> (CGFloat, CGFloat) { let a = deg * .pi / 180; return (sin(a), -cos(a)) }

    static func ticks(_ c: CGContext, _ r: CGFloat, _ lenBig: CGFloat, _ lenSmall: CGFloat, _ big: UIColor, _ small: UIColor, _ wBig: CGFloat = 5, _ wSmall: CGFloat = 2) {
        c.setLineCap(.round)
        for i in 0..<60 {
            let (dx, dy) = ang(CGFloat(i) * 6)
            let isBig = i % 5 == 0
            let l = isBig ? lenBig : lenSmall
            if l <= 0 { continue }
            c.setStrokeColor((isBig ? big : small).cgColor); c.setLineWidth(isBig ? wBig : wSmall)
            c.move(to: CGPoint(x: CGFloat(CX) + dx * r, y: CGFloat(CY) + dy * r))
            c.addLine(to: CGPoint(x: CGFloat(CX) + dx * (r - l), y: CGFloat(CY) + dy * (r - l)))
            c.strokePath()
        }
    }

    static func text(_ b: Bitmap, _ t: String, _ font: Int, _ size: CGFloat, _ color: UIColor, cx: CGFloat, cy: CGFloat) {
        let f = Renderer.font(font, size)
        let gb = Renderer.glyphBounds(f, t)
        Renderer.drawText(b, t, f, cx - Renderer.advance(f, t) / 2, cy + gb.height / 2, color)
    }

    // MARK: kadranlar

    static func layout(_ s: Design, _ k: Int) -> Renderer.Layout {
        switch k {
        case 0: return neon(s)
        case 1: return terminal(s)
        case 2: return lcd(s)
        case 3: return diver(s)
        case 4: return gold(s)
        case 5: return pilot(s)
        case 6: return speedo(s, tacho: false)
        case 7: return speedo(s, tacho: true)
        case 8: return race(s)
        case 9: return nightDrive(s)
        case 10: return fuel(s)
        case 11: return ocean(s)
        case 12: return forest(s)
        case 13: return desert(s)
        case 14: return snowPeak(s)
        case 15: return moon(s)
        case 16: return galaxy(s)
        default: let e = extra + extra2 + extra3 + extra4 + extra5 + extra6 + extra7 + extra8 + extra9 + extra10 + extra11 + extra12 + extra13 + extra14 + extra15 + extra16 + extra17 + extra18 + extra19 + extra20 + extra21 + extra22 + extra23 + extra24 + extra25 + extra26 + extra27 + extra28 + extra29 + extra30 + extra31 + extra32 + extra33 + extra34 + extra35 + extra36 + extra37 + extra38
            let entry = e[min(k - 17, e.count - 1)]
            Renderer.appleFonts = entry.1 == catNewApple || entry.1 == catNewApple2 || entry.1 == catNewApple3 || entry.1 == catNewApple4 || entry.1 == catNewApple5 || entry.1 == catNewApple6 || entry.1 == catSteel || entry.1 == catNewApple7 || entry.1 == catHava || entry.1 == catHavaDeneme || entry.1 == catSade
            defer { Renderer.appleFonts = false }
            return entry.2(s)
        }
    }

    static func neon(_ s: Design) -> Renderer.Layout {
        let bg = rows([18, 10, 30], [6, 6, 14])
        let c = bg.ctx
        c.setShadow(offset: .zero, blur: 14, color: col(255, 60, 170).cgColor)
        c.setStrokeColor(col(255, 120, 200).cgColor); c.setLineWidth(4)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: 26, y: 26, width: W - 52, height: H - 52), cornerRadius: 40).cgPath); c.strokePath()
        c.setShadow(offset: .zero, blur: 0, color: nil)
        var L = Renderer.Layout(bg: bg)
        let ck = clk(3, max(110, min(160, s.size)), W - 80, col(180, 250, 255), col(120, 230, 255), glow: col(0, 220, 255), colon: col(255, 120, 200))
        putClock(&L, ck, (H - ck.dh) / 2 - 20)
        date(&L, s, (H + ck.dh) / 2 + 4, col(255, 120, 200))
        battery(&L, s, CX - 46, H - 80, col(180, 250, 255))
        return L
    }

    static func terminal(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        for y in 0..<H {
            bg.ctx.setFillColor((y % 3 == 0 ? col(6, 16, 8) : col(0, 4, 0)).cgColor)
            bg.ctx.fill(CGRect(x: 0, y: y, width: W, height: 1))
        }
        let green = col(60, 255, 120)
        Templates.label(bg, "ali@ks-pro:~$ saat", 4, 22, green, 24, 30)
        Templates.label(bg, "> sistem hazır", 4, 20, col(60, 255, 120, 0.6), 24, CGFloat(H - 70))
        bg.ctx.setFillColor(green.cgColor); bg.ctx.fill(CGRect(x: 200, y: H - 66, width: 12, height: 22))
        var L = Renderer.Layout(bg: bg)
        let ck = clk(4, max(100, min(150, s.size)), W - 50, green, col(30, 200, 90), glow: col(0, 255, 90, 0.8))
        putClock(&L, ck, (H - ck.dh) / 2 - 20)
        date(&L, s, (H + ck.dh) / 2 + 4, green, font: 4)
        battery(&L, s, W - 120, 26, green)
        return L
    }

    static func lcd(_ s: Design) -> Renderer.Layout {
        let bg = rows([40, 44, 40], [22, 24, 22])
        let c = bg.ctx
        let panel = CGRect(x: 22, y: 110, width: W - 44, height: 230)
        c.setFillColor(col(152, 172, 122).cgColor)
        c.addPath(UIBezierPath(roundedRect: panel, cornerRadius: 18).cgPath); c.fillPath()
        c.setStrokeColor(col(70, 80, 60).cgColor); c.setLineWidth(4)
        c.addPath(UIBezierPath(roundedRect: panel.insetBy(dx: 2, dy: 2), cornerRadius: 16).cgPath); c.strokePath()
        var L = Renderer.Layout(bg: bg)
        let dark = col(34, 44, 26)
        let ck = clk(4, 120, Int(panel.width) - 40, dark, dark)
        let y = Int(panel.midY) - ck.dh / 2 - 14
        // soluk "88:88" hayalet rakamlar
        let gh = clk(4, 120, Int(panel.width) - 40, col(132, 150, 104), col(132, 150, 104))
        let x0 = (W - (4 * ck.dw + ck.cw)) / 2
        for (i, xx) in [x0, x0 + ck.dw, x0 + 2 * ck.dw + ck.cw, x0 + 3 * ck.dw + ck.cw].enumerated() { _ = i; bg.draw(gh.hd[8], CGFloat(xx), CGFloat(y)) }
        putClock(&L, ck, y, x: x0)
        Templates.label(bg, "LCD-88", 4, 18, dark, panel.minX + 18, panel.maxY - 34)
        date(&L, s, Int(panel.maxY) + 24, col(200, 220, 160))
        battery(&L, s, CX - 46, 50, col(200, 220, 160))
        return L
    }

    static func diver(_ s: Design) -> Renderer.Layout {
        let bg = rows([12, 36, 80], [4, 12, 34])
        let c = bg.ctx
        // dönen bezel
        c.setStrokeColor(col(16, 18, 26).cgColor); c.setLineWidth(30)
        c.addEllipse(in: CGRect(x: CX - 180, y: CY - 180, width: 360, height: 360)); c.strokePath()
        for i in 0..<60 {
            let (dx, dy) = ang(CGFloat(i) * 6)
            let r: CGFloat = 192
            if i % 10 == 0 {
                if i == 0 { poly(c, [(CGFloat(CX), CGFloat(CY) - r + 4), (CGFloat(CX) - 10, CGFloat(CY) - r + 22), (CGFloat(CX) + 10, CGFloat(CY) - r + 22)], col(255, 120, 40)) }
                else { text(bg, "\(i)", 2, 16, .white, cx: CGFloat(CX) + dx * (r - 13), cy: CGFloat(CY) + dy * (r - 13)) }
            } else if i < 15 || i % 5 == 0 {
                c.setStrokeColor(UIColor(white: 1, alpha: 0.8).cgColor); c.setLineWidth(i % 5 == 0 ? 3 : 1.5)
                c.move(to: CGPoint(x: CGFloat(CX) + dx * (r - 4), y: CGFloat(CY) + dy * (r - 4)))
                c.addLine(to: CGPoint(x: CGFloat(CX) + dx * (r - 16), y: CGFloat(CY) + dy * (r - 16))); c.strokePath()
            }
        }
        // fosforlu göstergeler
        let lume = col(235, 245, 215)
        for i in 0..<12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            let r: CGFloat = 140
            let x = CGFloat(CX) + dx * r, y = CGFloat(CY) + dy * r
            if i == 0 { poly(c, [(x, y + 16), (x - 14, y - 12), (x + 14, y - 12)], lume) }
            else if i % 3 == 0 { c.saveGState(); c.translateBy(x: x, y: y); c.rotate(by: CGFloat(i) * .pi / 6); c.setFillColor(lume.cgColor); c.fill(CGRect(x: -6, y: -16, width: 12, height: 32)); c.restoreGState() }
            else { c.setFillColor(lume.cgColor); c.fillEllipse(in: CGRect(x: x - 9, y: y - 9, width: 18, height: 18)) }
        }
        text(bg, "DALGIÇ 200m", 2, 15, UIColor(white: 1, alpha: 0.7), cx: CGFloat(CX), cy: CGFloat(CY) + 70)
        var L = Renderer.Layout(bg: bg)
        if s.date { Analog.dateWindow(&L, s, CX + 52, CY - 20) }
        hands(&L, hour: sword(22, 100, 20, col(230, 230, 235), lume: lume), hourLen: 100,
              minute: sword(18, 150, 24, col(230, 230, 235), lume: lume), minuteLen: 150,
              second: needle(160, 34, col(255, 120, 40), 3), secondLen: 160, cap: col(255, 120, 40))
        battery(&L, s, CX - 46, H - 40)
        return L
    }

    static func gold(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        for y in 0..<H {
            let d = abs(Double(y) - Double(CY)) / Double(CY)
            let v = 22 - 14 * d
            bg.ctx.setFillColor(col(v, v * 0.92, v * 0.8).cgColor); bg.ctx.fill(CGRect(x: 0, y: y, width: W, height: 1))
        }
        let c = bg.ctx
        let gold = col(226, 186, 110), goldD = col(160, 120, 60)
        ticks(c, 186, 0, 8, gold, UIColor(white: 1, alpha: 0.35), 4, 1.5)
        for i in 0..<12 where i % 3 != 0 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            for o in [-5.0, 5.0] as [CGFloat] {
                let px = -dy * o, py = dx * o
                c.setStrokeColor(gold.cgColor); c.setLineWidth(4); c.setLineCap(.butt)
                c.move(to: CGPoint(x: CGFloat(CX) + dx * 168 + px, y: CGFloat(CY) + dy * 168 + py))
                c.addLine(to: CGPoint(x: CGFloat(CX) + dx * 140 + px, y: CGFloat(CY) + dy * 140 + py)); c.strokePath()
            }
        }
        for (i, t) in [(0, "XII"), (3, "III"), (6, "VI"), (9, "IX")] {
            let (dx, dy) = ang(CGFloat(i) * 30)
            text(bg, t, 5, 40, gold, cx: CGFloat(CX) + dx * 148, cy: CGFloat(CY) + dy * 148)
        }
        text(bg, "ALİ KIYAK", 5, 16, goldD, cx: CGFloat(CX), cy: CGFloat(CY) - 60)
        var L = Renderer.Layout(bg: bg)
        if s.date { date(&L, s, CY + 62, gold, size: 20, font: 5) }
        hands(&L, hour: sword(18, 104, 18, gold), hourLen: 104, minute: sword(14, 156, 22, gold), minuteLen: 156,
              second: needle(166, 30, col(240, 210, 150), 2), secondLen: 166, cap: gold)
        battery(&L, s, CX - 46, H - 40)
        return L
    }

    static func pilot(_ s: Design) -> Renderer.Layout {
        let bg = rows([24, 24, 26], [12, 12, 14])
        let c = bg.ctx
        ticks(c, 192, 14, 7, .white, UIColor(white: 1, alpha: 0.7), 3, 1.5)
        for i in 1..<12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            text(bg, "\(i)", 1, 40, .white, cx: CGFloat(CX) + dx * 150, cy: CGFloat(CY) + dy * 150)
        }
        poly(c, [(CGFloat(CX), CGFloat(CY) - 132), (CGFloat(CX) - 18, CGFloat(CY) - 168), (CGFloat(CX) + 18, CGFloat(CY) - 168)], .white)
        c.setFillColor(UIColor.white.cgColor)
        c.fillEllipse(in: CGRect(x: CX - 30, y: CY - 176, width: 7, height: 7)); c.fillEllipse(in: CGRect(x: CX + 23, y: CY - 176, width: 7, height: 7))
        text(bg, "PİLOT", 1, 16, UIColor(white: 1, alpha: 0.6), cx: CGFloat(CX), cy: CGFloat(CY) - 70)
        var L = Renderer.Layout(bg: bg)
        if s.date { Analog.dateWindow(&L, s, CX - 60, CY + 60) }
        hands(&L, hour: sword(22, 100, 20, .white, lume: col(220, 220, 200)), hourLen: 100, minute: sword(18, 158, 24, .white, lume: col(220, 220, 200)), minuteLen: 158,
              second: needle(166, 36, col(250, 250, 250), 2), secondLen: 166, cap: .white)
        battery(&L, s, CX - 46, H - 40)
        return L
    }

    /// Hız göstergesi / devir saati: ibre yelkovan, kısa ibre akrep; ortada dijital saat
    static func speedo(_ s: Design, tacho: Bool) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        for y in 0..<H {
            let d = abs(Double(y) - Double(CY)) / Double(CY)
            bg.ctx.setFillColor(col(26 - 16 * d, 28 - 17 * d, 34 - 20 * d).cgColor); bg.ctx.fill(CGRect(x: 0, y: y, width: W, height: 1))
        }
        let c = bg.ctx
        let acc = tacho ? col(255, 200, 40) : col(60, 170, 255)
        let red = col(240, 50, 50)
        // dış halka ve kırmızı bölge
        c.setStrokeColor(UIColor(white: 1, alpha: 0.12).cgColor); c.setLineWidth(2)
        c.addEllipse(in: CGRect(x: CX - 196, y: CY - 196, width: 392, height: 392)); c.strokePath()
        c.setStrokeColor(red.cgColor); c.setLineWidth(10)
        let start: CGFloat = tacho ? 270 : 300
        c.addArc(center: CGPoint(x: CX, y: CY), radius: 186, startAngle: (start - 90) * .pi / 180, endAngle: (360 - 90) * .pi / 180, clockwise: false); c.strokePath()
        ticks(c, 192, 18, 8, .white, UIColor(white: 1, alpha: 0.55), 4, 2)
        for i in 0..<12 {
            let (dx, dy) = ang(CGFloat(i) * 30)
            let t = tacho ? "\(i)" : "\(i * 20)"
            let isRed = CGFloat(i) * 30 >= start
            text(bg, t, 1, tacho ? 34 : 26, isRed ? red : .white, cx: CGFloat(CX) + dx * 146, cy: CGFloat(CY) + dy * 146)
        }
        text(bg, tacho ? "x1000 d/dk" : "km/s", 2, 17, UIColor(white: 1, alpha: 0.6), cx: CGFloat(CX), cy: CGFloat(CY) - 64)
        // dijital ekran
        let lcd = CGRect(x: CX - 90, y: CY + 52, width: 180, height: 70)
        c.setFillColor(col(6, 8, 12).cgColor); c.addPath(UIBezierPath(roundedRect: lcd, cornerRadius: 12).cgPath); c.fillPath()
        c.setStrokeColor(acc.withAlphaComponent(0.6).cgColor); c.setLineWidth(2); c.addPath(UIBezierPath(roundedRect: lcd, cornerRadius: 12).cgPath); c.strokePath()
        var L = Renderer.Layout(bg: bg)
        let ck = clk(4, 44, Int(lcd.width) - 24, acc, acc)
        putClock(&L, ck, Int(lcd.midY) - ck.dh / 2)
        battery(&L, s, CX - 46, Int(lcd.maxY) + 22, UIColor(white: 1, alpha: 0.85))
        hands(&L, hour: sword(16, 92, 18, UIColor(white: 0.9, alpha: 1)), hourLen: 92,
              minute: needle(176, 30, red, 7), minuteLen: 176, second: nil, secondLen: 0, cap: red)
        return L
    }

    static func race(_ s: Design) -> Renderer.Layout {
        let bg = rows([170, 16, 24], [80, 6, 12])
        let c = bg.ctx
        let sq = 26
        for band in [0, H - 2 * sq] {
            for r in 0..<2 { for k in 0...(W / sq) where (k + r) % 2 == 0 {
                c.setFillColor(UIColor.white.cgColor); c.fill(CGRect(x: k * sq, y: band + r * sq, width: sq, height: sq))
            } }
            c.setFillColor(UIColor.black.cgColor)
            for r in 0..<2 { for k in 0...(W / sq) where (k + r) % 2 == 1 { c.fill(CGRect(x: k * sq, y: band + r * sq, width: sq, height: sq)) } }
        }
        c.setFillColor(UIColor(white: 1, alpha: 0.9).cgColor)
        c.fill(CGRect(x: CX - 58, y: 2 * sq, width: 14, height: H - 4 * sq)); c.fill(CGRect(x: CX + 44, y: 2 * sq, width: 14, height: H - 4 * sq))
        var L = Renderer.Layout(bg: bg)
        let ck = clk(0, max(130, min(190, s.size + 30)), W - 40, .white, col(255, 220, 220), glow: UIColor(white: 0, alpha: 0.9))
        putClock(&L, ck, (H - ck.dh) / 2 - 16)
        date(&L, s, (H + ck.dh) / 2 + 2, .white)
        battery(&L, s, W - 110, 2 * sq + 14)
        return L
    }

    static func nightDrive(_ s: Design) -> Renderer.Layout {
        let bg = rows([8, 10, 34], [70, 40, 90], 300)
        let c = bg.ctx
        Themes.stars(bg, 50, 21, maxY: 0.45)
        // şehir ışıkları ufukta
        var seed: UInt64 = 5
        func r() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((seed >> 33) % 10000) / 10000 }
        for _ in 0..<40 { let x = r() * CGFloat(W), h = 8 + r() * 40; c.setFillColor(col(20, 16, 40).cgColor); c.fill(CGRect(x: x, y: 300 - h, width: 14 + r() * 20, height: h)) }
        for _ in 0..<60 { c.setFillColor(col(255, 210, 120, 0.8).cgColor); c.fill(CGRect(x: r() * CGFloat(W), y: 262 + r() * 36, width: 2, height: 2)) }
        // yol
        c.setFillColor(col(16, 16, 22).cgColor); c.fill(CGRect(x: 0, y: 300, width: W, height: H - 300))
        poly(c, [(CGFloat(CX) - 6, 300), (CGFloat(CX) + 6, 300), (CGFloat(W) + 120, CGFloat(H)), (-120, CGFloat(H))], col(40, 40, 48))
        poly(c, [(CGFloat(CX) - 6, 300), (CGFloat(CX) - 3, 300), (-60, CGFloat(H)), (-84, CGFloat(H))], col(240, 200, 60))
        poly(c, [(CGFloat(CX) + 3, 300), (CGFloat(CX) + 6, 300), (CGFloat(W) + 84, CGFloat(H)), (CGFloat(W) + 60, CGFloat(H))], col(240, 200, 60))
        var y: CGFloat = 306, len: CGFloat = 8
        while y < CGFloat(H) {
            let k = (y - 300) / CGFloat(H - 300)
            let w = 2 + 12 * k
            poly(c, [(CGFloat(CX) - w / 2, y), (CGFloat(CX) + w / 2, y), (CGFloat(CX) + w / 2, y + len), (CGFloat(CX) - w / 2, y + len)], .white)
            y += len * 2.2; len *= 1.45
        }
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, max(100, min(150, s.size)), W - 60, .white, col(180, 230, 255), glow: col(80, 160, 255))
        putClock(&L, ck, 70)
        date(&L, s, 70 + ck.dh + 10, col(180, 230, 255))
        battery(&L, s, W - 110, 20)
        return L
    }

    static func fuel(_ s: Design) -> Renderer.Layout {
        let bg = rows([30, 32, 38], [10, 10, 14])
        let c = bg.ctx
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, max(100, min(150, s.size)), W - 50, .white, col(200, 210, 230))
        putClock(&L, ck, 50)
        date(&L, s, 50 + ck.dh + 10, col(255, 170, 60))
        // yakıt göstergesi: pil seviyesi
        let gw = 300, gh = 170
        let gx = CX - gw / 2, gy = H - gh - 30
        let gc = CGPoint(x: CGFloat(gx) + CGFloat(gw) / 2, y: CGFloat(gy) + CGFloat(gh) - 20)
        let R: CGFloat = 130
        c.setLineCap(.round)
        for i in 0...8 {
            let a = (200 + CGFloat(i) * 17.5) * .pi / 180
            let l: CGFloat = i % 4 == 0 ? 22 : 12
            c.setStrokeColor((i == 0 ? col(240, 60, 50) : UIColor.white).cgColor); c.setLineWidth(i % 4 == 0 ? 5 : 3)
            c.move(to: CGPoint(x: gc.x + cos(a) * R, y: gc.y + sin(a) * R)); c.addLine(to: CGPoint(x: gc.x + cos(a) * (R - l), y: gc.y + sin(a) * (R - l))); c.strokePath()
        }
        text(bg, "E", 1, 26, col(240, 60, 50), cx: gc.x + cos(200 * .pi / 180) * (R - 42), cy: gc.y + sin(200 * .pi / 180) * (R - 42))
        text(bg, "F", 1, 26, .white, cx: gc.x + cos(340 * .pi / 180) * (R - 42), cy: gc.y + sin(340 * .pi / 180) * (R - 42))
        // pompa simgesi
        c.setFillColor(col(255, 170, 60).cgColor)
        c.fill(CGRect(x: gc.x - 12, y: gc.y - 62, width: 18, height: 26)); c.fill(CGRect(x: gc.x - 15, y: gc.y - 38, width: 24, height: 4))
        c.setStrokeColor(col(255, 170, 60).cgColor); c.setLineWidth(3)
        c.move(to: CGPoint(x: gc.x + 6, y: gc.y - 56)); c.addLine(to: CGPoint(x: gc.x + 14, y: gc.y - 50)); c.addLine(to: CGPoint(x: gc.x + 14, y: gc.y - 40)); c.strokePath()
        let needles: [Bitmap] = (0...10).map { i in
            let b = Bitmap(gw, gh)
            let a = (200 + CGFloat(i) * 14) * .pi / 180
            let lc = CGPoint(x: CGFloat(gw) / 2, y: CGFloat(gh) - 20)
            b.ctx.setStrokeColor(col(255, 80, 60).cgColor); b.ctx.setLineWidth(6); b.ctx.setLineCap(.round)
            b.ctx.move(to: lc); b.ctx.addLine(to: CGPoint(x: lc.x + cos(a) * (R - 10), y: lc.y + sin(a) * (R - 10))); b.ctx.strokePath()
            b.ctx.setFillColor(UIColor(white: 0.85, alpha: 1).cgColor); b.ctx.fillEllipse(in: CGRect(x: lc.x - 12, y: lc.y - 12, width: 24, height: 24))
            return b
        }
        L.items.append(Renderer.Item(5, needles, gx, gy, type: Templates.gaugeBattery, sample: 8))
        return L
    }

    /// Katmanlı sırt çizgileriyle manzara (dağ, dalga, kumul)
    static func layered(_ sky0: [Double], _ sky1: [Double], skyH: Int, layers: [(Double, Double, Double, [Double], UInt64)], sun: (Double, Double, Double, [Double])? = nil) -> Bitmap {
        let b = Bitmap(W, H)
        let fs = layers.map { Themes.Fbm($0.2, 4, $0.4) }
        let rs = layers.enumerated().map { i, l in (0..<W).map { l.0 + 2 * l.1 * (fs[i].at(Double($0), 0) - 0.5) } }
        Themes.paint(b) { x, y in
            let xi = Int(x)
            for i in stride(from: layers.count - 1, through: 0, by: -1) where y > rs[i][xi] {
                let l = layers[i].3
                let k = min(1, (y - rs[i][xi]) / 220) * 0.35
                return [l[0] * (1 - k), l[1] * (1 - k), l[2] * (1 - k)]
            }
            let t = min(1, y / Double(skyH))
            var c = Themes.lerp(sky0, sky1, t)
            if let sn = sun {
                let r = hypot(x - sn.0, y - sn.1)
                if r < sn.2 { return sn.3 }
                let g = pow(Themes.cl(1 - r / (sn.2 * 4)), 2)
                c = [c[0] + (sn.3[0] - c[0]) * g * 0.5, c[1] + (sn.3[1] - c[1]) * g * 0.5, c[2] + (sn.3[2] - c[2]) * g * 0.5]
            }
            return c
        }
        return b
    }

    static func sceneFace(_ s: Design, _ bg: Bitmap, clockY: Int, top: UIColor, bottom: UIColor, dayCol: UIColor) -> Renderer.Layout {
        var L = Renderer.Layout(bg: bg)
        let ck = clk(s.font, max(100, min(150, s.size)), W - 60, top, bottom, glow: UIColor(white: 0, alpha: 0.55))
        putClock(&L, ck, clockY)
        date(&L, s, clockY + ck.dh + 8, dayCol)
        battery(&L, s, CX - 46, H - 40)
        return L
    }

    static func ocean(_ s: Design) -> Renderer.Layout {
        let bg = layered([70, 140, 220], [250, 200, 160], skyH: 250, layers: [
            (250, 4, 60, [40, 110, 170], 71), (290, 8, 50, [26, 86, 150], 72), (340, 10, 44, [16, 64, 124], 73),
            (400, 12, 40, [8, 44, 96], 74), (460, 12, 36, [4, 28, 70], 75)], sun: (300, 238, 28, [255, 236, 190]))
        return sceneFace(s, bg, clockY: 40, top: .white, bottom: col(220, 240, 255), dayCol: .white)
    }

    static func forest(_ s: Design) -> Renderer.Layout {
        let bg = rows([40, 70, 90], [200, 170, 120], 330)
        let c = bg.ctx
        var seed: UInt64 = 11
        func r() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((seed >> 33) % 10000) / 10000 }
        let layers: [(CGFloat, CGFloat, UIColor)] = [(300, 90, col(70, 100, 90)), (350, 120, col(40, 70, 60)), (410, 150, col(22, 44, 38)), (470, 190, col(8, 20, 18))]
        for (base, hmax, colr) in layers {
            c.setFillColor(colr.cgColor); c.fill(CGRect(x: 0, y: base, width: CGFloat(W), height: CGFloat(H) - base))
            var x: CGFloat = -20
            while x < CGFloat(W) + 20 {
                let h = hmax * (0.55 + r() * 0.45), w = h * 0.36
                for k in 0..<3 {
                    let yy = base - h + CGFloat(k) * h * 0.28
                    poly(c, [(x, yy), (x + w * (0.6 + CGFloat(k) * 0.2), yy + h * 0.45), (x - w * (0.6 + CGFloat(k) * 0.2), yy + h * 0.45)], colr)
                }
                x += w * (0.8 + r() * 0.7)
            }
        }
        return sceneFace(s, bg, clockY: 40, top: .white, bottom: col(255, 235, 200), dayCol: .white)
    }

    static func desert(_ s: Design) -> Renderer.Layout {
        let bg = layered([90, 60, 150], [255, 170, 100], skyH: 300, layers: [
            (300, 24, 160, [214, 146, 90], 81), (350, 30, 140, [196, 120, 70], 82), (410, 34, 120, [160, 90, 50], 83),
            (470, 26, 110, [110, 60, 34], 84)], sun: (120, 250, 34, [255, 220, 160]))
        return sceneFace(s, bg, clockY: 40, top: .white, bottom: col(255, 230, 200), dayCol: .white)
    }

    static func snowPeak(_ s: Design) -> Renderer.Layout {
        let b = Bitmap(W, H)
        let peak = Themes.Fbm(60, 4, 91), far = Themes.Fbm(90, 4, 92), trees = Themes.Fbm(14, 2, 93)
        let r0 = (0..<W).map { x -> Double in let d = abs(Double(x) - 230) / 230; return 210 + 170 * d * d + 40 * (peak.at(Double(x), 0) - 0.5) }
        let r1 = (0..<W).map { 330 + 60 * (far.at(Double($0), 0) - 0.5) }
        let r2 = (0..<W).map { 420 + 40 * (trees.at(Double($0), 0) - 0.5) }
        Themes.paint(b) { x, y in
            let xi = Int(x)
            if y > r2[xi] { return [12, 26, 24] }
            if y > r1[xi] { return Themes.lerp([70, 90, 110], [40, 56, 72], (y - r1[xi]) / 120) }
            if y > r0[xi] {
                let snow = y < r0[xi] + 50 + 30 * peak.at(x * 3, y)
                return snow ? Themes.lerp([250, 252, 255], [210, 220, 235], (y - r0[xi]) / 60) : Themes.lerp([120, 130, 150], [90, 100, 120], (y - r0[xi]) / 150)
            }
            return Themes.lerp([40, 110, 210], [170, 210, 245], y / 300)
        }
        return sceneFace(s, b, clockY: 40, top: .white, bottom: col(230, 240, 255), dayCol: .white)
    }

    static func moon(_ s: Design) -> Renderer.Layout {
        let b = Bitmap(W, H)
        let n = Themes.Fbm(60, 4, 101), cr = Themes.Fbm(22, 2, 102)
        let mx = 205.0, my = 640.0, mr = 330.0
        Themes.paint(b) { x, y in
            let d = hypot(x - mx, y - my)
            if d < mr {
                let v = n.at(x, y), c2 = cr.at(x, y)
                let crater = c2 > 0.68 ? 0.75 : 1.0
                let limb = 0.75 + 0.25 * sqrt(max(0, 1 - d * d / (mr * mr)))
                let g = (140 + 90 * v) * crater * limb
                return [g, g, g * 1.02]
            }
            let glow = pow(Themes.cl(1 - (d - mr) / 60), 2) * 40
            return [4 + glow, 6 + glow, 14 + glow * 1.2]
        }
        Themes.stars(b, 90, 33, maxY: 0.55)
        return sceneFace(s, b, clockY: 60, top: .white, bottom: col(220, 225, 235), dayCol: col(200, 210, 230))
    }

    static func galaxy(_ s: Design) -> Renderer.Layout {
        let b = Bitmap(W, H)
        let n = Themes.Fbm(40, 4, 111)
        let gx = 205.0, gy = 220.0
        Themes.paint(b) { x, y in
            let dx = x - gx, dy = (y - gy) * 1.6
            let r = hypot(dx, dy) + 1, th = atan2(dy, dx)
            let arm = 0.5 + 0.5 * cos(2 * th - 2.6 * log(r / 8))
            let core = exp(-r / 26)
            let disk = exp(-r / 120) * pow(arm, 2.2) * (0.5 + 0.8 * n.at(x, y))
            let i = min(1.4, core * 1.6 + disk * 1.3)
            let c = Themes.lerp([120, 90, 255], [255, 220, 170], Themes.cl(core * 2.4))
            return [4 + c[0] * i, 4 + c[1] * i, 12 + c[2] * i]
        }
        Themes.stars(b, 120, 44) { x, y in hypot(x - gx, (y - gy) * 1.6) < 60 }
        var L = Renderer.Layout(bg: b)
        let ck = clk(s.font, max(100, min(140, s.size)), W - 60, .white, col(200, 190, 255), glow: col(120, 90, 255))
        putClock(&L, ck, H - ck.dh - 110)
        date(&L, s, H - 98, col(200, 190, 255))
        battery(&L, s, W - 110, 16)
        return L
    }
}
