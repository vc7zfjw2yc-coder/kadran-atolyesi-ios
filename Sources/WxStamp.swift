import SwiftUI
import UIKit

/// "Hava güncellendi" saatini kadranı yeniden yüklemeden değiştirir. Saat, hava koduna göre kadrandaki 24 resimden birini
/// seçiyor; o resimlerin yerine saat yazıları konur ve hava koduna güncelleme saati yazılır. Hava simgesi bu sırada kadrana
/// çizili gider, hava değişince kadran bir kez yenilenir. Yönetici: Ali Kıyak
enum WxStamp {
    private static var ud: UserDefaults { .standard }

    /// Saatte videoyla ölçüldü: 0–47 hava kodu → saatin seçtiği resmin sırası
    static let slot: [Int] = [21, 22, 8, 20, 20, 14, 14, 14, 5, 3, 5, 3, 3, 16, 17, 0, 15, 6, 9, 4, 4, 4, 4, 23,
                              23, 2, 2, 2, 2, 12, 11, 1, 18, 2, 2, 14, 7, 13, 13, 13, 3, 6, 17, 6, 11, 19, 17, 19]
    /// 10. resmi seçen kod yok: 23 resim kalıyor. Kadran her yüklendiğinde bunlara o andan başlayan 23 yarım saat yazılır
    /// (14:30, 15:00 …, 11,5 saat). Sona yaklaşınca kadran bir kez yenilenir ve yeni yarım saatleri alır.
    static let used: [Int] = Array(0...9) + Array(11...23)
    static func floorHalf(_ d: Date) -> Date { Date(timeIntervalSince1970: floor(d.timeIntervalSince1970 / 1800) * 1800) }
    /// Gönderilmekte olan kadranın başlangıcı (önizlemede nil: şimdiden başlar)
    static var building: Date? = nil
    static var layoutStart: Date { FaceSame.drawnStart ?? building ?? (ud.object(forKey: "xAt") as? Date ?? Date()) }
    /// Saatteki kadranın başlangıcı
    static var faceStart: Date? {
        get { ud.object(forKey: "stampStart") as? Date }
        set { if let v = newValue { ud.set(v, forKey: "stampStart") } else { ud.removeObject(forKey: "stampStart") } }
    }
    static func index(_ at: Date, _ start: Date) -> Int { Int(floor(floorHalf(at).timeIntervalSince(floorHalf(start)) / 1800 + 0.5)) }
    static func slotAt(_ at: Date, _ start: Date) -> Int { used[max(0, min(used.count - 1, index(at, start)))] }
    /// İlk resim kadranın gittiği gerçek dakika (14:37), sonrakiler yarım saatler (15:00, 15:30 …): hava o saatlerde gönderiliyor
    static func labels(_ start: Date) -> [String] {
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        var o = [String](repeating: "--:--", count: 24)
        for (k, sl) in used.enumerated() { o[sl] = f.string(from: k == 0 ? start : floorHalf(start).addingTimeInterval(Double(k) * 1800)) }
        return o
    }

    /// Şu anki havanın resim sırası
    static var nowSlot: Int {
        let p = WxPreview.now
        let c = p?.code ?? (ud.object(forKey: "cCode") as? Int ?? 3), day = p?.day ?? WeatherFetcher.dayNow
        return slot[max(0, min(47, WeatherFetcher.toWatch(c, day: day)))]
    }

    /// Saatteki kadran bu yöntemle mi gitti
    static var onFace: Bool { get { ud.bool(forKey: "stampOnFace") } set { ud.set(newValue, forKey: "stampOnFace") } }

    /// Hava paketindeki kodun (alan 03) yerine güncelleme saatini koyar
    static func stamp(_ p: [UInt8], _ at: Date, _ start: Date) -> [UInt8] {
        var o = p, i = 0
        while i + 1 < o.count {
            let n = Int(o[i + 1])
            if o[i] == 0x03, n >= 1, i + 2 < o.count {
                o[i + 2] = UInt8(slot.firstIndex(of: slotAt(at, start)) ?? 26)
                return o
            }
            i += 2 + n
        }
        return o
    }

