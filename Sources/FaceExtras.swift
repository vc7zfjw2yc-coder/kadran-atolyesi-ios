import SwiftUI

/// "Bu kadrana ekle": fotoğrafla birebir yapılan kadranlar ek kabul etmiyordu. Artık her kadranda bağlantı, pil, adım gibi simgeler
/// tek tek açılır; seçim yalnız o kadranındır. Boş yere kendiliğinden yerleşir, önizlemede sürüklenir. Design: Ali Kıyak
enum FaceExtras {
    struct Kind { let key: String, name: String, icon: String, color: Color, group: String }
    static let kinds: [Kind] = [
        Kind(key: "link", name: "Bağlantı", icon: "link", color: .blue, group: "baglanti"), Kind(key: "battery", name: "Pil", icon: "battery.100", color: .green, group: "pil"),
        Kind(key: "date", name: "Tarih", icon: "calendar", color: .red, group: "ektarih"), Kind(key: "steps", name: "Adım", icon: "figure.walk", color: .green, group: "ekadim"),
        Kind(key: "heart", name: "Nabız", icon: "heart.fill", color: .pink, group: "eknabiz"), Kind(key: "wx", name: "Hava durumu", icon: "cloud.fill", color: .blue, group: "ekhava"),
        Kind(key: "wxtext", name: "Hava yazısı", icon: "text.bubble.fill", color: .cyan, group: "ekyazi"),
        Kind(key: "wxshort", name: "Güncelleme saati", icon: "arrow.clockwise", color: .indigo, group: "havakisa"), Kind(key: "rain", name: "İlk yağış saati", icon: "cloud.rain.fill", color: .cyan, group: "yagmur"),
        Kind(key: "loc", name: "Semt", icon: "location.fill", color: .blue, group: "konum"), Kind(key: "missed", name: "Cevapsız arama", icon: "phone.arrow.down.left.fill", color: .red, group: "cevapsiz"),
        Kind(key: "tel", name: "Telefon simgesi", icon: "phone.fill", color: .green, group: "telsimge"), Kind(key: "telpil", name: "Telefonun pili", icon: "iphone", color: .gray, group: "telpil"),
        Kind(key: "fx", name: "Döviz ve altın", icon: "turkishlirasign", color: .teal, group: "doviz"), Kind(key: "money", name: "Market ve faturalar", icon: "cart.fill", color: .green, group: "harcama"),
        Kind(key: "digi", name: "Dijital saat", icon: "clock.fill", color: .orange, group: "dijital"),
        Kind(key: "note", name: "Kendi notum", icon: "note.text", color: .yellow, group: "not"),
    ]
    /// Öbür kadranlarda genel düğmelerle açılmayanlar
    static let always = ["date", "steps", "heart", "wxtext"]
    /// "Hepsini ekle" bunları açar (yazılı olanlar tek tek seçilir)
    static let icons = ["link", "battery", "date", "steps", "heart", "wx", "wxshort", "missed", "tel"]
    /// Aynı bilgi kadranın kendi çiziminde var mı
    static func has(_ key: String, _ L: Renderer.Layout) -> Bool {
        func live(_ t: [Int]) -> Bool { L.items.contains { ($0.kind == 5 || $0.kind == 6) && t.contains($0.type) && !($0.tag ?? "").hasPrefix("ek") } }
        switch key {
        case "link": return live([Renderer.typeLink])
        case "battery": return live([DataType.battery])
        case "date": return live([DataType.day])
        case "steps": return live([DataType.steps])
        case "heart": return live([DataType.heart])
        case "wx": return live([Weather.typeTemp])
        case "wxtext": return L.items.contains { $0.type == Weather.typeIcon && $0.kind == 5 && !["havakisa", "havasaat"].contains($0.tag ?? "") && $0.imgs[0].w > $0.imgs[0].h * 2 }
        case "wxshort": return L.items.contains { $0.tag == "havakisa" }
        case "loc": return live([LiveText.typeCity])
        case "missed": return L.items.contains { $0.tag == "cevapsiz" }
        case "digi": return L.items.contains { $0.kind == 6 && $0.type == DataType.hour }   // "Tek rakam"daki gezen rakam sayılmaz
        default: return false
        }
    }
    /// Seçimsiz çizilen kadranda zaten bulunanlar
    static func present(_ s: Design, _ photo: UIImage?) -> [String] {
        var d = s; d.extras = nil
        return autoreleasepool { () -> [String] in let L = Renderer.layout(d, photo: photo); return kinds.map { $0.key }.filter { has($0, L) } }
    }

