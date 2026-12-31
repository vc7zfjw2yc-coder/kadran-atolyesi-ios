import SwiftUI
import UIKit

/// Özel gün süsü: o gün seçili kadranın boş yerlerine küçük süsler konur, ertesi gün kadran eski hâline döner.
/// Yazıların, rakamların ve resimlerin üstüne gelmez; yeterli boş yer yoksa hiç konmaz. Yönetici: Ali Kıyak
enum Festive {
    static let kinds: [(key: String, name: String, note: String, icon: String)] = [
        ("kar", "Yılbaşı", "Kar, 31 Aralık ve 1 Ocak", "snowflake"), ("balon", "23 Nisan", "Balon", "balloon.fill"), ("bayrak", "Millî bayramlar", "Bayrak, 19 Mayıs, 30 Ağustos ve 29 Ekim", "flag.fill"),
        ("seker", "Dinî bayramlar", "Şeker, bayram boyunca", "gift.fill"), ("pasta", "Doğum günleri", "Pasta, Özel günler'deki doğum günlerinde", "birthday.cake.fill")]
    private static var ud: UserDefaults { .standard }
    static func on(_ i: Int) -> Bool { ud.bool(forKey: "sus-" + kinds[i].key) }
    static func set(_ i: Int, _ v: Bool) { ud.set(v, forKey: "sus-" + kinds[i].key); again() }
    /// Denemede ve denetimde: hangi süs (yalnız o iş parçacığında)
    static var force: Int? {
        get { Thread.current.threadDictionary["kadran.sus"] as? Int }
        set { if let v = newValue { Thread.current.threadDictionary["kadran.sus"] = v } else { Thread.current.threadDictionary.removeObject(forKey: "kadran.sus") } }
    }
    static var word: String?   // denetim

    /// O günün süsü: önce bayramlar, sonra doğum günü. all: kapalı olanlar da sayılır
    static func day(_ now: Date = Date(), all: Bool = false) -> (kind: Int, word: String)? {
        let g = Calendar(identifier: .gregorian), c = g.dateComponents([.day, .month], from: now), d = c.day ?? 0, m = c.month ?? 0
        func ok(_ i: Int) -> Bool { all || on(i) }
        if ok(0), (m == 12 && d == 31) || (m == 1 && d == 1) { return (0, "Mutlu yıllar") }
        if ok(1), m == 4, d == 23 { return (1, "23 Nisan kutlu olsun") }
        if ok(2), [[19, 5], [30, 8], [29, 10]].contains([d, m]) { return (2, m == 5 ? "19 Mayıs" : m == 8 ? "30 Ağustos" : "29 Ekim") }
        if ok(3) {
            for (n, days) in [("Ramazan Bayramı", 3), ("Kurban Bayramı", 4)] {
                guard let from = g.date(byAdding: .day, value: 1 - days, to: g.startOfDay(for: now)), let r = SpecialDays.religious(n, from) else { continue }
                let k = DayBell.left(now, r.date)
                if k >= 0, k < days { return (3, "İyi bayramlar") }
            }
        }
        if ok(4), let p = SpecialDays.list.first(where: { $0.kind == 0 && $0.day == d && $0.month == m }) { return (4, String(p.name.prefix(16)) + ": doğum günü") }
        return nil
    }
    private static var key: String { day().map { "\($0.kind)" + $0.word } ?? "" }
    /// Ayar değişti: kadran saatteyse ve çizimi değişecekse bir kez yenilenir
    static func again() {
        Model.shared.render()
        let k = key
        guard k != ud.string(forKey: "susGitti") ?? "" else { return }
        ud.set("?", forKey: "susGitti")
        tick()
    }
    static func tick() {
        let k = key
        guard k != ud.string(forKey: "susGitti") ?? "", ud.object(forKey: "faceTpl") as? Int == Model.shared.d.template, !ud.bool(forKey: "facePending"), !FaceSame.checking, !Model.shared.busy else { return }
        // gece saate bakılmaz; yılbaşı gecesi süs zaten durur
        guard Calendar.current.component(.hour, from: Date()) >= 6 || ud.string(forKey: "susGitti") == "?" else { return }
        FaceSame.check { changed in
            ud.set(k, forKey: "susGitti")
            guard changed else { FaceSame.settle(); return }
            Model.keepLog(k.isEmpty ? "Özel gün bitti: süs kalkıyor" : "Özel gün süsü: kadran yenilenecek")
            ud.set(true, forKey: "facePending")
        }
    }

