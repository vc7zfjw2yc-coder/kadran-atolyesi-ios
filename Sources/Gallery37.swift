import UIKit

/// Sade gökyüzü kadranları: Hava ekranı'nın gökyüzü, derecesi, durum yazısı ve en düşük / en yükseği durur; tahmin kartları yoktur,
/// yerlerinde büyük saat, tarih ve "Hava güncellendi" satırı vardır. "Sade gökyüzü" gerçek havaya ve saate göre değişir,
/// "Sade: ..." kadranlarının gökyüzü sabittir. Yönetici: Ali Kıyak
extension Gallery {
    static let catSade = "Sade gökyüzü"

    static let extra36: [(String, String, Build)] = [
        ("Sade gökyüzü", catSade, { hwPlain($0) }),
        ("Sade: gündüz güneşli", catSade, { hwPlain($0, demo: HwDemo(code: 0, day: true, twi: false, text: "Güneşli")) }),
        ("Sade: gündüz parçalı", catSade, { hwPlain($0, demo: HwDemo(code: 2, day: true, twi: false, text: "Parçalı bulutlu")) }),
        ("Sade: gündüz bulutlu", catSade, { hwPlain($0, demo: HwDemo(code: 3, day: true, twi: false, text: "Bulutlu")) }),
        ("Sade: gündüz yağmurlu", catSade, { hwPlain($0, demo: HwDemo(code: 63, day: true, twi: false, text: "Yağmurlu")) }),
        ("Sade: akşam açık", catSade, { hwPlain($0, demo: HwDemo(code: 0, day: false, twi: true, text: "Açık")) }),
        ("Sade: akşam parçalı", catSade, { hwPlain($0, demo: HwDemo(code: 2, day: false, twi: true, text: "Parçalı bulutlu")) }),
        ("Sade: gece açık", catSade, { hwPlain($0, demo: HwDemo(code: 0, day: false, twi: false, text: "Açık")) }),
        ("Sade: gece parçalı", catSade, { hwPlain($0, demo: HwDemo(code: 2, day: false, twi: false, text: "Parçalı bulutlu")) }),
        ("Sade: gece bulutlu", catSade, { hwPlain($0, demo: HwDemo(code: 3, day: false, twi: false, text: "Bulutlu")) }),
    ]
    static let extra36Names = extra36.map { $0.0 }

    /// İnce rakamlı büyük saat (sistem yazı tipi)
    static func hwBigClock(_ size: CGFloat, maxW: Int) -> Templates.Clock {
        var fs = size
        var f = hwSys(fs, .light)
        var nd = Renderer.digitSet(f, .white, .white)
        var cw = Int(ceil(Renderer.advance(f, ":"))) + 8
        while 4 * nd.w + cw > maxW, fs > 60 {
            fs -= 2
            f = hwSys(fs, .light)
            nd = Renderer.digitSet(f, .white, .white)
            cw = Int(ceil(Renderer.advance(f, ":"))) + 8
        }
        let colon = Bitmap(cw, nd.h)
        let base = (CGFloat(nd.h) + Renderer.glyphHeight(f, "0")) / 2
        Renderer.drawText(colon, ":", f, (CGFloat(cw) - Renderer.advance(f, ":")) / 2, base - fs * 0.08, .white)
        return Templates.Clock(hd: nd.imgs, md: nd.imgs, colon: colon, dw: nd.w, dh: nd.h, cw: cw)
    }

    static func hwPlain(_ s: Design, demo: HwDemo? = nil) -> Renderer.Layout {
        let bg = Bitmap(W, H)
        _ = hwSky(bg, demo: demo, real: true)
        var L = Renderer.Layout(bg: bg)

        // büyük saat
        let ck = hwBigClock(124, maxW: 362)
        putClock(&L, ck, 290 - ck.dh / 2)

        hwTop(&L, bg, s)
        hwTemp(&L, size: 74, cy: 126, weight: .light)   // derece canlı

        // hava durumu yazısı ("Bulutlu"); sabit gökyüzünde yazı da sabittir
        if let demo = demo {
            hwText(bg, demo.text, hwSys(29, .semibold), CGFloat(CX), 177, .white)
        } else {
            let ww = Renderer.wordSet(hwSys(29, .semibold), Weather.liveNames, .white)
            let wi = Renderer.Item(5, ww.imgs, CX - ww.w / 2, 177 - ww.h / 2, type: Weather.typeIcon, sample: 11)
            wi.tag = "sabit_hava"
            L.items.append(wi)
        }

        // günün en düşüğü ve en yükseği (kadran gönderildiği andaki tahmin)
        let ud = UserDefaults.standard
        hwText(bg, "D:\(ud.integer(forKey: "dLo"))°  Y:\(ud.integer(forKey: "dHi"))°", hwSys(25, .medium), CGFloat(CX), 212, .white)

        // tarih: "PER, 24 ARA"
        if s.date {
            let f = hwSys(30, .medium), t = Templates.now(), cy = 381
            let dw = sideWords(f, Renderer.days.map { $0 + "," }, .white, left: false)
            let nd = Renderer.digitSet(f, .white, .white)
            let mw = sideWords(f, Renderer.months, .white, left: true)
            let x = CX - (dw.w + 6 + 2 * nd.w + 6 + mw.w) / 2
            L.items.append(Renderer.Item(5, dw.imgs, x, cy - dw.h / 2, type: DataType.weekday, sample: t.dow))
            L.items.append(Renderer.Item(6, nd.imgs, x + dw.w + 6, cy - nd.h / 2, type: DataType.day, align: Align.left, dw: nd.w, dh: nd.h, sample: t.day))
            L.items.append(Renderer.Item(5, mw.imgs, x + dw.w + 6 + 2 * nd.w + 6, cy - mw.h / 2, type: DataType.month, sample: t.month))
        }

        // "Hava güncellendi ↻ 23:56": yazı sabit, saat canlı (kadran yeniden yüklenmeden değişir)
        let uf = hwSys(22, .medium), ut = "Hava güncellendi", uc = col(225, 232, 245)
        var probe = Renderer.Layout(bg: Bitmap(4, 4))
        let sw = updStamp(&probe, x: 0, cy: 0, size: 22, color: uc, align: Align.left)
        let tw = Int(ceil(Renderer.advance(uf, ut)))
        let ux = CX - (tw + 8 + sw) / 2
        hwText(bg, ut, uf, CGFloat(ux), 436, uc, align: Align.left)
        updStamp(&L, x: ux + tw + 8, cy: 436, size: 22, color: uc, align: Align.left)
        return L
    }
}
