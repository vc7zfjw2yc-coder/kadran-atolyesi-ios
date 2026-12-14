import UIKit

/// Canlı alan bulucu: saatin hava paketindeki hangi bilginin kadranda hangi canlı sayı alanıyla gösterildiğini bulmak için
/// deneme kadranı + bilinen değerli deneme havası. Design: Ali Kıyak
enum FieldProbe {
    /// denenecek kadran veri türleri (4 = şimdiki sıcaklık, karşılaştırma için)
    static let types = [4, 14, 15, 16, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29]

    static func face(_ s: Design) -> Data {
        let W = FaceBuilder.W, H = FaceBuilder.H
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor)
        bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        var L = Renderer.Layout(bg: bg)
        let title = Renderer.textImage(Renderer.font(2, 22), "Alan bulucu 2", UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1))
        L.items.append(Renderer.Item(4, [title], W / 2 - title.w / 2, 16))
        let nd = Renderer.digitSet(Renderer.font(2, 30), .white, .white)
        let lf = Renderer.font(2, 22)
        for (i, t) in types.enumerated() {
            let col = i % 2, row = i / 2
            let x = 24 + col * 200, y = 62 + row * 62
            let lab = Renderer.textImage(lf, "T\(t)", UIColor(white: 0.6, alpha: 1))
            L.items.append(Renderer.Item(4, [lab], x, y + 6))
            L.items.append(Renderer.Item(6, nd.imgs, x + 62, y, type: t, align: Align.left, dw: nd.w, dh: nd.h, sample: 88))
        }
        return Renderer.build(L, s, kind: 1)
    }

    /// her alana ayrı, tanınır bir değer
    static func weather() -> [UInt8] {
        var o: [UInt8] = []
        func tlv(_ t: UInt8, _ v: [UInt8]) { o.append(t); o.append(UInt8(v.count)); o += v }
        func le32(_ v: Int) -> [UInt8] { [UInt8(v & 0xff), UInt8((v >> 8) & 0xff), UInt8((v >> 16) & 0xff), UInt8((v >> 24) & 0xff)] }
        tlv(0x02, Array("Deneme".utf8))
        tlv(0x03, [1])
        tlv(0x04, [19])      // şimdiki sıcaklık
        tlv(0x08, [31])     // en düşük
        tlv(0x09, [52])     // en yüksek
        tlv(0x05, [43])     // nem
        tlv(0x0a, [65])     // hissedilen
        tlv(0x0b, [8])      // UV
        tlv(0x11, le32(87)) // görüş
        tlv(0x0c, le32(76)) // basınç
        tlv(0x1f, [6])      // rüzgâr
        tlv(0x1d, [1, 1, 0, 32, 33])
        tlv(0x1d, [2, 1, 0, 34, 35])
        tlv(0x1d, [3, 1, 0, 36, 37])
        return o
    }
}