    /// Tarih, adım, nabız ve hava: simge + değer, boş yere
    static func add(_ L: inout Renderer.Layout, _ s: Design, _ dropped: inout [String]) {
        guard s.anyExtra else { return }
        let f = Renderer.font(2, 24), t = Templates.now()
        lazy var d = Renderer.digitSet(f, .white, .white)
        func put(_ key: String, _ name: String, near: CGPoint, _ make: () -> [Renderer.Item]) {
            guard s.extra(key), !has(key, L) else { return }
            let list = make(), tag = kinds.first { $0.key == key }?.group ?? key
            for it in list { it.tag = tag }
            var r = CGRect.null
            for it in list { r = r.union(Renderer.box(it)) }
            let w = Int(ceil(r.width)), h = Int(ceil(r.height)), map = SpotMap(L, s, reserve: false)
            var to = (x: Int(near.x) - w / 2, y: Int(near.y) - h / 2)
            if s.offset(tag) == (0, 0) {
                guard let p = map.find(w, h, near: near) else { dropped.append(name); return }
                to = p
            }
            for it in list { it.x += to.x - Int(r.minX); it.y += to.y - Int(r.minY) }
            L.items += list
        }
        func value(_ ic: Bitmap, _ type: Int, _ sample: Int) -> [Renderer.Item] {
            [Renderer.Item(4, [ic], 0, max(0, (d.h - ic.h) / 2)), Renderer.Item(6, d.imgs, ic.w + 5, max(0, (ic.h - d.h) / 2), type: type, align: Align.left, dw: d.w, dh: d.h, sample: sample)]
        }
        put("date", "Tarih", near: CGPoint(x: 205, y: 40)) {
            let ws = Renderer.wordSet(f, Renderer.days, .white)
            return [Renderer.Item(5, ws.imgs, 0, (d.h - ws.h) / 2, type: DataType.weekday, sample: t.dow), Renderer.Item(6, d.imgs, ws.w + 2, 0, type: DataType.day, align: Align.left, dw: d.w, dh: d.h, sample: t.day)]
        }
        put("steps", "Adım", near: CGPoint(x: 110, y: 455)) { value(Renderer.icon(0, 26, UIColor(red: 0.45, green: 0.9, blue: 0.5, alpha: 1)), DataType.steps, 6240) }
        put("heart", "Nabız", near: CGPoint(x: 300, y: 455)) { value(Renderer.icon(1, 26, UIColor(red: 1, green: 0.36, blue: 0.42, alpha: 1)), DataType.heart, 72) }
        put("wx", "Hava durumu", near: CGPoint(x: 330, y: 60)) {
            let now = UserDefaults.standard.object(forKey: "cTemp") as? Int ?? 21, z = 34, dg = Renderer.textImage(f, "°", .white), y = max(0, (z - d.h) / 2)
            let ic = Renderer.Item(5, (0..<24).map { Weather.liveIcon($0, z) }, 0, 0, type: Weather.typeIcon, sample: WxStamp.nowSlot)
            return [ic, Renderer.Item(6, d.imgs, z + 4 + 2 * d.w, y, type: Weather.typeTemp, align: Align.right, dw: d.w, dh: d.h, sample: now), Renderer.Item(4, [dg], z + 4 + 2 * d.w, y)]
        }
        // güncelleme saati de canlıysa ad çizili olur, hava değişince kadran kendiliğinden yenilenir (WxStamp.tick)
        put("wxtext", "Hava yazısı", near: CGPoint(x: 205, y: 420)) {
            let ws = Renderer.wordSet(Renderer.font(2, 21), Weather.liveNames, .white)
            return [Renderer.Item(5, ws.imgs, 0, 0, type: Weather.typeIcon, sample: WxStamp.nowSlot)]
        }
        guard Renderer.bare(s.template) else { return }
        put("digi", "Dijital saat", near: CGPoint(x: 205, y: 372)) {
            let c = s.digiColor.map { Renderer.pal($0) } ?? .white, ck = Gallery.clk(s.digiFont ?? 2, Int(44 * s.size("dijital")), Renderer.W - 40, c, c)
            var tmp = Renderer.Layout(bg: L.bg)
            Templates.hhmm(&tmp, ck, 0, 0)
            return tmp.items
        }
        // yeri sabit ekler bir şeyin üstüne geliyorsa en yakın boş yere
        for k in ["not", "doviz", "harcama", "telsimge"] where s.offset(k) == (0, 0) {
            let own = L.items.filter { $0.tag == k }
            guard !own.isEmpty else { continue }
            var r = CGRect.null
            for it in own { r = r.union(Renderer.box(it)) }
            let map = SpotMap(L, s, reserve: false, skip: Set(own.map { ObjectIdentifier($0) }))
            if map.free(r) { continue }
            if let p = map.find(Int(ceil(r.width)), Int(ceil(r.height)), near: CGPoint(x: r.midX, y: r.midY)) {
                for it in own { it.x += p.x - Int(r.minX); it.y += p.y - Int(r.minY) }
            } else {
                L.items.removeAll { $0.tag == k }
                dropped.append(kinds.first { $0.group == k }?.name ?? k)
            }
        }
        // açık zeminde beyaz yazı görünmez
        for k in ["pil", "ektarih", "ekadim", "eknabiz", "ekhava", "ekyazi", "dijital", "not"] {
            for it in L.items where it.tag == k && !(k == "ekhava" && it.kind == 5) {
                let r = Renderer.box(it), m = AppleMissed.bgColor(L.bg, r)
                if k == "dijital", s.digiColor != nil { continue }
                if k == "not", s.noteColor != nil { continue }   // rengini kendisi seçti
                guard 0.3 * m.0 + 0.59 * m.1 + 0.11 * m.2 > 0.62 else { continue }
                if it.kind == 4, let meta = Renderer.batteryIcons[ObjectIdentifier(it.imgs[0])] {
                    let b = it.imgs[0].tinted(UIColor(white: 0.1, alpha: 1))
                    Renderer.batteryIcons[ObjectIdentifier(b)] = (meta.0, UIColor(white: 0.1, alpha: 1)); it.imgs = [b]
                } else { it.imgs = it.imgs.map { $0.tinted(UIColor(white: 0.1, alpha: 1)) } }
            }
        }
    }
    /// 15 öğe sınırı aşılırsa sondan çıkarılacaklar
    static let removable = [("ekyazi", "Hava yazısı"), ("ekhava", "Hava durumu"), ("eknabiz", "Nabız"), ("ekadim", "Adım"), ("ektarih", "Tarih"), ("dijital", "Dijital saat")]
}

