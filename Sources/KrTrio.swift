import SwiftUI

/// Hava çemberi, Aslan ve Sade siyah'ın yuvarlak Kr hali; Kr kadranlarında açılıp kapanan simgeler. Kr'nin dosyasında bağlantı ve
/// kalori türü bilinmiyor, bu yüzden yoklar. Bir tür dosyada bir kez bulunur. Yönetici: Ali Kıyak
enum KrIcons {
    struct Kind { let key: String, name: String, icon: String, color: Color, types: [Int] }
    static let kinds: [Kind] = [
        Kind(key: "battery", name: "Pil", icon: "battery.100", color: .green, types: [KrDial.T.batteryNum, KrDial.T.battery]),
        Kind(key: "steps", name: "Adım", icon: "figure.walk", color: .green, types: [KrDial.T.steps]),
        Kind(key: "heart", name: "Nabız", icon: "heart.fill", color: .pink, types: [KrDial.T.heart]),
        Kind(key: "date", name: "Tarih", icon: "calendar", color: .red, types: [KrDial.T.day, KrDial.T.weekday, KrDial.T.monthName]),
        Kind(key: "temp", name: "Derece", icon: "thermometer.medium", color: .blue, types: [KrDial.T.temp]),
        Kind(key: "text", name: "Hava yazısı", icon: "cloud.fill", color: .blue, types: [KrDial.T.weather]),
    ]
    private static func key(_ f: KrFace) -> String { "krIcons-\(f.rawValue)" }
    /// Kullanıcının seçimi; yoksa nil (kadranın kendi hali)
    static func picked(_ f: KrFace, _ k: String) -> Bool? { (UserDefaults.standard.dictionary(forKey: key(f)) as? [String: Bool])?[k] }
    static func set(_ f: KrFace, _ k: String, _ on: Bool) {
        var d = (UserDefaults.standard.dictionary(forKey: key(f)) as? [String: Bool]) ?? [:]
        d[k] = on; UserDefaults.standard.set(d, forKey: key(f))
    }
    static func reset(_ f: KrFace) { UserDefaults.standard.removeObject(forKey: key(f)) }
    /// Yeni üç kadran: kendi simgeleri de kapanabilir
    static func flexible(_ f: KrFace) -> Bool { [.kRing, .kLion, .kPlain].contains(f) }
    static let own: [KrFace: Set<String>] = [.kRing: ["battery", "temp"], .kLion: ["battery", "steps", "heart", "date", "temp"], .kPlain: ["battery", "heart", "date", "temp"]]
    static func shows(_ f: KrFace, _ k: String) -> Bool { picked(f, k) ?? (own[f]?.contains(k) ?? false) }
}

