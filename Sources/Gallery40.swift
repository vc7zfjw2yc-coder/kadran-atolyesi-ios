import UIKit

/// Fotoğraf saati: tam ekran kendi fotoğrafın, üstte küçük gün ve büyük saat (Ali'nin gönderdiği görseldeki düzen). Yönetici: Ali Kıyak
extension Gallery {
    static let photoTimeName = "Fotoğraf saati"
    static let extra39: [(String, String, Build)] = [(photoTimeName, catNewApple7, { photoTime($0) }), (StepFace.name, catNewApple7, { StepFace.layout($0) }), (WayFace.name, catNewApple7, { WayFace.layout($0) }),
        (DepthFace.name, catNewApple7, { DepthFace.layout($0) }), (MoonFace.name, catNewApple7, { MoonFace.layout($0) }), (ReadyFace.name, catNewApple7, { ReadyFace.layout($0) }),
        (OwnPicFace.name, catNewApple7, { OwnPicFace.layout($0) })] + CityFace.list.map { n in (n, catNewApple7, { CityFace.build(n, $0) }) }
        + PackFace.list.filter { !(PackFace.whirl + PackFace.late).contains($0) }.map { n in (n, catNewApple7, { _ in PackFace.build(n) }) }
        + GlassWx.list.map { n in (n, catNewApple7, { _ in GlassWx.build(n) }) }
        + (PackFace.whirl + PackFace.late).map { n in (n, catNewApple7, { _ in PackFace.build(n) }) }   // numaralar kaymasın diye en sonda

    static func photoTime(_ s: Design) -> Renderer.Layout {
        let t = Templates.now()
        let bg: Bitmap = FaceLook.ground() ?? {
            let b = black()
            photoInto(b, CGRect(x: 0, y: 0, width: W, height: H))
            return b
        }()
        let c = bg.ctx, ink = UIColor.white
        // açık renkli fotoğrafta beyaz yazı okunsun: üstte hafif karartma
        c.saveGState(); c.clip(to: CGRect(x: 0, y: 0, width: W, height: 200))
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [UIColor(white: 0, alpha: 0.38).cgColor, UIColor(white: 0, alpha: 0).cgColor] as CFArray, locations: [0, 1]) {
            c.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: 200), options: [])
        }
        c.restoreGState()
        var L = Renderer.Layout(bg: bg)

        // gün: "SAL 29" ortada
        let df = FaceLook.sys(ofSize: 27, weight: .semibold), dd = Draw.Digits(df, ink), wd = Draw.words(Renderer.days, df, ink, align: 1)
        let sp = Int(Renderer.advance(df, " ")), n = 2, ww = Int(Renderer.advance(df, Renderer.days[t.dow]))
        let x = W / 2 - (ww + sp + n * dd.w) / 2, base = 58
        L.items.append(Renderer.Item(5, wd.imgs, x + ww - wd.w + 2, base - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(dd.item(x + ww + sp, base, DataType.day, Align.left, t.day))

        // büyük saat
        let big = Draw.Digits(FaceLook.sys(ofSize: 122, weight: .bold), ink), colon = 32, yb = 168, cap = CGFloat(big.up - 4), x0 = W / 2 - (4 * big.w + colon) / 2
        L.items.append(big.item(x0, yb, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(big.item(x0 + 2 * big.w + colon, yb, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.2, 0.68] as [CGFloat] { Draw.dot(c, CGFloat(x0 + 2 * big.w) + CGFloat(colon) / 2, CGFloat(yb) - cap * q, 8, 8, ink) }
        return L
    }
}
