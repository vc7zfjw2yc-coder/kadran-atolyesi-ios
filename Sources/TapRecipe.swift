import SwiftUI
import UIKit

/// Dokunma sayfası tarifi: yeni fikir için uygulamayı yeniden derlemeye gerek kalmasın. Örnek: "w9{1:v,2:R} v=1-12 c6:1"
/// w9{…}: her kare için 9. türden öğe · i3:v: karenin resim öğesine ek alan · c6:1: kadranın kendisine alan
/// v: karenin değeri · I: karenin resim numarası · R: yer ve boyut {x,y,w,h} · P: yalnız yer {x,y}. Design: Ali Kıyak
struct TapRecipe {
    indirect enum Val { case num(Int), v, image, rect, pos, msg([(Int, Val)]) }
    struct Part { let place: Character, field: Int, val: Val }
    var parts: [Part] = []
    var values: [Int] = Array(1...12)

    init?(_ text: String) {
        for w in text.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init) {
            if w.hasPrefix("v=") {
                values = []
                for r in w.dropFirst(2).split(separator: ",") {
                    let ab = r.split(separator: "-").compactMap { Int($0) }
                    if ab.count == 2, ab[0] <= ab[1], ab[1] - ab[0] < 12 { values += Array(ab[0]...ab[1]) } else if ab.count == 1 { values.append(ab[0]) } else { return nil }
                }
                continue
            }
            var c = Array(w)
            guard let p = c.first, "wic".contains(p) else { return nil }
            c.removeFirst()
            var i = 0
            guard let f = TapRecipe.int(c, &i) else { return nil }
            if i < c.count, c[i] == ":" { i += 1 }
            guard let val = TapRecipe.val(c, &i), i == c.count else { return nil }
            parts.append(Part(place: p, field: f, val: val))
        }
        values = Array(values.prefix(12))
        if parts.isEmpty || values.isEmpty { return nil }
    }
    private static func int(_ c: [Character], _ i: inout Int) -> Int? {
        var s = ""
        while i < c.count, c[i].isNumber { s.append(c[i]); i += 1 }
        return Int(s)
    }
    private static func val(_ c: [Character], _ i: inout Int) -> Val? {
        guard i < c.count else { return nil }
        switch c[i] {
        case "v": i += 1; return .v
        case "I": i += 1; return .image
        case "R": i += 1; return .rect
        case "P": i += 1; return .pos
        case "{":
            i += 1
            var m: [(Int, Val)] = []
            while i < c.count, c[i] != "}" {
                if c[i] == "," { i += 1; continue }
                guard let f = int(c, &i), i < c.count, c[i] == ":" else { return nil }
                i += 1
                guard let x = val(c, &i) else { return nil }
                m.append((f, x))
            }
            guard i < c.count else { return nil }
            i += 1
            return .msg(m)
        default:
            return int(c, &i).map { Val.num($0) }
        }
    }

    private static func write(_ o: inout [UInt8], _ f: Int, _ x: Val, v: Int, image: Int, r: (Int, Int, Int, Int)) {
        switch x {
        case .num(let n): FaceBuilder.pbVarint(&o, f, n)
        case .v: FaceBuilder.pbVarint(&o, f, v)
        case .image: FaceBuilder.pbVarint(&o, f, image)
        case .rect, .pos:
            var m: [UInt8] = []
            FaceBuilder.pbVarint(&m, 1, r.0); FaceBuilder.pbVarint(&m, 2, r.1)
            if case .rect = x { FaceBuilder.pbVarint(&m, 3, r.2); FaceBuilder.pbVarint(&m, 4, r.3) }
            FaceBuilder.pbBytes(&o, f, m)
        case .msg(let list):
            var m: [UInt8] = []
            for e in list { write(&m, e.0, e.1, v: v, image: image, r: r) }
            FaceBuilder.pbBytes(&o, f, m)
        }
    }

    func build() -> Data {
        let W = FaceBuilder.W, H = FaceBuilder.H
        let fb = FaceBuilder()
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor)
        bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        let tw = 104, th = 88, gx = 14, gy = 12
        let x0 = (W - 3 * tw - 2 * gx) / 2, y0 = 82
        let cols: [UIColor] = [.systemBlue, .systemGreen, .systemOrange, .systemPurple]
        var tiles: [(b: Bitmap, x: Int, y: Int, v: Int)] = []
        for (i, v) in values.enumerated() {
            let b = Bitmap(tw, th)
            b.ctx.setFillColor(cols[(i / 3) % 4].cgColor)
            b.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: tw, height: th), cornerRadius: 18).cgPath)
            b.ctx.fillPath()
            let t = Renderer.textImage(Renderer.font(2, 40), "\(v)", .white)
            b.draw(t, CGFloat((tw - t.w) / 2), CGFloat((th - t.h) / 2))
            tiles.append((b, x0 + (i % 3) * (tw + gx), y0 + (i / 3) * (th + gy), v))
        }
        let full = bg.copy()
        for t in tiles { full.draw(t.b, CGFloat(t.x), CGFloat(t.y)) }
        var p = full.scaled(FaceBuilder.PW, FaceBuilder.PH).faceImage(alpha: false)
        p.dither = 0
        fb.setPreview(p)
        // öğe sınırı 15: yeni tür denenirken kareler arka plana çizilir
        let inImage = parts.contains { $0.place == "i" }
        var b0 = (inImage ? bg : full).faceImage(alpha: false)
        b0.dither = 0
        fb.addStatic(fb.addImage(b0), 0, 0)
        for (n, t) in tiles.enumerated() {
            let id = fb.addImage(t.b.faceImage(alpha: true))
            var inner: [UInt8] = []
            for q in parts where q.place == "i" { TapRecipe.write(&inner, q.field, q.val, v: t.v, image: id, r: (t.x, t.y, tw, th)) }
            if inImage { fb.addStatic(id, t.x, t.y, inner: inner) }
            for q in parts where q.place == "w" {
                var o: [UInt8] = []
                TapRecipe.write(&o, q.field, q.val, v: t.v, image: id, r: (t.x, t.y, tw, th))
                fb.addRaw(o)
            }
            for q in parts where q.place == "c" && n == 0 { TapRecipe.write(&fb.cfgExtra, q.field, q.val, v: t.v, image: id, r: (t.x, t.y, tw, th)) }
        }
        let nd = Renderer.digitSet(Renderer.font(2, 30), .white, .white)
        let ids = nd.imgs.map { fb.addImage($0.faceImage(alpha: true)) }
        fb.addNumber(ids, W / 2 - 2 * nd.w - 6, 34, DataType.hour, nd.w, nd.h)
        fb.addNumber(ids, W / 2 + 6, 34, DataType.minute, nd.w, nd.h)
        return fb.build()
    }
}