extension KrFace.Maker {
    private var white: UIColor { .white }
    private var ud: UserDefaults { .standard }
    private func has(_ types: [Int]) -> Bool { items.contains { types.contains($0.type) } }
    private func on(_ k: String) -> Bool { KrIcons.shows(face, k) }
    private func mid(_ t: String, _ f: UIFont, _ x: CGFloat, _ base: CGFloat, _ c: UIColor = .white) { Renderer.drawText(bg, t, f, x - Renderer.advance(f, t) / 2, base, c) }
    private func cell(_ f: UIFont) -> Int { Int(ceil((0..<10).map { Renderer.advance(f, String($0)) }.max() ?? 8)) }
    /// Saat; önce iki nokta zemine, sonra canlı rakamlar
    private func dots(_ f: UIFont, _ x: Int, _ base: Int, _ cap: Int, gap: Int, r: CGFloat) -> Int {
        let w = cell(f), x0 = x - (4 * w + gap) / 2
        for q in [0.2, 0.72] as [CGFloat] { Draw.dot(bg.ctx, CGFloat(x0 + 2 * w) + CGFloat(gap) / 2, CGFloat(base) - CGFloat(cap) * q, r, r, white) }
        return x0
    }
    private func time(_ f: UIFont, _ x0: Int, _ base: Int, _ cap: Int, gap: Int, _ hh: String, _ mm: String, _ mc: UIColor = .white) {
        number(KrDial.T.hour, digits(f, CGFloat(cap)), x0, base, cap: cap, max: 2, value: hh)
        number(KrDial.T.minute, digits(f, CGFloat(cap), mc), x0 + 2 * cell(f) + gap, base, cap: cap, max: 2, value: mm)
    }
    /// Derece x'e ortalı
    private func degree(_ f: UIFont, _ cap: Int, _ x: Int, _ base: Int, _ v: String) {
        let n = tempCells, w = cell(f), dw = Int(ceil(Renderer.advance(f, "°"))) + 1, x0 = x - v.count * w / 2 - (n - v.count) * w
        number(KrDial.T.temp, digits(f, CGFloat(cap)), x0, base, cap: cap, max: n, value: v, right: true)
        let deg = ["°", "°"].map { (t: String) -> Bitmap in let b = Bitmap(dw, cap + 6); Renderer.drawText(b, t, f, 0, CGFloat(cap) + 3, white); return b }
        add(KrDial.T.tempUnit, deg, x0 + n * w, base - cap - 3, shown: [(0, x0 + n * w)])
    }
    private func percent(_ f: UIFont, _ cap: Int, _ x: Int, _ base: Int) {
        // iki hane + %: 100 olunca bir hane sola taşar
        number(KrDial.T.batteryNum, digits(f, CGFloat(cap)), x - 3 * cell(f), base, cap: cap, max: 3, value: "82", centered: false, right: true)
    }
    private var stampText: String? { (ud.object(forKey: "xAt") as? Date).map { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: $0) } }

    func trio(_ hh: String, _ mm: String, _ dd: String, _ wd: Int, _ mo: Int, _ temp: String) {
        switch face {
        case .kRing: ringDial(hh, mm, temp)
        case .kLion: lionDial(hh, mm, dd, wd, mo, temp)
        default: plainDial(hh, mm, dd, wd, temp)
        }
    }

    private func ringDial(_ hh: String, _ mm: String, _ temp: String) {
        bg.draw(TrioFace.sky(W, H).cgImage, CGRect(x: 0, y: 0, width: W, height: H))
        TrioFace.dial(bg, 180, 180, 178, 124, 86, icon: 25, sys(.semibold, 12), plain: false)
        let cf = sys(.semibold, 17), x0 = dots(cf, 180, 132, 17, gap: 8, r: 2), sf = sys(.medium, 12)
        if let lo = ud.object(forKey: "dLo") as? Int, let hi = ud.object(forKey: "dHi") as? Int { mid("↑\(hi)°  ↓\(lo)°", sf, 180, 212) }
        var c = sys(.medium, 11.5)
        while Renderer.advance(c, KrFace.city) > 116, c.pointSize > 9 { c = c.withSize(c.pointSize - 0.5) }
        mid(KrFace.city, c, 180, 234)
        let pf = sys(.medium, 10), pw = cell(pf)
        if on("battery") { Renderer.drawText(bg, "%", pf, 180 + CGFloat(pw), 253, white) }
        shot = bg.copy()
        time(cf, x0, 132, 17, gap: 8, hh, mm)
        if on("temp") { degree(sys(.medium, 38), 38, 180, 187, temp) }
        if on("battery") { percent(pf, 10, 180 + pw, 253) }
    }

    private func lionDial(_ hh: String, _ mm: String, _ dd: String, _ wd: Int, _ mo: Int, _ temp: String) {
        if let u = Bundle.main.url(forResource: "aslan_kr", withExtension: "png"), let im = UIImage(contentsOfFile: u.path)?.cgImage { bg.draw(im, CGRect(x: 0, y: 0, width: W, height: H)) }
        let L = "BarlowSemiCondensed-Light", tf = font(L, 50), x0 = dots(tf, 180, 107, 50, gap: 18, r: 3.6), sf = font(L, 11), nf = font(L, 17), pf = font(L, 13)
        mid(KrFace.city.uppercased(with: Locale(identifier: "tr_TR")), font(L, 17), 180, 46)
        if on("heart") { Gallery.symAny(bg, ["heart.fill"], 15, white, cx: 46, cy: 134); mid("BPM", sf, 46, 180) }
        if on("steps") { Gallery.symAny(bg, ["shoe.fill", "figure.walk"], 15, white, cx: 44, cy: 199); mid("ADIM", sf, 46, 246) }
        if on("temp"), let t = stampText { mid(t, sf, 77, 301) }
        if on("battery") { Gallery.symAny(bg, ["bolt.fill"], 13, white, cx: 158, cy: 343); Renderer.drawText(bg, "%", pf, CGFloat(169 + 2 * cell(pf)), 349, white) }
        shot = bg.copy()
        time(tf, x0, 107, 50, gap: 18, hh, mm, Draw.rgb(168, 182, 245))
        if on("date") {
            let df = font(L, 14), dn = digits(df, 14), wn = words(weekdays(true), df, 14, align: 1), mn = words(months(true), df, 14, align: -1), mx = 274 - mn[0].w, nx = mx - 4 - 2 * dn[0].w, wx = nx - 4 - wn[0].w
            add(KrDial.T.weekday, wn, wx, 132 - 14 - 8, shown: [(wd, wx)])
            number(KrDial.T.day, dn, nx, 132, cap: 14, max: 2, value: dd)
            add(KrDial.T.monthName, mn, mx, 132 - 14 - 8, shown: [(mo, mx)])
        }
        let nd = digits(nf, 17), w = nd[0].w
        if on("heart") { number(KrDial.T.heart, nd, 46 - 3 * w / 2, 165, cap: 17, max: 3, value: "72", centered: true) }
        if on("steps") { number(KrDial.T.steps, nd, 46 - 5 * w / 2, 231, cap: 17, max: 5, value: "6240", centered: true) }
        if on("temp") { degree(nf, 17, 75, 282, temp) }
        if on("battery") { percent(pf, 13, 168 + 2 * cell(pf), 349) }
    }

    private func plainDial(_ hh: String, _ mm: String, _ dd: String, _ wd: Int, _ temp: String) {
        bg.draw(TrioFace.shade(W, H).cgImage, CGRect(x: 0, y: 0, width: W, height: H))
        let B = "Barlow-Bold", tf = font(B, 77), x0 = dots(tf, 180, 208, 77, gap: 30, r: 8.4), cf = sys(.medium, 12), tw = tempCells * cell(cf) + Int(Renderer.advance(cf, "°")) + 5
        var c = cf
        while Renderer.advance(c, KrFace.city) > CGFloat(136 - (on("temp") ? tw : 0)), c.pointSize > 9 { c = c.withSize(c.pointSize - 0.5) }
        let cx = 214 - CGFloat(on("temp") ? tw : 0)
        Renderer.drawText(bg, KrFace.city, c, cx - Renderer.advance(c, KrFace.city), 82, white)
        TrioFace.badges(bg, bell: CGPoint(x: 84, y: 262), 32, pulse: on("heart") ? CGPoint(x: 168, y: 274) : nil, 42)
        let pf = font(B, 20), pw = cell(pf)
        if on("battery") { Renderer.drawText(bg, "%", pf, CGFloat(238 + 2 * pw), 284, white) }
        shot = bg.copy()
        time(tf, x0, 208, 77, gap: 30, hh, mm)
        if on("temp") {
            let td = digits(cf, 12), n = tempCells, dx = Int(cx) + 4
            number(KrDial.T.temp, td, dx, 82, cap: 12, max: n, value: temp, right: true)
            let dw = Int(ceil(Renderer.advance(cf, "°"))) + 1, deg = ["°", "°"].map { (t: String) -> Bitmap in let b = Bitmap(dw, 18); Renderer.drawText(b, t, cf, 0, 15, white); return b }
            add(KrDial.T.tempUnit, deg, dx + n * td[0].w, 82 - 15, shown: [(0, dx + n * td[0].w)])
        }
        if on("date") {
            let df = font(B, 14), dn = digits(df, 14), wn = words(weekdays(true), df, 14, align: 1), nx = 292 - 2 * dn[0].w, wx = nx - 5 - wn[0].w
            add(KrDial.T.weekday, wn, wx, 108 - 22, shown: [(wd, wx)])
            number(KrDial.T.day, dn, nx, 108, cap: 14, max: 2, value: dd)
        }
        if on("battery") {
            let fr = (0..<5).map { (i: Int) -> Bitmap in
                let b = Bitmap(34, 16), k = b.ctx
                k.setStrokeColor(white.cgColor); k.setLineWidth(2); k.addPath(UIBezierPath(roundedRect: CGRect(x: 1, y: 1, width: 28, height: 14), cornerRadius: 4).cgPath); k.strokePath()
                k.setFillColor(white.cgColor); k.fill(CGRect(x: 30.5, y: 5, width: 2.5, height: 6)); k.fill(CGRect(x: 4, y: 4, width: 22 * CGFloat(i + 1) / 5, height: 8))
                return b
            }
            add(KrDial.T.battery, fr, 258, 68, shown: [(3, 258)])
            percent(pf, 20, 237 + 2 * pw, 284)
        }
        if on("heart") { let nf = font(B, 14), nd = digits(nf, 14); number(KrDial.T.heart, nd, 168 - 3 * nd[0].w / 2, 298, cap: 14, max: 3, value: "72", centered: true) }
    }

    // MARK: sonradan eklenen simgeler
    /// Kadranda olmayan bilgiyi simgesiyle boş yere koyar. Canlı parçalar da önizleme resmine çizildiği için boşluk ona bakılarak bulunur
    func extraIcons(_ dd: String, _ wd: Int, _ temp: String) {
        let ink: UIColor = face == .cream || face == .qCream ? Draw.rgb(22, 21, 19) : .white, cap = W > 300 ? 15 : 12, f = sys(.semibold, CGFloat(cap)), set = digits(f, CGFloat(cap), ink), w = set[0].w, ic = cap + 5
        func need(_ k: String) -> Bool { KrIcons.picked(face, k) == true && !has(KrIcons.kinds.first { $0.key == k }?.types ?? []) }
        /// Zemine çizilen simge önizlemeye de işlenir
        func symbol(_ n: [String], _ x: Int, _ y: Int, _ col: UIColor) {
            for b in [bg, shot] { Gallery.symAny(b, n, CGFloat(cap) + 1, col, cx: CGFloat(x) + CGFloat(ic) / 2, cy: CGFloat(y) + CGFloat(cap + 6) / 2) }
        }
        struct Extra { let k: String, type: Int, n: Int, v: String, sy: String, col: UIColor, near: CGPoint }
        var extras: [Extra] = []
        extras.append(Extra(k: "steps", type: KrDial.T.steps, n: 5, v: "6240", sy: "figure.walk", col: Draw.rgb(90, 210, 110), near: CGPoint(x: 0.35, y: 0.88)))
        extras.append(Extra(k: "heart", type: KrDial.T.heart, n: 3, v: "72", sy: "heart.fill", col: Draw.rgb(255, 80, 100), near: CGPoint(x: 0.66, y: 0.88)))
        extras.append(Extra(k: "battery", type: KrDial.T.batteryNum, n: 3, v: "82", sy: "bolt.fill", col: Draw.rgb(90, 210, 110), near: CGPoint(x: 0.5, y: 0.1)))
        for e in extras where need(e.k) {
            let n = e.n
            guard let p = room(ic + n * w, cap + 6, e.near) else { continue }
            symbol([e.sy], p.0, p.1, e.col)
            number(e.type, set, p.0 + ic, p.1 + cap + 3, cap: cap, max: n, value: e.v)
        }
        if need("date") {
            let wn = words(weekdays(true), f, CGFloat(cap), align: 1, ink), h = cap + 15
            if let p = room(wn[0].w + 5 + 2 * w, h, CGPoint(x: 0.5, y: 0.12)) {
                add(KrDial.T.weekday, wn, p.0, p.1, shown: [(wd, p.0)])
                number(KrDial.T.day, set, p.0 + wn[0].w + 5, p.1 + cap + 8, cap: cap, max: 2, value: dd)
            }
        }
        if need("temp") {
            let dw = Int(ceil(Renderer.advance(f, "°"))) + 1, n = tempCells
            if let p = room(ic + n * w + dw, cap + 6, CGPoint(x: 0.7, y: 0.15)) {
                symbol(["thermometer.medium", "thermometer"], p.0, p.1, Draw.rgb(110, 180, 255))
                number(KrDial.T.temp, set, p.0 + ic, p.1 + cap + 3, cap: cap, max: n, value: temp, right: true)
                let deg = ["°", "°"].map { (t: String) -> Bitmap in let b = Bitmap(dw, cap + 6); Renderer.drawText(b, t, f, 0, CGFloat(cap) + 3, ink); return b }
                add(KrDial.T.tempUnit, deg, p.0 + ic + n * w, p.1, shown: [(0, p.0 + ic + n * w)])
            }
        }
        if need("text") {
            let sf = sys(.semibold, CGFloat(cap) * 0.8), list = wxNames, ws = list.map { (t: String) -> Bitmap in
                let a = Renderer.advance(sf, t), m = Int(ceil(list.map { Renderer.advance(sf, $0) }.max() ?? 60)) + 4, b = Bitmap(m, cap + 9)
                Renderer.drawText(b, t, sf, (CGFloat(m) - a) / 2, CGFloat(cap) + 2, ink); return b
            }
            if let p = room(ws[0].w, ws[0].h, CGPoint(x: 0.5, y: 0.85)) { add(KrDial.T.weather, ws, p.0, p.1, shown: [(min(ws.count - 1, kindNow), p.0)]) }
        }
    }
    /// İstenen yere en yakın düz alan; yuvarlak ekranda çemberin içinde
    private func room(_ w: Int, _ h: Int, _ near: CGPoint) -> (Int, Int)? {
        let px = shot.pixels(), W = self.W, H = self.H, round = face.model == .kr
        let most = face == .kNum || face == .qNum ? 12 : 46   // rakamın koyu kenar çizgisi de dolu sayılsın
        func lum(_ x: Int, _ y: Int) -> Int { let v = px[y * W + x]; return (Int((v >> 16) & 0xff) * 30 + Int((v >> 8) & 0xff) * 59 + Int(v & 0xff) * 11) / 100 }
        func flat(_ x: Int, _ y: Int) -> Bool {
            var lo = 255, hi = 0
            for yy in stride(from: y - 2, to: y + h + 2, by: 2) { for xx in stride(from: x - 3, to: x + w + 3, by: 2) {
                let l = lum(xx, yy); lo = min(lo, l); hi = max(hi, l)
                if hi - lo > most { return false }
            } }
            return true
        }
        var best: (Double, Int, Int)? = nil
        let tx: Double = Double(near.x) * Double(W), ty: Double = Double(near.y) * Double(H)
        for y in stride(from: 8, through: H - h - 8, by: 4) { for x in stride(from: 8, through: W - w - 8, by: 4) {
            if round {
                // en uzak köşe çemberin içinde kalsın
                let fx: Int = max(abs(x - W / 2), abs(x + w - W / 2)), fy: Int = max(abs(y - H / 2), abs(y + h - H / 2)), lim: Int = W / 2 - 6
                if fx * fx + fy * fy > lim * lim { continue }
            }
            let ax: Double = Double(x + w / 2) - tx, ay: Double = Double(y + h / 2) - ty, d: Double = ax * ax + ay * ay
            if best == nil || d < best!.0, flat(x, y) { best = (d, x, y) }
        } }
        return best.map { ($0.1, $0.2) }
    }
}

