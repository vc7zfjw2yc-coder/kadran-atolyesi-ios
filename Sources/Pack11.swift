import PhotosUI
import SwiftUI
import Vision

// On birinci paket (01.01.2027): Araç panosu. Yönetici: Ali Kıyak

enum CarPanel {
    private static var ud: UserDefaults { .standard }
    static var url: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("arac-resim.png") }
    static var rev: Int { get { ud.integer(forKey: "aracRev") } set { ud.set(newValue, forKey: "aracRev") } }
    static var name: String { get { let s = (ud.string(forKey: "aracAd") ?? "").trimmingCharacters(in: .whitespaces); return s.isEmpty ? "Fiorino" : s } set { ud.set(newValue, forKey: "aracAd") } }
    static var own: UIImage? { UIImage(contentsOfFile: url.path) }
    static var picture: UIImage? { own ?? Bundle.main.url(forResource: "ali_arac", withExtension: "png").flatMap { UIImage(contentsOfFile: $0.path) } }
    static var key: String {
        return "\(rev)\(name)" + CarCost.calm() + CarDays.days.map(String.init).joined(separator: ",")
    }
    /// Arabayı arka plandan ayırır (iOS 17). Olmazsa fotoğraf olduğu gibi kalır
    static func save(_ im: UIImage) {
        let p = im.downsized(maxSide: 1400)
        guard let cg = p.cgImage else { return }
        var out = p
        if #available(iOS 17.0, *) {
            let h = VNImageRequestHandler(cgImage: cg), q = VNGenerateForegroundInstanceMaskRequest()
            try? h.perform([q])
            if let r = q.results?.first, let b = try? r.generateMaskedImage(ofInstances: r.allInstances, from: h, croppedToInstancesExtent: true) {
                let ci = CIImage(cvPixelBuffer: b)
                if let g = CIContext().createCGImage(ci, from: ci.extent) { out = UIImage(cgImage: g) }
            }
        }
        let k = min(1, 500 / max(out.size.width, out.size.height)), z = CGSize(width: out.size.width * k, height: out.size.height * k), f = UIGraphicsImageRendererFormat.default()
        f.scale = 1; f.opaque = false
        let small = UIGraphicsImageRenderer(size: z, format: f).image { _ in out.draw(in: CGRect(origin: .zero, size: z)) }
        if let d = small.pngData() { try? d.write(to: url); rev += 1 }
    }
    static func clear() { try? FileManager.default.removeItem(at: url); rev += 1 }
}

