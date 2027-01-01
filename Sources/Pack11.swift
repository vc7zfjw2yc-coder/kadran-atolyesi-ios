import PhotosUI
import SwiftUI
import Vision

// On birinci paket (01.01.2027): Araç panosu. Yönetici: Ali Kıyak

@_silgen_name("notify_register_check") private func nRegister(_ name: UnsafePointer<CChar>, _ token: UnsafeMutablePointer<Int32>) -> UInt32
@_silgen_name("notify_get_state") private func nGet(_ token: Int32, _ state: UnsafeMutablePointer<UInt64>) -> UInt32

/// Sıradaki bakım ve kalan yakıt. Araçlarım'dan gelir (işaret 7 bit, kalan litre + 1 8 bit, kalan km + 500000 20 bit, gün 16 bit); yoksa elle yazılan tarih
enum CarCare {
    private static let token: Int32 = { var t: Int32 = -1; return nRegister("com.alikiyak.aracbakim", &t) == 0 ? t : -1 }()
    private static var ud: UserDefaults { .standard }
    /// Üçüncü yuvarlak: açık bakım, kapalı kasko
    static var on: Bool { get { ud.object(forKey: "panoBakim") as? Bool ?? true } set { ud.set(newValue, forKey: "panoBakim") } }
    static var hand: Int { get { ud.integer(forKey: "bakimElle") } set { ud.set(newValue, forKey: "bakimElle") } }
    /// Araçlarım'dan son gelen; telefon yeniden başlayınca kaybolmasın diye saklanır
    static var saved: UInt64 { get { if let s = FaceSame.drawnCar { return s.care }; return UInt64(ud.string(forKey: "bakimGelen") ?? "") ?? 0 } set { ud.set(String(newValue), forKey: "bakimGelen") } }
    static func pull() { var v: UInt64 = 0; if token >= 0, nGet(token, &v) == 0, v >> 57 == 94 { saved = v } }
    static func split(_ v: UInt64) -> (day: Int, km: Int?) { let k = Int(v >> 16 & 0xfffff); return (Int(v & 0xffff), k == 0 ? nil : k - 500_000) }
    /// Depoda kalan litre; eski Araçlarım göndermez
    static var liters: Int? { pull(); let n = Int(saved >> 36 & 0xff); return n == 0 ? nil : n - 1 }
    /// Deponun yüzde kaçı dolu
    static var percent: Int? { pull(); let n = Int(saved >> 44 & 0x7f); return n == 0 ? nil : min(100, n - 1) }
    /// Kalan gün ve kalan km
    static func left(_ now: Date = Date()) -> (days: Int?, km: Int?) {
        pull()
        let s = split(saved)
        if s.day > 0 || s.km != nil { return (CarDays.left(s.day, now), s.km) }
        return (CarDays.left(hand, now), nil)
    }
    static var fromApp: Bool { pull(); let s = split(saved); return s.day > 0 || s.km != nil }
    /// Yazılacak: hangisi yakınsa o (günde yaklaşık 33 km)
    static func show(_ l: (days: Int?, km: Int?)) -> (text: String, near: Bool, calm: Bool) {
        if let k = l.km, l.days == nil || Double(k) / 33 < Double(l.days!) {
            if k < 0 { return ("Geçti", true, false) }
            // km yolda sürekli değişir: yüzlere yuvarlanır
            let r = k < 100 ? k / 10 * 10 : k / 100 * 100
            return (CarCost.money(r).replacingOccurrences(of: " ₺", with: "") + " km", k <= 1000, k > 4000)
        }
        guard let n = l.days else { return ("—", false, false) }
        return (n < 0 ? "Geçti" : n == 0 ? "Bugün" : "\(n) gün", n <= 15, n > 120)
    }
    /// Bakım km'si yolda değişince kadran yüklenmesin: öbür km'lerle birlikte yenilenir
    static var key: String {
        guard on else { return "k" }
        let t = show(left()).text, c = CarCost.calm(), old = ud.string(forKey: "bakimYazi") ?? ""
        if t.hasSuffix(" km"), old.hasSuffix(" km"), ud.string(forKey: "bakimAn") == c { return "b" + old }
        ud.set(t, forKey: "bakimYazi"); ud.set(c, forKey: "bakimAn")
        return "b" + t
    }
}