extension Design {
    func extra(_ k: String) -> Bool { extras?[String(template)]?.contains(k) ?? false }
    var anyExtra: Bool { !(extras?[String(template)] ?? []).isEmpty }
    mutating func setExtra(_ k: String, _ on: Bool) {
        var m = extras ?? [:], a = m[String(template)] ?? []
        a.removeAll { $0 == k }; if on { a.append(k) }
        m[String(template)] = a.isEmpty ? nil : a; extras = m.isEmpty ? nil : m
        // daha önce "Silinen" yapıldıysa geri gelsin
        if on, let g = FaceExtras.kinds.first(where: { $0.key == k })?.group { setHidden(g, false) }
    }
}
extension Renderer {
    /// Birebir kadranda yalnız o kadrana eklenen, öbürlerinde genel ayar geçerli
    static func open(_ s: Design, _ key: String, _ all: Bool) -> Bool { bare(s.template) ? s.extra(key) : all }
}

/// "Kadranda görünenler › Göster" sayfasındaki kart
struct ExtraCard: View {
    @ObservedObject var m: Model
    let row: (FaceExtras.Kind, Binding<Bool>) -> AnyView
    let line: AnyView
    let wrap: (AnyView) -> AnyView
    @State private var have: [String] = []
    private var bare: Bool { Renderer.bare(m.d.template) }
    private var list: [FaceExtras.Kind] { FaceExtras.kinds.filter { (bare || FaceExtras.always.contains($0.key)) && !have.contains($0.key) } }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if bare {
                HStack(spacing: 10) {
                    button("Simgelerin hepsini ekle") { for k in list where FaceExtras.icons.contains(k.key) { m.d.setExtra(k.key, true) } }
                    if m.d.anyExtra { button("Hepsini kaldır") { m.d.extras?[String(m.d.template)] = nil } }
                }
            }
            let shown = list   // sayfa açıkken kısalabilir: satırlar sırayla değil adla tutulur
            if !shown.isEmpty {
                wrap(AnyView(VStack(spacing: 0) {
                    ForEach(shown, id: \.key) { k in
                        if k.key != shown.first?.key { line }
                        row(k, Binding(get: { m.d.extra(k.key) }, set: { v in
                            m.d.setExtra(k.key, v)
                            if v, k.key == "fx" { FX.fetch { m.render() } }
                            if v, k.key == "telpil" { UIDevice.current.isBatteryMonitoringEnabled = true }
                            if k.key == "missed" { m.missedChanged() }
                        }))
                    }
                }))
            } else { Text("Tarih, adım, nabız ve hava yazısı bu kadranda zaten var.").font(.footnote).foregroundColor(.gray).padding(.horizontal, 6) }
            if !m.dropped.isEmpty { Text("Kadranda yer kalmadı: " + m.dropped.joined(separator: ", ") + ". Yer açmak için \"Silinen\" bölümünden bir şey kapat.").font(.caption).foregroundColor(.orange).padding(.horizontal, 6) }
            Text("Yalnız bu kadrana eklenir ve boş yere yerleşir. Ana ekrandaki önizlemede sürükleyebilirsin.").font(.caption).foregroundColor(.gray).padding(.horizontal, 6)
        }
        .onAppear { look() }
        .onChange(of: m.d.template) { _ in look() }
    }
    private func button(_ t: String, _ go: @escaping () -> Void) -> some View {
        Button(action: go) { Text(t).font(.system(size: 14.5, weight: .medium)).lineLimit(1).minimumScaleFactor(0.75).foregroundColor(.uiInk).frame(maxWidth: .infinity).frame(height: 40).background(Capsule().fill(Color.tone(0.2))) }.buttonStyle(.plain)
    }
    private func look() {
        let d = m.d, ph = m.photo
        DispatchQueue.global(qos: .userInitiated).async {
            let h = FaceExtras.present(d, ph)
            DispatchQueue.main.async { if m.d.template == d.template { have = h } }
        }
    }
}