    /// Yalnız hava gönderilirken: saatteki kadrana uygun paket
    static func outgoing(_ p: [UInt8], at: Date = Date()) -> [UInt8] {
        let q = LiveText.patch(p, LiveText.onFace)
        if LiveText.onFace.oxy, !Coach.active { return RingFace.oxyStamp(q, RingFace.oxyStart) }
        guard onFace, !Coach.active || HideTimer.running, let st = faceStart else { return q }
        return stamp(q, at, st)
    }

    /// Kadranla birlikte giden paket. Yarım saatler kadranla birlikte değiştiği için hava alınmamış olsa da son paket yeni sırayla gider.
    static func withFace(_ weather: [UInt8]?, stamped: Bool, start: Date, live: LiveText.State) -> [UInt8]? {
        if let w0 = weather { let w = LiveText.patch(w0, live); if live.oxy { return RingFace.oxyStamp(w, nil) }; return stamped ? stamp(w, Date(), start) : w }
        guard stamped || onFace || live.any || LiveText.onFace.any, let last = ud.data(forKey: "lastWx") else { return nil }
        let p = LiveText.patch([UInt8](last), live)
        if live.oxy { return RingFace.oxyStamp(p, nil) }
        return stamped ? stamp(p, ud.object(forKey: "xAt") as? Date ?? Date(), start) : p
    }

    /// Yarım saatlik hava gönderimi tam :00 ve :30'da olsun ki yazan saat gerçek saat olsun
    static func due(_ last: Date?) -> Bool { floorHalf(Date()) > floorHalf(last ?? .distantPast) }

    static func isStamped(_ L: Renderer.Layout) -> Bool { L.items.contains { $0.kind == 5 && ($0.tag == "havasaat" || $0.tag == "havakisa") } }

    /// "14:30" yazısı iki ayrı canlı parça: saat (12 resim) ve dakika (2 resim). Tek parça 23 geniş resim dosyayı büyütüyor,
    /// uygulama da arka planın renklerini azaltıp bantlı gösteriyordu. Kadran kalabalıksa tek parça kalır (öğe sınırı).
    static func timeParts(_ f: UIFont, _ col: UIColor, split: Bool) -> (parts: [(imgs: [Bitmap], dx: Int)], w: Int, h: Int) {
        let all = labels(layoutStart)
        guard split else {
            let ws = Renderer.wordSet(f, all, col)
            return ([(ws.imgs, 0)], ws.w, ws.h)
        }
        func part(_ t: [String]) -> (imgs: [Bitmap], w: Int, h: Int) {
            // aynı yazı aynı resim nesnesi olsun: dosyaya bir kez girer
            let uniq = Array(Set(t)).sorted()
            let ws = Renderer.wordSet(f, uniq, col)
            return (t.map { ws.imgs[uniq.firstIndex(of: $0)!] }, ws.w, ws.h)
        }
        let h = part(all.map { String($0.prefix(2)) }), m = part(all.map { String($0.suffix(3)) })
        // resimlerin iki yanında 3'er piksel boşluk var, araları açılmasın
        return ([(h.imgs, 0), (m.imgs, h.w - 5)], h.w - 5 + m.w, h.h)
    }
    static func canSplit(_ L: Renderer.Layout) -> Bool { L.items.filter { $0.kind == 5 || $0.kind == 6 }.count <= 11 }

