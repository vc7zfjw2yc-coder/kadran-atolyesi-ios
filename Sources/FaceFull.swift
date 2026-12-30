import UIKit

/// Tam denetim (-tam): bütün kadranlar geniş değerlerle (-12°, 5 haneli adım, uzun semt, cevapsız) çizilir.
/// Öğe ve resim sayısı, dosya boyu, düşen / küçülen / taşan öğeler ve pikseli birbirine binen canlı öğeler yazılır. Yönetici: Ali Kıyak
extension FaceCheck {
    static func full(_ lines: inout [String], _ dir: URL) {
        let ud = UserDefaults.standard, dow = Templates.now().dow
        LiveText.building = ["Mamak, Şahintepe", "Mamak", "Çankaya, Kızılay", "Çankaya", "Yenimahalle", "Mamak, Misket"]
        defer { LiveText.building = nil; MissedCalls.count = 0 }
        ud.set("Mamak, Şahintepe", forKey: "xCity"); ud.set(Date(), forKey: "xAt")
        ud.set(75, forKey: "cCode"); ud.set(-12, forKey: "cTemp"); ud.set(-18, forKey: "dLo"); ud.set(-10, forKey: "dHi"); ud.set(true, forKey: "cDay")
        ud.set([75, 75, 95, 95, 61, 61, 3, 3, 0, 0, 0, 0], forKey: "hCodes"); ud.set([Int](repeating: 1, count: 12), forKey: "hDay"); ud.set([Int](repeating: 100, count: 12), forKey: "hPop")
        ud.set([-12, -12, -13, -13, -12, -11, -10, -9, -8, -7, -7, -16], forKey: "hTemp"); ud.set(Calendar.current.component(.hour, from: Date()), forKey: "hStart")
        ud.set(["08:04", "08:04"], forKey: "xRise"); ud.set(["17:26", "17:27"], forKey: "xSet")
        ud.set(100, forKey: "xHum"); ud.set(48, forKey: "xWind"); ud.set("KB", forKey: "xWdir"); ud.set(11, forKey: "xUV"); ud.set(11, forKey: "cUV"); ud.set(100, forKey: "xPop")
        ud.set([[75, -10, -18, dow], [61, -10, -13, (dow + 1) % 7], [95, -18, -22, (dow + 2) % 7], [0, -10, -11, (dow + 3) % 7], [2, 11, -13, (dow + 4) % 7]], forKey: "xFc")
        let W = Renderer.W, H = Renderer.H, back = Bitmap(W, H)
        back.ctx.setFillColor(UIColor(red: 0.2, green: 0.6, blue: 0.4, alpha: 1).cgColor); back.ctx.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        let empty = back.pixels()
        let only = Set((ud.string(forKey: "no") ?? "").split(separator: ",").compactMap { Int($0) })   // -no 47,53: yalnız bu numaralar
        for t in Gallery.all where !FaceNumber.hidden(t.template) && (only.isEmpty || only.contains(FaceNumber.of(t.template) ?? 0)) {
            autoreleasepool {
                var d = Design(); d.template = t.template; d.showWxTime = false; d.wxShort = true
                MissedCalls.count = 2
                let L = Renderer.layout(d, photo: nil), dropped = Renderer.lastDropped, shrunk = Renderer.lastShrunk
                let baked = Renderer.bakeSet(L)
                let live = L.items.filter { $0.kind != 8 && !baked.contains(ObjectIdentifier($0)) }
                var bad: [String] = []
                for it in L.items {
                    if it.kind == 8 { let r = max(it.py, it.imgs[0].h - it.py); if it.x - r < 0 || it.y - r < 0 { bad.append("ibre taşıyor \(it.x),\(it.y) r=\(r)") }; continue }
                    let b = Renderer.box(it)
                    if b.minX < 0 || b.minY < 0 || b.maxX > CGFloat(W) || b.maxY > CGFloat(H) { bad.append("taşıyor \(Renderer.itemName(it)) \(Int(b.minX)),\(Int(b.minY))-\(Int(b.maxX)),\(Int(b.maxY))") }
                }
                // sayı ve yazılar birbirine biniyor mu (gerçek pikseller)
                var masks: [Int: [UInt32]] = [:]
                let small = live.filter { ($0.kind == 5 || $0.kind == 6) && $0.imgs[0].w < 200 && $0.imgs[0].h < 200 && $0.type != Templates.gaugeBattery }
                func mask(_ i: Int) -> [UInt32] {
                    if let m = masks[i] { return m }
                    let m = Renderer.compose(Renderer.Layout(bg: back.copy(), items: [small[i]])).pixels(); masks[i] = m; return m
                }
                for i in small.indices { for j in small.indices where j > i {
                    let a = Renderer.box(small[i]).insetBy(dx: -small[i].imgs[0].w > -60 ? -CGFloat(small[i].imgs[0].w) : 0, dy: 0), b = Renderer.box(small[j]).insetBy(dx: -small[j].imgs[0].w > -60 ? -CGFloat(small[j].imgs[0].w) : 0, dy: 0)
                    let r = a.intersection(b).intersection(CGRect(x: 0, y: 0, width: W, height: H)).integral
                    guard !r.isNull, r.width >= 1, r.height >= 1 else { continue }
                    let p = mask(i), q = mask(j)
                    var n = 0
                    for y in Int(r.minY)..<min(H, Int(r.maxY)) { for x in Int(r.minX)..<min(W, Int(r.maxX)) { let k = y * W + x; if p[k] != empty[k], q[k] != empty[k] { n += 1 } } }
                    if n > 12 { bad.append("biniyor \(Renderer.itemName(small[i]))/\(small[i].tag ?? "-") + \(Renderer.itemName(small[j]))/\(small[j].tag ?? "-") \(n)px @\(Int(r.midX)),\(Int(r.midY))") }
                } }
                if let png = UIImage(cgImage: Renderer.compose(L).scaled(246, 301).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent(String(format: "zz-tam-%03d.png", t.template))) }
                let size = Renderer.buildFile(d, photo: nil).count
                if live.count > 15 { bad.append("öğe \(live.count)") }
                if FaceBuilder.lastImageCount > 110 { bad.append("resim \(FaceBuilder.lastImageCount)") }
                if size > 370_000 { bad.append("dosya \(size)") }
                if !dropped.isEmpty { bad.append("düşen " + dropped.joined(separator: ",")) }
                if !Renderer.lastDropped.isEmpty, Renderer.lastDropped != dropped { bad.append("dosyada düşen " + Renderer.lastDropped.joined(separator: ",")) }
                if !shrunk.isEmpty { bad.append("küçüldü " + shrunk.joined(separator: ",")) }
                if Renderer.lastShrink < 0.99 { bad.append("halka küçüldü \(Renderer.lastShrink)") }
                if Renderer.lastSqueeze.hasPrefix("renk") { bad.append("renk azaltıldı") }
                lines.append("TAM|\(FaceNumber.of(t.template) ?? 0)|\(t.template)|\(t.name)|öğe=\(live.count)|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|" + bad.joined(separator: " ; "))
            }
        }
    }
}