    // MARK: çizim
    /// Zeminde çizili bir şey olan yerler
    private struct Edges {
        let st = 3, gw: Int, gh: Int
        var sum: [Int], lum: [Int]
        init(_ b: Bitmap) {
            gw = b.w / 3; gh = b.h / 3
            let px = b.pixels(), W = b.w, gw = self.gw, gh = self.gh
            var l = [Int](repeating: 0, count: gw * gh), e = [Int](repeating: 0, count: (gw + 1) * (gh + 1))
            for y in 0..<gh { for x in 0..<gw { let v = px[y * 3 * W + x * 3]; l[y * gw + x] = (Int((v >> 16) & 0xff) * 30 + Int((v >> 8) & 0xff) * 59 + Int(v & 0xff) * 11) / 100 } }
            for y in 0..<gh { for x in 0..<gw {
                let a = l[y * gw + x], dx = x + 1 < gw ? abs(l[y * gw + x + 1] - a) : 0, dy = y + 1 < gh ? abs(l[(y + 1) * gw + x] - a) : 0, k = (y + 1) * (gw + 1) + x + 1
                e[k] = (max(dx, dy) > 9 ? 1 : 0) + e[k - 1] + e[k - gw - 1] - e[k - gw - 2]
            } }
            sum = e; lum = l
        }
        func busy(_ r: CGRect) -> Bool {
            let x0 = max(0, Int(r.minX) / st), y0 = max(0, Int(r.minY) / st), x1 = min(gw, Int(r.maxX) / st + 1), y1 = min(gh, Int(r.maxY) / st + 1), s = gw + 1
            guard x1 > x0, y1 > y0 else { return true }
            return sum[y1 * s + x1] - sum[y0 * s + x1] - sum[y1 * s + x0] + sum[y0 * s + x0] > 0
        }
        func bright(_ r: CGRect) -> Bool { lum[min(gh - 1, max(0, Int(r.midY) / st)) * gw + min(gw - 1, max(0, Int(r.midX) / st))] > 150 }
    }
    /// Köşeleri yuvarlak ekranın içinde mi
    private static func inside(_ r: CGRect) -> Bool {
        let W = CGFloat(Renderer.W), H = CGFloat(Renderer.H), q: CGFloat = 92
        guard r.minX >= 6, r.minY >= 6, r.maxX <= W - 6, r.maxY <= H - 6 else { return false }
        for (x, y) in [(r.minX, r.minY), (r.maxX, r.minY), (r.minX, r.maxY), (r.maxX, r.maxY)] {
            let dx = max(0, q - x, x - (W - q)), dy = max(0, q - y, y - (H - q))
            if dx > 0, dy > 0, hypot(dx, dy) > q - 6 { return false }
        }
        return true
    }
    static func paint(_ L: inout Renderer.Layout, _ s: Design) {
        let f = force
        guard f != nil || s.template == Model.shared.d.template, !HideTimer.apart(s.template), let now = f.map({ (kind: $0, word: word ?? ["Mutlu yıllar", "23 Nisan kutlu olsun", "29 Ekim", "İyi bayramlar", "Doğum günü"][$0]) }) ?? day() else { return }
        let e = Edges(L.bg)
        var taken: [CGRect] = L.items.filter { $0.kind != 8 }.map { Renderer.box($0).insetBy(dx: -9, dy: -6) }
        // ibreli kadranda göbek ve ibrelerin yazısı boş kalsın
        if L.items.contains(where: { $0.kind == 8 }) { taken.append(CGRect(x: 145, y: 191, width: 120, height: 120)) }
        func open(_ r: CGRect, _ pad: CGFloat = 6) -> Bool { inside(r) && !e.busy(r.insetBy(dx: -pad, dy: -pad)) && !taken.contains { $0.intersects(r) } }
        var spots: [(CGRect, CGFloat)] = [], seed = UInt64(s.template * 7919 + now.kind * 104_729 + 17)
        func rnd(_ n: Int) -> Int { seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407; return Int((seed >> 33) % UInt64(max(1, n))) }
        // sözü yazacak yer: alttan yukarı, ortada
        let wf = UIFont.systemFont(ofSize: 19, weight: .semibold), ww = Renderer.advance(wf, now.word)
        var text: CGPoint?
        for y in stride(from: CGFloat(Renderer.H) - 38, to: 20, by: -6) { let r = CGRect(x: 205 - ww / 2 - 6, y: y, width: ww + 12, height: 28); if open(r, 9) { text = CGPoint(x: 205, y: y + 21); taken.append(r.insetBy(dx: -4, dy: -4)); break } }
        let size: [(CGFloat, CGFloat)] = [(1, 1), (0.8, 1.45), (1.5, 1), (1.7, 1), (1, 1)], big: [CGFloat] = [[30, 24, 18, 13], [34, 28, 23], [34, 27, 21], [24, 20, 16], [38, 30, 23]][now.kind], most = [22, 9, 7, 12, 8][now.kind]
        for z in big {
            var n = 0
            for _ in 0..<260 where n < most / big.count + 1 && spots.count < most {
                let w = size[now.kind].0 * z, h = size[now.kind].1 * z, r = CGRect(x: CGFloat(rnd(Renderer.W - Int(w))), y: CGFloat(rnd(Renderer.H - Int(h))), width: w, height: h)
                guard open(r) else { continue }
                spots.append((r, z)); taken.append(r.insetBy(dx: -13, dy: -13)); n += 1
            }
        }
        guard spots.count >= 4 else { return }
        L.bg = L.bg.copy()   // zemin kadranlar arasında paylaşılıyor olabilir
        for (i, p) in spots.enumerated() { draw(L.bg, now.kind, p.0, i, e.bright(p.0)) }
        if let t = text { let c: UIColor = e.bright(CGRect(x: t.x - 1, y: t.y - 10, width: 2, height: 2)) ? Draw.rgb(40, 60, 100) : .white; Renderer.drawText(L.bg, now.word, wf, t.x - ww / 2, t.y, c) }
    }
    private static func draw(_ b: Bitmap, _ k: Int, _ r: CGRect, _ i: Int, _ light: Bool) {
        let c = b.ctx, h = r.height
        c.saveGState(); defer { c.restoreGState() }
        switch k {
        case 0:
            c.setStrokeColor((light ? Draw.rgb(70, 130, 200) : Draw.rgb(214, 234, 255)).withAlphaComponent(h > 20 ? 0.9 : 0.7).cgColor); c.setLineWidth(max(1.4, h * 0.075)); c.setLineCap(.round)
            let R = h / 2 - 1, o = CGPoint(x: r.midX, y: r.midY)
            for q in 0..<6 {
                let a = CGFloat(q) * .pi / 3 + .pi / 6
                func at(_ d: CGFloat, _ g: CGFloat) -> CGPoint { CGPoint(x: o.x + cos(g) * d, y: o.y + sin(g) * d) }
                c.move(to: o); c.addLine(to: at(R, a))
                if h > 15 { let s = at(R * 0.58, a); for g in [a - 0.75, a + 0.75] { c.move(to: s); c.addLine(to: CGPoint(x: s.x + cos(g) * R * 0.32, y: s.y + sin(g) * R * 0.32)) } }
            }
            c.strokePath()
        case 1:
            let col = [Draw.rgb(255, 82, 82), Draw.rgb(255, 196, 60), Draw.rgb(80, 170, 255), Draw.rgb(90, 210, 130)][i % 4], e = CGRect(x: r.minX, y: r.minY, width: r.width, height: r.width * 1.2)
            c.setStrokeColor((light ? UIColor.darkGray : UIColor(white: 1, alpha: 0.7)).cgColor); c.setLineWidth(1.4)
            c.move(to: CGPoint(x: r.midX, y: e.maxY)); c.addCurve(to: CGPoint(x: r.midX, y: r.maxY), control1: CGPoint(x: r.midX - 5, y: e.maxY + 5), control2: CGPoint(x: r.midX + 5, y: r.maxY - 5)); c.strokePath()
            c.setFillColor(col.cgColor); c.fillEllipse(in: e)
            c.setFillColor(UIColor(white: 1, alpha: 0.4).cgColor); c.fillEllipse(in: CGRect(x: e.minX + e.width * 0.2, y: e.minY + e.height * 0.16, width: e.width * 0.2, height: e.height * 0.28))
        case 2: flag(b, r)
        case 3:
            let col = [Draw.rgb(255, 110, 150), Draw.rgb(255, 190, 70), Draw.rgb(120, 200, 255), Draw.rgb(150, 220, 130)][i % 4], q = h / 2
            c.setFillColor(col.cgColor)
            for s in [-1, 1] as [CGFloat] { c.move(to: CGPoint(x: r.midX + s * q * 0.8, y: r.midY)); c.addLine(to: CGPoint(x: r.midX + s * r.width / 2, y: r.midY - q * 0.7)); c.addLine(to: CGPoint(x: r.midX + s * r.width / 2, y: r.midY + q * 0.7)); c.closePath() }
            c.fillPath(); c.fillEllipse(in: CGRect(x: r.midX - q, y: r.minY, width: h, height: h))
            c.setStrokeColor(UIColor(white: 1, alpha: 0.75).cgColor); c.setLineWidth(max(1.5, h * 0.1)); c.addArc(center: CGPoint(x: r.midX, y: r.midY), radius: q * 0.52, startAngle: 0.4, endAngle: 4.2, clockwise: false); c.strokePath()
        default:
            Gallery.symAny(b, i % 3 == 0 ? ["birthday.cake.fill"] : i % 3 == 1 ? ["balloon.fill", "heart.fill"] : ["gift.fill"], h * 0.78, [Draw.rgb(255, 130, 180), Draw.rgb(255, 200, 80), Draw.rgb(130, 190, 255)][i % 3], cx: r.midX, cy: r.midY)
        }
    }
    /// Türk bayrağı, kanundaki ölçülerle (en 1, boy 1,5)
    static func flag(_ b: Bitmap, _ r: CGRect) {
        let c = b.ctx, G = r.height, red = Draw.rgb(227, 10, 23)
        func dot(_ x: CGFloat, _ d: CGFloat, _ col: UIColor) { c.setFillColor(col.cgColor); c.fillEllipse(in: CGRect(x: r.minX + (x - d / 2) * G, y: r.midY - d * G / 2, width: d * G, height: d * G)) }
        c.setFillColor(red.cgColor); c.fill(r)
        dot(0.5, 0.5, .white); dot(0.5625, 0.4, red)
        let o = CGPoint(x: r.minX + 0.8208 * G, y: r.midY), R = 0.125 * G
        for i in 0..<10 {
            let a = CGFloat.pi + CGFloat(i) * .pi / 5, d = i % 2 == 0 ? R : R * 0.382, p = CGPoint(x: o.x + cos(a) * d, y: o.y + sin(a) * d)
            if i == 0 { c.move(to: p) } else { c.addLine(to: p) }
        }
        c.closePath(); c.setFillColor(UIColor.white.cgColor); c.fillPath()
    }
}

