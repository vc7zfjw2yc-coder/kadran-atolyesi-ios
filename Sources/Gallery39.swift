import UIKit

/// Gökyüzü hava 4: gökyüzü, uygulama açılmadan değişir. Bütün gökyüzleri kadranın içinde önceden durur; arka planda giden
/// küçük hava paketindeki tek basamaklı sayı (tür 21, öteki kadranlarda semt adını seçen kanal) hangisinin görüneceğini seçer.
/// Hava yazısı ve simgesi de aynı sayıya bağlıdır. Karşılığında semt adı bu kadranda sabittir. Design: Ali Kıyak
enum LiveSky {
    static let faceName = "Gökyüzü hava 4"
    static let tag = "sabit_gok", overlayTag = "sabit_gokust", wordTag = "sabit_gokyazi"

    /// Sayının 10 değeri: hava kodu, gündüz mü, alacakaranlık mı, yazı
    static let states: [Gallery.HwDemo] = [
        .init(code: 0, day: true, twi: false, text: "Güneşli"), .init(code: 2, day: true, twi: false, text: "Parçalı bulutlu"),
        .init(code: 3, day: true, twi: false, text: "Bulutlu"), .init(code: 63, day: true, twi: false, text: "Yağmurlu"),
        .init(code: 0, day: false, twi: true, text: "Açık"), .init(code: 2, day: false, twi: true, text: "Parçalı bulutlu"),
        .init(code: 0, day: false, twi: false, text: "Açık"), .init(code: 2, day: false, twi: false, text: "Parçalı bulutlu"),
        .init(code: 3, day: false, twi: false, text: "Bulutlu"), .init(code: 63, day: false, twi: false, text: "Yağmurlu"),
    ]

    /// Şu an görünmesi gereken gökyüzü (her hava paketinde yeniden hesaplanır)
    static func index() -> Int {
        let code = UserDefaults.standard.object(forKey: "cCode") as? Int ?? 2
        let day = WeatherFetcher.dayNow
        let rain = (51...67).contains(code) || (80...82).contains(code) || code >= 95
        if code <= 2 {
            let p = code == 0 ? 0 : 1
            return (WeatherFetcher.twilightNow ? 4 : day ? 0 : 6) + p
        }
        return day ? (rain ? 3 : 2) : (rain ? 9 : 8)
    }

    /// Gökyüzü resimleri değişmez: bir kez çizilir. Son iki durum (gece bulutlu, gece yağmurlu) aynı resim.
    static let images: [Bitmap] = {
        var o: [Bitmap] = states.prefix(9).map { st in
            let b = Bitmap(Renderer.W, Renderer.H)
            _ = Gallery.hwSky(b, demo: st, real: true, moon: CGPoint(x: 352, y: 236), soft: true)
            return b
        }
        o.append(o[8])
        return o
    }()

    static func has(_ L: Renderer.Layout) -> Bool { L.items.contains { $0.tag == tag } }
}

extension Gallery {
    static let extra38: [(String, String, Build)] = [(LiveSky.faceName, catNewApple7, { ngLiveSky($0) })]
    static let extra38Names = extra38.map { $0.0 }

    static func ngLiveSky(_ s: Design) -> Renderer.Layout {
        // düzen Gökyüzü hava 3 ile aynı; zemini saydam çizilir
        let src = ngCloudy(s, sky: true, sky3: true, live: true)
        let n = LiveSky.index()
        var L = Renderer.Layout(bg: black())
        let sky = Renderer.Item(6, LiveSky.images, 0, 0, type: LiveText.typeCity, align: Align.left, dw: W, dh: H, sample: n)
        sky.tag = LiveSky.tag
        L.items.append(sky)
        // değişmeyen bütün parçalar tek saydam resimde, gökyüzünün üstünde
        let over = src.bg
        for it in src.items where it.kind == 4 { over.draw(it.imgs[0], CGFloat(it.x), CGFloat(it.y)) }
        let ov = Renderer.Item(4, [over], 0, 0)
        ov.tag = LiveSky.overlayTag
        L.items.append(ov)
        L.items += src.items.filter { $0.kind != 4 }
        // hava yazısı ve simgesi: gökyüzüyle aynı sayı
        let ws = Renderer.wordSet(Renderer.font(2, 24), LiveSky.states.map { $0.text }, UIColor(white: 1, alpha: 0.9))
        let w = Renderer.Item(6, ws.imgs, CX - ws.w / 2, 266 - ws.h / 2, type: LiveText.typeCity, align: Align.left, dw: ws.w, dh: ws.h, sample: n)
        w.tag = LiveSky.wordTag
        L.items.append(w)
        let icons = LiveSky.states.map { Weather.icon(Weather.iconFor($0.code, $0.day), 48) }
        let ic = Renderer.Item(6, icons, W - 64 - icons[0].w / 2, 58 - icons[0].h / 2, type: LiveText.typeCity, align: Align.left, dw: icons[0].w, dh: icons[0].h, sample: n)
        ic.tag = LiveSky.wordTag
        L.items.append(ic)
        return L
    }
}