extension PackFace {
    // MARK: 459 · Araç panosu
    static func carFace() -> Renderer.Layout {
        let bg = Bitmap(Renderer.W, Renderer.H), c = bg.ctx, tile = Draw.rgb(22, 24, 28), soft = Draw.rgb(164, 169, 177), sky = Draw.rgb(74, 174, 255), gold = Draw.rgb(255, 211, 56), d = CarCost.now
        c.setFillColor(UIColor.black.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: 410, height: 502))
        Draw.dot(c, 66, 62, 32, 32, Draw.rgb(74, 55, 8))
        c.setStrokeColor(gold.cgColor); c.setLineWidth(3.5); c.strokePart(UIBezierPath(ovalIn: CGRect(x: 47, y: 43, width: 38, height: 38)))
        let pf = sys(25, .heavy); mid(bg, "P", pf, 66, 62 + pf.capHeight / 2, gold)
        var L = Renderer.Layout(bg: bg)
        let hf = sys(38, .semibold), hd = Draw.Digits(hf, white), t = Templates.now(), cw = Renderer.advance(hf, ":"), x0 = 374 - 4 * hd.w - Int(cw)
        L.items.append(hd.item(x0, 60, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(hd.item(x0 + 2 * hd.w + Int(cw), 60, DataType.minute, Align.left, t.m, pad2: true))
        Renderer.drawText(bg, ":", hf, CGFloat(x0 + 2 * hd.w), 58, white)
        let nf = fit(CarPanel.name, 27, .medium, 250); right(bg, nf.1, nf.0, 374, 92, soft)

        // kalan yol ve araba
        box(bg, CGRect(x: 20, y: 108, width: 370, height: 110), 32, tile)
        let far = (d?.left ?? 0) > 0
        Renderer.drawText(bg, far ? "KALAN YOL" : "GİDİLEN YOL", sys(20, .medium), 44, 142, soft)
        let km = far ? "\(d!.left)" : d.map { "\($0.km)" } ?? "—", kf = fit(km, 54, .bold, 120, least: 34)
        Renderer.drawText(bg, kf.1, kf.0, 42, 196, white)
        Renderer.drawText(bg, "KM", sys(24, .semibold), 42 + Renderer.advance(kf.0, kf.1) + 5, 196, sky)
        Draw.dot(c, 294, 209, 82, 6, UIColor(white: 0, alpha: 0.6))
        if let im = CarPanel.picture?.cgImage {
            let k = min(166 / CGFloat(im.width), 106 / CGFloat(im.height)), w = CGFloat(im.width) * k, h = CGFloat(im.height) * k
            bg.draw(im, CGRect(x: 293 - w / 2, y: 217 - h, width: w, height: h))
        }

        // muayene, sigorta, kasko, dolum
        let days = CarDays.days.map { CarDays.left($0, now) }, icons = [["checkmark.shield.fill"], ["doc.text.fill"], ["exclamationmark.shield.fill", "shield.fill"], ["fuelpump.fill"]]
        for i in 0..<4 {
            let x: CGFloat = [62, 158, 252, 348][i], n = i < 3 ? days[i] : nil
            let near = n.map { $0 <= 15 } ?? false, calm = n.map { $0 > 120 } ?? false, col = near ? Draw.rgb(255, 75, 75) : calm ? Draw.rgb(51, 209, 122) : Draw.rgb(138, 144, 153)
            Draw.dot(c, x, 262, 33, 33, col.withAlphaComponent(near || calm ? 0.22 : 0.17))
            if near || calm { c.setStrokeColor(col.cgColor); c.setLineWidth(3); c.strokePart(UIBezierPath(ovalIn: CGRect(x: x - 33, y: 229, width: 66, height: 66))) }
            Gallery.symAny(bg, i == 2 && !near ? ["shield.fill"] : icons[i], 31, white, cx: x, cy: 262)
            mid(bg, ["Muayene", "Sigorta", "Kasko", "Dolum"][i], sys(18, .regular), x, 318, soft)
            let v = i == 3 ? d.map { "\($0.fills) kez" } ?? "—" : n.map { $0 < 0 ? "Geçti" : $0 == 0 ? "Bugün" : "\($0) gün" } ?? "—"
            mid(bg, v, sys(21, .bold), x, 342, near || calm ? col : white)
        }

        // saatin pili
        Gallery.symAny(bg, ["bolt.fill"], 19, sky, cx: 42, cy: 375)
        let bf = sys(21, .bold), pw = Renderer.advance(bf, "%")
        Renderer.drawText(bg, "%", bf, 54, 382, white)
        L.items.append(Draw.Digits(bf, white).item(Int(54 + pw), 382, DataType.battery, Align.left, 84))
        func pair(_ a: String, _ b: String, _ base: CGFloat, center: Bool) {
            let f = sys(20, .regular), g = sys(20, .bold), w = Renderer.advance(f, a) + Renderer.advance(g, b), x = center ? 205 - w / 2 : 376 - w
            Renderer.drawText(bg, a, f, x, base, soft); Renderer.drawText(bg, b, g, x + Renderer.advance(f, a), base, white)
        }
        pair("BU AY ", d.map { CarCost.money($0.tl) } ?? "—", 382, center: false)
        pair("BU AY ", d.map { CarCost.money($0.km).replacingOccurrences(of: " ₺", with: "") + " KM" } ?? "—", 470, center: true)
        box(bg, CGRect(x: 28, y: 392, width: 354, height: 48), 17, tile)
        let frames: [Bitmap] = (0...10).map { k in
            let b = Bitmap(354, 48), g = b.ctx, end = 6 + 342 * CGFloat(k) / 10
            guard k > 0 else { return b }
            g.saveGState(); g.addPath(UIBezierPath(roundedRect: CGRect(x: 6, y: 6, width: 342, height: 36), cornerRadius: 12).cgPath); g.clip()
            for s in [(6, 104), (114, 12), (130, 22), (156, 192)] as [(CGFloat, CGFloat)] where s.0 < end {
                let r = CGRect(x: s.0, y: 6, width: min(s.1, end - s.0), height: 36)
                g.saveGState(); g.clip(to: r)
                Renderer.linear(g, [Draw.rgb(108, 196, 255), Draw.rgb(27, 141, 240)], [0, 1], CGPoint(x: 0, y: 6), CGPoint(x: 0, y: 42)); g.restoreGState()
            }
            g.restoreGState()
            if k < 10 { g.setFillColor(UIColor.white.cgColor); g.fillPart(UIBezierPath(roundedRect: CGRect(x: end - 1, y: 2, width: 4.5, height: 44), cornerRadius: 2)) }
            return b
        }
        L.items.append(Renderer.Item(5, frames, 28, 392, type: Templates.gaugeBattery, sample: 8))
        return L
    }
}

struct CarPanelPage: View {
    @State private var name = CarPanel.name
    @State private var pick: PhotosPickerItem?
    @State private var busy = false
    @State private var rev = 0
    init() {}
    private func done() { rev += 1; PackFace.changed(PackFace.panel) }
    var body: some View {
        Form {
            Section {
                if rev >= 0, let im = CarPanel.picture { Image(uiImage: im).resizable().scaledToFit().frame(maxWidth: .infinity).frame(height: 130).padding(8).background(RoundedRectangle(cornerRadius: 16).fill(Color(red: 0.09, green: 0.095, blue: 0.11))) }
                PhotosPicker(selection: $pick, matching: .images) { Label(busy ? "Hazırlanıyor…" : "Galeriden araba seç", systemImage: "photo.on.rectangle") }.tint(ContentView.violet).disabled(busy)
                if CarPanel.own != nil { Button("İlk resme dön") { CarPanel.clear(); done() }.tint(ContentView.violet) }
            } header: { Text("Araba resmi") } footer: { Text("Arabanın arka planı kendiliğinden silinir. Arabanın tamamı görünen bir fotoğraf seç.") }
            Section {
                HStack { Text("Ad"); TextField("Fiorino", text: $name).multilineTextAlignment(.trailing).submitLabel(.done).onSubmit { keep() } }
            } footer: { Text("Kalan yol, yakıt ve günler Araçlarım'dan gelir. Mavi çubuk saatin pilidir. Bir bilgi değişince kadran bir kez yüklenir.") }
        }
        .onChange(of: pick) { p in
            guard let p = p else { return }
            busy = true
            Task {
                if let d = try? await p.loadTransferable(type: Data.self), let im = UIImage(data: d) { CarPanel.save(im) }
                await MainActor.run { pick = nil; busy = false; done() }
            }
        }
        .onDisappear { keep() }
    }
    private func keep() { guard name != CarPanel.name else { return }; CarPanel.name = name; name = CarPanel.name; done() }
}

extension FaceCheck {
    static func pack11(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        CarPanel.clear(); CarDays.days = [0, 0, 0]; CarCost.data = nil
        one(PackFace.panel, "bos", nil, Look1())
        let z = Calendar.current.date(from: DateComponents(year: 2020, month: 1, day: 1))!, today = Calendar.current.dateComponents([.day], from: z, to: Date()).day!
        CarDays.days = [today + 220, today + 94, today + 6]
        CarCost.data = .init(tl: 2450, other: 600, km: 1160, kurus: 211, left: 310, fills: 3, day: today)
        one(PackFace.panel, "a", nil, Look1())
        do {
            let t = Date(), ud = UserDefaults.standard; ud.removeObject(forKey: "yakitGosterilen")
            func k(_ km: Int, _ tl: Int, _ m: Double) -> String { CarCost.data = .init(tl: tl, other: 0, km: km, kurus: 200, left: 300 - km / 10, fills: 1, day: today); return CarCost.calm(t.addingTimeInterval(m * 60)) }
            lines.append("KM|\(k(100, 500, 0))|\(k(101, 500, 1))|\(k(140, 500, 60))|\(k(150, 500, 181))|\(k(151, 900, 182))")
        }
        CarCost.data = .init(tl: 2450, other: 600, km: 1160, kurus: 211, left: 310, fills: 3, day: today - 40); one(PackFace.panel, "yeniay", nil, Look1())
        CarDays.days = [today - 2, today, today + 365]; CarCost.data = .init(tl: 104_857, other: 9000, km: 12_345, kurus: 1234, left: 0, fills: 31, day: today)
        one(PackFace.panel, "cok", nil, Look1())
    }
    /// Saat günü hep iki haneli yazar ("01"). Her kadranda günün iki hanesi yanındaki ay ya da gün adına biniyor mu
    static func dayRoom(_ lines: inout [String], _ dir: URL) {
        func ink(_ b: Bitmap) -> (Int, Int)? {
            let p = b.pixels()
            var a = b.w, z = -1
            for y in 0..<b.h { for x in 0..<b.w where p[y * b.w + x] >> 24 > 90 { a = min(a, x); z = max(z, x) } }
            return z < 0 ? nil : (a, z)
        }
        var bad = 0
        for g in Gallery.all where FaceNumber.of(g.template) != nil {
            autoreleasepool {
                var d = Design(); d.template = g.template
                let L = Renderer.layout(d, photo: nil), n = FaceNumber.of(g.template) ?? 0
                for it in L.items where it.kind == 6 && it.type == DataType.day {
                    let r = Renderer.box(it).insetBy(dx: 1, dy: 4)
                    var hit = 0
                    for o in L.items where o.kind == 5 && (o.type == DataType.month || o.type == DataType.weekday) {
                        guard let k = o.imgs.indices.contains(o.sample) ? ink(o.imgs[o.sample]) : nil else { continue }
                        let q = CGRect(x: o.x + k.0, y: o.y, width: k.1 - k.0 + 1, height: o.imgs[0].h), i = r.intersection(q)
                        if !i.isNull, i.height > 8 { hit = max(hit, Int(i.width)) }
                    }
                    // zemindeki yazı: iki hanenin altı düz mü
                    let bg = L.bg.pixels(), W = L.bg.w
                    var lo = 255, hi = 0
                    for y in stride(from: max(0, Int(r.minY)), to: min(L.bg.h, Int(r.maxY)), by: 2) { for x in stride(from: max(0, Int(r.minX)), to: min(W, Int(r.maxX)), by: 1) { let v = Int(bg[y * W + x] >> 8 & 0xff); lo = min(lo, v); hi = max(hi, v) } }
                    if hit > 2 || hi - lo > 110 {
                        bad += 1
                        lines.append("GUN|\(n)|\(g.name)|binme=\(hit)|zemin=\(hi - lo)")
                        if let png = UIImage(cgImage: Renderer.compose(L).scaled(205, 251).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent(String(format: "zz-yeni-g%03d.png", n))) }
                    }
                }
            }
        }
        lines.append("GUN|toplam \(bad)")
    }
}