struct FestivePage: View {
    @ObservedObject var m: Model
    @State private var on = Festive.kinds.indices.map { Festive.on($0) }
    @State private var show = 0
    @State private var pic: UIImage?
    init(m: Model) { self.m = m }
    private func look() {
        let s = m.d, ph = m.photo, k = show
        DispatchQueue.global(qos: .userInitiated).async {
            Festive.force = k
            let im = UIImage(cgImage: Renderer.compose(Renderer.layout(s, photo: ph)).cgImage)
            Festive.force = nil
            DispatchQueue.main.async { if k == show { pic = im } }
        }
    }
    var body: some View {
        Form {
            Section {
                HStack { Spacer()
                    ZStack { Color.black; if let p = pic { Image(uiImage: p).resizable() } else { ProgressView() } }.frame(width: 170, height: 208).clipShape(RoundedRectangle(cornerRadius: 36))
                    Spacer() }
                Picker("Önizleme", selection: $show) { ForEach(Festive.kinds.indices, id: \.self) { Text(Festive.kinds[$0].name).tag($0) } }
            } footer: { Text("Şu anki kadranında o gün böyle görünür. Süs görünmüyorsa bu kadranda boş yer yoktur.") }
            Section {
                ForEach(Festive.kinds.indices, id: \.self) { i in
                    Toggle(isOn: Binding(get: { on[i] }, set: { on[i] = $0; Festive.set(i, $0); show = i })) {
                        HStack(spacing: 12) { Image(systemName: Festive.kinds[i].icon).foregroundColor(ContentView.violet).frame(width: 26); VStack(alignment: .leading, spacing: 2) { Text(Festive.kinds[i].name); Text(Festive.kinds[i].note).font(.footnote).foregroundColor(.gray) } }
                    }.tint(ContentView.violet)
                }
            } header: { Text("Hangi günlerde") } footer: { Text("O gün kadran bir kez yüklenir, ertesi sabah bir kez daha yüklenip eski hâline döner.") }
        }
        .onAppear { look() }.onChange(of: show) { _ in pic = nil; look() }
    }
}
