import SwiftUI

/// Ali'nin gönderdiği iki ibreli kadran (28.12.2026). Tek rakam: yalnız o saatin rakamı, akrebin yanında; saat başı yer değiştirir.
/// Sade ibre: siyah zemin, ibreler ve pilin rengini gösteren şimşek. Kr ve QCY'de rakam üstte sabit durur, sayısı canlıdır.
/// Rakam resimleri tek_*.png (kendi çizimimiz, Inter yazısından). Design: Ali Kıyak
enum NumFace {
    static let one = "Tek rakam", plain = "Sade ibre"
    static let list = [one, plain]
    static let styles = ["Yarı dolu", "Çizgili", "Kesikli", "Örgü"]
    static let colors: [(name: String, color: UIColor)] = [
        ("Kırmızı", Draw.rgb(240, 74, 56)), ("Turuncu", Draw.rgb(240, 150, 40)), ("Mavi", Draw.rgb(64, 190, 255)), ("Yeşil", Draw.rgb(140, 210, 55)), ("Beyaz", Draw.rgb(245, 245, 245)),
        ("Sarı", Draw.rgb(255, 214, 10)), ("Pembe", Draw.rgb(255, 95, 150)), ("Mor", Draw.rgb(178, 110, 250)), ("Turkuaz", Draw.rgb(60, 220, 200)), ("Altın", Draw.rgb(212, 175, 95)),
    ]
    static func style(_ i: Int?) -> Int { min(max(0, i ?? 0), styles.count - 1) }
    static func color(_ i: Int?, _ s: Int) -> UIColor { colors[min(max(0, i ?? s), colors.count - 1)].color }
    static func key(_ m: KrModel, _ k: String) -> String { m.key("Num" + k) }

    // MARK: resimler
    /// Rakam resmi: şeritten kesilir, renklenir
    static func cell(_ file: String, _ i: Int, _ n: Int, _ c: UIColor) -> Bitmap {
        let s = PicFace.pic(file), w = s.w / n, b = Bitmap(w, s.h)
        b.ctx.interpolationQuality = .none
        b.draw(s, CGFloat(-i * w), 0)
        Renderer.tint(b, c, c)
        return b
    }
    /// 1…12 rakamlarının merkeze göre yeri
    static let places: [(x: Int, y: Int)] = [(92, -148), (128, -101), (138, 0), (128, 101), (88, 148), (0, 152), (-88, 148), (-128, 101), (-138, 0), (-98, -101), (-88, -148), (0, -150)]

    // MARK: ibreler
    static func white(_ len: CGFloat, _ k: CGFloat) -> MarkFace.Hand {
        let half = Int(ceil(8.5 * k)) + 1, up = Int(ceil((len + 8.5) * k)) + 1, b = Bitmap(2 * half, up + half), c = b.ctx, x = CGFloat(half), y = CGFloat(up)
        c.setStrokeColor(UIColor.white.cgColor); c.setLineCap(.round)
        func line(_ a: CGFloat, _ e: CGFloat, _ w: CGFloat) { c.setLineWidth(w * k); c.move(to: CGPoint(x: x, y: y - a * k)); c.addLine(to: CGPoint(x: x, y: y - e * k)); c.strokePath() }
        line(0, 30, 5); line(33, len, 17)
        return MarkFace.Hand(b: b, px: half, py: up)
    }
    static func second(_ col: UIColor, _ k: CGFloat) -> MarkFace.Hand {
        let r = max(6, 8.5 * k), half = Int(ceil(r)) + 1, up = Int(ceil(190 * k)) + 1, down = Int(ceil(27 * k)) + 1, b = Bitmap(2 * half, up + down), c = b.ctx, x = CGFloat(half), y = CGFloat(up)
        c.setStrokeColor(col.cgColor); c.setLineWidth(max(2.2, 3.4 * k)); c.move(to: CGPoint(x: x, y: y - 190 * k)); c.addLine(to: CGPoint(x: x, y: y + 27 * k)); c.strokePath()
        Draw.dot(c, x, y, r, r, col); Draw.dot(c, x, y, r * 0.47, r * 0.47, .white)
        return MarkFace.Hand(b: b, px: half, py: up)
    }
    /// Şimşek: pil azaldıkça yeşil, sarı, kırmızı
    static func bolt(_ size: CGFloat, _ v: Int) -> Bitmap {
        let b = Bitmap(Int(size * 1.7), Int(size * 2.2)), col = v <= 10 ? Draw.rgb(255, 69, 58) : v <= 30 ? Draw.rgb(255, 204, 0) : Draw.rgb(48, 222, 120)
        let pts: [CGPoint] = [CGPoint(x: 0.35, y: -1), CGPoint(x: -0.72, y: 0.18), CGPoint(x: -0.05, y: 0.18), CGPoint(x: -0.35, y: 1), CGPoint(x: 0.72, y: -0.18), CGPoint(x: 0.05, y: -0.18)]
        let p = UIBezierPath(), cx = CGFloat(b.w) / 2, cy = CGFloat(b.h) / 2
        for (i, q) in pts.enumerated() { let z = CGPoint(x: cx + q.x * size, y: cy + q.y * size); if i == 0 { p.move(to: z) } else { p.addLine(to: z) } }
        p.close(); Draw.fill(b.ctx, p, col)
        return b
    }

