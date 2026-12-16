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
    /// 10. resmi seçen kod yok: 23 resim kalıyor, 03 ile 04 aynı resmi paylaşır
    static let used: [Int] = Array(0...9) + Array(11...23)
    static func slotFor(hour h: Int) -> Int { used[h <= 3 ? h : h - 1] }
    static func codeFor(hour h: Int) -> Int { slot.firstIndex(of: slotFor(hour: h)) ?? 26 }
    static var labels: [String] {
        var o = [String](repeating: "--", count: 24)
        for h in 0..<24 where h != 4 { o[slotFor(hour: h)] = h == 3 ? "3-4" : String(format: "%02d", h) }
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
    static func stamp(_ p: [UInt8], _ at: Date) -> [UInt8] {
        var o = p, i = 0
        while i + 1 < o.count {
            let n = Int(o[i + 1])
            if o[i] == 0x03, n >= 1, i + 2 < o.count {
                o[i + 2] = UInt8(codeFor(hour: Calendar.current.component(.hour, from: at)))
                return o
            }
            i += 2 + n
        }
        return o
    }

    /// Yalnız hava gönderilirken: saatteki kadrana uygun paket
    static func outgoing(_ p: [UInt8]) -> [UInt8] { onFace ? stamp(p, Date()) : p }

    /// Kadranla birlikte giden paket. Kadranın yöntemi değiştiyse hava alınmamış olsa da son paket gider, yoksa yanlış resim görünür.
    static func withFace(_ weather: [UInt8]?, stamped: Bool) -> [UInt8]? {
        if let w = weather { return stamped ? stamp(w, Date()) : w }
        guard stamped != onFace, let last = ud.data(forKey: "lastWx") else { return nil }
        let p = [UInt8](last)
        return stamped ? stamp(p, ud.object(forKey: "xAt") as? Date ?? Date()) : p
    }

    static func isStamped(_ L: Renderer.Layout) -> Bool { L.items.contains { $0.kind == 5 && $0.tag == "havasaat" } }

    /// Dakikalık kontrol: kadrana çizili hava simgesi eskidiyse kadran bir kez yenilensin
    static func tick() {
        guard onFace, !ud.bool(forKey: "facePending"), nowSlot != ud.integer(forKey: "faceWxSlot") else { return }
        Model.keepLog("Hava değişti: kadrandaki simge yenilenecek")
        ud.set(true, forKey: "facePending")
    }
}

struct WxStampRow: View {
    @ObservedObject var m: Model
    let acc: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Saati kadran yüklemeden yenile", isOn: $m.d.wxStamp).tint(acc)
            Text("Açıkken yalnız saat başı yazar (\"saat 20\") ve her hava güncellemesinde \"Yükseltiliyor\" ekranı çıkmadan değişir. Kadrandaki hava simgesi hava değişince bir yüklemeyle yenilenir. Saatin kendi hava ekranındaki simge yanlış görünür. Değiştirince bir kez Saate gönder.").font(.footnote).foregroundColor(.gray)
        }
    }
}
