import SwiftUI
import UIKit

/// Yemek sayacı: üstte gün ve saat, altında yemeğin adı, ortada geri sayan büyük mor-mavi halka. Adımlı ilk hâli: 6c4d0c7 (30.12.2026).
/// Halka yüklemesiz sayaçla (HideTimer) çalışır: halkanın resmini hava paketindeki sayı seçer, dakikayı telefon yollar,
/// saniyeyi saat kendi sayar. Yönetici: Ali Kıyak
enum StepFace {
    static let name = "Yemek sayacı"
    /// Yazı değiştirilmediyse bağlı sayacın adı
    static var first: String { TimerCard.pair()?.name ?? "Yemek" }
    static let side = 310            // canlı halka resminin kenarı
    private static let cx: CGFloat = 205, cy: CGFloat = 312, R: CGFloat = 138, stroke: CGFloat = 32, w = 40, h = 66
    private static let box = (x: 50, y: 157)
    // tek ve iki haneli dakika birlikte ortalı dursun diye rakamlar 10 nokta solda
    private static let mid = 195
    private static var m1: Int { mid - 8 - 2 * w }
    private static var s1: Int { mid + 8 }
    private static var top: Int { Int(cy) - 33 }
    private static let days = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]
    private static let months = ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]

    /// Halka: kalan oran kadar, tepeden saat yönünde; mordan maviye
    private static func ring(_ c: CGContext, _ part: CGFloat) {
        c.setLineCap(.butt); c.setLineWidth(stroke)
        c.setStrokeColor(Draw.rgb(40, 40, 72).cgColor)
        c.strokeEllipse(in: CGRect(x: cx - R, y: cy - R, width: 2 * R, height: 2 * R))
        let n = Int((part * 90).rounded())
        for i in 0..<n {
            let t = CGFloat(i) / 89
            c.setStrokeColor(UIColor(red: (164 - 128 * t) / 255, green: (20 + 66 * t) / 255, blue: (238 - 8 * t) / 255, alpha: 1).cgColor)
            let a = -CGFloat.pi / 2 + CGFloat(i) * .pi / 45
            c.addArc(center: CGPoint(x: cx, y: cy), radius: R, startAngle: a, endAngle: a + .pi / 45 + 0.012, clockwise: false)
            c.strokePath()
        }
    }
    private static func word(_ b: Bitmap, _ t: String, _ size: CGFloat, _ weight: UIFont.Weight, _ col: UIColor) {
        Draw.text(b, t, FaceLook.sys(ofSize: size, weight: weight), cx, cy + size * 0.36, col)
    }

    static func layout(_ s: Design) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, bg = Bitmap(W, H), c = bg.ctx, t = Templates.now()
        c.setFillColor(UIColor.black.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        var L = Renderer.Layout(bg: bg)
        let gray = Draw.rgb(153, 153, 160), ink = UIColor.white

        // üst satır: "Sal, 29 Ara" solda, saat sağda
        let hf = FaceLook.sys(ofSize: 29, weight: .regular), hd = Draw.Digits(hf, gray), wd = Draw.words(days, hf, gray, align: -1), mo = Draw.words(months, hf, gray, align: -1)
        var x = 44
        let base = 72
        L.items.append(Renderer.Item(5, wd.imgs, x - 2, base - wd.up, type: DataType.weekday, sample: t.dow))
        x += Int(Renderer.advance(hf, days[t.dow]))
        Renderer.drawText(bg, ",", hf, CGFloat(x), CGFloat(base), gray)
        x += Int(Renderer.advance(hf, ", "))
        L.items.append(hd.item(x, base, DataType.day, Align.left, t.day))
        x += (t.day > 9 ? 2 : 1) * hd.w + Int(Renderer.advance(hf, " "))
        L.items.append(Renderer.Item(5, mo.imgs, x - 2, base - mo.up, type: DataType.month, sample: t.month))
        let cf = FaceLook.sys(ofSize: 30, weight: .regular), cd = Draw.Digits(cf, ink), colon = 10, x0 = 366 - 4 * cd.w - colon
        L.items.append(cd.item(x0, base, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(cd.item(x0 + 2 * cd.w + colon, base, DataType.minute, Align.left, t.m, pad2: true))
        Renderer.drawText(bg, ":", cf, CGFloat(x0 + 2 * cd.w) + (CGFloat(colon) - Renderer.advance(cf, ":")) / 2, CGFloat(base) - 1, ink)

        // yemeğin adı ortada
        let title = (s.stepText ?? first).trimmingCharacters(in: .whitespaces)
        var z: CGFloat = 38
        while z > 15, Renderer.advance(FaceLook.sys(ofSize: z, weight: .medium), title) > 320 { z -= 0.5 }
        Draw.text(bg, title, FaceLook.sys(ofSize: z, weight: .medium), cx, 128, ink)

        // sayaç çalışmazken duran hâli
        ring(c, 0)
        word(bg, "Hazır", 46, .medium, gray)
        return L
    }

    /// Yüklemesiz sayaç açıkken canlı halkayı ve rakamları ekler
    static func embed(_ L: inout Renderer.Layout) -> Bool {
        HideTimer.extra = 0; HideTimer.cut = []
        let t = Templates.now(), sec = Calendar(identifier: .gregorian).component(.second, from: Date())
        let f = UIFont.systemFont(ofSize: 62, weight: .regular)
        func glyph(_ v: Int?, _ wide: Int = StepFace.w) -> Bitmap {
            let b = Bitmap(wide, h)
            b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
            if let v = v { Renderer.drawText(b, "\(v)", f, (CGFloat(w) - Renderer.advance(f, "\(v)")) / 2, 55, .white) }
            return b
        }
        let ten = (0..<10).map { glyph($0) }
        let units: [Bitmap] = Array(ten.reversed()), tens: [Bitmap] = (0..<10).map { (i: Int) -> Bitmap in glyph(max(0, 5 - i), 2 * w) }
        var a: [Renderer.Item] = [Renderer.Item(6, units, s1, top, type: 14, align: Align.left, dw: w, dh: h, sample: sec, pad2: true),
                 Renderer.Item(6, tens, s1, top, type: 14, align: Align.left, dw: 2 * w, dh: h, sample: sec, pad2: true),
                 Renderer.Item(6, ten, m1 + 2 * w, top, type: LiveText.typeMissed, align: Align.right, dw: w, dh: h, sample: 1)]
        // halkanın içi siyah: zemindeki "Hazır" tek haneli dakikanın solundan görünmesin, renkli zeminde rakamlar kutu gibi durmasın
        Draw.dot(L.bg.ctx, cx, cy, R - stroke / 2 + 1, R - stroke / 2 + 1, .black)
        func face(_ k: Int) -> Bitmap {
            let b = L.bg.copy()
            if k == HideTimer.over {
                ring(b.ctx, 1); word(b, "Bitti", 62, .semibold, .white)
            } else if k >= HideTimer.cityMax {
                ring(b.ctx, CGFloat(k - HideTimer.cityMax + 1) / 7)
                b.ctx.clear(CGRect(x: m1, y: top, width: 2 * w, height: h))
                b.ctx.clear(CGRect(x: s1, y: top, width: 2 * w, height: h))
                for y in [-15, 14] as [CGFloat] { Draw.dot(b.ctx, CGFloat(mid), cy + y, 4.5, 4.5, .white) }
            } else {
                ring(b.ctx, 0); word(b, "Hazır", 46, .medium, Draw.rgb(153, 153, 160))
            }
            return b
        }
        let closed = face(0), all: [Bitmap] = [closed, closed] + (2...HideTimer.over).map { face($0) }
        let half = side / 2, now = HideTimer.show ?? 0
        for x in [box.x, box.x + half - 1] {
            let r = CGRect(x: x, y: box.y, width: half + 1, height: side)
            let cutShut = Gallery.crop(closed, r)
            let it = Renderer.Item(6, all.map { $0 === closed ? cutShut : Gallery.crop($0, r) }, x, box.y, type: LiveText.typeCity, align: Align.left, dw: half + 1, dh: side, sample: now)
            a.append(it)
        }
        for it in a { it.tag = HideTimer.tag }
        L.items = a + L.items
        return true
    }

    /// Pakete konacak iki sayı: halkanın resmi ve kalan dakika
    static func values(_ p: Coach.Plan, _ left: Double) -> (Int, Int) {
        guard left > 0.8, let goal = p.goal else { return (HideTimer.over, 0) }
        var total = goal.timeIntervalSince(p.start)
        if let ph = p.phases, let at = p.at, ph.indices.contains(at) { total = ph[at].end.timeIntervalSince(at > 0 ? ph[at - 1].end : p.start) }
        else if let key = p.steps.last?.key, let tm = Timers.list.first(where: { $0.id == key }) { total = Double(tm.minutes * 60) }
        let level = max(1, min(7, Int(ceil(left / max(60, total) * 7))))
        return (HideTimer.cityMax + level - 1, max(0, min(99, Int(ceil(left / 60)) - 1)))
    }
}

/// Yemek sayacının yazı ve adım ayarı
struct StepField: View {
    @ObservedObject var m: Model
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Yemeğin adı").font(.system(size: 15, weight: .semibold))
            TextField("Boş bırakırsan yazı çıkmaz", text: Binding(get: { m.d.stepText ?? StepFace.first }, set: { m.d.stepText = String($0.prefix(24)) }))
                .autocorrectionDisabled().font(.system(size: 17))
                .padding(.horizontal, 14).frame(height: 46).background(RoundedRectangle(cornerRadius: 13).fill(Color.gray.opacity(0.16)))
            Text("Halkanın sayması için Sayaçlar sayfasında \"Yüklemesiz sayaç\" açık olmalı.").font(.footnote).foregroundColor(.gray).fixedSize(horizontal: false, vertical: true)
        }
    }
}
