import SwiftUI
import UIKit

/// Dokunma denemesi: Kieslect Kr'nin hazır kadranında simgeye dokununca uygulama açılıyor. Aynı kadran motorunda bunun hangi alanla
/// yazıldığını bulmak için her karede tek bir ek alan vardır. Saat bilmediği alanı atlar; dokununca bir şey açılan kare aranan alandır.
/// Design: Ali Kıyak
enum TapProbe {
    static let pages = 6
    /// Her sayfanın kareleri (alan numaraları)
    static func fields(_ page: Int) -> [Int] {
        switch page {
        case 0, 3: return [1, 2, 3, 9, 10, 11, 12, 13, 14, 15, 16, 17]   // öğenin dış kısmı (4, 5, 6, 8 bilinen türler)
        case 1, 2: return Array(3...14)                                  // resim öğesinin içi (1 resim, 2 yer bilinir)
        default: return [2, 3, 4, 6, 7, 8, 9, 10, 11, 12, 13, 14]        // kadranın kendisi (1 öğeler, 5 tür bilinir)
        }
    }

    static func build(_ page: Int) -> Data {
        let W = FaceBuilder.W, H = FaceBuilder.H
        let fb = FaceBuilder()
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor)
        bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        Templates.label(bg, "Dokunma \(page + 1)", 2, 24, UIColor(red: 0.45, green: 1, blue: 0.55, alpha: 1), 60, 34)
        let tw = 104, th = 88, gx = 14, gy = 12
        let x0 = (W - 3 * tw - 2 * gx) / 2, y0 = 82
        let cols: [UIColor] = [.systemBlue, .systemGreen, .systemOrange, .systemPurple]
        var tiles: [(Bitmap, Int, Int)] = []
        for i in 0..<12 {
            let b = Bitmap(tw, th)
            b.ctx.setFillColor(cols[(i / 3) % 4].cgColor)
            b.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: tw, height: th), cornerRadius: 18).cgPath)
            b.ctx.fillPath()
            let t = Renderer.textImage(Renderer.font(2, 40), "\(i + 1)", .white)
            b.draw(t, CGFloat((tw - t.w) / 2), CGFloat((th - t.h) / 2))
            tiles.append((b, x0 + (i % 3) * (tw + gx), y0 + (i / 3) * (th + gy)))
        }
        let pv = bg.copy()
        for t in tiles { pv.draw(t.0, CGFloat(t.1), CGFloat(t.2)) }
        var p = pv.scaled(FaceBuilder.PW, FaceBuilder.PH).faceImage(alpha: false)
        p.dither = 0
        fb.setPreview(p)
        var b0 = bg.faceImage(alpha: false)
        b0.dither = 0
        fb.addStatic(fb.addImage(b0), 0, 0)
        let fs = fields(page), v = 5
        for (i, t) in tiles.enumerated() {
            var one: [UInt8] = []
            let f = fs[i]
            switch page {
            case 0, 1: FaceBuilder.pbVarint(&one, f, v)
            case 2, 3:
                var m: [UInt8] = []
                FaceBuilder.pbVarint(&m, 1, v); FaceBuilder.pbVarint(&m, 2, v)
                FaceBuilder.pbBytes(&one, f, m)
            default:
                var r: [UInt8] = []
                FaceBuilder.pbVarint(&r, 1, t.1); FaceBuilder.pbVarint(&r, 2, t.2)
                FaceBuilder.pbVarint(&r, 3, tw); FaceBuilder.pbVarint(&r, 4, th)
                var m: [UInt8] = []
                if page == 4 { FaceBuilder.pbBytes(&m, 1, r); FaceBuilder.pbVarint(&m, 2, v) }
                else { FaceBuilder.pbVarint(&m, 1, v); FaceBuilder.pbBytes(&m, 2, r) }
                FaceBuilder.pbBytes(&one, f, m)
                fb.cfgExtra += one
            }
            let inner = page == 1 || page == 2 ? one : [], wrap = page == 0 || page == 3 ? one : []
            fb.addStatic(fb.addImage(t.0.faceImage(alpha: true)), t.1, t.2, inner: inner, wrap: wrap)
        }
        // saat: kadranın canlı olduğu anlaşılsın
        let nd = Renderer.digitSet(Renderer.font(2, 30), .white, .white)
        let ids = nd.imgs.map { fb.addImage($0.faceImage(alpha: true)) }
        fb.addNumber(ids, W - 70 - 4 * nd.w - 10, 34, DataType.hour, nd.w, nd.h)
        fb.addNumber(ids, W - 70 - 2 * nd.w, 34, DataType.minute, nd.w, nd.h)
        return fb.build()
    }
}

struct TapProbeRow: View {
    @ObservedObject var m: Model
    @State private var ask: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Kadranda simgeye dokununca uygulama açmanın yolunu arar. Bir sayfa gönder, saatteki 12 kareye tek tek dokun. Bir şey açılırsa sayfa ve kare numarasını yaz. Sırayla git, sorun çıkarsa dur.").font(.footnote).foregroundColor(.gray)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(0..<TapProbe.pages, id: \.self) { i in
                    Button("Sayfa \(i + 1)") { ask = i }.buttonStyle(Pill(fill: Color(white: 0.25))).disabled(m.busy)
                }
            }
            Button("Normal kadranımı geri gönder") { m.send() }.buttonStyle(Pill()).disabled(m.busy)
            if !m.status.isEmpty { Text(m.status).font(.footnote).foregroundColor(m.statusColor) }
        }
        .alert("Deneme kadranı gönderilsin mi?", isPresented: Binding(get: { ask != nil }, set: { if !$0 { ask = nil } })) {
            Button("Gönder") {
                if let i = ask { m.send(file: TapProbe.build(i), label: "Dokunma denemesi \(i + 1) gönderiliyor…") }
                ask = nil
            }
            Button("Vazgeç", role: .cancel) { ask = nil }
        } message: {
            Text("Saat bu kadranı açamazsa siyah ekran olabilir ya da kendi hazır kadranına döner. Küçük de olsa saatin takılma riski vardır. Pil en az %50 olsun.")
        }
    }
}