struct TapRecipeRow: View {
    @ObservedObject var m: Model
    @State private var code = ""
    @State private var msg = ""
    static let presets: [(String, String)] = [
        ("A", "w9{1:v,2:R} v=1-12"), ("B", "w9{1:I,2:R,3:v} v=1-12"), ("C", "w9{1:v,2:R,3:1} v=1-12"),
        ("D", "i3:v v=1-12"), ("E", "i3:v v=1-12 c4:1"), ("F", "i3:v v=1-12 c6:1"),
    ]

    private func go(_ name: String, _ text: String) {
        guard let r = TapRecipe(text.trimmingCharacters(in: .whitespacesAndNewlines)) else { msg = "Kod anlaşılmadı. Eksiksiz yapıştır."; return }
        msg = "Son gönderilen: " + name
        m.send(file: r.build(), label: "Dokunma sayfası \(name) gönderiliyor…")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Dokunma sayfaları").font(.subheadline.weight(.semibold))
            Text("Saatte numaralı kareler çıkar, her birine tek tek dokun. Bir şey açılırsa harfi, kareyi ve ne açıldığını yaz.").font(.footnote).foregroundColor(.gray)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(TapRecipeRow.presets, id: \.0) { p in
                    Button(p.0) { go(p.0, p.1) }.buttonStyle(Pill(fill: Color(white: 0.25))).disabled(m.busy)
                }
            }
            TextField("Claude'un verdiği kod", text: $code).textFieldStyle(.roundedBorder).autocorrectionDisabled().textInputAutocapitalization(.never)
            Button("Kodu gönder") { go(code, code) }.buttonStyle(Pill()).disabled(m.busy || code.isEmpty)
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
        }
    }
}