    // MARK: KS Pro
    static func build(_ n: String, _ s: Design) -> Renderer.Layout {
        let bg = Bitmap(Renderer.W, Renderer.H), W = Renderer.W, H = Renderer.H, t = Templates.now(), a = MarkFace.now(), cx = 205, cy = 251
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        var L = Renderer.Layout(bg: bg), sec = Draw.rgb(240, 150, 40)
        if n == one {
            let st = style(s.numStyle), col = color(s.numColor, st), top = 28, h = 446
            sec = col
            let pics = (1...12).map { (k: Int) -> Bitmap in
                let g = cell("tek_\(st)", k - 1, 12, col), b = Bitmap(W, h), p = places[k - 1]
                b.draw(g, CGFloat(cx + p.x - g.w / 2), CGFloat(cy + p.y - g.h / 2 - top)); return b
            }
            L.items.append(Renderer.Item(5, (0..<24).map { pics[($0 + 11) % 12] }, 0, top, type: DataType.hour, sample: t.h))
        } else {
            let f = (0...10).map { bolt(13, $0 * 10) }
            L.items.append(Renderer.Item(5, f, 207 - f[0].w / 2, 48 - f[0].h / 2, type: Templates.gaugeBattery, sample: 8))
        }
        let set: [(MarkFace.Hand, Int, Int)] = [(white(90, 1), DataType.handHour, a.h), (white(165, 1), DataType.handMinute, a.m), (second(sec, 1), DataType.handSecond, a.s)]
        for (h, type, angle) in set {
            let it = Renderer.Item(8, [h.b], cx, cy, type: type, sample: angle)
            it.px = h.px; it.py = h.py
            L.items.append(it)
        }
        return L
    }
}

extension KrFace.Maker {
    /// Kr ve QCY'de "Tek rakam" ve "Sade ibre"
    func numDial(_ hh: String) {
        let qcy = face.model == .qcy, k: CGFloat = qcy ? 0.6 : 0.86, one = face == .kNum || face == .qNum, ud = UserDefaults.standard
        var sec = Draw.rgb(240, 150, 40)
        shot = bg.copy()
        if one {
            let st = NumFace.style(ud.object(forKey: NumFace.key(face.model, "Style")) as? Int), col = NumFace.color(ud.object(forKey: NumFace.key(face.model, "Color")) as? Int, st)
            sec = col
            let file = "tek_\(qcy ? "qcy" : "kr")_\(st)", d = (0..<10).map { NumFace.cell(file, $0, 10, col) }, blank = Bitmap(d[0].w, d[0].h)
            let set = KrDial.glyphs.map { (g: String) -> Bitmap in Int(g).map { d[$0] } ?? blank }
            let x = W / 2 - d[0].w, y = qcy ? 26 : 38, v = hh.compactMap { $0.wholeNumberValue }
            add(KrDial.T.hour, set, x, y, span: 2, under: .black, shown: v.enumerated().map { ($0.element + 3, x + $0.offset * d[0].w) })
        } else {
            let f = [10, 30, 50, 70, 100].map { NumFace.bolt(qcy ? 10 : 12, $0) }, x = W / 2 - f[0].w / 2
            add(KrDial.T.battery, f, x, qcy ? 18 : 24, under: .black, shown: [(4, x)])
        }
        let a = MarkFace.now()
        needles([(NumFace.white(90, k), KrDial.T.hourHand, a.h), (NumFace.white(165, k), KrDial.T.minuteHand, a.m), (NumFace.second(sec, k), KrDial.T.secondHand, a.s)])
    }
    func needles(_ set: [(MarkFace.Hand, Int, Int)]) {
        let cx = W / 2, cy = H / 2
        for (h, type, angle) in set {
            items.append(KrDial.Entry(type: type, w: h.b.w, h: h.b.h, x: cx, y: cy, frames: [KrDial.raw(h.b, under: .black)], pivot: h.py))
            let c = shot.ctx
            c.saveGState(); c.translateBy(x: CGFloat(cx), y: CGFloat(cy)); c.rotate(by: CGFloat(angle) * .pi / 180)
            shot.draw(h.b, -CGFloat(h.px), -CGFloat(h.py)); c.restoreGState()
        }
    }
}

