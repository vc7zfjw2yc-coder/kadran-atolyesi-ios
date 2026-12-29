import UIKit

/// Gece saati: siyah zemin, tek renk, büyük saat ve dakika; solda pil halkası. Ali'nin gönderdiği şarjdaki saat görünüşü.
/// Hiçbir bilgi zemine çizili değildir, hava değişince yükleme gerekmez. Design: Ali Kıyak
enum NightClock {
    static let green = "Gece saati yeşil", red = "Gece saati kırmızı"
    static let names: Set<String> = [green, red]

    private static func rounded(_ size: CGFloat) -> UIFont {
        let f = UIFont.systemFont(ofSize: size, weight: .medium)
        return FaceLook.fit(f.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? f)
    }
    static func layout(_ s: Design, red isRed: Bool) -> Renderer.Layout {
        let a = isRed ? Draw.rgb(235, 62, 58) : Draw.rgb(40, 235, 125), d = isRed ? Draw.rgb(165, 48, 46) : Draw.rgb(30, 160, 90)
        let track = isRed ? Draw.rgb(58, 15, 14) : Draw.rgb(10, 58, 31)
        let bg = Bitmap(Renderer.W, Renderer.H), c = bg.ctx, t = Templates.now(), ud = UserDefaults.standard
        c.setFillColor(UIColor.black.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
        var L = Renderer.Layout(bg: bg)

        // saat üstte, dakika altta
        var size = 142 * 100 / rounded(100).capHeight
        while size > 60, ((0..<10).map { Renderer.advance(rounded(size), String($0)) }.max() ?? 0) > 116 { size -= 2 }
        let big = Draw.Digits(rounded(size), a), x0 = 382 - 2 * big.w, cap = rounded(size).capHeight
        L.items.append(big.item(x0, 202, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(big.item(x0, 384, DataType.minute, Align.left, t.m, pad2: true))
        for k in [0.22, 0.66] as [CGFloat] { Draw.dot(c, 103, 384 - cap * k, 13, 13, a) }

        // pil: halka, yüzde, küçük simge
        L.items.append(Renderer.Item(5, Gallery.fullRing(90, 9, a, track), 84 - 45, 98 - 45, type: Templates.gaugeBattery, sample: 7))
        L.items.append(Draw.Digits(UltraFace.font(.semibold, 21), a).item(84, 106, DataType.battery, Align.center, 71))
        c.setStrokeColor(d.cgColor); c.setLineWidth(1.6)
        c.strokePart(UIBezierPath(roundedRect: CGRect(x: 71, y: 116, width: 23, height: 10), cornerRadius: 3))
        c.setFillColor(d.cgColor); c.fillBox(CGRect(x: 73.5, y: 118.5, width: 13, height: 5)); c.fillBox(CGRect(x: 95.5, y: 119, width: 2, height: 4))

        // CMT 26 ARA · semt (bugünkü genişliğe göre ortalanır)
        let f = UltraFace.font(.medium, 16), wd = Draw.words(Renderer.days, f, d, align: 1), mo = Draw.words(Renderer.months, f, d, align: -1), dd = Draw.Digits(f, d)
        let list = LiveText.on ? LiveText.cities : [], city = ud.string(forKey: "xCity") ?? "", sp: CGFloat = 5
        let wNow = Renderer.advance(f, Renderer.days[t.dow]), mNow = Renderer.advance(f, Renderer.months[t.month])
        let cNow = min(150, Renderer.advance(f, list.isEmpty ? city : list[min(list.count - 1, max(0, LiveText.index(list)))]))
        let all = wNow + sp + CGFloat(2 * dd.w) + sp + mNow + (cNow > 0 ? 26 + cNow : 0)
        let x1 = 205 - all / 2 + wNow + sp, x2 = x1 + CGFloat(2 * dd.w) + sp, x3 = x2 + mNow + 26
        L.items.append(Renderer.Item(5, wd.imgs, Int(x1 - sp) + 2 - wd.w, 428 - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(dd.item(Int(x1), 428, DataType.day, Align.left, t.day))
        L.items.append(Renderer.Item(5, mo.imgs, Int(x2) - 2, 428 - mo.up, type: DataType.month, sample: t.month))
        let no = ud.string(forKey: "den") ?? ""
        if cNow > 0 && !no.contains("semt") {
            Draw.dot(c, x3 - 13, 422, 1.8, 1.8, d)
            Draw.city(&L, { UltraFace.font(.medium, $0) }, 16, Int(x3), 428, d, maxW: 150, left: true)
        }

        // derece ve havanın güncellendiği saat
        let tf = UltraFace.font(.semibold, 18), td = Draw.Digits(tf, d), uf = UltraFace.font(.medium, 15), now = ud.object(forKey: "cTemp") as? Int ?? 21
        let cells = Glass.cells(now), deg = Int(Renderer.advance(tf, "°")), has = ud.object(forKey: "xAt") != nil, uw = has ? Draw.stampWidth(uf, d) : 0
        let right = 205 - (cells * td.w + deg + (has ? 26 + 20 + uw : 0)) / 2 + cells * td.w
        let tp = td.item(right, 464, Weather.typeTemp, Align.right, now)
        tp.tag = "sabit_hava"
        L.items.append(tp)
        Renderer.drawText(bg, "°", tf, CGFloat(right), 464, d)
        if has && !no.contains("saat") {
            Gallery.symAny(bg, ["arrow.clockwise"], 17, d, cx: CGFloat(right + deg + 26 + 7), cy: 456)
            Draw.stamp(&L, uf, d, right + deg + 26 + 20, 456)
        }
        return L
    }
}

/// Gece başka kadran: seçilen saatte gece kadranına geçer, sabah önceki kadrana döner.
/// Yalnız geçiş anında değiştirir; arada elle seçilen kadrana dokunmaz. Design: Ali Kıyak
enum AutoFace {
    private static var ud: UserDefaults { .standard }
    /// Gündüz seçimi: gece başlamadan önce hangi kadran varsa ona dön
    static let last = -1
    private static func min(_ key: String, _ oldHour: String, _ def: Int) -> Int {
        if let v = ud.object(forKey: key) as? Int { return v }
        // eskiden yalnız tam saat seçiliyordu; açık olan ayar korunur
        if Smart.autoFaceOn, let h = ud.object(forKey: oldHour) as? Int { return h * 60 }
        return def
    }
    static var dayMin: Int { get { min("sDayMin", "sDayStart", 7 * 60 + 30) } set { ud.set(newValue, forKey: "sDayMin") } }
    static var nightMin: Int { get { min("sNightMin", "sNightStart", 23 * 60 + 59) } set { ud.set(newValue, forKey: "sNightMin") } }

    /// 1 dakika erken başlar: yükleme sürdüğü için kadran seçilen saate yetişsin
    static var isNight: Bool {
        let c = Calendar.current.dateComponents([.hour, .minute], from: Date().addingTimeInterval(60)), m = (c.hour ?? 0) * 60 + (c.minute ?? 0), n = nightMin, d = dayMin
        return n <= d ? (m >= n && m < d) : (m >= n || m < d)
    }
    /// Ayarda başka kadran seçildi: şu an onun sırasıysa hemen geç
    static func changed(oldDay: Int, oldNight: Int) {
        let night = ud.string(forKey: "sAutoPhase") == "gece", day = ud.string(forKey: "sAutoPhase") == "gunduz"
        let want = night && oldNight != Smart.nightFace ? Smart.nightFace : day && oldDay != Smart.dayFace && Smart.dayFace != last ? Smart.dayFace : nil
        guard let w = want, Gallery.name(w) != nil, Model.shared.d.template != w else { return }
        Model.shared.d.template = w
        ud.set(true, forKey: "facePending")
    }
    /// Dakikada bir
    static func tick() {
        guard Smart.autoFaceOn else { ud.removeObject(forKey: "sAutoPhase"); return }
        let m = Model.shared, now = isNight ? "gece" : "gunduz"
        guard ud.string(forKey: "sAutoPhase") != now, !m.busy, m.deviceId != nil, !FaceAlert.blocking else { return }
        let started = ud.string(forKey: "sAutoPhase") == nil
        ud.set(now, forKey: "sAutoPhase")
        let want: Int
        if isNight {
            if m.d.template != Smart.nightFace { ud.set(m.d.template, forKey: "sLastDayFace") }
            want = Smart.nightFace
        } else {
            // ayar gündüz açıldıysa şimdiki kadran kalsın
            if started, Smart.dayFace == last { return }
            // kadran takvimi aralığındaysak günün kadranı önce gelir
            let normal = Smart.dayFace == last ? (ud.object(forKey: "sLastDayFace") as? Int ?? m.d.template) : Smart.dayFace
            let plan = DayPlan.active()
            if let p = plan { DayPlan.adopt(p, back: normal) }
            want = plan?.face ?? normal
        }
        guard Gallery.name(want) != nil else { return }
        if m.d.template != want { m.d.template = want }
        guard ud.object(forKey: "faceTpl") as? Int != want else { return }
        Model.keepLog((isNight ? "Gece kadranına geçiliyor: " : "Gündüz kadranına dönülüyor: ") + (Gallery.name(want) ?? ""))
        ud.set(true, forKey: "facePending")   // saat yakında değilse yaklaşınca gider
    }
}