/// Araç panosunun çubuğu: neyi gösterdiği ve rengi
enum CarBar {
    private static var ud: UserDefaults { .standard }
    static let first = "1B8DF0"
    static var fuel: Bool { get { ud.object(forKey: "panoYakit") as? Bool ?? true } set { ud.set(newValue, forKey: "panoYakit") } }
    /// Yakıt azalınca çubuk kırmızı olsun (başta kapalı: rengi kullanıcı seçer)
    static var warn: Bool { get { ud.bool(forKey: "panoKirmizi") } set { ud.set(newValue, forKey: "panoKirmizi") } }
    static var hex: String { get { ud.string(forKey: "panoRenk") ?? first } set { ud.set(newValue, forKey: "panoRenk") } }
    static var tone: UIColor {
        let v = Int(hex.replacingOccurrences(of: "#", with: ""), radix: 16) ?? 0x1B8DF0
        return Draw.rgb(CGFloat(v >> 16 & 255), CGFloat(v >> 8 & 255), CGFloat(v & 255))
    }
    static func light(_ c: UIColor) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        c.getRed(&r, green: &g, blue: &b, alpha: &a)
        return UIColor(red: r + (1 - r) * 0.38, green: g + (1 - g) * 0.38, blue: b + (1 - b) * 0.38, alpha: 1)
    }
    static var key: String { "\(fuel)\(warn)\(hex)" }
}

enum CarPanel {
    private static var ud: UserDefaults { .standard }
    static var url: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("arac-resim.png") }
    static var rev: Int { get { ud.integer(forKey: "aracRev") } set { ud.set(newValue, forKey: "aracRev") } }
    static var name: String { get { let s = (ud.string(forKey: "aracAd") ?? "").trimmingCharacters(in: .whitespaces); return s.isEmpty ? "Fiorino" : s } set { ud.set(newValue, forKey: "aracAd") } }
    /// Plaka: boşsa kadranda araba adı yazar. Hiç dokunulmadıysa adın başındaki plaka kullanılır
    static var plate: String {
        get { tidy(ud.string(forKey: "aracPlaka") ?? inName(name)) }
        set { ud.set(tidy(newValue), forKey: "aracPlaka") }
    }
    private static let shape = try? NSRegularExpression(pattern: "^([0-9]{2})([A-Z]{1,3})([0-9]{2,5})")
    private static func parts(_ s: String) -> [String]? {
        let r = NSRange(s.startIndex..., in: s)
        guard let m = shape?.firstMatch(in: s, range: r) else { return nil }
        return (1...3).compactMap { i in Range(m.range(at: i), in: s).map { String(s[$0]) } }
    }
    private static func solid(_ s: String) -> String {
        s.uppercased().replacingOccurrences(of: "İ", with: "I").filter { $0.isLetter || $0.isNumber }
    }
    private static func inName(_ s: String) -> String {
        // "06 ABC 123 Fiorino" ya da "06ABC123 Fiorino"
        let words = s.split(separator: " ").map(String.init)
        for n in [1, 3, 2] where words.count >= n {
            let t = solid(words.prefix(n).joined())
            if let p = parts(t), p.joined() == t { return t }
        }
        return ""
    }
    /// 06abc123 → 06 ABC 123
    static func tidy(_ s: String) -> String {
        let t = solid(s)
        if let p = parts(t), p.joined() == t { return p.joined(separator: " ") }
        return String(s.trimmingCharacters(in: .whitespaces).uppercased().prefix(12))
    }
    static var own: UIImage? { UIImage(contentsOfFile: url.path) }
    static var picture: UIImage? { own ?? Bundle.main.url(forResource: "ali_arac", withExtension: "png").flatMap { UIImage(contentsOfFile: $0.path) } }
    static var key: String {
        return "\(rev)\(name)" + plate + (CarCare.liters == nil ? "" : "L") + (CarCare.percent == nil ? "" : "Y") + CarBar.key + CarCare.key + CarCost.calm() + CarDays.days.map(String.init).joined(separator: ",")
    }
    /// Arabayı arka plandan ayırır (iOS 17). Olmazsa fotoğraf olduğu gibi kalır
    static func save(_ im: UIImage) {
        let p = im.downsized(maxSide: 1400)
        guard let cg = p.cgImage else { return }
        var out = p
        if #available(iOS 17.0, *) {
            let h = VNImageRequestHandler(cgImage: cg), q = VNGenerateForegroundInstanceMaskRequest()
            try? h.perform([q])
            if let r = q.results?.first, let b = try? r.generateMaskedImage(ofInstances: r.allInstances, from: h, croppedToInstancesExtent: true) {
                let ci = CIImage(cvPixelBuffer: b)
                if let g = CIContext().createCGImage(ci, from: ci.extent) { out = UIImage(cgImage: g) }
            }
        }
        let k = min(1, 500 / max(out.size.width, out.size.height)), z = CGSize(width: out.size.width * k, height: out.size.height * k), f = UIGraphicsImageRendererFormat.default()
        f.scale = 1; f.opaque = false
        let small = UIGraphicsImageRenderer(size: z, format: f).image { _ in out.draw(in: CGRect(origin: .zero, size: z)) }
        if let d = small.pngData() { try? d.write(to: url); rev += 1 }
    }
    static func clear() { try? FileManager.default.removeItem(at: url); rev += 1 }
}

