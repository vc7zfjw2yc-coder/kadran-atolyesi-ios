import EventKit
import SwiftUI

/// On sekizinci paket (2.1.2027): Büyük saat ve randevu. Dev saat, yanında küçük dakika, altında iPhone takvimindeki sıradaki randevu.
/// Saat, dakika, tarih ve derece saatte kendisi değişir; randevu değişince kadran bir kez yüklenir. Yönetici: Ali Kıyak
enum AgendaFace {
    private static var ud: UserDefaults { .standard }
    static var wanted: Bool { Gallery.name(Model.shared.d.template) == PackFace.agenda || PackFace.on(PackFace.agenda) }
    /// Denetim için
    static var test: [CalAlert.Event]?

    /// Kadrandaki iki satır: ne zaman, ne
    static func lines(_ now: Date = Date()) -> (String, String) {
        guard test != nil || CalAlert.allowed else { return ("Takvim kapalı", "ayarından aç") }
        let c = Calendar.current
        guard let e = (test ?? CalAlert.events).first(where: { ($0.end ?? $0.at) > now }) else { return ("Bugün", "randevu yok") }
        let hm = HealthUI.hm(e.at), n = c.dateComponents([.day], from: c.startOfDay(for: now), to: c.startOfDay(for: e.at)).day ?? 0
        let t = e.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if n <= 0 { return (e.end.map { c.isDate($0, inSameDayAs: e.at) && $0 > e.at ? "\(hm) – \(HealthUI.hm($0))" : hm } ?? hm, t.isEmpty ? "Randevu" : t) }
        return ((n == 1 ? "Yarın " : Gallery.trDaysFull[(c.component(.weekday, from: e.at) + 5) % 7] + " ") + hm, t.isEmpty ? "Randevu" : t)
    }
    static var key: String { let l = lines(); return l.0 + "|" + l.1 + "|\(Calendar.current.component(.year, from: Date()))" }

    // MARK: rakamlar

