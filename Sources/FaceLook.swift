import SwiftUI
import PhotosUI

/// Her kadranın kendi yazı stili ve arka planı. Kadranların kodu değişmez: yazı tipi istenirken seçilen stil verilir (eskisinin
/// yerine sığacak boyda), siyah zemin çizimden sonra seçilen renge ya da fotoğrafa döner. Yönetici: Ali Kıyak
struct Look1: Codable, Equatable {
    var font: Int? = nil, bg: Int? = nil, dim: Double? = nil, rev: Int? = nil
    /// Siyahta kendi resmim: büyüklük, yer, renkli mi, kelebek
    var zoom: Double? = nil, wide: Double? = nil, px: Double? = nil, py: Double? = nil, color: Bool? = nil, fly: Bool? = nil
    var empty: Bool { font == nil && bg == nil && zoom == nil && wide == nil && px == nil && py == nil && color == nil && fly == nil }
}

enum FaceLook {
    static let photo = 99
    static let styles = ["Kendi yazısı", "iPhone", "iPhone yuvarlak", "iPhone ince", "iPhone kalın", "iPhone dar", "Klasik", "Zarif", "Sade", "Dar kalın", "Dijital"]
    /// Beyaz zeminde beyaz yazı okunmaz, o yüzden listede yok
    static let pals: [TallFace.Pal] = TallFace.pals.filter { $0.name != "Beyaz" }
    private static let key = "kadran.look"
    /// Çizilmekte olan kadranın seçimi (yalnız o iş parçacığında; galerideki küçük resimler etkilenmez)
    private(set) static var now: (look: Look1, template: Int)? {
        get { Thread.current.threadDictionary[key] as? (look: Look1, template: Int) }
        set { if let v = newValue { Thread.current.threadDictionary[key] = v } else { Thread.current.threadDictionary.removeObject(forKey: key) } }
    }
    static func with<T>(_ s: Design, _ f: () -> T) -> T {
        let old = now
        now = s.look.empty ? nil : (s.look, s.template)
        defer { now = old }
        return f()
    }

