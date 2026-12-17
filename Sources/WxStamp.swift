import SwiftUI
import UIKit

/// "Hava güncellendi" saatini kadranı yeniden yüklemeden değiştirir. Saat, hava koduna göre kadrandaki 24 resimden birini
/// seçiyor; o resimlerin yerine saat yazıları konur ve hava koduna güncelleme saati yazılır. Hava simgesi bu sırada kadrana
/// çizili gider, hava değişince kadran bir kez yenilenir. Design: Ali Kıyak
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
    static var layoutStart: Date { building ?? (ud.object(forKey: "xAt") as? Date ?? Date()) }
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
        let c = ud.object(forKey: "cCode") as? Int ?? 3, day = ud.object(forKey: "cDay") as? Bool ?? true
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
        guard onFace, let st = faceStart else { return q }
        return stamp(q, at, st)
    }

    /// Kadranla birlikte giden paket. Yarım saatler kadranla birlikte değiştiği için hava alınmamış olsa da son paket yeni sırayla gider.
    static func withFace(_ weather: [UInt8]?, stamped: Bool, start: Date, live: LiveText.State) -> [UInt8]? {
        if let w0 = weather { let w = LiveText.patch(w0, live); return stamped ? stamp(w, Date(), start) : w }
        guard stamped || onFace || live.any || LiveText.onFace.any, let last = ud.data(forKey: "lastWx") else { return nil }
        let p = LiveText.patch([UInt8](last), live)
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
        guard s.wxShort, ![97, 98, 99].contains(s.template), let at = ud.object(forKey: "xAt") as? Date else { return false }
        let wx = L.items.filter { ($0.kind == 5 || $0.kind == 6) && $0.tag == nil && [Weather.typeTemp, Weather.typeUnit, Weather.typeIcon].contains($0.type) }
        guard wx.contains(where: { $0.type == Weather.typeTemp }) else { return false }
        var r = CGRect.null
        for it in wx { r = r.union(Renderer.box(it)) }
        let o = s.offset("hava")   // kullanıcı havayı sürüklediyse saat de yanında gitsin
        r = r.offsetBy(dx: CGFloat(o.0), dy: CGFloat(o.1))
        let f = Renderer.font(2, 24)
        // ok yazı tipinde yok, küçük ve kesik çıkıyordu: simge olarak çiz
        let arrow = Bitmap(24, 24)
        Gallery.symAny(arrow, ["arrow.clockwise"], 18, .white, cx: 12, cy: 12)
        let ws = timeParts(f, .white, split: canSplit(L))
        let w = arrow.w + 2 + ws.w, H = FaceBuilder.H, W = FaceBuilder.W
        let x = max(8, min(W - 8 - w, Int(r.midX) - w / 2))
        // altta yer yoksa üstüne
        let y = Int(r.maxY) + 2 + ws.h <= H - 8 ? Int(r.maxY) + 2 : max(8, Int(r.minY) - 2 - ws.h)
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

    /// Dakikalık kontrol: kadrana çizili hava simgesi eskidiyse kadran bir kez yenilensin
    static func tick() {
        guard onFace, !ud.bool(forKey: "facePending") else { return }
        let last = ud.object(forKey: "xAt") as? Date ?? Date()
        let ending = faceStart.map { index(last, $0) >= used.count - 1 } ?? true
        guard ending || nowSlot != ud.integer(forKey: "faceWxSlot") else { return }
        Model.keepLog(ending ? "Güncelleme saatleri bitiyor: kadran yenilenecek" : "Hava değişti: kadrandaki simge yenilenecek")
        ud.set(true, forKey: "facePending")
    }
}

struct WxStampRow: View {
    @ObservedObject var m: Model
    let acc: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Saati kadran yüklemeden yenile", isOn: $m.d.wxStamp).tint(acc)
            Text("Açıkken güncelleme saati yarım saatlik yazar (20:00, 20:30) ve her hava güncellemesinde \"Yükseltiliyor\" ekranı çıkmadan değişir. Kadrandaki hava simgesi hava değişince bir yüklemeyle yenilenir. Saatin kendi hava ekranındaki simge yanlış görünür. Değiştirince bir kez Saate gönder.").font(.footnote).foregroundColor(.gray)
        }
    }
}

/// Ayrı ayar: derecenin altında küçük güncelleme saati
struct WxShortRow: View {
    @ObservedObject var m: Model
    let acc: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Havanın altında güncelleme saati", isOn: $m.d.wxShort).tint(acc)
            if m.d.wxShort {
                Text("Derecenin altında küçük \"↻ 20:30\" durur: hava en son o yarım saatte güncellendi. \"Yükseltiliyor\" ekranı çıkmadan değişir. Yerini önizlemede parmağınla sürükleyebilirsin. Alttaki uzun yazıyı istemezsen \"Havanın güncellendiği saat\"i kapat. Saatin kendi hava ekranındaki simge yanlış görünür. Değiştirince bir kez Saate gönder.").font(.footnote).foregroundColor(.gray)
            }
        }
    }
}
