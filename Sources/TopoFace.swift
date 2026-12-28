import UIKit

/// Yükselti çizgileri: Ali'nin gönderdiği fotoğraftaki düzen. Siyah zemin, ince harita çizgileri, sağda pil, gün, büyük saat;
/// altında derece ile havanın adı ve aynı yazıyla havanın güncellendiği saat. Design: Ali Kıyak
enum TopoFace {
    static let name = "Yükselti çizgileri"
    private static let tr = Locale(identifier: "tr_TR")

    static func layout(_ s: Design) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, bg = Bitmap(W, H), c = bg.ctx, t = Templates.now(), ud = UserDefaults.standard
        c.setFillColor(UIColor.black.cgColor); c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        if let u = Bundle.main.url(forResource: "yukselti_bg", withExtension: "png"), let im = UIImage(contentsOfFile: u.path)?.cgImage { bg.draw(im, CGRect(x: 0, y: 0, width: W, height: H)) }
        var L = Renderer.Layout(bg: bg)
        let ink = Draw.rgb(236, 236, 240), R = 374
        let f = UIFont.systemFont(ofSize: 23, weight: .semibold), d = Draw.Digits(f, ink), sp = Renderer.advance(f, " ")

        // büyük saat
        let big = Draw.Digits(UIFont.systemFont(ofSize: 80, weight: .regular), ink), colon = 24, yb = 145, cap = CGFloat(big.up - 4), x0 = R + 3 - 4 * big.w - colon
        L.items.append(big.item(x0, yb, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(big.item(x0 + 2 * big.w + colon, yb, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.2, 0.72] as [CGFloat] { Draw.dot(c, CGFloat(x0 + 2 * big.w) + CGFloat(colon) / 2, CGFloat(yb) - cap * q, 5, 5, ink) }

        // pil: iki haneli sayı sağ kenara gelir, 100 olunca sağa bir hane taşar
        let py = 47, pn = R - 2 * d.w, pp = CGFloat(pn) - Renderer.advance(f, "%"), bx = pp - 41, by = CGFloat(py) - 16
        L.items.append(d.item(pn, py, DataType.battery, Align.left, 82))
        Renderer.drawText(bg, "%", f, pp, CGFloat(py), ink)
        c.setStrokeColor(ink.cgColor); c.setLineWidth(2)
        c.addPath(UIBezierPath(roundedRect: CGRect(x: bx, y: by, width: 30, height: 15), cornerRadius: 4.5).cgPath); c.strokePath()
        Draw.fill(c, UIBezierPath(roundedRect: CGRect(x: bx + 32.4, y: by + 4.5, width: 2.6, height: 6), cornerRadius: 1.2), ink)
        L.items.append(Renderer.Item(5, (0...10).map { (i: Int) -> Bitmap in
            let q = Bitmap(24, 9)
            if i > 0 { Draw.fill(q.ctx, UIBezierPath(roundedRect: CGRect(x: 0.6, y: 0.5, width: max(3, 2.28 * CGFloat(i)), height: 8), cornerRadius: 2), ink) }
            return q
        }, Int(bx.rounded()) + 3, py - 13, type: Templates.gaugeBattery, sample: 8))

        // gün
        let n = t.day > 9 ? 2 : 1, wd = Draw.words(Renderer.days, f, ink, align: 1)
        L.items.append(d.item(R - n * d.w, 78, DataType.day, Align.left, t.day))
        L.items.append(Renderer.Item(5, wd.imgs, R - n * d.w - Int(sp) - wd.w + 2, 78 - wd.up, type: DataType.weekday, sample: t.dow))

        // derece ve havanın adı
        let names = Weather.liveNames.map { $0.uppercased(with: tr) }, slot = max(0, min(names.count - 1, WxStamp.nowSlot)), now = ud.object(forKey: "cTemp") as? Int ?? 21, yw = 178
        let wi0 = Draw.words(names, f, ink, align: 1)
        let wi = Renderer.Item(5, wi0.imgs, R - wi0.w + 2, yw - wi0.up, type: Weather.typeIcon, sample: slot)
        wi.tag = "sabit_hava"; L.items.append(wi)
        let deg = CGFloat(R) - Renderer.advance(f, names[slot]) - sp - Renderer.advance(f, "°")
        let tp = d.item(Int(deg), yw, Weather.typeTemp, Align.right, now)
        tp.tag = "sabit_hava"; L.items.append(tp)
        Renderer.drawText(bg, "°", f, CGFloat(Int(deg)), CGFloat(yw), ink)

        // havanın güncellendiği saat: aynı yazı, hemen altında
        if let at = ud.object(forKey: "xAt") as? Date {
            let ws = AIFace.stamp(f, ink), ux = R + 2 - ws.w, uy = 208 - Int(f.capHeight / 2)
            Gallery.symAny(bg, ["arrow.clockwise"], 19, ink, cx: CGFloat(ux - 14), cy: CGFloat(uy))
            for p in ws.parts {
                let it = Renderer.Item(5, p.imgs, ux + p.dx, uy - ws.h / 2, type: Weather.typeIcon, sample: WxStamp.slotAt(at, WxStamp.layoutStart))
                it.tag = "havakisa"; L.items.append(it)
            }
        }
        return L
    }
}

extension FaceCheck {
    /// (-topo): sıcak, soğuk, uzun hava adı; öğe, resim ve dosya boyu
    static func topo(_ lines: inout [String]) {
        guard let t = Gallery.all.first(where: { $0.name == TopoFace.name })?.template else { lines.append("TOPO|YOK"); return }
        let ud = UserDefaults.standard, dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        for (i, v) in [(4, 61), (-12, 2), (24, 0), (8, 95)].enumerated() {
            ud.set(v.0, forKey: "cTemp"); ud.set(v.1, forKey: "cCode"); ud.set(Date(), forKey: "xAt")
            var d = Design(); d.template = t; d.showLoc = true; d.showMissed = true
            let L = Renderer.layout(d, photo: nil), size = Renderer.buildFile(d, photo: nil).count, b = Renderer.bakeSet(L)
            lines.append("TOPO|\(i)|no=\(FaceNumber.of(t) ?? 0)|öğe=\(L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count)|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|küçültme=\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped.joined(separator: ","))|damga=\(WxStamp.isStamped(L))")
            if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-topo-\(i).png")) }
        }
        reloads(&lines, only: [TopoFace.name])
    }
}