    /// Hava durumunun altına küçük "↻ 20:30" koyar; kadranda hava yoksa bir şey eklemez
    static func addShort(_ L: inout Renderer.Layout, _ s: Design) -> Bool {
        guard Renderer.open(s, "wxshort", s.wxShort), !L.items.contains(where: { $0.tag == "havakisa" }), let at = ud.object(forKey: "xAt") as? Date else { return false }
        let wx = L.items.filter { ($0.kind == 5 || $0.kind == 6) && $0.tag == nil && [Weather.typeTemp, Weather.typeUnit, Weather.typeIcon].contains($0.type) }
        guard wx.contains(where: { $0.type == Weather.typeTemp }) else { return addShortFree(&L, s, at) }
        var r = CGRect.null
        for it in wx { r = r.union(Renderer.box(it)) }
        let o = s.offset("hava")   // kullanıcı havayı sürüklediyse saat de yanında gitsin
        r = r.offsetBy(dx: CGFloat(o.0), dy: CGFloat(o.1))
        let f = Renderer.font(2, 24)
        // ok yazı tipinde yok, küçük ve kesik çıkıyordu: simge olarak çiz
        let arrow = Bitmap(24, 24)
        var ws = timeParts(f, .white, split: canSplit(L))
        let w = arrow.w + 2 + ws.w, H = FaceBuilder.H, W = FaceBuilder.W
        let x = max(8, min(W - 8 - w, Int(r.midX) - w / 2))
        // altta yer yoksa üstüne
        let y = Int(r.maxY) + 2 + ws.h <= H - 8 ? Int(r.maxY) + 2 : max(8, Int(r.minY) - 2 - ws.h)
        // altında tarih, adım gibi başka bir öğe varsa üstüne binme: en yakın boş yere geç
        if s.offset("havakisa") == (0, 0) {
            let mine = CGRect(x: x, y: y, width: w, height: ws.h).insetBy(dx: 3, dy: 4)
            let skip = Set(wx.map { ObjectIdentifier($0) })
            for g in Renderer.groups(L) {
                let q = s.offset(g.key)
                for it in g.items where (it.kind == 5 || it.kind == 6) && !skip.contains(ObjectIdentifier(it)) {
                    let b = Renderer.box(it)
                    if it.kind == 6 || b.width * b.height < 20000, b.offsetBy(dx: CGFloat(q.0), dy: CGFloat(q.1)).intersects(mine) { return addShortFree(&L, s, at) }
                }
            }
        }
        if s.offset("havakisa") == (0, 0), SpotMap(L, s, reserve: false).hits(CGRect(x: x, y: y, width: w, height: ws.h).insetBy(dx: 2, dy: 4)) { return addShortFree(&L, s, at) }
        // açık zeminde beyaz yazı görünmüyordu
        let px = L.bg.pixels()
        var sum = 0, cnt = 0
        for yy in stride(from: max(0, y), to: min(H, y + ws.h), by: 3) { for xx in stride(from: x, to: min(W, x + w), by: 3) {
            let v = px[yy * W + xx]
            sum += Int((v >> 16) & 0xff) * 30 + Int((v >> 8) & 0xff) * 59 + Int(v & 0xff) * 11; cnt += 100
        } }
        let ink: UIColor = cnt > 0 && sum / cnt > 170 ? .black : .white
        if ink == .black { ws = timeParts(f, ink, split: canSplit(L)) }
        Gallery.symAny(arrow, ["arrow.clockwise"], 18, ink, cx: 12, cy: 12)
        let a = Renderer.Item(4, [arrow], x, y + (ws.h - arrow.h) / 2)
        a.tag = "havakisa"
        L.items.append(a)
        for p in ws.parts {
            let b = Renderer.Item(5, p.imgs, x + arrow.w + 2 + p.dx, y, type: Weather.typeIcon, sample: slotAt(at, layoutStart))
            b.tag = "havakisa"
            L.items.append(b)
        }
        return true
    }

    /// Kalabalık kadran: ok, saat ve dakika tek canlı öğe olur (öğe sınırı 15)
    static func mergeShort(_ L: inout Renderer.Layout) {
        let mine = L.items.filter { $0.tag == "havakisa" }
        guard mine.count > 1, let live = mine.first(where: { $0.kind == 5 }) else { return }
        var r = CGRect.null
        for it in mine { r = r.union(Renderer.box(it)) }
        var made: [String: Bitmap] = [:]
        let imgs = (0..<live.imgs.count).map { i -> Bitmap in
            let key = mine.map { it in String(UInt(bitPattern: ObjectIdentifier(it.imgs[it.kind == 5 ? i : 0]).hashValue)) }.joined(separator: "-")
            if let b = made[key] { return b }
            let b = Bitmap(Int(r.width), Int(r.height))
            for it in mine { b.draw(it.imgs[it.kind == 5 ? i : 0], CGFloat(it.x) - r.minX, CGFloat(it.y) - r.minY) }
            made[key] = b
            return b
        }
        let n = Renderer.Item(5, imgs, Int(r.minX), Int(r.minY), type: live.type, sample: live.sample)
        n.tag = "havakisa"
        L.items.removeAll { $0.tag == "havakisa" }
        L.items.append(n)
    }