extension FaceCheck {
    /// (-ekle): bütün kadranlarda simgelerin hepsi açık; öğe sınırı, yer kalmayanlar
    static func extras(_ lines: inout [String], _ dir: URL) {
        let ud = UserDefaults.standard
        ud.set(61, forKey: "cCode"); ud.set(4, forKey: "cTemp"); ud.set("Mamak", forKey: "xCity"); ud.set(Date(), forKey: "xAt")
        ud.set([61, 61, 3, 2, 0, 0, 0, 0, 0, 0, 0, 0], forKey: "hCodes"); ud.set([Int](repeating: 1, count: 12), forKey: "hDay"); ud.set([65, 60, 35, 20, 5, 0, 0, 0, 0, 0, 0, 0], forKey: "hPop")
        ud.set([4, 4, 5, 6, 6, 5, 4, 3, 2, 1, 0, -1], forKey: "hTemp"); ud.set(Calendar.current.component(.hour, from: Date()), forKey: "hStart"); ud.set(-1, forKey: "dLo"); ud.set(6, forKey: "dHi")
        ud.set(13, forKey: "xWind"); ud.set("KKD", forKey: "xWdir")
        LiveText.building = ["Mamak", "Çankaya", "Mamak, Misket"]
        var sheet = Bitmap(8 * 206, 5 * 252), at = 0, page = 0
        func flush() {
            if at == 0 { return }
            try? lines.joined(separator: "\n").write(to: dir.appendingPathComponent("rapor.txt"), atomically: true, encoding: .utf8)
            if let jpg = UIImage(cgImage: sheet.cgImage).jpegData(compressionQuality: 0.85) { try? jpg.write(to: dir.appendingPathComponent(String(format: "zz-ek-%02d.jpg", page))) }
            sheet = Bitmap(8 * 206, 5 * 252); at = 0; page += 1
        }
        // önce birebir kadranlar: asıl değişen onlar
        let all = Gallery.all.filter { $0.template >= 100 && FaceNumber.of($0.template) != nil }
        let quick = CommandLine.arguments.contains("-hizli")
        for t in quick ? all.filter({ (NumFace.list + [MarkFace.name]).contains($0.name) }) : all.filter({ Renderer.bare($0.template) }) + all.filter({ !Renderer.bare($0.template) }) {
            autoreleasepool {
                var d = Design(); d.template = t.template; d.showMissed = true
                let have = FaceExtras.present(d, nil)
                for k in FaceExtras.icons + (quick ? ["digi", "wxtext", "loc"] : ["digi"]) where !have.contains(k) { d.setExtra(k, true) }
                let L = Renderer.layout(d, photo: nil), drop = Renderer.lastDropped, b = Renderer.bakeSet(L)
                let n = L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count
                let out = L.items.contains { let r = Renderer.box($0); return $0.kind != 8 && (r.minX < 0 || r.minY < 0 || r.maxX > CGFloat(Renderer.W) || r.maxY > CGFloat(Renderer.H)) }
                let size = Renderer.bare(t.template) ? Renderer.buildFile(d, photo: nil).count : 0
                lines.append("EK|\(page)-\(at)|\(FaceNumber.of(t.template) ?? 0)|\(t.name)|birebir=\(Renderer.bare(t.template))|öğe=\(n)|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|vardı=\(have.joined(separator: ","))|düşen=\(drop.joined(separator: ","))|\(out ? "TAŞTI" : "")")
                sheet.draw(Renderer.compose(L).cgImage, CGRect(x: at % 8 * 206, y: at / 8 * 252, width: 203, height: 249)); at += 1
                if at == 40 { flush() }
            }
        }
        flush()
        // uzun ve renkli not
        for (n, name) in [RainModular.name, PeakFace.name, TrioFace.lion, "Kompakt modüler"].enumerated() {
            guard let t = Gallery.all.first(where: { $0.name == name })?.template else { continue }
            var d = Design(); d.template = t; d.showNote = true; d.setExtra("note", true); d.noteColor = [4, nil, 5, 3][n]; d.noteFont = [nil, 2, 9, 6][n]; d.noteSize = [1, 0.8, 1.3, 1.6][n]
            d.noteText = "Lastikler 28.12.2026 Saat 17'de, sonra marketten süt ve ekmek al, akşam 20:00 dişçi"
            let L = Renderer.layout(d, photo: nil)
            lines.append("NOT|\(name)|düşen=\(Renderer.lastDropped.joined(separator: ","))")
            if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-not-\(n).png")) }
        }
    }
}

