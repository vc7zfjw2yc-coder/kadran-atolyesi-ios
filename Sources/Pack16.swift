import SwiftUI
import UIKit

/// On altıncı paket, hareketliler (1.1.2027): Fiorino jantı, Fiorino dünya turu, Radar taraması, Uçak motoru, Kaplumbağa. Yönetici: Ali Kıyak
/// Dönen resim saniye ibresidir: saniyede bir adım, dakikada bir tur. Hiçbiri kendiliğinden yükleme istemez.
/// Fotoğraflar: Fiorino Ali Kıyak, Dünya NASA, uçak motoru Ged Carroll (CC BY 2.0, kesildi), kaplumbağa Randall Ruiz (CC0)
extension PackFace {
    /// "Cum 01   5°": ortalı, hepsi canlı. Dereceye iki basamak yer ayrılır ki 9'dan 10'a geçince yükleme gerekmesin
    private static func line(_ L: inout Renderer.Layout, _ z: CGFloat, _ w: UIFont.Weight, _ base: Int, _ col: UIColor) {
        let f = sys(z, w), d = Draw.Digits(f, col), t = Templates.now(), sp = Int(ceil(Renderer.advance(f, " "))) + 1, gap = Int(z * 0.95)
        let days: [String] = Gallery.trDaysFull.map { ["Çarşamba": "Çar", "Perşembe": "Per", "Pazartesi": "Pzt", "Cumartesi": "Cmt"][$0] ?? String($0.prefix(3)) }
        let wd = Draw.words(days, f, col, align: 1), widest = Int(ceil(days.map { Renderer.advance(f, $0) }.max() ?? 30))
        let sign = Int(ceil(Renderer.advance(f, "°")))
        let all: Int = widest + sp + 2 * d.w + gap + 2 * d.w + sign
        let a: Int = 205 - all / 2 + widest, r: Int = a + sp + 2 * d.w + gap + 2 * d.w
        L.items.append(Renderer.Item(5, wd.imgs, a - wd.w + 2, base - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(d.item(a + sp, base, DataType.day, Align.left, t.day, pad2: true))
        let it = d.item(r, base, Weather.typeTemp, Align.right, UserDefaults.standard.object(forKey: "cTemp") as? Int ?? 21)
        it.tag = "sabit_hava"
        L.items.append(it)
        Renderer.drawText(L.bg, "°", f, CGFloat(r), CGFloat(base), col)
    }
    private static func photo(_ n: String) -> Bitmap {
        if let g = FaceLook.ground() { return g }
        let b = Bitmap(Renderer.W, Renderer.H)
        b.draw(PicFace.pic(n).cgImage, CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
        return b
    }
    /// Resmin üstüne başka şey çizilmesin diye kopyası döndürülür
    private static func copy(_ n: String) -> Bitmap {
        let p = PicFace.pic(n), b = Bitmap(p.w, p.h)
        b.draw(p.cgImage, CGRect(x: 0, y: 0, width: p.w, height: p.h))
        return b
    }

    static func whirlFace(_ n: String) -> Renderer.Layout {
        switch n {
        case rim: return rimFace()
        case tour: return tourFace()
        case radar: return radarFace()
        case jet: return jetFace()
        default: return turtleFace()
        }
    }

    // MARK: Fiorino jantı
    private static func rimFace() -> Renderer.Layout {
        // zemin arabanın kendisi: başka zemin seçilirse yazı beyaz olur
        let own = FaceLook.ground() == nil
        var L = Renderer.Layout(bg: photo("hr_jant_bg"))
        line(&L, 18, .semibold, 38, own ? Draw.rgb(70, 76, 84) : Draw.rgb(210, 216, 224))
        time(&L, 52, .semibold, 84, own ? Draw.rgb(18, 20, 24) : white)
        let b = copy("hr_jant")
        spin(&L, b, b.w / 2, b.h / 2, 205, 330, DataType.handSecond)
        return L
    }
    // MARK: Fiorino dünya turu
    private static func tourFace() -> Renderer.Layout {
        let bg = sky([CGRect(x: 80, y: 44, width: 250, height: 116)]), e = PicFace.pic("hr_dunya")
        bg.draw(e.cgImage, CGRect(x: 205 - e.w / 2, y: 315 - e.h / 2, width: e.w, height: e.h))
        var L = Renderer.Layout(bg: bg)
        time(&L, 76, .semibold, 110)
        line(&L, 20, .medium, 148, Draw.rgb(170, 180, 196))
        // araba resmin üstünde, dönme noktası altta: tekerlekler Dünya'nın kenarına basar
        let p = PicFace.pic("hr_fiorino"), b = Bitmap(p.w, 131)
        b.draw(p.cgImage, CGRect(x: 0, y: 0, width: p.w, height: p.h))
        spin(&L, b, 47, 129, 205, 315, DataType.handSecond)
        return L
    }
    // MARK: Radar
    private static func radarFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(2, 10, 6), Draw.rgb(2, 10, 6)], [0, 1]), c = bg.ctx, o: CGFloat = 205
        c.setStrokeColor(Draw.rgb(28, 110, 62).cgColor); c.setLineWidth(1.5)
        for r in [57, 113, 169] as [CGFloat] { c.strokePart(UIBezierPath(ovalIn: CGRect(x: o - r, y: o - r, width: 2 * r, height: 2 * r))) }
        c.setFillColor(Draw.rgb(20, 80, 46).cgColor)
        c.fillBox(CGRect(x: 36, y: o - 0.5, width: 338, height: 1)); c.fillBox(CGRect(x: o - 0.5, y: 36, width: 1, height: 338))
        for p in [(262, 128), (120, 160), (290, 250), (160, 290)] as [(CGFloat, CGFloat)] { Draw.dot(c, p.0, p.1, 5, 5, Draw.rgb(120, 255, 160)) }
        var L = Renderer.Layout(bg: bg)
        time(&L, 60, .semibold, 438, Draw.rgb(190, 255, 210))
        line(&L, 19, .medium, 469, Draw.rgb(90, 190, 130))
        // ışın: baş çizgisi yukarıda, sönen kuyruğu solunda (80 derece)
        let b = Bitmap(170, 171), px: CGFloat = 167, py: CGFloat = 169
        for k in 0..<160 {
            let a0: CGFloat = -CGFloat(k) * 0.5 * CGFloat.pi / 180, a1: CGFloat = a0 - 0.5 * CGFloat.pi / 180
            let q: CGFloat = 1 - CGFloat(k) / 160
            let path = UIBezierPath()
            path.move(to: CGPoint(x: px, y: py))
            path.addLine(to: CGPoint(x: px + 168 * sin(a0), y: py - 168 * cos(a0)))
            path.addLine(to: CGPoint(x: px + 168 * sin(a1), y: py - 168 * cos(a1)))
            path.close()
            b.ctx.setFillColor(Draw.rgb(70, 255, 130).withAlphaComponent(0.78 * pow(q, 1.6)).cgColor)
            b.ctx.fillPart(path)
        }
        b.ctx.setFillColor(Draw.rgb(130, 255, 170).cgColor)
        b.ctx.fillBox(CGRect(x: px - 1.25, y: 1, width: 2.5, height: 168))
        spin(&L, b, 167, 169, 205, 205, DataType.handSecond)
        return L
    }
    // MARK: Uçak motoru
    private static func jetFace() -> Renderer.Layout {
        let bg = ground([.black, .black], [0, 1]), c = bg.ctx
        for (w, v) in [(9, 0.15), (6, 0.36), (2, 0.6)] as [(CGFloat, CGFloat)] {
            c.setStrokeColor(UIColor(white: v, alpha: 1).cgColor); c.setLineWidth(w)
            c.strokePart(UIBezierPath(ovalIn: CGRect(x: 205 - 130, y: 300 - 130, width: 260, height: 260)))
        }
        var L = Renderer.Layout(bg: bg)
        time(&L, 60, .semibold, 78)
        line(&L, 20, .medium, 112, Draw.rgb(170, 180, 196))
        let b = copy("hr_motor")
        spin(&L, b, b.w / 2, b.h / 2, 205, 300, DataType.handSecond)
        return L
    }
    // MARK: Kaplumbağa
    private static func turtleFace() -> Renderer.Layout {
        var L = Renderer.Layout(bg: photo("hr_deniz"))
        time(&L, 76, .semibold, 112)
        line(&L, 20, .medium, 150, Draw.rgb(220, 246, 250))
        let p = PicFace.pic("hr_kaplum"), b = Bitmap(p.w, 136)
        b.draw(p.cgImage, CGRect(x: 0, y: 0, width: p.w, height: p.h))
        spin(&L, b, p.w / 2, 134, 205, 328, DataType.handSecond)
        return L
    }
}

extension FaceCheck {
    static func pack16(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        let ud = UserDefaults.standard
        ud.set(5, forKey: "cTemp")
        for n in PackFace.whirl { one(n, "a", nil, Look1()) }
        ud.set(-12, forKey: "cTemp")
        for n in PackFace.whirl { one(n, "b-eksi", nil, Look1()) }
        lines.append("NUMARA|" + ([PackFace.turning] + GlassWx.list + PackFace.whirl).map { n in "\(n) \(Gallery.all.first { $0.name == n }?.template ?? -1)" }.joined(separator: ", "))
        lines.append("GRUP|" + GalleryGroup.faces(.move, "", favs: []).map { $0.name }.joined(separator: ","))
    }
}