extension PackFace {
    /// Türk plakası: beyaz zemin, solda mavi TR şeridi. Sağ kenarı verilir
    static func plate(_ b: Bitmap, _ text: String, _ right: CGFloat) {
        let f = fit(text, 25, .bold, 200), ink = Draw.rgb(17, 17, 17)
        let tw: CGFloat = Renderer.advance(f.0, f.1), strip: CGFloat = 21
        let w: CGFloat = tw + strip + 16 + 7, x: CGFloat = right - w, y: CGFloat = 66.5
        box(b, CGRect(x: x, y: y, width: w, height: 37), 7, white)
        box(b, CGRect(x: x + 1.5, y: y + 1.5, width: w - 3, height: 34), 5.5, ink)
        let inner = CGRect(x: x + 3.5, y: y + 3.5, width: w - 7, height: 30), c = b.ctx
        c.saveGState()
        c.addPath(UIBezierPath(roundedRect: inner, cornerRadius: 3.5).cgPath); c.clip()
        c.setFillColor(white.cgColor); c.fillBox(inner)
        c.setFillColor(Draw.rgb(11, 63, 165).cgColor); c.fillBox(CGRect(x: inner.minX, y: inner.minY, width: strip, height: inner.height))
        c.restoreGState()
        mid(b, "TR", sys(11.5, .bold), inner.minX + strip / 2, inner.maxY - 4, white)
        let base: CGFloat = inner.midY + f.0.capHeight / 2
        Renderer.drawText(b, f.1, f.0, inner.minX + strip + 8, base, ink)
    }
    // MARK: 459 · Araç panosu
    static func carFace() -> Renderer.Layout {
        let bg = Bitmap(Renderer.W, Renderer.H), c = bg.ctx, tile = Draw.rgb(22, 24, 28), soft = Draw.rgb(164, 169, 177), sky = Draw.rgb(74, 174, 255), gold = Draw.rgb(255, 211, 56), d = CarCost.now
        c.setFillColor(UIColor.black.cgColor); c.fillBox(CGRect(x: 0, y: 0, width: 410, height: 502))
        Draw.dot(c, 66, 62, 32, 32, Draw.rgb(74, 55, 8))
        c.setStrokeColor(gold.cgColor); c.setLineWidth(3.5); c.strokePart(UIBezierPath(ovalIn: CGRect(x: 47, y: 43, width: 38, height: 38)))
        let pf = sys(25, .heavy); mid(bg, "P", pf, 66, 62 + pf.capHeight / 2, gold)
        var L = Renderer.Layout(bg: bg)
        let hf = sys(38, .semibold), hd = Draw.Digits(hf, white), t = Templates.now(), cw = Renderer.advance(hf, ":"), x0 = 374 - 4 * hd.w - Int(cw)
        L.items.append(hd.item(x0, 60, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(hd.item(x0 + 2 * hd.w + Int(cw), 60, DataType.minute, Align.left, t.m, pad2: true))
        Renderer.drawText(bg, ":", hf, CGFloat(x0 + 2 * hd.w), 58, white)
        if CarPanel.plate.isEmpty { let nf = fit(CarPanel.name, 27, .medium, 250); right(bg, nf.1, nf.0, 374, 92, soft) }
        else { plate(bg, CarPanel.plate, 375.5) }

        // kalan yol ve araba
        box(bg, CGRect(x: 20, y: 108, width: 370, height: 110), 32, tile)
        let far = (d?.left ?? 0) > 0
        Renderer.drawText(bg, far ? "KALAN YOL" : "GİDİLEN YOL", sys(20, .medium), 44, 142, soft)
        let km = far ? "\(d!.left)" : d.map { "\($0.km)" } ?? "—", kf = fit(km, 54, .bold, 120, least: 34)
        Renderer.drawText(bg, kf.1, kf.0, 42, 196, white)
        Renderer.drawText(bg, "KM", sys(24, .semibold), 42 + Renderer.advance(kf.0, kf.1) + 5, 196, sky)
        Draw.dot(c, 294, 209, 82, 6, UIColor(white: 0, alpha: 0.6))
        if let im = CarPanel.picture?.cgImage {
            let k = min(166 / CGFloat(im.width), 106 / CGFloat(im.height)), w = CGFloat(im.width) * k, h = CGFloat(im.height) * k
            bg.draw(im, CGRect(x: 293 - w / 2, y: 217 - h, width: w, height: h))
        }

        // muayene, sigorta, kasko, dolum
        let days = CarDays.days.map { CarDays.left($0, now) }, icons = [["checkmark.shield.fill"], ["doc.text.fill"], ["exclamationmark.shield.fill", "shield.fill"], ["fuelpump.fill"]]
        for i in 0..<4 {
            let x: CGFloat = [62, 158, 252, 348][i], n = i < 3 ? days[i] : nil
            let care = i == 2 && CarCare.on ? CarCare.show(CarCare.left(now)) : nil
            let fuel = i == 3 ? CarCare.liters : nil
            let way = d?.left ?? 0, low: Bool? = fuel == nil ? nil : fuel == 0 || (way > 0 && way <= 30)
            let near: Bool = care?.near ?? low ?? n.map { $0 <= 15 } ?? false
            let calm: Bool = care?.calm ?? n.map { $0 > 120 } ?? false
            let col: UIColor = near ? Draw.rgb(255, 75, 75) : calm ? Draw.rgb(51, 209, 122) : Draw.rgb(138, 144, 153)
            Draw.dot(c, x, 262, 33, 33, col.withAlphaComponent(near || calm ? 0.22 : 0.17))
            if near || calm { c.setStrokeColor(col.cgColor); c.setLineWidth(3); c.strokePart(UIBezierPath(ovalIn: CGRect(x: x - 33, y: 229, width: 66, height: 66))) }
            Gallery.symAny(bg, care != nil ? ["wrench.adjustable.fill", "wrench.fill"] : i == 2 && !near ? ["shield.fill"] : icons[i], 31, white, cx: x, cy: 262)
            mid(bg, ["Muayene", "Sigorta", care != nil ? "Bakım" : "Kasko", fuel != nil ? "Yakıt" : "Dolum"][i], sys(18, .regular), x, 318, soft)
            let tank: String? = fuel.map { "\($0) L" }
            var v = "—"
            if let t = care?.text ?? tank { v = t }
            else if i == 3 { if let k = d { v = "\(k.fills) kez" } }
            else if let k = n { v = k < 0 ? "Geçti" : k == 0 ? "Bugün" : "\(k) gün" }
            let vf = fit(v, 21, .bold, 92, least: 15); mid(bg, vf.1, vf.0, x, 342, near || calm ? col : white)
        }

        // çubuk: depoda kalan yakıt; bilinmiyorsa ya da istenirse saatin pili
        let tankPart: Int? = CarBar.fuel ? CarCare.percent : nil, bf = sys(21, .bold), pw = Renderer.advance(bf, "%")
        let low = CarBar.warn && (tankPart ?? 100) <= 20, tone = low ? Draw.rgb(255, 75, 75) : CarBar.tone
        if let n = tankPart {
            Gallery.symAny(bg, ["fuelpump.fill"], 19, tone, cx: 42, cy: 375)
            Renderer.drawText(bg, "%\(n)", bf, 58, 382, white)
            Gallery.symAny(bg, ["bolt.fill"], 18, soft, cx: 120, cy: 52)
            Renderer.drawText(bg, "%", bf, 132, 59, soft)
            L.items.append(Draw.Digits(bf, soft).item(Int(132 + pw), 59, DataType.battery, Align.left, 84))
        } else {
            Gallery.symAny(bg, ["bolt.fill"], 19, tone, cx: 42, cy: 375)
            Renderer.drawText(bg, "%", bf, 54, 382, white)
            L.items.append(Draw.Digits(bf, white).item(Int(54 + pw), 382, DataType.battery, Align.left, 84))
        }
        func pair(_ a: String, _ b: String, _ base: CGFloat, center: Bool) {
            let f = sys(20, .regular), g = sys(20, .bold), w = Renderer.advance(f, a) + Renderer.advance(g, b), x = center ? 205 - w / 2 : 376 - w
            Renderer.drawText(bg, a, f, x, base, soft); Renderer.drawText(bg, b, g, x + Renderer.advance(f, a), base, white)
        }
        pair("BU AY ", d.map { CarCost.money($0.tl) } ?? "—", 382, center: false)
        pair("BU AY ", d.map { CarCost.money($0.km).replacingOccurrences(of: " ₺", with: "") + " KM" } ?? "—", 470, center: true)
        box(bg, CGRect(x: 28, y: 392, width: 354, height: 48), 17, tile)
        func bar(_ part: CGFloat) -> Bitmap {
            let b = Bitmap(354, 48), g = b.ctx, end = 6 + 342 * part
            guard part > 0 else { return b }
            g.saveGState(); g.addPath(UIBezierPath(roundedRect: CGRect(x: 6, y: 6, width: 342, height: 36), cornerRadius: 12).cgPath); g.clip()
            for s in [(6, 104), (114, 12), (130, 22), (156, 192)] as [(CGFloat, CGFloat)] where s.0 < end {
                let r = CGRect(x: s.0, y: 6, width: min(s.1, end - s.0), height: 36)
                g.saveGState(); g.clip(to: r)
                Renderer.linear(g, [CarBar.light(tone), tone], [0, 1], CGPoint(x: 0, y: 6), CGPoint(x: 0, y: 42)); g.restoreGState()
            }
            g.restoreGState()
            if part < 1 { g.setFillColor(UIColor.white.cgColor); g.fillPart(UIBezierPath(roundedRect: CGRect(x: end - 1, y: 2, width: 4.5, height: 44), cornerRadius: 2)) }
            return b
        }
        if let n = tankPart { bg.draw(bar(CGFloat(min(100, n)) / 100).cgImage, CGRect(x: 28, y: 392, width: 354, height: 48)) }
        else {
            var frames: [Bitmap] = []
            for k in 0...10 { frames.append(bar(CGFloat(k) / 10)) }
            L.items.append(Renderer.Item(5, frames, 28, 392, type: Templates.gaugeBattery, sample: 8))
        }
        return L
    }
}

struct CarPanelPage: View {
    @State private var name = CarPanel.name
    @State private var plate = CarPanel.plate
    @State private var pick: PhotosPickerItem?
    @State private var busy = false
    @State private var rev = 0
    @State private var care = CarCare.on
    @State private var fuel = CarBar.fuel
    @State private var warn = CarBar.warn
    @State private var tone = CarBar.hex
    @State private var turn = 0
    @State private var day = CarDays.date(CarCare.hand) ?? Date()
    @State private var typed = CarCare.hand > 0
    init() {}
    private func done() { rev += 1; PackFace.changed(PackFace.panel); CarScene.changed(); CarBoard.push() }
    @ViewBuilder private var barPart: some View {
        Section {
            Picker("Çubuk", selection: Binding(get: { fuel }, set: { fuel = $0; CarBar.fuel = $0; done() })) { Text("Kalan yakıt").tag(true); Text("Saatin şarjı").tag(false) }
            ColorPicker("Çubuğun rengi", selection: Binding(get: { Color(uiColor: CarBar.tone) }, set: { c in
                guard let h = AppTint.hex(c), h != tone else { return }
                tone = h; CarBar.hex = h; turn += 1
                let t = turn
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { if t == turn { done() } }
            }), supportsOpacity: false)
            if tone != CarBar.first { Button("İlk renge dön") { tone = CarBar.first; CarBar.hex = tone; done() }.tint(ContentView.violet) }
            if fuel { Toggle("Yakıt azalınca kırmızı olsun", isOn: Binding(get: { warn }, set: { warn = $0; CarBar.warn = $0; done() })).tint(ContentView.violet) }
        } footer: { if fuel, CarCare.percent == nil { Text("Araçlarım'ın yeni sürümü gelene kadar saatin şarjını gösterir.") } }
    }
    var body: some View {
        Form {
            Section {
                if rev >= 0, let im = CarPanel.picture { Image(uiImage: im).resizable().scaledToFit().frame(maxWidth: .infinity).frame(height: 130).padding(8).background(RoundedRectangle(cornerRadius: 16).fill(Color(red: 0.09, green: 0.095, blue: 0.11))) }
                PhotosPicker(selection: $pick, matching: .images) { Label(busy ? "Hazırlanıyor…" : "Galeriden araba seç", systemImage: "photo.on.rectangle") }.tint(ContentView.violet).disabled(busy)
                if CarPanel.own != nil { Button("İlk resme dön") { CarPanel.clear(); done() }.tint(ContentView.violet) }
            } header: { Text("Araba resmi") } footer: { Text("Arabanın arka planı kendiliğinden silinir. Arabanın tamamı görünen bir fotoğraf seç.") }
            Section {
                Picker("Üçüncü yuvarlak", selection: Binding(get: { care }, set: { care = $0; CarCare.on = $0; done() })) { Text("Bakım").tag(true); Text("Kasko").tag(false) }
                if care {
                    if CarCare.fromApp { HStack { Text("Sıradaki bakım"); Spacer(); Text(CarCare.show(CarCare.left()).text).foregroundColor(.gray) } }
                    else {
                        Toggle("Bakım tarihini elle yaz", isOn: Binding(get: { typed }, set: { typed = $0; keepDay() })).tint(ContentView.violet)
                        if typed { DatePicker("Bakım tarihi", selection: Binding(get: { day }, set: { day = $0; keepDay() }), displayedComponents: .date).environment(\.locale, Locale(identifier: "tr_TR")) }
                    }
                }
            } footer: { if care { Text(CarCare.fromApp ? "Araçlarım'daki bakım hatırlatmasından gelir." : "Araçlarım'ın yeni sürümünde bakım kaydına süre ya da km yazarsan kendiliğinden gelir.") } }
            barPart
            Section {
                HStack { Text("Ad"); TextField("Fiorino", text: $name).multilineTextAlignment(.trailing).submitLabel(.done).onSubmit { keep() } }
                HStack { Text("Plaka"); TextField("Boşsa ad yazar", text: $plate).multilineTextAlignment(.trailing).textInputAutocapitalization(.characters).autocorrectionDisabled().submitLabel(.done).onSubmit { keep() } }
            } footer: { Text("Kalan yol, yakıt ve günler Araçlarım'dan gelir. Yakıt ya da masraf yazınca kadran hemen yüklenir. Sürerken yüklenmez, park edince yeni km ile bir kez yüklenir.\n\nWidget: ana ekrana basılı tut, Düzenle › Araç Takımı Ekle'den Kadran Atölyesi'ni aç, Araç panosu'nu seç. Widget'ta yüklemeye gerek yoktur.") }
        }
        .onChange(of: pick) { p in
            guard let p = p else { return }
            busy = true
            Task {
                if let d = try? await p.loadTransferable(type: Data.self), let im = UIImage(data: d) { CarPanel.save(im) }
                await MainActor.run { pick = nil; busy = false; done() }
            }
        }
        .onDisappear { keep() }
    }
    private func keepDay() {
        let c = Calendar.current, z = c.date(from: DateComponents(year: 2020, month: 1, day: 1)) ?? Date()
        CarCare.hand = typed ? c.dateComponents([.day], from: z, to: c.startOfDay(for: day)).day ?? 0 : 0; done()
    }
    private func keep() {
        let p = CarPanel.tidy(plate), was = CarPanel.plate
        guard name != CarPanel.name || p != was else { return }
        if p != was { CarPanel.plate = p }
        CarPanel.name = name; name = CarPanel.name; plate = CarPanel.plate; done()
    }
}

extension FaceCheck {
    static func pack11(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        CarPanel.clear(); CarDays.days = [0, 0, 0]; CarCost.data = nil; CarCare.saved = 0; CarCare.hand = 0; CarCare.on = true; CarBar.fuel = true; CarBar.warn = false; CarBar.hex = CarBar.first
        one(PackFace.panel, "bos", nil, Look1())
        let z = Calendar.current.date(from: DateComponents(year: 2020, month: 1, day: 1))!, today = Calendar.current.dateComponents([.day], from: z, to: Date()).day!
        CarDays.days = [today + 220, today + 94, today + 6]
        CarCost.data = .init(tl: 2450, other: 600, km: 1160, kurus: 211, left: 310, fills: 3, day: today)
        CarCare.hand = today + 41; one(PackFace.panel, "a", nil, Look1())
        CarCare.saved = UInt64(94) << 57 | UInt64(25) << 36 | UInt64(76) << 44 | UInt64(503_260) << 16 | UInt64(today + 300); one(PackFace.panel, "bakimkm", nil, Look1())
        lines.append("BAKIM|\(CarCare.split(CarCare.saved))|\(CarCare.show((41, 9000)).text)|\(CarCare.show((41, 740)).text)|\(CarCare.show((nil, 12_345)).text)|\(CarCare.show((nil, -20)).text)|\(CarCare.show((nil, nil)).text)"); CarCare.on = false
        do {
            let t = Date(), ud = UserDefaults.standard; for k in ["yakitGosterilen", "yakitGosterilenAn", "yakitGorulen", "parkAn"] { ud.removeObject(forKey: k) }
            func k(_ km: Int, _ tl: Int, _ m: Double) -> String { CarCost.data = .init(tl: tl, other: 0, km: km, kurus: 200, left: 300 - km / 10, fills: 1, day: today); return CarCost.calm(t.addingTimeInterval(m * 60)) }
            var r = [k(100, 500, 0)]
            for m in 1...20 { r.append(k(100 + m, 500, Double(m))) }   // yolda: hep 100
            ud.set(t.addingTimeInterval(21 * 60), forKey: "parkAn")
            r.append("PARK"); r.append(k(121, 500, 21)); r.append(k(121, 500, 22.5)); r.append(k(121, 500, 24))   // 1-2 dakika sonra 121
            r.append("YOL"); for m in 30...33 { r.append(k(100 + m, 500, Double(m))) }   // hep 121
            r.append("DURDU"); r.append(k(133, 500, 40)); r.append(k(133, 500, 49))   // 15 dakika sonra 133
            r.append("YAKIT"); r.append(k(134, 900, 50))
            lines.append("KM|" + r.joined(separator: "|")); ud.removeObject(forKey: "parkAn")
            var g = Design(); g.template = 559
            func look() -> String { FaceSame.mark(Renderer.layout(g, photo: nil)).look }
            CarCost.data = .init(tl: 500, other: 0, km: 100, kurus: 200, left: 90, fills: 1, day: today)
            let a = look(), snap = CarSnap.take(), copy = (try? JSONEncoder().encode(snap)).flatMap { try? JSONDecoder().decode(CarSnap.self, from: $0) }
            CarCost.data = .init(tl: 500, other: 0, km: 118, kurus: 200, left: 80, fills: 1, day: today)
            FaceSame.drawnCar = copy; let b = look(); FaceSame.drawnCar = nil
            lines.append("YOLDA|aynı=\(a == b)|park edince farklı=\(a != look())")
        }
        CarCost.data = .init(tl: 2450, other: 600, km: 1160, kurus: 211, left: 310, fills: 3, day: today - 40); CarBar.hex = "FF9500"; one(PackFace.panel, "yeniay", nil, Look1()); CarBar.hex = CarBar.first
        CarDays.days = [today - 2, today, today + 365]; CarCost.data = .init(tl: 104_857, other: 9000, km: 12_345, kurus: 1234, left: 20, fills: 31, day: today); CarCare.saved = UInt64(94) << 57 | UInt64(3) << 36 | UInt64(9) << 44; CarBar.warn = true
        one(PackFace.panel, "cok", nil, Look1())
    }
    /// Saat günü hep iki haneli yazar ("01"). Her kadranda günün iki hanesi yanındaki ay ya da gün adına biniyor mu
    static func dayRoom(_ lines: inout [String], _ dir: URL) {
        func ink(_ b: Bitmap) -> (Int, Int)? {
            let p = b.pixels()
            var a = b.w, z = -1
            for y in 0..<b.h { for x in 0..<b.w where p[y * b.w + x] >> 24 > 90 { a = min(a, x); z = max(z, x) } }
            return z < 0 ? nil : (a, z)
        }
        var bad = 0
        for g in Gallery.all where FaceNumber.of(g.template) != nil {
            autoreleasepool {
                var d = Design(); d.template = g.template
                let L = Renderer.layout(d, photo: nil), n = FaceNumber.of(g.template) ?? 0
                for it in L.items where it.kind == 6 && it.type == DataType.day {
                    let r = Renderer.box(it).insetBy(dx: 1, dy: 4)
                    var hit = 0
                    for o in L.items where o.kind == 5 && (o.type == DataType.month || o.type == DataType.weekday) {
                        guard let k = o.imgs.indices.contains(o.sample) ? ink(o.imgs[o.sample]) : nil else { continue }
                        let q = CGRect(x: o.x + k.0, y: o.y, width: k.1 - k.0 + 1, height: o.imgs[0].h), i = r.intersection(q)
                        if !i.isNull, i.height > 8 { hit = max(hit, Int(i.width)) }
                    }
                    // zemindeki yazı: iki hanenin altı düz mü
                    let bg = L.bg.pixels(), W = L.bg.w
                    var lo = 255, hi = 0
                    for y in stride(from: max(0, Int(r.minY)), to: min(L.bg.h, Int(r.maxY)), by: 2) { for x in stride(from: max(0, Int(r.minX)), to: min(W, Int(r.maxX)), by: 1) { let v = Int(bg[y * W + x] >> 8 & 0xff); lo = min(lo, v); hi = max(hi, v) } }
                    if hit > 2 || hi - lo > 110 {
                        bad += 1
                        lines.append("GUN|\(n)|\(g.name)|binme=\(hit)|zemin=\(hi - lo)")
                        if let png = UIImage(cgImage: Renderer.compose(L).scaled(205, 251).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent(String(format: "zz-yeni-g%03d.png", n))) }
                    }
                }
            }
        }
        lines.append("GUN|toplam \(bad)")
    }
}