/// Rakamın stili ve rengi
struct NumField: View {
    @Binding var style: Int
    @Binding var color: Int?
    let accent: Color
    var body: some View {
        let shown = color ?? style
        VStack(alignment: .leading, spacing: 12) {
            Text("Rakam stili").font(.system(size: 15, weight: .semibold))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 2), spacing: 8) {
                ForEach(NumFace.styles.indices, id: \.self) { i in
                    Button { color = shown; style = i } label: {
                        Text(NumFace.styles[i]).font(.system(size: 15, weight: .medium)).frame(maxWidth: .infinity).frame(height: 42)
                            .background(RoundedRectangle(cornerRadius: 13).fill(style == i ? accent : Color.gray.opacity(0.16))).foregroundColor(style == i ? .white : .primary)
                    }.buttonStyle(.plain)
                }
            }
            Text("Rakam rengi").font(.system(size: 15, weight: .semibold))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 12) {
                ForEach(NumFace.colors.indices, id: \.self) { i in
                    Button { color = i } label: {
                        VStack(spacing: 4) {
                            Circle().fill(Color(uiColor: NumFace.colors[i].color)).frame(width: 36, height: 36).overlay(Circle().stroke(Color.gray.opacity(0.4), lineWidth: 1)).padding(3).overlay(Circle().stroke(shown == i ? accent : Color.clear, lineWidth: 3))
                            Text(NumFace.colors[i].name).font(.system(size: 11)).lineLimit(1).minimumScaleFactor(0.7)
                        }.frame(maxWidth: .infinity).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }
            Text("Saniye ibresi de bu renk olur.").font(.footnote).foregroundColor(.gray)
        }
    }
}
struct KrNumCard: View {
    let model: KrModel
    let accent: Color
    let changed: () -> Void
    @State private var style = 0
    @State private var color: Int? = nil
    var body: some View {
        NumField(style: Binding(get: { style }, set: { style = $0; save("Style", $0) }), color: Binding(get: { color }, set: { color = $0; save("Color", $0) }), accent: accent)
            .padding(14).background(RoundedRectangle(cornerRadius: 14).fill(Color.gray.opacity(0.13)))
            .onAppear {
                style = NumFace.style(UserDefaults.standard.object(forKey: NumFace.key(model, "Style")) as? Int)
                color = UserDefaults.standard.object(forKey: NumFace.key(model, "Color")) as? Int
            }
    }
    private func save(_ k: String, _ v: Int?) { UserDefaults.standard.set(v, forKey: NumFace.key(model, k)); changed() }
}

extension FaceCheck {
    static func num(_ lines: inout [String], _ dir: URL) {
        func one(_ n: String, _ tag: String, _ st: Int?, _ col: Int?) {
            guard let t = Gallery.all.first(where: { $0.name == n })?.template else { lines.append("RAKAM|yok|\(n)"); return }
            var d = Design(); d.template = t; d.numStyle = st; d.numColor = col
            let L = Renderer.layout(d, photo: nil)
            lines.append("RAKAM|\(n)|\(tag)|\(t)|öğe=\(L.items.count)|resim=\(L.items.map { $0.imgs.count })|bayt=\(Renderer.buildFile(d, photo: nil).count)")
            if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-rakam-\(tag).png")) }
        }
        for s in 0..<4 { one(NumFace.one, "\(s)", s, s == 3 ? 7 : nil) }
        one(NumFace.plain, "sade", nil, nil)
        // arka plan seçilince dosya sığıyor mu
        FaceLook.test = UIImage(cgImage: MarkFace.layout(Design()).bg.cgImage)
        for (n, v) in [(1, 3), (3, 7), (1, FaceLook.photo), (3, FaceLook.photo), (0, FaceLook.photo)].enumerated() {
            guard let t = Gallery.all.first(where: { $0.name == NumFace.one })?.template else { break }
            var d = Design(); d.template = t; d.numStyle = v.0; d.look.bg = v.1
            if v.1 == FaceLook.photo { FaceLook.test = UIImage(named: "aslan_bg.png") ?? FaceLook.test }
            let size = Renderer.buildFile(d, photo: nil).count
            lines.append("RAKAM|zemin|\(v.0)|\(v.1)|bayt=\(size)|\(Renderer.lastSqueeze)|küçülme=\(Renderer.lastShrink)|foto=\(Renderer.lastPhotoReduced)")
            if let png = UIImage(cgImage: Renderer.compose(Renderer.layout(d, photo: nil)).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-rakam-zemin-\(n).png")) }
        }
        FaceLook.test = nil
        // bütün rakamlar yerinde
        guard let t = Gallery.all.first(where: { $0.name == NumFace.one })?.template else { return }
        let sheet = Bitmap(6 * 206, 2 * 252)
        for h in 0..<12 {
            var d = Design(); d.template = t; d.numStyle = h % 4
            let L = Renderer.layout(d, photo: nil)
            L.items[0].sample = h
            sheet.draw(Renderer.compose(L).cgImage, CGRect(x: h % 6 * 206, y: h / 6 * 252, width: 203, height: 249))
        }
        if let png = UIImage(cgImage: sheet.cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-rakam-hepsi.png")) }
    }
}
