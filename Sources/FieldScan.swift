import SwiftUI
import UIKit

/// Canlı alan taraması: saatin kadranlara verdiği, henüz bilmediğimiz bilgileri bulur (okunmamış bildirim, ikinci hava alanı …).
/// Kadranlar ve deneme havası sırayla kendiliğinden gider, saat videoya çekilir. Design: Ali Kıyak
enum FieldScan {
    static let lists: [Int] = Array(155...180) + Array(182...219)
    static var pages: Int { (lists.count + 13) / 14 }

    private static func blank(_ title: String) -> Renderer.Layout {
        let bg = Bitmap(FaceBuilder.W, FaceBuilder.H)
        bg.ctx.setFillColor(UIColor.black.cgColor)
        bg.ctx.fill(CGRect(x: 0, y: 0, width: FaceBuilder.W, height: FaceBuilder.H))
        Templates.label(bg, title, 2, 30, UIColor(red: 0.45, green: 1, blue: 0.55, alpha: 1), 150, 14)
        return Renderer.Layout(bg: bg)
    }
    private static func cell(_ bg: Bitmap, _ i: Int, _ name: String) -> (Int, Int) {
        let x = 40 + (i % 2) * 180, y = 62 + (i / 2) * 58
        Templates.label(bg, name, 2, 26, UIColor(red: 1, green: 0.75, blue: 0.3, alpha: 1), CGFloat(x), CGFloat(y + 6))
        return (x + 78, y)
    }
    private static func nums() -> [Bitmap] { Renderer.wordSet(Renderer.font(2, 36), (0..<24).map { String($0) }, .white).imgs }

    /// Resim listesi türleri: listedeki değer kaçsa o sayı görünür
    static func listFace(_ page: Int) -> Renderer.Layout {
        var L = blank("A\(page + 1)")
        let im = nums()
        for (i, t) in lists.dropFirst(page * 14).prefix(14).enumerated() {
            let p = cell(L.bg, i, "\(t)")
            L.items.append(Renderer.Item(5, im, p.0, p.1, type: t, sample: 0))
        }
        return L
    }

    /// Sayı türleri (T) ve aynı türlerin resim listesi hali (L). T4 adım numarasını gösterir.
    static func numberFace() -> Renderer.Layout {
        var L = blank("B")
        let im = nums(), nd = Renderer.digitSet(Renderer.font(2, 36), .white, .white)
        let cells: [(Int, Bool)] = [(4, false), (4, true), (14, false), (14, true), (15, false), (16, false), (18, false),
                                    (19, false), (20, false), (20, true), (21, false), (21, true), (26, false), (30, false)]
        for (i, c) in cells.enumerated() {
            let p = cell(L.bg, i, (c.1 ? "L" : "T") + "\(c.0)")
            if c.1 { L.items.append(Renderer.Item(5, im, p.0, p.1, type: c.0, sample: 0)) }
            else { L.items.append(Renderer.Item(6, nd.imgs, p.0, p.1, type: c.0, align: Align.left, dw: nd.w, dh: nd.h, sample: 0)) }
        }
        return L
    }

    static let steps = 20
    /// Adım 1 temel değerler; sonraki her adımda tek bir alan değişir, böylece hangi alanın nereyi değiştirdiği görülür
    static func packet(_ step: Int) -> [UInt8] {
        var lo = 21, hi = 31, hum = 41, feel = 12, uv = 2, vis = 51, pr = 61, wind = 3, code = 26
        var d: [[Int]] = [[26, 13, 23], [30, 14, 24], [32, 15, 25]]
        switch step {
        case 2: lo = 17
        case 3: hi = 37
        case 4: hum = 77
        case 5: feel = 19
        case 6: uv = 8
        case 7: vis = 66
        case 8: pr = 88
        case 9: wind = 9
        case 10: d[0][1] = 5
        case 11: d[0][2] = 29
        case 12: d[1][1] = 6
        case 13: d[1][2] = 28
        case 14: d[2][1] = 7
        case 15: d[2][2] = 27
        case 16: d[0][0] = 0
        case 17: d[1][0] = 0
        case 18: d[2][0] = 0
        case 19: code = 32
        case 20: d[1][1] = 52; d[1][2] = 60
        default: break
        }
        var o: [UInt8] = []
        func tlv(_ t: UInt8, _ v: [Int]) { o.append(t); o.append(UInt8(v.count)); o += v.map { UInt8(truncatingIfNeeded: $0) } }
        func le(_ v: Int) -> [Int] { [v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff] }
        tlv(0x02, Array("Deneme".utf8).map { Int($0) })
        tlv(0x03, [code]); tlv(0x04, [step]); tlv(0x08, [lo]); tlv(0x09, [hi]); tlv(0x05, [hum]); tlv(0x0a, [feel])
        tlv(0x0b, [uv]); tlv(0x11, le(vis)); tlv(0x0c, le(pr)); tlv(0x1f, [wind])
        for k in 0..<3 { tlv(0x1d, [k + 1, d[k][0], 0, d[k][1], d[k][2]]) }
        return o
    }
}

struct FieldScanRow: View {
    @ObservedObject var m: Model

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Canlı alan taraması (deneme)").foregroundColor(.white)
            Button("1. Tam tarama (bildirimler silinmişken)") { m.scanStart(full: true) }.disabled(m.busy || m.scanning)
            Button("2. Kısa tarama (cevapsız arama varken)") { m.scanStart(full: false) }.disabled(m.busy || m.scanning)
            if m.scanning { Button("Durdur, kadranımı geri yükle") { m.scanEnd() } }
            if !m.scanNow.isEmpty { Text(m.scanNow).font(.footnote).foregroundColor(.orange) }
            Text("Saati videoya çek, ekranı kararırsa dokun. Uygulama ekranda açık kalsın. Bitince kendi kadranın kendiliğinden geri gelir.").font(.footnote).foregroundColor(.gray)
        }
    }
}
