import SwiftUI
import UIKit

/// Rozet, Resim ve yazı, Zar: 29.12.2026'da gösterilen önizlemelerin birebir hali. Yönetici: Ali Kıyak
enum BadgeFace {
    static let badge = "Rozet", photo = "Resim ve yazı"
    static let top = "GÜLÜMSEMEYİ UNUTMA", bottom = "ALİ KIYAK", word = "Yazın burada"
    static let colors: [(String, UIColor)] = [("Yeşil", Draw.rgb(190, 235, 70)), ("Sarı", Draw.rgb(255, 214, 66)), ("Turuncu", Draw.rgb(255, 160, 60)),
                                              ("Pembe", Draw.rgb(255, 140, 190)), ("Mavi", Draw.rgb(120, 195, 255)), ("Beyaz", Draw.rgb(240, 240, 244))]

    private static func black(_ b: Bitmap) { b.ctx.setFillColor(UIColor.black.cgColor); b.ctx.fillBox(CGRect(x: 0, y: 0, width: b.w, height: b.h)) }
    /// Büyük dijital saat, ortalı
    private static func clock(_ L: inout Renderer.Layout, _ c: CGContext, size: CGFloat, base: Int) {
        let t = Templates.now(), big = Draw.Digits(FaceLook.sys(ofSize: size, weight: .bold), .white)
        let colon = Int(size * 0.3), x0 = (Renderer.W - 4 * big.w - colon) / 2
        L.items.append(big.item(x0, base, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(big.item(x0 + 2 * big.w + colon, base, DataType.minute, Align.left, t.m, pad2: true))
        let cap = size * 0.72, r = size * 0.11
        for q in [0.22, 0.7] as [CGFloat] { Draw.dot(c, CGFloat(x0 + 2 * big.w) + CGFloat(colon) / 2, CGFloat(base) - cap * q, r / 2, r / 2, .white) }
    }
    /// Daire boyunca harf harf yazı
    private static func ring(_ b: Bitmap, _ text: String, center: CGPoint, radius: CGFloat, size: CGFloat, _ col: UIColor, top: Bool) {
        guard !text.isEmpty else { return }
        var z = size
        func total(_ f: UIFont) -> CGFloat { text.reduce(0) { $0 + Renderer.advance(f, String($1)) + 3 } / radius }
        while z > 12, total(FaceLook.sys(ofSize: z, weight: .bold)) > 2.6 { z -= 1 }
        let f = FaceLook.sys(ofSize: z, weight: .bold)
        var a: CGFloat = top ? -.pi / 2 - total(f) / 2 : .pi / 2 + total(f) / 2
        let side = Int(z * 2)
        for ch in text {
            let g = String(ch), step = (Renderer.advance(f, g) + 3) / radius, m = a + (top ? step / 2 : -step / 2)
            let tile = Bitmap(side, side)
            Renderer.drawText(tile, g, f, (CGFloat(side) - Renderer.advance(f, g)) / 2, CGFloat(side) / 2 + f.capHeight / 2, col)
            let c = b.ctx
            c.saveGState()
            c.translateBy(x: center.x + cos(m) * radius, y: center.y + sin(m) * radius)
            c.rotate(by: m + (top ? .pi / 2 : -.pi / 2))
            b.draw(tile, -CGFloat(side) / 2, -CGFloat(side) / 2)
            c.restoreGState()
            a += top ? step : -step
        }
    }

    static func badgeLayout(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(Renderer.W, Renderer.H), c = bg.ctx
        black(bg)
        var L = Renderer.Layout(bg: bg)
        clock(&L, c, size: 70, base: 87)
        let o = CGPoint(x: 205, y: 300), R: CGFloat = 190, circle = CGRect(x: o.x - R, y: o.y - R, width: 2 * R, height: 2 * R)
        let i = s.badgeColor ?? 0, col = colors[colors.indices.contains(i) ? i : 0].1
        c.setFillColor(col.cgColor); c.fillEllipse(in: circle)
        let own = FaceLook.now?.look.bg == FaceLook.photo ? FaceLook.picture(s.template)?.cgImage : nil
        if let im = own, im.width > 0, im.height > 0 {
            // fotoğraf ortadaki dairede; renkli halka yazılara kalır
            let r: CGFloat = 132, k = 2 * r / CGFloat(min(im.width, im.height)), w = CGFloat(im.width) * k, h = CGFloat(im.height) * k
            c.saveGState()
            c.addEllipse(in: CGRect(x: o.x - r, y: o.y - r, width: 2 * r, height: 2 * r)); c.clip()
            bg.draw(im, CGRect(x: o.x - w / 2, y: o.y - h / 2, width: w, height: h))
            c.restoreGState()
        }
        let ink = Draw.rgb(20, 40, 10)
        ring(bg, s.badgeTop ?? top, center: o, radius: 162, size: 28, ink, top: true)
        ring(bg, s.badgeBottom ?? bottom, center: o, radius: 162, size: 28, ink, top: false)
        if own == nil {
            Draw.dot(c, o.x - 42, o.y - 36, 16, 24, ink); Draw.dot(c, o.x + 42, o.y - 36, 16, 24, ink)
            c.setStrokeColor(ink.cgColor); c.setLineWidth(14); c.setLineCap(.round)
            c.addArc(center: CGPoint(x: o.x, y: o.y + 5), radius: 75, startAngle: .pi * 25 / 180, endAngle: .pi * 155 / 180, clockwise: false)
            c.strokePath()
        }
        return L
    }

    static func photoLayout(_ s: Design) -> Renderer.Layout {
        let own = FaceLook.ground(), bg = own ?? Bitmap(Renderer.W, Renderer.H), c = bg.ctx
        if own == nil {
            black(bg)
            if let u = Bundle.main.url(forResource: "dag_bg", withExtension: "png"), let im = UIImage(contentsOfFile: u.path)?.cgImage {
                bg.draw(im, CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
            }
        }
        var L = Renderer.Layout(bg: bg)
        clock(&L, c, size: 92, base: 113)
        let t = (s.markText ?? word).trimmingCharacters(in: .whitespaces)
        if !t.isEmpty {
            var z: CGFloat = 32
            while z > 12, Renderer.advance(FaceLook.sys(ofSize: z, weight: .bold), t) > 370 { z -= 1 }
            let f = FaceLook.sys(ofSize: z, weight: .bold)
            Renderer.drawText(bg, t, f, 205 - Renderer.advance(f, t) / 2, 162, Draw.rgb(255, 190, 80))
        }
        return L
    }
}

/// Zar telefonda atılır, saat yalnız gösterir. İki zar canlı "cevapsız" sayısının iki hanesi, toplam yazısı semt sırasıdır:
/// hava paketiyle gider, kadran yeniden yüklenmez. Yönetici: Ali Kıyak
enum DiceFace {
    static let name = "Zar", tag = "zar"
    private static var ud: UserDefaults { .standard }
    static var value: (a: Int, b: Int) {
        let v = ud.integer(forKey: "zar")
        return v >= 11 ? (min(6, v / 10), min(6, max(1, v % 10))) : (5, 2)
    }
    static var packed: Int { value.a * 10 + value.b }
    /// İki zarın toplamı (2…12); saatte rakamla yazılır
    static var total: Int { value.a + value.b }
    static var onWatch: Bool { LiveText.onFace.dice }

    static func roll() {
        ud.set(Int.random(in: 1...6) * 10 + Int.random(in: 1...6), forKey: "zar")
        Model.keepLog("Zar atıldı: \(value.a) ve \(value.b)")
        if onWatch { Model.shared.sendLive() }
    }

    static let die: CGFloat = 150, part = 104, inset = 23   // noktaların sığdığı orta kare
    /// Canlı sayıda resmin eni dw ile aynı olmalı (iki zar arası 180); farklıysa saat satırları kaydırıp çizgi çizgi gösterir
    static let cell = 180, pad = 38

    /// Zarın beyaz gövdesi arka planda sabit durur. Renkler 16 bite tam oturur: satır satır çizgi olmaz
    private static func body(_ c: CGContext, _ x0: CGFloat, _ y0: CGFloat) {
        func box(_ x: CGFloat, _ y: CGFloat, _ col: UIColor) { Draw.fill(c, UIBezierPath(roundedRect: CGRect(x: x, y: y, width: die, height: die), cornerRadius: 30), col) }
        box(x0 + 6, y0 + 9, Draw.rgb(72, 72, 72)); box(x0, y0, Draw.rgb(240, 244, 240))
    }
    /// Yalnız noktalar canlıdır: resim küçük ve saydam (büyük zar resmi saatte bozuk çıkıyordu, 29.12.2026)
    private static func dots(_ b: Bitmap, _ n: Int) {
        let c = b.ctx, w = die, o = CGFloat(inset)
        let p: CGFloat = w * 0.26, m = w * 0.5, q = w * 0.74
        let all: [[(CGFloat, CGFloat)]] = [[(m, m)], [(p, p), (q, q)], [(p, p), (m, m), (q, q)], [(p, p), (q, p), (p, q), (q, q)],
            [(p, p), (q, p), (m, m), (p, q), (q, q)], [(p, p), (q, p), (p, m), (q, m), (p, q), (q, q)]]
        let r = w * (n == 1 ? 0.13 : 0.085), col = n == 1 ? Draw.rgb(220, 45, 50) : Draw.rgb(25, 25, 30)
        for (x, y) in all[n - 1] { Draw.dot(c, x - o + CGFloat(pad), y - o, r, r, col) }
    }

    /// Üstteki saat ve tarih satırı (Sayı kadranı da kullanır)
    static func head(_ L: inout Renderer.Layout, _ bg: Bitmap, _ t: (h: Int, m: Int, day: Int, month: Int, dow: Int)) {
        let c = bg.ctx
        let big = Draw.Digits(FaceLook.sys(ofSize: 112, weight: .bold), .white), colon = 34, x0 = (Renderer.W - 4 * big.w - colon) / 2, yb = 135
        L.items.append(big.item(x0, yb, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(big.item(x0 + 2 * big.w + colon, yb, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.22, 0.7] as [CGFloat] { Draw.dot(c, CGFloat(x0 + 2 * big.w + colon / 2), CGFloat(yb) - 80 * q, 7, 7, .white) }

        // SAL 29 ARA · %85
        let f = FaceLook.sys(ofSize: 25, weight: .bold), grey = Draw.rgb(150, 150, 160), d = Draw.Digits(f, grey), sp = Renderer.advance(f, " ")
        let wd = Draw.words(Renderer.days, f, grey, align: 1), mo = Draw.words(Renderer.months, f, grey, align: -1)
        let dayW = Renderer.advance(f, Renderer.days[t.dow]), monW = Renderer.advance(f, Renderer.months[t.month]), pc = Renderer.advance(f, "%")
        let all = dayW + sp + CGFloat(2 * d.w) + sp + monW + 2 * sp + 8 + 2 * sp + pc + CGFloat(2 * d.w)
        var x = 205 - all / 2 + dayW
        let y = 189
        L.items.append(Renderer.Item(5, wd.imgs, Int(x) + 2 - wd.w, y - wd.up, type: DataType.weekday, sample: t.dow))
        x += sp
        L.items.append(d.item(Int(x), y, DataType.day, Align.left, t.day))
        x += CGFloat(2 * d.w) + sp
        L.items.append(Renderer.Item(5, mo.imgs, Int(x) - 2, y - mo.up, type: DataType.month, sample: t.month))
        x += monW + 2 * sp
        Draw.dot(c, x + 4, CGFloat(y) - 9, 3, 3, grey)
        x += 8 + 2 * sp
        Renderer.drawText(bg, "%", f, x, CGFloat(y), grey)
        L.items.append(d.item(Int(x + pc), y, DataType.battery, Align.left, 85))
    }

    static func layout(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(Renderer.W, Renderer.H), c = bg.ctx, t = Templates.now()
        c.setFillColor(UIColor.black.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
        var L = Renderer.Layout(bg: bg)

        head(&L, bg, t)

        // iki zar: tek canlı sayı, her hanesi bir zar
        let faces = (0..<10).map { (n: Int) -> Bitmap in
            let b = Bitmap(cell, part)
            if n >= 1, n <= 6 { dots(b, n) }
            return b
        }
        for k in 0..<2 { body(c, CGFloat(40 + 180 * k), 240) }
        let dice = Renderer.Item(6, faces, 40 + inset - pad, 240 + inset, type: LiveText.typeMissed, align: Align.left, dw: cell, dh: part, sample: packed)
        dice.tag = tag
        L.items.append(dice)

        // "Toplam" sabit, sayı canlı (10, 11, 12 iki hane)
        let tf = FaceLook.sys(ofSize: 34, weight: .bold), warm = Draw.rgb(255, 170, 70), td = Draw.Digits(tf, warm)
        let word = "Toplam ", ww = Renderer.advance(tf, word), tx = 205 - (ww + CGFloat(total > 9 ? 2 : 1) * CGFloat(td.w)) / 2
        Renderer.drawText(bg, word, tf, tx, 462, warm)
        let sum = td.item(Int(tx + ww), 462, LiveText.typeCity, Align.left, total)
        sum.tag = tag
        L.items.append(sum)
        return L
    }
}

/// Kadran ayarlarında yeni üç kadranın kutusu
struct NewFaceFields: View {
    @ObservedObject var m: Model
    let accent: Color
    @State private var kind = DrawFace.kind
    private func field(_ title: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 15, weight: .semibold))
            TextField("Boş bırakırsan yazı çıkmaz", text: text).autocorrectionDisabled().font(.system(size: 17))
                .padding(.horizontal, 14).frame(height: 46).background(RoundedRectangle(cornerRadius: 13).fill(Color.gray.opacity(0.16)))
        }
    }
    var body: some View {
        let n = Gallery.name(m.d.template)
        VStack(alignment: .leading, spacing: 10) {
            if n == BadgeFace.badge {
                field("Üstteki yazı", Binding(get: { m.d.badgeTop ?? BadgeFace.top }, set: { m.d.badgeTop = String($0.prefix(24)) }))
                field("Alttaki yazı", Binding(get: { m.d.badgeBottom ?? BadgeFace.bottom }, set: { m.d.badgeBottom = String($0.prefix(18)) }))
                Text("Rozet rengi").font(.system(size: 15, weight: .semibold))
                HStack(spacing: 10) {
                    ForEach(BadgeFace.colors.indices, id: \.self) { i in
                        Button { m.d.badgeColor = i } label: {
                            Circle().fill(Color(uiColor: BadgeFace.colors[i].1)).frame(width: 34, height: 34)
                                .overlay(Circle().stroke((m.d.badgeColor ?? 0) == i ? accent : Color.clear, lineWidth: 3).padding(-4))
                        }.buttonStyle(.plain)
                    }
                }
                Text("Ortaya kendi fotoğrafını koymak için aşağıdaki \"Arka plana kendi fotoğrafını koy\"a bas.").font(.footnote).foregroundColor(.gray)
            }
            if n == BadgeFace.photo {
                field("Resmin üstündeki yazı", Binding(get: { m.d.markText ?? BadgeFace.word }, set: { m.d.markText = String($0.prefix(30)) }))
            }
            if n == DrawFace.name {
                Text("En büyük sayı").font(.system(size: 15, weight: .semibold))
                Picker("En büyük sayı", selection: Binding(get: { kind }, set: { kind = $0; DrawFace.kind = $0 })) {
                    ForEach(0..<DrawFace.plain, id: \.self) { Text(DrawFace.kinds[$0].name).tag($0) }
                }.pickerStyle(.segmented)
                ForEach(DrawFace.plain..<DrawFace.kinds.count, id: \.self) { i in
                    Button { kind = i; DrawFace.kind = i } label: {
                        Text(DrawFace.kinds[i].name).font(.system(size: 16, weight: .medium)).frame(maxWidth: .infinity).frame(height: 40)
                            .background(RoundedRectangle(cornerRadius: 12).fill(kind == i ? accent : Color.gray.opacity(0.15))).foregroundColor(kind == i ? .white : .primary)
                    }.buttonStyle(.plain)
                }
                Button { DrawFace.draw() } label: {
                    Label("Sayı ver", systemImage: "shuffle").font(.system(size: 17, weight: .semibold)).frame(maxWidth: .infinity).frame(height: 48)
                        .background(RoundedRectangle(cornerRadius: 14).fill(accent)).foregroundColor(.white)
                }.buttonStyle(.plain)
                Text("Aralığı seçip kadranı Saate gönder. Sonra bu düğmeye basınca ya da uygulama açıkken telefonu sallayınca sayı yüklenmeden değişir. Aralığı değiştirirsen yeniden gönder.").font(.footnote).foregroundColor(.gray)
            }
            if n == DiceFace.name {
                Button { DiceFace.roll() } label: {
                    Label("Zar at", systemImage: "dice.fill").font(.system(size: 17, weight: .semibold)).frame(maxWidth: .infinity).frame(height: 48)
                        .background(RoundedRectangle(cornerRadius: 14).fill(accent)).foregroundColor(.white)
                }.buttonStyle(.plain)
                Text("Kadranı bir kez Saate gönder. Sonra bu düğmeye basınca ya da uygulama açıkken telefonu sallayınca saatteki zarlar yüklenmeden değişir.").font(.footnote).foregroundColor(.gray)
            }
        }
    }
}

extension UIWindow {
    /// Telefonu sallayınca zar at (saatte zar kadranı varsa)
    open override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        if motion == .motionShake, DiceFace.onWatch { DiceFace.roll() }
        if motion == .motionShake, DrawFace.onWatch { DrawFace.draw() }
        super.motionEnded(motion, with: event)
    }
}

/// Sallayınca sayı: telefon sallanınca (ya da düğmeyle) saatteki sayı yüklenmeden değişir. Yönetici: Ali Kıyak
enum DrawFace {
    static let name = "Sayı", tag = "sayi"
    private static var ud: UserDefaults { .standard }
    /// İlk dördü düz aralık, sonrakiler şans oyunları
    static let kinds: [(name: String, max: Int)] = [("1-6", 6), ("1-10", 10), ("1-49", 49), ("1-100", 100),
        ("Süper Loto 1-60", 60), ("Sayısal 1-90", 90), ("Şans Topu 1-34", 34), ("Şans Topu artı 1-14", 14), ("On Numara 1-80", 80)]
    static let plain = 4
    static var kind: Int {
        get {
            // eski seçim yalnız en büyük sayıyı saklıyordu
            let k = ud.object(forKey: "sayiTur") as? Int ?? kinds.firstIndex { $0.max == ud.object(forKey: "sayiMax") as? Int ?? 100 } ?? 3
            return kinds.indices.contains(k) ? k : 3
        }
        set { ud.set(newValue, forKey: "sayiTur") }
    }
    static var range: Int { kinds[kind].max }
    static var value: Int { max(1, min(range, ud.object(forKey: "sayi") as? Int ?? 1)) }
    static var onWatch: Bool { LiveText.onFace.draw }

    static func draw() {
        // aynı sayı üst üste gelirse sallama işlememiş gibi görünür
        let old = value
        var n = Int.random(in: 1...range)
        if n == old { n = n % range + 1 }
        ud.set(n, forKey: "sayi")
        Model.keepLog("Sayı: \(n) (1-\(range))")
        if onWatch { Model.shared.sendLive() }
    }

    static func layout(_ s: Design) -> Renderer.Layout {
        let bg = Bitmap(Renderer.W, Renderer.H), c = bg.ctx, t = Templates.now()
        c.setFillColor(UIColor.black.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
        var L = Renderer.Layout(bg: bg)
        DiceFace.head(&L, bg, t)

        let warm = Draw.rgb(255, 170, 70)
        c.setStrokeColor(warm.cgColor); c.setLineWidth(8); c.strokeEllipse(in: CGRect(x: 80, y: 205, width: 250, height: 250))
        let font = FaceLook.sys(ofSize: 124, weight: .bold), num = Draw.Digits(font, .white)
        let it = num.item(205, 330 + Int(font.capHeight / 2), LiveText.typeMissed, Align.center, value)
        it.tag = tag
        L.items.append(it)

        let small = FaceLook.sys(ofSize: 26, weight: .bold), text = kind < plain ? "1 - \(range) arası" : kinds[kind].name
        Renderer.drawText(bg, text, small, 205 - Renderer.advance(small, text) / 2, 490, warm)
        return L
    }
}