    // MARK: yazı
    private static func weight(_ f: UIFont) -> UIFont.Weight {
        let n = f.fontName
        for (k, w) in [("ExtraLight", UIFont.Weight.light), ("Light", .light), ("SemiBold", .semibold), ("Anton", .bold), ("Archivo", .bold), ("Bold", .bold)] where n.contains(k) && !n.hasPrefix(".") { return w }
        let t = f.fontDescriptor.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any]
        return (t?[.weight] as? CGFloat).map { UIFont.Weight($0) } ?? .regular
    }
    private static func make(_ i: Int, _ z: CGFloat, _ w: UIFont.Weight) -> UIFont? {
        func design(_ d: UIFontDescriptor.SystemDesign) -> UIFont? { UIFont.systemFont(ofSize: z, weight: w).fontDescriptor.withDesign(d).map { UIFont(descriptor: $0, size: z) } }
        switch i {
        case 1: return UIFont.systemFont(ofSize: z, weight: w)
        case 2: return design(.rounded)
        case 3: return UIFont.systemFont(ofSize: z, weight: z < 40 ? .regular : .light)
        case 4: return UIFont.systemFont(ofSize: z, weight: .heavy)
        case 5: return UIFont.systemFont(ofSize: z, weight: w, width: .condensed)
        case 6: return design(.serif)
        case 7: return UIFont(name: "CrimsonText-Bold", size: z)
        case 8: return UIFont(name: "Barlow-Bold", size: z)
        case 9: return UIFont(name: "Anton-Regular", size: z)
        case 10: return UIFont(name: "AnonymousPro-Bold", size: z)
        default: return nil
        }
    }
    /// İstenen yazının yerine seçilen stil: aynı büyük harf boyu, rakam ve harfler eskisinden geniş olmaz
    static func fit(_ f: UIFont) -> UIFont { fit(f, now?.look.font ?? 0) }
    static func fit(_ f: UIFont, _ i: Int) -> UIFont {
        guard i > 0, let g = make(i, f.pointSize, weight(f)), g.capHeight > 0 else { return f }
        var k = f.capHeight / g.capHeight
        for t in ["0", "MAKNE", "ankesr"] {   // iki nokta sayılmaz: "Dijital" yazıda her harf eşit genişlikte
            let a = Renderer.advance(f, t), b = Renderer.advance(g, t) * k
            if b > a, b > 0 { k *= a / b }
        }
        return g.withSize(f.pointSize * max(0.5, k))
    }
    static func sys(ofSize z: CGFloat, weight w: UIFont.Weight = .regular) -> UIFont { fit(UIFont.systemFont(ofSize: z, weight: w)) }

    // MARK: arka plan
    static func url(_ t: Int) -> URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("zemin-\(t).jpg") }
    static func picture(_ t: Int) -> UIImage? { test ?? UIImage(contentsOfFile: url(t).path) }
    static var test: UIImage? = nil   // denetim için
    /// Seçilen zemin; seçilmediyse nil
    static func ground() -> Bitmap? {
        guard let n = now, let pick = n.look.bg else { return nil }
        let W = Renderer.W, H = Renderer.H, b = Bitmap(W, H), c = b.ctx
        if pick == photo {
            guard let im = picture(n.template)?.cgImage, im.width > 0, im.height > 0 else { return nil }
            let k = max(CGFloat(W) / CGFloat(im.width), CGFloat(H) / CGFloat(im.height)), w = CGFloat(im.width) * k, h = CGFloat(im.height) * k
            b.draw(im, CGRect(x: (CGFloat(W) - w) / 2, y: (CGFloat(H) - h) / 2, width: w, height: h))
            c.setFillColor(UIColor(white: 0, alpha: CGFloat(min(0.8, max(0, n.look.dim ?? 0.35)))).cgColor)
            c.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        } else {
            let p = pals[pals.indices.contains(pick) ? pick : 0]
            c.setFillColor(TallFace.color(p.low).cgColor); c.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
            if p.top != p.low { Renderer.linear(c, [TallFace.color(p.top), TallFace.color(p.low)], [0, 1], .zero, CGPoint(x: 0, y: H)) }
        }
        return b
    }
    /// Zeminin ne kadarı siyah (0…1)
    static func dark(_ b: Bitmap) -> Double {
        let px = b.pixels()
        var n = 0, all = 0
        for i in stride(from: 0, to: px.count, by: 7) {
            let v = px[i]
            all += 1
            if max((v >> 16) & 0xff, max((v >> 8) & 0xff, v & 0xff)) < 14 { n += 1 }
        }
        return Double(n) / Double(max(1, all))
    }
    static let enough = 0.4
    /// Zeminini kendi çizenler (siyahı boyamaya gerek yok)
    static func own(_ name: String) -> Bool { [RainModular.name, TrioFace.ring, TrioFace.plain, MarkFace.name, BadgeFace.badge, BadgeFace.photo, DiceFace.name, DrawFace.name, DepthFace.name, MoonFace.name, ReadyFace.name, OwnPicFace.name].contains(name) || CityFace.list.contains(name) || GlassWx.list.contains(name) || PackFace.list.contains(name) }
    /// Kendi arka plan ayarı olanlar ya da zemini saatte kendiliğinden değişenler
    static func apart(_ t: Int) -> Bool {
        let n = Gallery.name(t) ?? ""
        return t < 100 || n == "Boş tuval" || n == WayFace.name || n == DiceFace.name || n == DrawFace.name || n == PackFace.album || n == PackFace.memory || n == PackFace.card || n == PackFace.social || n == PackFace.blue || n == PackFace.panel || PackFace.twelve.contains(n) || PackFace.cars.contains(n) || PackFace.arcs.contains(n) || n == TallFace.tall || n == AIFace.name || n == AIFace.dual || Glass.isGlass(t)
    }
    /// Siyah yerler seçilen zemine döner; yazı, simge ve resimler üstünde kalır, koyu kutular yarı saydam olur
    static func paint(_ L: inout Renderer.Layout) {
        guard let n = now, n.look.bg != nil, !own(Gallery.name(n.template) ?? ""), !apart(n.template), !LiveSky.has(L), dark(L.bg) >= enough,
              let g = ground() else { return }
        L.bg = L.bg.copy()   // zemin kadranlar arasında paylaşılıyor olabilir
        guard let pd = L.bg.ctx.data, let gd = g.ctx.data else { return }
        // zemini koyulaştır: gri ve renkli yazılar okunur kalsın (fotoğrafın koyuluğunu kendisi seçer)
        if n.look.bg != photo { g.ctx.setFillColor(UIColor(white: 0, alpha: 0.28).cgColor); g.ctx.fillBox(CGRect(x: 0, y: 0, width: g.w, height: g.h)) }
        let c = L.bg.w * L.bg.h
        guard c == g.w * g.h else { return }
        let p = pd.bindMemory(to: UInt32.self, capacity: c), q = gd.bindMemory(to: UInt32.self, capacity: c)
        for i in 0..<c {
            let v = p[i], u = q[i]
            let r = (v >> 16) & 0xff, gr = (v >> 8) & 0xff, b = v & 0xff, m = max(r, max(gr, b))
            if m >= 150 { continue }
            let a = m < 8 ? 255 : 255 - m * 255 / 150   // zeminin payı
            func one(_ x: UInt32, _ y: UInt32) -> UInt32 { min(255, (m < 8 ? 0 : x) + y * a / 255) }
            p[i] = 0xFF000000 | one(r, (u >> 16) & 0xff) << 16 | one(gr, (u >> 8) & 0xff) << 8 | one(b, u & 0xff)
        }
        // siyah zeminli büyük canlı resimler (Pamuk, çay bardağı) kutu gibi durmasın
        var made: [ObjectIdentifier: Bitmap] = [:]
        for it in L.items where (it.kind == 4 || it.kind == 5 || it.kind == 6) && it.imgs[0].w * it.imgs[0].h >= 3000 {
            it.imgs = it.imgs.map { (b: Bitmap) -> Bitmap in
                if let m = made[ObjectIdentifier(b)] { return m }
                let m = cut(b); made[ObjectIdentifier(b)] = m; return m
            }
        }
        AgendaFace.cover(L)
    }
    /// Resmin kenarlarından başlayan siyah alan saydam olur; içindeki siyah çizgiler kalır
    private static func cut(_ src: Bitmap) -> Bitmap {
        let w = src.w, h = src.h
        func black(_ v: UInt32) -> Bool { (v >> 24) & 0xff > 250 && max((v >> 16) & 0xff, max((v >> 8) & 0xff, v & 0xff)) < 10 }
        guard let sd = src.ctx.data else { return src }
        let s = sd.bindMemory(to: UInt32.self, capacity: w * h)
        var edge: [Int] = []
        for x in 0..<w { edge.append(x); edge.append((h - 1) * w + x) }
        for y in 0..<h { edge.append(y * w); edge.append(y * w + w - 1) }
        var todo = edge.filter { black(s[$0]) }
        guard todo.count * 4 > edge.count else { return src }
        let out = src.copy()
        guard let od = out.ctx.data else { return src }
        let p = od.bindMemory(to: UInt32.self, capacity: w * h)
        for i in todo { p[i] = 0 }
        while let i = todo.popLast() {
            let x = i % w, y = i / w
            for (nx, ny) in [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)] where nx >= 0 && nx < w && ny >= 0 && ny < h {
                let k = ny * w + nx
                if black(p[k]) { p[k] = 0; todo.append(k) }
            }
        }
        return out
    }
}

