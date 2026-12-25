import UIKit

/// Geliştirme denetimi: tüm kadranları konum + "Hava güncellendi" + bağlantı açıkken çizer,
/// düşen öğeleri ve konum yazısının çakıştığı öğeleri raporlar. Yalnız "-faceCheck" ile açılınca çalışır.
enum FaceCheck {
    /// Pil uyarısı kadranı: resmi ve dosya boyu
    private static func alert(_ lines: inout [String], _ dir: URL) {
        let AL = FaceAlert.layout("23:50", level: 18)
        lines.append("BOYUT|uyari|pil|\(Renderer.build(AL, Design(), kind: 1).count)|\(AL.items.count) öğe")
        if let png = UIImage(cgImage: Renderer.compose(FaceAlert.layout("16:30", level: 34, kind: .day)).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-uyari-gun.png")) }
        // Hava ekranı: gizli uyarı kapalı ve açıkken; öğe, resim sayısı ve dosya boyu
        if let t = Gallery.all.first(where: { $0.name == "Hava ekranı" })?.template {
            var d = Design(); d.template = t; d.showMissed = true; d.showWxTime = false
            LiveText.building = ["Mamak, Misket", "Mamak", "Mamak, Ege", "Mamak, Kutlu", "Çankaya, Kızılay", "Çankaya", "Mamak, Şahintepe", "Keçiören"]
            for stamp in [false, true] {
                d.wxStamp = stamp
                let L = Renderer.layout(d, photo: nil), b = Renderer.bakeSet(L)
                let n = L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count
                let size = Renderer.buildFile(d, photo: nil).count
                lines.append("GIZLI|uyari|damga=\(stamp)|öğe=\(n)|var=\(L.items.contains { $0.tag == FaceAlert.tag })|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|düşen=\(Renderer.lastDropped.joined(separator: ","))|" + L.items.filter { !b.contains(ObjectIdentifier($0)) }.map { "\($0.kind)/\($0.type)/\($0.tag ?? "-")" }.joined(separator: " "))
                for e in FaceBuilder.lastNumbers where e.type == LiveText.typeCity { lines.append("PARCA|\(stamp)|\(e.x),\(e.y)|\(e.ids)") }
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-gizli-\(stamp).png")) }
                let A = Renderer.Layout(bg: L.bg, items: L.items.map { (it: Renderer.Item) -> Renderer.Item in
                    guard it.tag == FaceAlert.tag else { return it }
                    return Renderer.Item(6, it.imgs, it.x, it.y, type: it.type, align: it.align, dw: it.dw, dh: it.dh, sample: 9)
                })
                if let png = UIImage(cgImage: Renderer.compose(A).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-acik-\(stamp).png")) }
            }
            LiveText.building = nil
        }
        for i in FaceAlert.styles.indices {
            if let png = FaceAlert.sample(i, i == 2 ? 1 : 0).pngData() { try? png.write(to: dir.appendingPathComponent("zz-uyari\(i).png")) }
        }
    }

    static func run() {
        let ud = UserDefaults.standard
        ud.set("Mamak, Misket", forKey: "xCity")
        ud.set(Date(), forKey: "xAt")
        let fm = FileManager.default
        let dir = fm.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("facecheck")
        try? fm.removeItem(at: dir)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        var lines: [String] = []
        if CommandLine.arguments.contains("-yalnizUyari") {   // hızlı: yalnız uyarı kadranı
            alert(&lines, dir)
            try? lines.joined(separator: "\n").write(to: dir.appendingPathComponent("rapor.txt"), atomically: true, encoding: .utf8)
            return
        }
        if CommandLine.arguments.contains("-yalnizCam") {   // hızlı: yalnız Liquid Glass
            glass(&lines, dir)
            din(&lines, dir)
            try? lines.joined(separator: "\n").write(to: dir.appendingPathComponent("rapor.txt"), atomically: true, encoding: .utf8)
            return
        }
        for t in Gallery.all {
            var d = Design()
            d.template = t.template
            d.steps = false; d.heart = false; d.date = true; d.battery = true
            d.showWeather = true; d.showWxTime = true; d.showLoc = true
            let L = Renderer.layout(d, photo: nil)
            let dropped = Renderer.lastDropped
            let baked = Renderer.bakeSet(L)
            let live = L.items.filter { $0.kind != 8 && !baked.contains(ObjectIdentifier($0)) }.count
            var info = "yok"
            if let k = L.items.first(where: { $0.tag == "konum" }) {
                let r = Renderer.box(k)
                let hits = Renderer.groups(L).filter { $0.key != "konum" && $0.rect.insetBy(dx: 2, dy: 2).intersects(r) }.map { $0.key }
                info = (baked.contains(ObjectIdentifier(k)) ? "gömülü" : "CANLI") + " y=\(Int(r.minY))-\(Int(r.maxY))" + (hits.isEmpty ? "" : " ÇAKIŞMA:" + hits.joined(separator: ","))
            } else if Renderer.hasOwnCity(t.template) { info = "kendi semti" }
            lines.append("CHECK|\(t.template)|\(t.name)|canli=\(live)|dusen=\(dropped.joined(separator: ","))|konum=\(info)")
            let img = Renderer.compose(L).scaled(205, 251)
            if let png = UIImage(cgImage: img.cgImage).pngData() {
                try? png.write(to: dir.appendingPathComponent(String(format: "%03d", t.template) + ".png"))
            }
            // aynı kadran, kısa güncelleme saati + canlı cevapsız açıkken
            var e = d; e.wxShort = true; e.showWxTime = false; e.showMissed = true; e.digiOn = false
            MissedCalls.count = 1
            let L3 = Renderer.layout(e, photo: nil)
            func where3(_ tag: String) -> String {
                var r = CGRect.null
                for it in L3.items where it.tag == tag {
                    var q = Renderer.box(it)
                    if tag == "cevapsiz" { q = CGRect(x: q.midX, y: q.minY, width: q.width / 2, height: q.height) }
                    r = r.union(q)
                }
                guard !r.isNull else { return "YOK" }
                let hits = L3.items.filter { it in it.tag != tag && it.kind != 8 && it.kind != 4 && it.imgs[0].w < 150 && it.type != LiveText.typeMissed && Renderer.box(it).insetBy(dx: 2, dy: 2).intersects(r) }.map { "\($0.tag ?? "-")/\($0.type)" }
                return "\(Int(r.minX)),\(Int(r.minY))-\(Int(r.maxX)),\(Int(r.maxY))" + (hits.isEmpty ? "" : " ÇAKIŞMA:" + Set(hits).sorted().joined(separator: ","))
            }
            lines.append("KISACHECK|\(t.template)|\(t.name)|saat=\(where3("havakisa"))|cevapsiz=\(where3("cevapsiz"))|dusen=\(Renderer.lastDropped.joined(separator: ","))|resim=\(Set(L3.items.flatMap { $0.imgs.map { ObjectIdentifier($0) } }).count)|semt=\(L3.items.first { $0.tag == "konum" || $0.type == LiveText.typeCity }.map { $0.kind == 6 ? "canli" : "sabit" } ?? "yok")")
            // ekran sınırı: küçültülen ya da hâlâ taşan öğeler, ekrandan uzun ibreler (iki ayarla)
            var over = Renderer.lastShrunk.map { "küçüldü " + $0 }
            for it in L.items + L3.items {
                if it.kind == 8 {
                    let r = max(it.py, it.imgs[0].h - it.py)   // dosyaya yazılan yarıçap
                    if it.x - r < 0 || it.y - r < 0 { over.append("ibre \(it.x),\(it.y) r=\(r)") }
                    continue
                }
                let b = Renderer.box(it)
                if b.minX < 0 || b.minY < 0 || b.maxX > CGFloat(Renderer.W) || b.maxY > CGFloat(Renderer.H) { over.append("taşıyor \(Renderer.itemName(it)) \(Int(b.minX)),\(Int(b.minY))-\(Int(b.maxX)),\(Int(b.maxY))") }
            }
            if !over.isEmpty { lines.append("TASMA|\(t.template)|\(t.name)|" + Array(Set(over)).sorted().joined(separator: "; ")) }
            MissedCalls.count = 0
            // aynı kadran, cevapsız arama varken
            MissedCalls.count = 2
            var d2 = d; d2.showMissed = true
            let L2 = Renderer.layout(d2, photo: nil)
            if AppleMissed.isApple(t.template) {
                let b2 = Renderer.bakeSet(L2)
                let live = L2.items.filter { $0.kind != 8 && !b2.contains(ObjectIdentifier($0)) }
                let placed = L2.items.contains { $0.tag == "cevapsiz" }
                lines.append("APPLECEV|\(t.template)|\(t.name)|" + (placed ? "VAR" : "YOK") + "|\(AppleMissed.lastResult)|canli=\(live.count)|" + live.map { Renderer.itemName($0) }.joined(separator: ","))
            }
            lines.append("CEVAPSIZ|\(t.template)|\(t.name)|" + (L2.items.contains { $0.tag == "havasaat" } ? "var" : "YOK"))
            if let png = UIImage(cgImage: Renderer.compose(L2).scaled(205, 251).cgImage).pngData() {
                try? png.write(to: dir.appendingPathComponent(String(format: "%03d", t.template) + "-cevapsiz.png"))
            }
            MissedCalls.count = 0
        }
        // Gerçek hava: her havanın fotoğraflı görünümü
        for (fn, pre) in [("Hareketli hava", "gercek"), ("Gökyüzü hava", "gok"), ("Gökyüzü hava sabit", "goks"), ("Gökyüzü hava 2", "gok2")] { if let t = Gallery.all.first(where: { $0.name == fn })?.template {
            for n in ["acik_gunduz", "acik_gece", "parcali_gunduz", "parcali_gece", "bulutlu", "sisli", "yagmurlu", "karli", "firtina"] + (pre != "gercek" ? ["bulutlu_gece", "gunesli", "alacakaranlik"] : []) {
                Gallery.skyOverride = n
                var d = Design(); d.template = t
                let L = Renderer.layout(d, photo: nil)
                // saatteki gibi: semt adları ve cevapsız da dosyada
                LiveText.building = ["Mamak, Misket", "Mamak, Ege", "Mamak, Boğaziçi", "Mamak, Kutlu", "Çankaya, Kızılay", "Mamak, Şahintepe", "Mamak, Abidinpaşa", "Keçiören, Etlik"]
                MissedCalls.count = 3
                lines.append("BOYUT|\(pre)|\(n)|\(Renderer.buildFile(d, photo: nil).count)|\(Renderer.lastSqueeze)")
                LiveText.building = nil; MissedCalls.count = 0
                for c in L.items where c.tag == "bulut" {
                    let m = c.imgs[min(3, c.imgs.count - 1)]
                    var sum = 0, nz = 0
                    if let dp = m.ctx.data {
                        let px = dp.assumingMemoryBound(to: UInt8.self)
                        for i in stride(from: 3, to: m.h * m.ctx.bytesPerRow, by: 4) { sum += Int(px[i]); if px[i] > 0 { nz += 1 } }
                    }
                    lines.append("BULUT|\(pre)|\(n)|kind=\(c.kind) x=\(c.x) y=\(c.y) dw=\(c.dw) n=\(c.imgs.count) w=\(m.w) h=\(m.h) sample=\(c.sample) ortAlfa=\(sum / max(1, m.w * m.h)) dolu=\(nz)")
                }
                if let png = UIImage(cgImage: Renderer.compose(L).scaled(205, 251).cgImage).pngData() {
                    try? png.write(to: dir.appendingPathComponent("zz-\(pre)-\(n).png"))
                }
            }
            Gallery.skyOverride = nil
        } }
        alert(&lines, dir)
        let rep = lines.joined(separator: "\n")
        try? rep.write(to: dir.appendingPathComponent("rapor.txt"), atomically: true, encoding: .utf8)
        print(rep)
    }
}
