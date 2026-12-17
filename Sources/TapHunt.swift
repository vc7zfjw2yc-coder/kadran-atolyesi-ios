import SwiftUI
import UIKit

/// Kadran biçimindeki bilinmeyen alanları bulan sihirbaz. Her adımda tek bir alan eklenmiş küçük bir kadran gider;
/// kullanıcı "Göründü" ya da "Siyah" der. Siyah: saat bu alanı tanıyor ama başka türde bekliyor.
/// 17.12.2026 ilk sonuç: öğe dışı 1-3 ve 9-12, kadran 2-4 ve 6-9, resim içi 3-6 içinde tanınan alanlar var; gerisi yok.
/// Anahtar: c = kadranın kendisi, w = öğe türü, i = resmin içi; v = sayı konuldu, e = boş mesaj konuldu. Design: Ali Kıyak
final class TapHunt: ObservableObject {
    static let shared = TapHunt()
    static let roots = ["c6", "c7", "c8", "c9", "c2", "c3", "c4", "w7", "w9", "w10", "w11", "w12", "w1", "w2", "w3", "i3", "i4", "i5", "i6"]

    /// true: göründü, false: siyah
    @Published var res: [String: Bool] = (UserDefaults.standard.dictionary(forKey: "tapHunt") as? [String: Bool]) ?? [:] {
        didSet { UserDefaults.standard.set(res, forKey: "tapHunt") }
    }
    @Published var sent: String? = nil
    private var order: [String] = UserDefaults.standard.stringArray(forKey: "tapHuntOrder") ?? [] {
        didSet { UserDefaults.standard.set(order, forKey: "tapHuntOrder") }
    }

    enum Kind { case message, number, none, odd }
    func kind(_ f: String) -> Kind? {
        guard let e = value(f + "e"), let v = value(f + "v") else { return nil }
        switch (v, e) {
        case (false, true): return .message
        case (true, false): return .number
        case (true, true): return Kind.none
        default: return .odd
        }
    }
    /// Resmin içine sayı konunca göründüğünü zaten biliyoruz (4a)
    private func value(_ k: String) -> Bool? { res[k] ?? (["i3v", "i4v", "i5v", "i6v"].contains(k) ? true : nil) }

    /// Sıradaki deneme; bitince nil
    var next: String? {
        for f in TapHunt.roots {
            if value(f + "v") == nil { return f + "v" }
            if value(f + "e") == nil { return f + "e" }
        }
        // mesaj olan alanların içi: 1'den başla, arka arkaya iki boş çıkınca bırak
        for f in TapHunt.roots where kind(f) == .message {
            var miss = 0
            for k in 1...10 {
                let g = f + "." + String(k)
                if res[g + "v"] == nil { return g + "v" }
                if res[g + "e"] == nil { return g + "e" }
                let t = kind(g)
                miss = t == Kind.none ? miss + 1 : 0
                if miss >= 2 { break }
            }
        }
        return nil
    }
    var firstPart: Bool { TapHunt.roots.contains { value($0 + "v") == nil || value($0 + "e") == nil } }
    var count: Int { res.count }

    func answer(_ ok: Bool) {
        guard let k = sent else { return }
        res[k] = ok
        order.append(k)
        sent = nil
    }
    func undo() {
        guard let k = order.last else { return }
        order.removeLast()
        res[k] = nil
        sent = nil
    }
    func reset() { res = [:]; order = []; sent = nil }

    var report: String {
        res.keys.sorted { $0.compare($1, options: .numeric) == .orderedAscending }.map { $0 + "=" + (res[$0] == true ? "G" : "S") }.joined(separator: " ")
    }

    // MARK: kadran

    /// "c6.2v" → kadranın 6. alanında, içindeki 2. alan = 1
    private static func bytes(_ key: String) -> (place: Character, data: [UInt8]) {
        let place = key.first ?? "c"
        let empty = key.hasSuffix("e")
        let path = key.dropFirst().dropLast().split(separator: ".").compactMap { Int($0) }
        var cur: [UInt8] = []
        for (n, f) in path.reversed().enumerated() {
            var o: [UInt8] = []
            if n == 0 && !empty { FaceBuilder.pbVarint(&o, f, 1) } else { FaceBuilder.pbBytes(&o, f, n == 0 ? [] : cur) }
            cur = o
        }
        return (place, cur)
    }