    private static func arc(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ a: CGFloat, _ b: CGFloat) -> [CGPoint] {
        (0...90).map { i in
            let u: CGFloat = (a + (b - a) * CGFloat(i) / 90) * .pi / 180
            return CGPoint(x: cx + rx * cos(u), y: cy + ry * sin(u))
        }
    }
    private static func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
    /// Rakamın çizgileri: yükseklik 1, t çizgi kalınlığı. Döner: genişlik, çizgiler
    static func strokes(_ d: Int, _ t: CGFloat) -> (CGFloat, [[CGPoint]]) {
        let h = t / 2
        switch d {
        case 0: return (0.68, [arc(0.34, 0.5, 0.34 - h, 0.5 - h, 0, 366)])
        case 1: return (0.30, [[p(h * 0.6, 0.2), p(0.30 - h, h), p(0.30 - h, 1)]])
        case 2: return (0.62, [arc(0.31, 0.31, 0.31 - h, 0.31 - h, -180, 28) + [p(h + 0.02, 1 - h), p(0.62, 1 - h)]])
        case 3: return (0.60, [arc(0.29, 0.27, 0.25 - h, 0.27 - h, -165, 90), arc(0.28, 0.72, 0.32 - h, 0.28 - h, -90, 160)])
        case 4: return (0.70, [[p(0.70, 0.74), p(h, 0.74), p(0.50, h), p(0.50, 1)]])
        case 5: return (0.60, [[p(0.55, h), p(0.16, h), p(0.10, 0.44)] + arc(0.27, 0.67, 0.33 - h, 0.33 - h, -128, 150)])
        case 7: return (0.60, [[p(0, h), p(0.60 - h, h), p(0.128, 1.1)]])
        case 8: return (0.64, [arc(0.32, 0.26, 0.26 - h, 0.26 - h, 0, 366), arc(0.32, 0.72, 0.32 - h, 0.28 - h, 0, 366)])
        default:
            // 9: daire ve düz kuyruk; 6 onun tersi
            let r: CGFloat = 0.34 - h, a: CGFloat = 38 * .pi / 180, q = p(0.34 + r * cos(a), 0.34 + r * sin(a))
            let tail = p(q.x - (1.1 - q.y) * tan(a), 1.1), l = [arc(0.34, 0.34, r, r, 0, 366), [q, tail]]
            return (0.68, d == 9 ? l : l.map { $0.map { p(0.68 - $0.x, 1 - $0.y) } })
        }
    }
    /// On rakam aynı genişlikte; 1, yanındakine yakın dursun diye biraz sağda
    static func digits(_ H: CGFloat, _ cell: Int, _ t: CGFloat, _ col: UIColor) -> [Bitmap] {
        (0..<10).map { d in
            let b = Bitmap(cell, Int(H) + 4), c = b.ctx
            if let i = FaceLook.now?.look.font, i > 0 {
                // yazı stili seçildiyse rakamlar da onunla
                let f = FaceLook.fit(UIFont.systemFont(ofSize: H * 1.38, weight: .light)), s = String(d), w = Renderer.advance(f, s), k: CGFloat = min(1, CGFloat(cell) / max(1, w)), g = f.withSize(f.pointSize * k)
                Renderer.drawText(b, s, g, (CGFloat(cell) - Renderer.advance(g, s)) / 2, H + 2, col)
                return b
            }
            let (w, l) = strokes(d, t), x0: CGFloat = (CGFloat(cell) - w * H) * 0.5
            c.saveGState()
            c.clip(to: CGRect(x: 0, y: 2, width: CGFloat(cell), height: H))
            c.setStrokeColor(col.cgColor); c.setLineWidth(t * H); c.setLineJoin(.round); c.setLineCap(.butt)
            for s in l { c.addLines(between: s.map { CGPoint(x: x0 + $0.x * H, y: 2 + $0.y * H) }); c.strokePath() }
            c.restoreGState()
            return b
        }
    }
    static func face() -> Renderer.Layout {
        let bg = Bitmap(Renderer.W, Renderer.H), t = Templates.now(), white = UIColor.white, soft = Draw.rgb(235, 235, 235), rose = Draw.rgb(222, 184, 158)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fillBox(CGRect(x: 0, y: 0, width: Renderer.W, height: Renderer.H))
        var L = Renderer.Layout(bg: bg)
        func font(_ n: String, _ z: CGFloat) -> UIFont { FaceLook.fit(UIFont(name: n, size: z) ?? UIFont.systemFont(ofSize: z)) }
        // Saat her zaman iki hane yazar (09). Sıfırı örten üst üste iki dev saat saati dondurdu (2.1.2027): tek öğe, denenmiş boyda ("Tam ekran saat" 146x180)
        let x0 = 36, cell = 124, H: CGFloat = 174, base = 292
        let full = digits(H, cell, 0.095, white)
        L.items.append(Renderer.Item(6, full, x0, base - Int(H) - 2, type: DataType.hour, align: Align.left, dw: cell, dh: full[0].h, sample: t.h, pad2: true))
        let m = digits(56, 40, 0.075, rose)
        L.items.append(Renderer.Item(6, m, x0 + 2 * cell + 8, base - 58, type: DataType.minute, align: Align.left, dw: 40, dh: m[0].h, sample: t.m, pad2: true))
        // randevu
        let s = lines(), f1 = font("Poppins-Medium", 21)
        func cut(_ q: String) -> String {
            guard Renderer.advance(f1, q) > 330 else { return q }
            var z = q
            while z.count > 3, Renderer.advance(f1, z + "…") > 330 { z = String(z.dropLast()) }
            return z.trimmingCharacters(in: .whitespaces) + "…"
        }
        Renderer.drawText(bg, cut(s.0), f1, 40, 368, white)
        Renderer.drawText(bg, cut(s.1), f1, 40, 397, white)
        // tarih ve derece
        let f2 = font("Poppins-Light", 21), dd = Draw.Digits(f2, soft), year = Calendar.current.component(.year, from: Date())
        L.items.append(dd.item(40, 453, DataType.day, Align.left, t.day, pad2: true))
        let mo = Draw.words(Gallery.monthsTitle.map { String($0.prefix(3)).uppercased(with: Locale(identifier: "tr")) + " \(year)" }, f2, soft, align: -1)
        L.items.append(Renderer.Item(5, mo.imgs, 40 + 2 * dd.w + 4, 453 - mo.up, type: DataType.month, sample: t.month))
        let deg = Int(ceil(Renderer.advance(f2, "°"))), it = dd.item(370 - deg, 453, Weather.typeTemp, Align.right, ud.object(forKey: "cTemp") as? Int ?? 21)
        it.tag = "sabit_hava"
        L.items.append(it)
        Renderer.drawText(bg, "°", f2, CGFloat(370 - deg), 453, soft)
        return L
    }
}

