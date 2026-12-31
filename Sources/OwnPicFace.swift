import SwiftUI
import UIKit

/// Aslan kadranının düzeni, aslanın yerinde kendi resmin: iPhone resimdeki arabayı ya da kişiyi ayırır, siyah zemine koyar.
/// Ayrılamazsa resim kenarları yumuşatılmış hâliyle durur. Büyüklük, yer ve renk kullanıcının. Yönetici: Ali Kıyak
enum OwnPicFace {
    static let name = "Siyahta kendi resmim"
    /// Resmin durduğu yer: soldaki bilgilerle sağ kenar arası, tarihin altı
    private static let left: CGFloat = 100, right: CGFloat = 392, top: CGFloat = 196

    static func layout(_ s: Design) -> Renderer.Layout { TrioFace.lionFace { art($0, s) } }

    private static func art(_ bg: Bitmap, _ s: Design) {
        let W = CGFloat(bg.w), H = CGFloat(bg.h), k = s.look
        if k.fly != false, let u = Bundle.main.url(forResource: "aslan_bg", withExtension: "png"), let im = UIImage(contentsOfFile: u.path)?.cgImage {
            // kelebek aslanın resminde çizili: yalnız o köşe alınır
            bg.ctx.saveGState()
            bg.ctx.clip(to: CGRect(x: 332, y: 190, width: 78, height: 72))
            bg.draw(im, CGRect(x: 0, y: 0, width: W, height: H))
            bg.ctx.restoreGState()
        }
        guard let im = DepthFace.picture(s)?.0 else {
            Gallery.symAny(bg, ["photo"], 44, Draw.rgb(150, 160, 178), cx: 240, cy: 330)
            Draw.text(bg, "Resim seç", FaceLook.sys(ofSize: 24, weight: .medium), 240, 392, Draw.rgb(150, 160, 178))
            return
        }
        let pw = CGFloat(im.width), ph = CGFloat(im.height), found = DepthFace.cut(im), cu = found.flatMap { $0.box.width > 0.01 && $0.box.height > 0.01 ? $0 : nil }
        let box = cu?.box ?? CGRect(x: 0, y: 0, width: 1, height: 1), bw = box.width * pw, bh = box.height * ph
        // kişi fotoğrafın altında kesiliyorsa ekranın altına kadar iner ve karanlığa karışır; araba gibi bütün nesne yazıların üstünde durur
        let open = cu != nil && box.maxY > 0.96, low: CGFloat = open ? 498 : 448
        let z = CGFloat(min(2.5, max(0.5, k.zoom ?? 1))), r = min((right - left) / bw, (low - top) / bh) * z
        let cx = (left + right) / 2 + CGFloat(k.px ?? 0), foot = low + CGFloat(k.py ?? 0)
        // genişlik yalnız sağa sola açar; ortası yerinde kalır
        let rx = r * CGFloat(min(1.8, max(0.6, k.wide ?? 1)))
        let full = CGRect(x: cx - box.midX * pw * rx, y: foot - box.maxY * ph * r, width: pw * rx, height: ph * r)

        let f = Bitmap(bg.w, bg.h), g = f.ctx
        g.saveGState()
        g.translateBy(x: full.minX, y: full.maxY); g.scaleBy(x: 1, y: -1)
        let own = CGRect(x: 0, y: 0, width: full.width, height: full.height)
        if let m = cu?.mask ?? soft() { g.clip(to: own, mask: m) }
        g.draw(im, in: own)
        g.restoreGState()
        if open {
            let c = [UIColor(white: 0, alpha: 1).cgColor, UIColor(white: 0, alpha: 0).cgColor] as CFArray
            if let q = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: c, locations: [0, 1]) {
                g.saveGState(); g.setBlendMode(.destinationIn)
                g.drawLinearGradient(q, start: CGPoint(x: 0, y: foot - 78), end: CGPoint(x: 0, y: foot), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                g.restoreGState()
            }
        }
        // nesne fotoğrafın yanında kesiliyorsa o kenar düz çizgi gibi durmasın
        func side(_ x: CGFloat, _ to: CGFloat) {
            guard let q = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [UIColor(white: 0, alpha: 0).cgColor, UIColor(white: 0, alpha: 1).cgColor] as CFArray, locations: [0, 1]) else { return }
            g.saveGState(); g.setBlendMode(.destinationIn)
            g.drawLinearGradient(q, start: CGPoint(x: x, y: 0), end: CGPoint(x: to, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            g.restoreGState()
        }
        if cu != nil, box.minX < 0.02 { side(full.minX, full.minX + 46) }
        if cu != nil, box.maxX > 0.98 { side(full.maxX, full.maxX - 46) }
        if k.color != true { gray(f) }
        // soldaki bilgilerin altında resim sönük kalsın ki rakamlar okunsun
        if let q = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [UIColor(white: 0, alpha: 0.25).cgColor, UIColor(white: 0, alpha: 1).cgColor] as CFArray, locations: [0, 1]) {
            g.saveGState(); g.setBlendMode(.destinationIn)
            g.drawLinearGradient(q, start: CGPoint(x: 78, y: 0), end: CGPoint(x: 116, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            g.restoreGState()
        }
        bg.draw(f, 0, 0)
    }
    /// Siyah beyaz: aslandaki gibi koyuları biraz daha koyu
    private static func gray(_ b: Bitmap) {
        guard let d = b.ctx.data else { return }
        let n = b.w * b.h, p = d.bindMemory(to: UInt32.self, capacity: n)
        func lum(_ v: UInt32) -> Int {
            let a: UInt32 = v >> 24, r: UInt32 = (v >> 16) & 0xff, g: UInt32 = (v >> 8) & 0xff, bl: UInt32 = v & 0xff
            let sum: UInt32 = r * 77 + g * 150 + bl * 29
            let y: UInt32 = (sum >> 8) * 255 / a
            return Int(min(UInt32(255), y))
        }
        // en parlak yerleri beyaza yakın olsun: loş çekilmiş resim ekranda sönük kalmasın
        var many = [Int](repeating: 0, count: 256), all = 0
        for i in 0..<n where p[i] >> 24 > 200 { many[lum(p[i])] += 1; all += 1 }
        var hi = 255, sum = 0
        while hi > 0 { sum += many[hi]; if sum * 50 > all { break }; hi -= 1 }
        let gain = min(1.9, max(1, 240 / Double(max(1, hi))))
        let curve: [UInt32] = (0...255).map { (i: Int) -> UInt32 in
            let x: Double = min(1, Double(i) / 255 * gain)
            return UInt32(pow(x, 1.2) * 242)
        }
        for i in 0..<n where p[i] >> 24 > 0 {
            let v = p[i], a = v >> 24
            let q = curve[lum(v)] * a / 255
            p[i] = a << 24 | q << 16 | q << 8 | q
        }
    }
    /// Kenarları yumuşak maske (ayrılamayan resim için)
    private static func soft() -> CGImage? {
        let n = 128
        var px = [UInt8](repeating: 0, count: n * n)
        for y in 0..<n { for x in 0..<n {
            func side(_ v: Int) -> Double { let t = min(1, Double(min(v, n - 1 - v)) / (Double(n) * 0.16)); return t * t * (3 - 2 * t) }
            px[y * n + x] = UInt8(side(x) * side(y) * 255)
        } }
        return DepthFace.gray(px, n, n)
    }
}

/// Resim seçiminin altındaki ayarlar
struct OwnPicRows: View {
    @ObservedObject var m: Model
    let acc: Color
    private func bar(_ t: String, _ v: Binding<Double>, _ r: ClosedRange<Double>, _ step: Double) -> some View {
        HStack(spacing: 12) {
            Text(t).font(.system(size: 15)).frame(width: 104, alignment: .leading)
            Slider(value: v, in: r, step: step).tint(acc)
        }
    }
    private var moved: Bool { m.d.look.zoom != nil || m.d.look.wide != nil || m.d.look.px != nil || m.d.look.py != nil }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("", selection: Binding(get: { m.d.look.color == true }, set: { m.d.look.color = $0 ? true : nil })) {
                Text("Siyah beyaz").tag(false); Text("Renkli").tag(true)
            }.pickerStyle(.segmented)
            bar("Büyüklük", Binding(get: { m.d.look.zoom ?? 1 }, set: { m.d.look.zoom = $0 }), 0.5...2.5, 0.05)
            bar("Genişlik", Binding(get: { m.d.look.wide ?? 1 }, set: { m.d.look.wide = abs($0 - 1) < 0.01 ? nil : $0 }), 0.6...1.8, 0.05)
            bar("Sağa sola", Binding(get: { m.d.look.px ?? 0 }, set: { m.d.look.px = $0 }), -140...140, 4)
            bar("Aşağı yukarı", Binding(get: { m.d.look.py ?? 0 }, set: { m.d.look.py = $0 }), -140...140, 4)
            Toggle("Kelebek", isOn: Binding(get: { m.d.look.fly != false }, set: { m.d.look.fly = $0 ? nil : false })).font(.system(size: 15)).tint(acc)
            if moved { Button("Yerini sıfırla") { var l = m.d.look; l.zoom = nil; l.wide = nil; l.px = nil; l.py = nil; m.d.look = l }.font(.system(size: 15, weight: .medium)).tint(acc) }
        }
    }
}

extension FaceCheck {
    /// (-kendiresim): aslan düzeninde kendi resmin
    static func ownPic(_ one: (String, String, UIImage?, Look1) -> Void) {
        let n = OwnPicFace.name
        one(TrioFace.lion, "aslan", nil, Look1())
        one(n, "bos", nil, Look1())
        func load(_ f: String) -> UIImage? { Bundle.main.url(forResource: f, withExtension: "png").flatMap { UIImage(contentsOfFile: $0.path) } }
        guard let im = load("deneme-araba"), let k = load("deneme-maske")?.cgImage else { return }
        one(n, "ayrilamadi", im, Look1())
        DepthFace.testMask = k
        one(n, "siyahbeyaz", im, Look1())
        var l = Look1(); l.color = true
        one(n, "renkli", im, l)
        l.zoom = 1.4; l.px = -20; l.py = 40; l.fly = false; l.font = 1
        one(n, "buyuk", im, l)
        l.zoom = 1; l.px = nil; l.py = nil; l.wide = 1.4; one(n, "genis", im, l)
        if let a = load("deneme-yakin"), let b = load("deneme-yakin-maske")?.cgImage { DepthFace.testMask = b; one(n, "kesik", a, Look1()) }
        DepthFace.testMask = nil
    }
}