/// Kendi notum: uzunsa iki üç satıra bölünür, sığacak boyda ve boş yerde
enum FaceNote {
    static let limit = 100
    /// Sözcüklerden satırlar; en çok maxW piksel
    static func lines(_ t: String, _ f: UIFont, _ maxW: CGFloat) -> [String] {
        var out: [String] = [], cur = ""
        for w in t.split(separator: " ").map(String.init) {
            let next = cur.isEmpty ? w : cur + " " + w
            if Renderer.advance(f, next) <= maxW || cur.isEmpty { cur = next } else { out.append(cur); cur = w }
        }
        if !cur.isEmpty { out.append(cur) }
        return out
    }
    private static func image(_ list: [String], _ f: UIFont, _ c: UIColor) -> Bitmap {
        let w = Int(ceil(list.map { Renderer.advance(f, $0) }.max() ?? 10)) + 4, step = Int(ceil(f.pointSize * 1.2)), b = Bitmap(min(Renderer.W - 8, w), step * list.count + 4)
        for (i, t) in list.enumerated() { Renderer.drawText(b, t, f, (CGFloat(b.w) - Renderer.advance(f, t)) / 2, CGFloat(step * i) + f.pointSize, c) }
        return b
    }
    /// Boyut: 0,6 … 1,8; 1 kendiliğinden seçilen boy
    static func item(_ L: Renderer.Layout, _ s: Design, _ t: String) -> Renderer.Item {
        let c: UIColor = s.noteColor.map { Renderer.pal($0) } ?? .white, k = CGFloat(min(1.8, max(0.6, s.noteSize ?? 1))), style = s.noteFont ?? 0
        let plain: (CGFloat) -> UIFont = { z in style == 0 ? Renderer.font(2, z) : FaceLook.fit(UIFont.systemFont(ofSize: z, weight: .semibold), style) }
        func make(_ size: CGFloat, _ maxW: CGFloat) -> Bitmap {
            var z = size
            // tek sözcük bile sığmıyorsa küçült
            while z > 11, (t.split(separator: " ").map { Renderer.advance(plain(z), String($0)) }.max() ?? 0) > maxW { z -= 1 }
            let f = plain(z)
            return image(lines(t, f, maxW), f, c)
        }
        func at(_ b: Bitmap, _ x: Int, _ y: Int) -> Renderer.Item { let it = Renderer.Item(4, [b], x, y); it.tag = "not"; return it }
        let big = (t.count <= 30 ? 22 : 20) * k, first = make(big, 360), one = first.h < Int(big * 1.9)
        if s.offset("not") != (0, 0) || (one && !Renderer.bare(s.template)) { return at(first, Renderer.W / 2 - first.w / 2, 46) }
        // boş yere: önce istenen boyda geniş ve dar halleri, sığmazsa adım adım küçük
        let map = SpotMap(L, s, reserve: false)
        for q in [1, 0.9, 0.8, 0.7, 0.6] as [CGFloat] where big * q >= 11 {
            for w in [360, 250, 180] as [CGFloat] {
                let b = make(big * q, w)
                if let p = map.find(b.w, b.h, near: CGPoint(x: 205, y: 60)) { return at(b, p.x, p.y) }
            }
        }
        let b = make(max(13, big * 0.7), 360)
        return at(b, Renderer.W / 2 - b.w / 2, 40)
    }
}