/// Yeni kadran saati dondurursa döngü olmasın (2.1.2027: saat sıfırlandı, uygulama aynı kadranı yeniden yolladı). Son eklenen kadranlardan
/// biri yarıda kalırsa kendiliğinden yeniden gitmez; elle gönderilir ya da başka kadran seçilir. Saatle 3 dakika sorunsuz konuşan kadran güvenlidir
enum NewFaceGuard {
    private static var ud: UserDefaults { .standard }
    private static var safe: [Int] { get { ud.array(forKey: "yeniSaglam") as? [Int] ?? [] } set { ud.set(newValue, forKey: "yeniSaglam") } }
    private static func fresh(_ t: Int) -> Bool { !safe.contains(t) && GalleryGroup.newest.contains { $0.template == t } }
    static func blocked(_ t: Int) -> Bool { ud.object(forKey: "yeniTakildi") as? Int == t && fresh(t) }
    static func result(_ t: Int, _ ok: Bool) {
        if ok { if ud.object(forKey: "yeniTakildi") != nil { ud.removeObject(forKey: "yeniTakildi") }; return }
        guard fresh(t) else { return }
        ud.set(t, forKey: "yeniTakildi")
        Model.keepLog("Yeni kadran yarıda kaldı: kendiliğinden yeniden gönderilmeyecek")
    }
    static func alive() {
        guard let t = ud.object(forKey: "faceTpl") as? Int, let d = ud.object(forKey: "lastFace") as? Date, Date().timeIntervalSince(d) > 180, fresh(t) else { return }
        safe += [t]
    }
}

struct AgendaPage: View {
    @ObservedObject var m: Model
    @State private var allowed = CalAlert.allowed
    @State private var denied = false
    @State private var list = CalAlert.events
    var body: some View {
        Form {
            if !allowed {
                Section {
                    Button("Takvimi aç") { CalAlert.ask { ok in allowed = ok; denied = !ok; list = CalAlert.events; m.render() } }
                } footer: { Text(denied ? "iPhone Ayarlar › Gizlilik › Takvimler'den Kadran Atölyesi'ne tam erişim ver." : "Randevuların yalnız okunur, internete gönderilmez.") }
            } else {
                Section {
                    if list.isEmpty { Text("3 gün içinde randevu yok").foregroundColor(.secondary) }
                    ForEach(Array(list.prefix(6).enumerated()), id: \.offset) { _, e in
                        HStack { Text(e.title).lineLimit(1); Spacer(); Text(e.at, format: .dateTime.weekday(.abbreviated).hour().minute()).foregroundColor(.secondary) }
                    }
                } header: { Text("Sıradaki randevular") } footer: { Text("iPhone takviminden gelir. Kadranda sıradaki yazar, o değişince kadran bir kez yüklenir.") }
            }
        }
        .onAppear { CalAlert.refresh(); allowed = CalAlert.allowed; list = CalAlert.events; m.render() }
    }
}

extension FaceCheck {
    static func pack18(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        let c = Calendar.current, d = c.startOfDay(for: Date())
        func at(_ day: Int, _ h: Int, _ m: Int) -> Date { d.addingTimeInterval(Double(day * 1440 + h * 60 + m) * 60) }
        let a = CalAlert.Event(title: "Öğle yemeği", place: "", at: at(0, 11, 30), end: at(0, 12, 0)), b = CalAlert.Event(title: "Çok uzun adı olan bir diş hekimi randevusu ve kontrol", place: "", at: at(1, 9, 5), end: nil)
        AgendaFace.test = [a, b]
        lines.append("RANDEVU|\(AgendaFace.lines(at(0, 9, 0)))|\(AgendaFace.lines(at(0, 11, 45)))|\(AgendaFace.lines(at(0, 13, 0)))|\(AgendaFace.lines(at(2, 13, 0)))|\(AgendaFace.lines(at(-3, 13, 0)))")
        one(PackFace.agenda, "a", nil, Look1())
        AgendaFace.test = [b]; one(PackFace.agenda, "b-uzun", nil, Look1())
        AgendaFace.test = []; one(PackFace.agenda, "c-bos", nil, Look1())
        var l = Look1(); l.font = 3; one(PackFace.agenda, "d-yazi", nil, l)
        AgendaFace.test = [a]
        // her saat: baştaki sıfır yok, 10 ve 20'nin sıfırı var
        var d2 = Design(); d2.template = Gallery.all.first { $0.name == PackFace.agenda }?.template ?? 0
        let sheet = Bitmap(6 * 205, 251)
        for (k, v) in [(0, 46), (9, 46), (7, 23), (10, 8), (12, 50), (20, 17)].enumerated() {
            let L = Renderer.layout(d2, photo: nil)
            for i in L.items where i.kind == 6 && i.type == DataType.hour { i.sample = v.0 }
            for i in L.items where i.kind == 6 && i.type == DataType.minute { i.sample = v.1 }
            let q = Renderer.compose(L).scaled(205, 251)
            sheet.draw(q, CGFloat(k * 205), 0)
        }
        if let png = UIImage(cgImage: sheet.cgImage).pngData() { try? png.write(to: FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("facecheck/zz-saatler.png")) }
        AgendaFace.test = nil
        for (h, tag) in [(8, "a-sabah"), (12, "b-ogle"), (17, "c-aksam"), (23, "d-gece")] { PackFace.testNow = c.date(bySettingHour: h, minute: 10, second: 0, of: Date()); one(PackFace.arcPhoto, tag, nil, Look1()) }
        PackFace.testNow = nil
    }
}
