import SwiftUI
import UIKit

/// Numara taraması. 9. tür: {1: küçük numara (0-255), 2: {x, y, genişlik, yükseklik}, 3: sayı}, ekranda görünmez.
/// Dokunma alanıysa doğru uygulama numarası aranır: her sayfada numaraları yazılı 40 kare. Design: Ali Kıyak
enum TapSweep {
    static let cols = 5, rows = 8
    static var per: Int { cols * rows }
    static var pages: Int { (256 + per - 1) / per }
    static func range(_ page: Int) -> ClosedRange<Int> { (page * per)...min(255, page * per + per - 1) }

    /// second: numara 3. alana yazılır (1. alanda geçerli bir resim numarası durur), değilse 1. alana
    static func build(_ page: Int, second: Bool) -> Data {
        let W = FaceBuilder.W, H = FaceBuilder.H, w = 74, h = 50
        let x0 = (W - cols * w) / 2, y0 = 56
        let fb = FaceBuilder()
        let bg = Bitmap(W, H), c = bg.ctx
        c.setFillColor(UIColor.black.cgColor)
        c.fill(CGRect(x: 0, y: 0, width: W, height: H))
        let col: UIColor = second ? UIColor(red: 0.1, green: 0.4, blue: 0.75, alpha: 1) : UIColor(red: 0.1, green: 0.5, blue: 0.3, alpha: 1)
        let f = Renderer.font(2, 24)
        var cells: [(n: Int, x: Int, y: Int)] = []
        for (i, n) in range(page).enumerated() {
            let x = x0 + (i % cols) * w, y = y0 + (i / cols) * h
            cells.append((n, x, y))
            c.setFillColor(col.cgColor)
            c.addPath(UIBezierPath(roundedRect: CGRect(x: x + 2, y: y + 2, width: w - 4, height: h - 4), cornerRadius: 10).cgPath)
            c.fillPath()
            let t = Renderer.textImage(f, "\(n)", .white)
            bg.draw(t, CGFloat(x + (w - t.w) / 2), CGFloat(y + (h - t.h) / 2))
        }
        var p = bg.scaled(FaceBuilder.PW, FaceBuilder.PH).faceImage(alpha: false)
        p.dither = 0
        fb.setPreview(p)
        var b = bg.faceImage(alpha: false)
        b.dither = 0
        let id = fb.addImage(b)
        fb.addStatic(id, 0, 0)
        for e in cells {
            var r: [UInt8] = [], m: [UInt8] = [], o: [UInt8] = []
            FaceBuilder.pbVarint(&r, 1, e.x); FaceBuilder.pbVarint(&r, 2, e.y)
            FaceBuilder.pbVarint(&r, 3, w); FaceBuilder.pbVarint(&r, 4, h)
            FaceBuilder.pbVarint(&m, 1, second ? id : e.n)
            FaceBuilder.pbBytes(&m, 2, r)
            if second { FaceBuilder.pbVarint(&m, 3, e.n) }
            FaceBuilder.pbBytes(&o, 9, m)
            fb.addRaw(o)
        }
        let nd = Renderer.digitSet(Renderer.font(2, 26), .white, .white)
        let ids = nd.imgs.map { fb.addImage($0.faceImage(alpha: true)) }
        fb.addNumber(ids, W / 2 - 2 * nd.w - 5, 18, DataType.hour, nd.w, nd.h)
        fb.addNumber(ids, W / 2 + 5, 18, DataType.minute, nd.w, nd.h)
        return fb.build()
    }
}

struct TapSweepRow: View {
    @ObservedObject var m: Model
    /// Sıradaki sayfa: önce mavi (2. sayı), sonra yeşil (1. sayı)
    @AppStorage("tapSweep") private var step = 0
    private var total: Int { TapSweep.pages * 2 }
    private func name(_ s: Int) -> String {
        let r = TapSweep.range(s % TapSweep.pages)
        return (s < TapSweep.pages ? "Mavi " : "Yeşil ") + "\(r.lowerBound)-\(r.upperBound)"
    }
    private func go(_ s: Int) {
        step = s
        m.send(file: TapSweep.build(s % TapSweep.pages, second: s < TapSweep.pages), label: name(s) + " gönderiliyor…")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Numara taraması").font(.subheadline.weight(.semibold))
            Text("Saatte numaralı 40 kare çıkar. Her birine kısa dokun. Bir şey açılırsa rengi, numarayı ve ne açıldığını yaz. Toplam \(total) sayfa, istediğin yerde bırakabilirsin.").font(.footnote).foregroundColor(.gray)
            Button("Gönder: " + name(min(step, total - 1))) { go(min(step, total - 1)) }.buttonStyle(Pill()).disabled(m.busy)
            HStack(spacing: 10) {
                Button("Önceki sayfa") { go(step - 1) }.buttonStyle(Pill(fill: Color(white: 0.25))).disabled(m.busy || step <= 0)
                Button("Sonraki sayfa") { go(step + 1) }.buttonStyle(Pill(fill: Color(white: 0.25))).disabled(m.busy || step >= total - 1)
            }
        }
    }
}