    /// Havası kadrana özel çizilmiş (ya da hiç olmayan) kadranlar: saat, derecenin yakınındaki en boş yere konur
    private static func addShortFree(_ L: inout Renderer.Layout, _ s: Design, _ at: Date) -> Bool {
        let W = FaceBuilder.W, H = FaceBuilder.H
        // kullanıcının sürüklediği öğeler yeni yerleriyle hesaba katılır
        var off: [ObjectIdentifier: (Int, Int)] = [:]
        for g in Renderer.groups(L) {
            let o = s.offset(g.key)
            if o.0 != 0 || o.1 != 0 { for it in g.items { off[ObjectIdentifier(it)] = o } }
        }
        func rect(_ it: Renderer.Item) -> CGRect {
            let o = off[ObjectIdentifier(it)] ?? (0, 0)
            return Renderer.box(it).offsetBy(dx: CGFloat(o.0), dy: CGFloat(o.1))
        }
        let temp = L.items.first { $0.kind == 6 && $0.type == Weather.typeTemp }.map { rect($0) }
        let b = L.bg.copy()
        var boxes: [CGRect] = []
        for it in L.items where it.kind != 8 {
            let o = off[ObjectIdentifier(it)] ?? (0, 0), r = rect(it)
            if it.kind == 4 || it.kind == 5 { b.draw(it.imgs[it.kind == 5 ? max(0, min(it.imgs.count - 1, it.sample)) : 0], CGFloat(it.x + o.0), CGFloat(it.y + o.1)) }
            // büyük halkaların içi boş olabilir: onlarda yalnız çizilen yerlere bakılır
            if it.kind == 6 || r.width * r.height < 20000 { boxes.append(r.insetBy(dx: -3, dy: -3)) }
        }
        // cevapsız / not / "Hava güncellendi" satırı boş kalsın
        boxes.append(CGRect(x: W / 2 - 115, y: (L.wxTimeY ?? (H - 122)) - 2, width: 230, height: 30))
        if L.items.contains(where: { $0.kind == 8 }) { boxes.append(CGRect(x: W / 2 - 24, y: H / 2 - 24, width: 48, height: 48)) }
        // 3 piksellik ızgarada parlaklık; keskin geçiş olan yer doludur (yazı, çizgi), yumuşak geçiş boş sayılır
        let px = b.pixels(), st = 3, gw = W / st, gh = H / st
        var lum = [Int](repeating: 0, count: gw * gh)
        for y in 0..<gh { for x in 0..<gw {
            let v = px[y * st * W + x * st]
            let r = Int((v >> 16) & 0xff), g = Int((v >> 8) & 0xff), bl = Int(v & 0xff)
            lum[y * gw + x] = (r * 30 + g * 59 + bl * 11) / 100
        } }
        let sw = gw + 1
        var edge = [Int](repeating: 0, count: sw * (gh + 1)), sum = edge
        for y in 0..<gh { for x in 0..<gw {
            let i = y * gw + x, l = lum[i]
            let dx = x + 1 < gw ? abs(lum[i + 1] - l) : 0, dy = y + 1 < gh ? abs(lum[i + gw] - l) : 0
            let k = (y + 1) * sw + x + 1
            edge[k] = (max(dx, dy) > 28 ? 1 : 0) + edge[k - 1] + edge[k - sw] - edge[k - sw - 1]
            sum[k] = l + sum[k - 1] + sum[k - sw] - sum[k - sw - 1]
        } }
        func total(_ t: [Int], _ r: CGRect) -> (Int, Int) {
            let x0 = max(0, Int(r.minX) / st), y0 = max(0, Int(r.minY) / st), x1 = min(gw, Int(r.maxX) / st + 1), y1 = min(gh, Int(r.maxY) / st + 1)
            return (t[y1 * sw + x1] - t[y0 * sw + x1] - t[y1 * sw + x0] + t[y0 * sw + x0], max(1, (x1 - x0) * (y1 - y0)))
        }
        let split = canSplit(L), f = Renderer.font(2, 20)
        let m = timeParts(f, .white, split: split), aw = 20, w = aw + 2 + m.w, h = m.h
        let want = temp.map { CGPoint(x: $0.midX, y: $0.maxY + 2 + CGFloat(h) / 2) } ?? CGPoint(x: CGFloat(W / 2), y: 70)
        var best: (Double, Int, Int)? = nil
        var y = 12
        while y + h <= H - 12 {
            // yuvarlak köşelere girmesin
            let e = min(y, H - y - h), side = e < 80 ? 12 + (80 - e) * 3 / 4 : 10
            var x = side
            while x + w <= W - side {
                let r = CGRect(x: x, y: y, width: w, height: h)
                let d = Double(hypot(r.midX - want.x, r.midY - want.y))
                let (n, all) = total(edge, r)
                var c = d + Double(n) / Double(all) * 3000
                for q in boxes { let i = q.intersection(r); if !i.isNull { c += 600 + Double(i.width * i.height) } }
                if best == nil || c < best!.0 { best = (c, x, y) }
                x += 4
            }
            y += 4
        }
        guard let p = best else { return false }
        let (l, n) = total(sum, CGRect(x: p.1, y: p.2, width: w, height: h))
        let col: UIColor = l / n > 150 ? .black : .white   // açık zeminde koyu yazı
        let arrow = Bitmap(aw, aw)
        Gallery.symAny(arrow, ["arrow.clockwise"], 15, col, cx: CGFloat(aw) / 2, cy: CGFloat(aw) / 2)
        let a = Renderer.Item(4, [arrow], p.1, p.2 + (h - aw) / 2)
        a.tag = "havakisa"
        L.items.append(a)
        for q in timeParts(f, col, split: split).parts {
            let it = Renderer.Item(5, q.imgs, p.1 + aw + 2 + q.dx, p.2, type: Weather.typeIcon, sample: slotAt(at, layoutStart))
            it.tag = "havakisa"
            L.items.append(it)
        }
        return true
    }