    static func build(_ key: String, _ number: Int) -> Data {
        let W = FaceBuilder.W, H = FaceBuilder.H
        let fb = FaceBuilder()
        let bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor)
        bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        let tile = Bitmap(220, 120)
        tile.ctx.setFillColor(UIColor.systemBlue.cgColor)
        tile.ctx.addPath(UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: 220, height: 120), cornerRadius: 24).cgPath)
        tile.ctx.fillPath()
        let t = Renderer.textImage(Renderer.font(2, 64), "\(number)", .white)
        tile.draw(t, CGFloat((tile.w - t.w) / 2), CGFloat((tile.h - t.h) / 2))
        let tx = (W - tile.w) / 2, ty = 150
        let pv = bg.copy()
        pv.draw(tile, CGFloat(tx), CGFloat(ty))
        var p = pv.scaled(FaceBuilder.PW, FaceBuilder.PH).faceImage(alpha: false)
        p.dither = 0
        fb.setPreview(p)
        var b0 = bg.faceImage(alpha: false)
        b0.dither = 0
        fb.addStatic(fb.addImage(b0), 0, 0)
        let x = bytes(key)
        let id = fb.addImage(tile.faceImage(alpha: true))
        switch x.place {
        case "i": fb.addStatic(id, tx, ty, inner: x.data)
        case "w":
            // yeni öğe türü: ayrı bir öğe olarak eklenir, mavi kutu normal kalır
            fb.addStatic(id, tx, ty)
            fb.addRaw(x.data)
        default:
            fb.addStatic(id, tx, ty)
            fb.cfgExtra += x.data
        }
        let nd = Renderer.digitSet(Renderer.font(2, 40), .white, .white)
        let ids = nd.imgs.map { fb.addImage($0.faceImage(alpha: true)) }
        fb.addNumber(ids, W / 2 - 2 * nd.w - 8, 310, DataType.hour, nd.w, nd.h)
        fb.addNumber(ids, W / 2 + 8, 310, DataType.minute, nd.w, nd.h)
        return fb.build()
    }
}

struct TapHuntRow: View {
    @ObservedObject var m: Model
    @ObservedObject var h = TapHunt.shared
    @State private var copied = false

    private func sendNext() {
        guard let k = h.next else { return }
        h.sent = k
        m.send(file: TapHunt.build(k, h.count + 1), label: "Deneme \(h.count + 1) gönderiliyor…")
    }
    private func answer(_ ok: Bool) {
        h.answer(ok)
        if h.next != nil { sendNext() }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Her adımda saate küçük bir deneme kadranı gider. Mavi kutuda adımın numarası ve altında saat görünüyorsa Göründü'ye, ekran siyahsa Siyah'a bas; sıradaki kendiliğinden gider. Dokunman gerekmez. İstediğin an bırakabilirsin, kaldığı yerden devam eder. Pil en az %50 olsun.").font(.footnote).foregroundColor(.gray)
            if h.sent != nil {
                Text("Adım \(h.count + 1): saatte \(h.count + 1) yazıyor mu?").font(.headline)
                HStack(spacing: 10) {
                    Button("Göründü") { answer(true) }.buttonStyle(Pill(fill: Color(red: 0.2, green: 0.6, blue: 0.35)))
                    Button("Siyah") { answer(false) }.buttonStyle(Pill(fill: Color(red: 0.6, green: 0.2, blue: 0.2)))
                }.disabled(m.busy)
                Button("Aynı adımı yeniden gönder") { sendNext() }.font(.footnote).disabled(m.busy)
            } else if h.next != nil {
                Button(h.count == 0 ? "Başla" : "Devam et (\(h.count) adım yapıldı)") { sendNext() }.buttonStyle(Pill()).disabled(m.busy)
            }
            if !h.firstPart { Text(h.next == nil ? "Hepsi bitti. Sonucu kopyalayıp gönder." : "İlk bölüm bitti. Sonucu şimdi kopyalayıp gönderebilirsin.").font(.footnote.weight(.semibold)).foregroundColor(.orange) }
            if h.count > 0 {
                Text(h.report).font(.caption2.monospaced()).foregroundColor(Color(white: 0.6)).textSelection(.enabled)
                HStack(spacing: 14) {
                    Button(copied ? "Kopyalandı" : "Sonucu kopyala") { UIPasteboard.general.string = h.report; copied = true }
                    Button("Son yanıtı geri al") { h.undo() }.disabled(m.busy)
                    Button("Baştan başla") { h.reset() }.foregroundColor(.red).disabled(m.busy)
                }.font(.footnote)
            }
            Button("Normal kadranımı geri gönder") { h.sent = nil; m.send() }.buttonStyle(Pill(fill: Color(white: 0.25))).disabled(m.busy)
            if !m.status.isEmpty { Text(m.status).font(.footnote).foregroundColor(m.statusColor) }
        }
        .onChange(of: h.count) { _ in copied = false }
    }
}