/// Kr sayfasında seçili kadranın simgeleri
struct KrIconCard: View {
    let face: KrFace
    let accent: Color
    let changed: () -> Void
    @State private var have: Set<String> = []
    @State private var rev = 0

    var body: some View {
        let list = KrIcons.kinds.filter { KrIcons.flexible(face) || !have.contains($0.key) }
        VStack(alignment: .leading, spacing: 12) {
            if list.isEmpty { Text("Bu kadranda hepsi zaten var.").font(.footnote).foregroundColor(.gray) }
            ForEach(list, id: \.key) { k in
                Toggle(isOn: Binding(get: { _ = rev; return KrIcons.shows(face, k.key) }, set: { v in KrIcons.set(face, k.key, v); rev += 1; changed() })) {
                    Label { Text(k.name) } icon: { Image(systemName: k.icon).foregroundColor(k.color) }
                }.tint(accent)
            }
            Text("Simge boş bir yere kendisi yerleşir; yer yoksa çıkmaz. Sonra saate yeniden gönder.").font(.footnote).foregroundColor(.gray)
        }
        .padding(14).background(RoundedRectangle(cornerRadius: 14).fill(Color.gray.opacity(0.13)))
        .onAppear { look() }.onChange(of: face) { _ in look() }
    }
    private func look() {
        let f = face
        DispatchQueue.global(qos: .userInitiated).async {
            let h = f.native()
            DispatchQueue.main.async { if f == face { have = h } }
        }
    }
}