    /// Dakikalık kontrol: kadrana çizili hava simgesi eskidiyse kadran bir kez yenilensin
    static func tick() {
        guard onFace, !ud.bool(forKey: "facePending") else { return }
        let last = ud.object(forKey: "xAt") as? Date ?? Date()
        let ending = faceStart.map { index(last, $0) >= used.count - 1 } ?? true
        // Gökyüzü hava 4: gökyüzü, yazı ve simge hava paketiyle değişir; kadranı yeniden yüklemek gerekmez
        guard ending || (!LiveText.onFace.sky && nowSlot != ud.integer(forKey: "faceWxSlot")) else { return }
        // hava değişti: kadranda çizili bir şey gerçekten değiştiyse yüklenir
        guard ending else { if !WatchSaver.holdWeather { FaceSame.pend("Hava değişti: kadran yenilenecek") }; return }
        Model.keepLog("Güncelleme saatleri bitiyor: kadran yenilenecek")
        ud.set(true, forKey: "facePending")
    }
}

enum WxHelp {
    static let stamp = "\"Saati kadran yüklemeden yenile\" açıkken güncelleme saati yarım saatlik yazar (20:00, 20:30) ve her hava güncellemesinde \"Yükseltiliyor\" ekranı çıkmadan değişir. Kadrandaki hava simgesi hava değişince bir yüklemeyle yenilenir. Saatin kendi hava ekranındaki simge yanlış görünür. Değiştirince bir kez Saate gönder."
    static let short = "Derecenin altında, orası doluysa en yakın boş yerde küçük \"↻ 20:30\" durur: hava en son o yarım saatte güncellendi. \"Yükseltiliyor\" ekranı çıkmadan değişir. Yerini önizlemede parmağınla sürükleyebilirsin. Alttaki uzun yazıyı istemezsen \"Uzun güncelleme yazısı\"nı kapat. Saatin kendi hava ekranındaki simge yanlış görünür. Değiştirince bir kez Saate gönder."
}