extension Design {
    /// Seçili kadranın yazı ve arka plan seçimi
    var look: Look1 {
        get { looks?[String(template)] ?? Look1() }
        set { var m = looks ?? [:]; m[String(template)] = newValue.empty ? nil : newValue; looks = m.isEmpty ? nil : m }
    }
}

/// "Yazı tipi ve renk" sayfasının başı: her kadranda yazı stili ve arka plan
struct LookRows: View {
    @ObservedObject var m: Model
    let acc: Color
    @State private var pick: PhotosPickerItem? = nil
    @State private var paintable = true
    /// Üstünde yazı olmayan kadranlar
    private var wordless: Bool { NumFace.list.contains(Gallery.name(m.d.template) ?? "") }
    private var styleGrid: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Yazı stili").font(.system(size: 15, weight: .semibold))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(FaceLook.styles.indices, id: \.self) { i in styleButton(i) }
            }
        }
    }
    private var own: Bool { FaceLook.own(Gallery.name(m.d.template) ?? "") }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if Gallery.name(m.d.template) == StepFace.name { AnyView(StepField(m: m)) }
            if Gallery.name(m.d.template) == MarkFace.name { MarkField(text: Binding(get: { m.d.markText ?? MarkFace.first }, set: { m.d.markText = $0 })) }
            if [BadgeFace.badge, BadgeFace.photo, DiceFace.name, DrawFace.name].contains(Gallery.name(m.d.template) ?? "") { NewFaceFields(m: m, accent: acc) }
            if Gallery.name(m.d.template) == NumFace.one { NumField(style: Binding(get: { NumFace.style(m.d.numStyle) }, set: { m.d.numStyle = $0 }), color: Binding(get: { m.d.numColor }, set: { m.d.numColor = $0 }), accent: acc) }
            if !wordless { AnyView(styleGrid) }
            if PackFace.list.contains(Gallery.name(m.d.template) ?? ""), !(PackFace.space + PackFace.whirl + [PackFace.sheet, PackFace.arc, PackFace.arcPhoto]).contains(Gallery.name(m.d.template) ?? "") { PackFields(m: m, accent: acc) }
            if CityFace.scenes.contains(Gallery.name(m.d.template) ?? "") { CityRows(m: m, acc: acc) }
            if Gallery.name(m.d.template) == OwnPicFace.name { AnyView(ownPic) }
            else if !FaceLook.apart(m.d.template) { AnyView(grounds) }
            if !m.d.look.empty {
                Button { m.d.look = Look1() } label: { Label("Kadranı kendi haline döndür", systemImage: "arrow.uturn.backward").font(.system(size: 15, weight: .medium)) }.tint(acc).padding(.top, 2)
            }
            Text("Seçim yalnız bu kadran içindir. Sonra \"Saate gönder\"e bas.").font(.footnote).foregroundColor(.gray)
        }
        .onAppear { look() }
        .onChange(of: m.d.template) { _ in look() }
    }
    /// Zemini siyah mı: seçimsiz çizilip bakılır
    private func look() {
        var d = m.d; d.looks = nil
        let ph = m.photo, t = d.template
        DispatchQueue.global(qos: .userInitiated).async {
            let ok = FaceLook.own(Gallery.name(t) ?? "") || autoreleasepool { () -> Bool in let L = Renderer.layout(d, photo: ph); return !LiveSky.has(L) && FaceLook.dark(L.bg) >= FaceLook.enough }
            DispatchQueue.main.async { if m.d.template == t { paintable = ok } }
        }
    }
    private func styleButton(_ i: Int) -> some View {
        let on = (m.d.look.font ?? 0) == i
        return Button { m.d.look.font = i == 0 ? nil : i } label: {
            Text(FaceLook.styles[i]).font(.system(size: 14.5, weight: .medium)).lineLimit(1).minimumScaleFactor(0.65).padding(.horizontal, 4).frame(maxWidth: .infinity).frame(height: 42)
                .background(RoundedRectangle(cornerRadius: 13).fill(on ? acc : Color.tone(0.16))).foregroundColor(on ? .white : .uiInk)
        }.buttonStyle(.plain)
    }
    private var ownPic: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Resim").font(.system(size: 15, weight: .semibold)).padding(.top, 6)
            PhotosPicker(selection: Binding(get: { pick }, set: { v in pick = v; load(v) }), matching: .images) {
                Label("Resmini seç", systemImage: "photo").font(.system(size: 15, weight: .medium))
            }.tint(acc)
            OwnPicRows(m: m, acc: acc)
        }
    }
    @ViewBuilder private var grounds: some View {
        Text("Arka plan").font(.system(size: 15, weight: .semibold)).padding(.top, 6)
        if paintable {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 12) {
                circle("Kendi hali", m.d.look.bg == nil) { AnyView(Image(systemName: "arrow.uturn.backward").frame(width: 42, height: 42).background(Color.tone(0.2))) } tap: { m.d.look.bg = nil }
                ForEach(FaceLook.pals.indices, id: \.self) { i in
                    let p = FaceLook.pals[i]
                    if i > 0 || own { circle(p.name, m.d.look.bg == i) { AnyView(LinearGradient(colors: [Color(uiColor: TallFace.color(p.top)), Color(uiColor: TallFace.color(p.low))], startPoint: .top, endPoint: .bottom)) } tap: { m.d.look.bg = i } }
                }
                if let im = FaceLook.picture(m.d.template) {
                    circle("Fotoğrafım", m.d.look.bg == FaceLook.photo) { AnyView(Image(uiImage: im).resizable().scaledToFill()) } tap: { m.d.look.bg = FaceLook.photo }
                }
            }
            PhotosPicker(selection: Binding(get: { pick }, set: { v in pick = v; load(v) }), matching: .images) {
                Label("Arka plana kendi fotoğrafını koy", systemImage: "photo").font(.system(size: 15, weight: .medium))
            }.tint(acc)
            if m.d.look.bg == FaceLook.photo {
                HStack(spacing: 12) {
                    Text("Açık").font(.footnote).foregroundColor(.gray)
                    Slider(value: Binding(get: { m.d.look.dim ?? 0.35 }, set: { m.d.look.dim = $0 }), in: 0...0.8, step: 0.05).tint(acc)
                    Text("Koyu").font(.footnote).foregroundColor(.gray)
                }
            }
        } else {
            Text("Bu kadranın zemini resmin kendisi, o yüzden değiştirilemiyor.").font(.footnote).foregroundColor(.gray)
        }
    }
    private func circle(_ name: String, _ on: Bool, _ v: () -> AnyView, tap: @escaping () -> Void) -> some View {
        let pic = v()
        return Button(action: tap) {
            VStack(spacing: 4) {
                pic.frame(width: 42, height: 42).clipShape(Circle()).overlay(Circle().stroke(Color.gray.opacity(0.4), lineWidth: 1)).padding(3).overlay(Circle().stroke(on ? acc : Color.clear, lineWidth: 3))
                Text(name).font(.system(size: 11, weight: on ? .semibold : .regular)).lineLimit(1).minimumScaleFactor(0.7).foregroundColor(on ? acc : .uiInk)
            }.frame(maxWidth: .infinity).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    private func load(_ item: PhotosPickerItem?) {
        guard let item = item else { return }
        let t = m.d.template
        Task {
            if let data = try? await item.loadTransferable(type: Data.self), let im = UIImage(data: data), let jpg = im.downsized(maxSide: 1200).jpegData(compressionQuality: 0.9) {
                try? jpg.write(to: FaceLook.url(t))
                await MainActor.run { if m.d.template == t { var l = m.d.look; l.bg = FaceLook.photo; l.rev = (l.rev ?? 0) + 1; l.zoom = nil; l.wide = nil; l.px = nil; l.py = nil; m.d.look = l } }
            }
        }
    }
}

extension FaceCheck {
    /// (-gorunus): bütün kadranlar kendi haliyle ve değişen yazı, arka planla yan yana; boyut ve öğe sınırları
    static func looks(_ lines: inout [String], _ dir: URL) {
        let ud = UserDefaults.standard
        ud.set(61, forKey: "cCode"); ud.set(4, forKey: "cTemp"); ud.set(-1, forKey: "dLo"); ud.set(6, forKey: "dHi"); ud.set(true, forKey: "cDay")
        ud.set([61, 61, 3, 2, 0, 0, 0, 0, 0, 0, 0, 0], forKey: "hCodes"); ud.set([Int](repeating: 1, count: 12), forKey: "hDay"); ud.set([65, 60, 35, 20, 5, 0, 0, 0, 0, 0, 0, 0], forKey: "hPop")
        ud.set([4, 4, 5, 6, 6, 5, 4, 3, 2, 1, 0, -1], forKey: "hTemp"); ud.set(Calendar.current.component(.hour, from: Date()), forKey: "hStart")
        ud.set(["08:04", "08:04"], forKey: "xRise"); ud.set(["17:26", "17:27"], forKey: "xSet"); ud.set(13, forKey: "xWind"); ud.set("KKD", forKey: "xWdir"); ud.set(65, forKey: "xPop")
        ud.set("Mamak", forKey: "xCity"); ud.set(Date(), forKey: "xAt")
        LiveText.building = ["Mamak", "Çankaya", "Mamak, Misket"]
        if let u = Bundle.main.url(forResource: "hw_gunduz_parcali", withExtension: "jpg") { FaceLook.test = UIImage(contentsOfFile: u.path) }
        // iki yeni kadran büyük resimle: kendi hali, yazılar, renkler, fotoğraf, uç değerler
        for name in [PeakFace.name, RainModular.name] + TrioFace.list {
            guard let t = Gallery.all.first(where: { $0.name == name })?.template else { lines.append("GOR|\(name)|YOK"); continue }
            let list: [(Look1, Int, String)] = [(Look1(), 4, "Mamak"), (Look1(font: 2, bg: 1), 4, "Mamak"), (Look1(font: 6, bg: FaceLook.photo), -12, "Mamak, Misket"), (Look1(font: 9, bg: 5), 24, "Çankaya"), (Look1(font: 5, bg: 0), 0, "Mamak"), (Look1(font: 10, bg: 6), 11, "Mamak")]
            for (i, v) in list.enumerated() {
                ud.set(v.1, forKey: "cTemp"); ud.set(v.2, forKey: "xCity")
                var d = Design(); d.template = t; d.look = v.0; d.showLoc = true; d.showMissed = true
                let L = Renderer.layout(d, photo: nil), size = Renderer.buildFile(d, photo: nil).count, b = Renderer.bakeSet(L)
                lines.append("GOR|yeni|\(name)|\(i)|no=\(FaceNumber.of(t) ?? 0)|öğe=\(L.items.filter { $0.kind != 8 && !b.contains(ObjectIdentifier($0)) }.count)|resim=\(FaceBuilder.lastImageCount)|bayt=\(size)|küçültme=\(Renderer.lastSqueeze)|düşen=\(Renderer.lastDropped.joined(separator: ","))|damga=\(WxStamp.isStamped(L))")
                if let png = UIImage(cgImage: Renderer.compose(L).cgImage).pngData() { try? png.write(to: dir.appendingPathComponent("zz-gor-\(["dag", "yagmur", "cember", "aslan", "sade"][([PeakFace.name, RainModular.name] + TrioFace.list).firstIndex(of: name) ?? 0])-\(i).png")) }
            }
        }
        ud.set(4, forKey: "cTemp"); ud.set("Mamak", forKey: "xCity")
        var sheet = Bitmap(8 * 206, 5 * 252), at = 0, page = 0
        func flush() {
            if at == 0 { return }
            try? lines.joined(separator: "\n").write(to: dir.appendingPathComponent("rapor.txt"), atomically: true, encoding: .utf8)
            if let jpg = UIImage(cgImage: sheet.cgImage).jpegData(compressionQuality: 0.85) { try? jpg.write(to: dir.appendingPathComponent(String(format: "zz-hepsi-%02d.jpg", page))) }
            sheet = Bitmap(8 * 206, 5 * 252); at = 0; page += 1
        }
        func put(_ L: Renderer.Layout) {
            sheet.draw(Renderer.compose(L).cgImage, CGRect(x: at % 8 * 206, y: at / 8 * 252, width: 203, height: 249)); at += 1
        }
        let quick = CommandLine.arguments.contains("-hizli")   // yalnız yeniler ve Pamuk
        let some = Gallery.all.filter { $0.template >= 100 && FaceNumber.of($0.template) != nil && (!quick || (NumFace.list + [MarkFace.name]).contains($0.name) || PicFace.list.contains($0.name)) }
        for (k, t) in some.enumerated() {
            autoreleasepool {
                var d = Design(); d.template = t.template; d.wxShort = true
                let a = Renderer.layout(d, photo: nil), dk = FaceLook.dark(a.bg), pick = k % 5 == 4 ? FaceLook.photo : 1 + k % 8
                let size0 = Renderer.buildFile(d, photo: nil).count, drop0 = Renderer.lastDropped
                d.look = Look1(font: 1 + k % 10, bg: pick)
                let b = Renderer.layout(d, photo: nil), size = Renderer.buildFile(d, photo: nil).count
                let same = FaceSame.mark(a).look == FaceSame.mark(b).look
                var f = d; f.look = Look1(font: 1 + k % 10)
                let onlyFont = FaceSame.mark(a).look == FaceSame.mark(Renderer.layout(f, photo: nil)).look
                lines.append("GOR|\(page)-\(at / 2)|\(FaceNumber.of(t.template) ?? 0)|\(t.name)|siyah=\(Int(dk * 100))|zemin=\(FaceLook.apart(t.template) ? "ayrı" : dk >= FaceLook.enough && !LiveSky.has(a) ? "var" : "yok")|yazı=\(onlyFont ? "aynı?" : "değişti")|\(same ? "HİÇ" : "")|resim=\(FaceBuilder.lastImageCount)|bayt=\(size0)>\(size)|düşen=\(drop0.count)>\(Renderer.lastDropped.joined(separator: ","))")
                put(a); put(b)
                if at == 40 { flush() }
            }
        }
        flush()
        FaceLook.test = nil
        reloads(&lines, only: Set([PeakFace.name, RainModular.name] + TrioFace.list))
    }
}
