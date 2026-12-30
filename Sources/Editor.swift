import SwiftUI

/// Kendi kadranın: zemin, ibreli/dijital saat, yazı ve şekil katmanları, öğe renkleri, kayıtlı kadranlar. Yönetici: Ali Kıyak

struct Layer: Codable, Identifiable, Equatable {
    var id: Int
    var kind: Int          // 0 yazı, 1 daire, 2 halka, 3 kutu, 4 çizgi
    var text: String = ""
    var color: [Int] = [255, 255, 255]
    var w: Int = 80        // yazı için punto, şekiller için genişlik
    var h: Int = 80
    var owner: Int? = nil  // eklendiği kadran: şekil yalnız onda görünür
    static let kinds = ["Yazı", "Daire", "Halka", "Kutu", "Çizgi"]
}

struct CanvasSpec: Codable, Equatable {
    var bgMode = 1                     // 0 düz, 1 degrade, 2 fotoğraf
    var c1: [Int] = [40, 30, 90]
    var c2: [Int] = [6, 6, 10]
    var analog = false
    var layers: [Layer] = []           // eklendiği kadran belli olmayan eski katmanlar (owner == nil) yalnız Boş tuvalde kalır
    var tints: [String: [Int]] = [:]   // öğe anahtarı → renk
    /// Bu kadranda görünen katmanlar
    func layers(on t: Int) -> [Layer] {
        let canvas = Gallery.name(t) == "Boş tuval"
        return layers.filter { $0.owner == t || ($0.owner == nil && canvas) }
    }
}

extension UIColor {
    convenience init(rgb: [Int]) { self.init(red: CGFloat(rgb[0]) / 255, green: CGFloat(rgb[1]) / 255, blue: CGFloat(rgb[2]) / 255, alpha: 1) }
    var rgb: [Int] { var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0; getRed(&r, green: &g, blue: &b, alpha: &a); return [Int(r * 255), Int(g * 255), Int(b * 255)] }
}

extension Bitmap {
    /// Resmi tek renge boya (şeffaflık korunur)
    func tinted(_ c: UIColor) -> Bitmap {
        let b = Bitmap(w, h)
        // önce resmi aynı yönde çiz, sonra sadece dolu piksellerini boya (maske ile kırpma resmi ters çeviriyordu)
        b.draw(self, 0, 0)
        b.ctx.saveGState()
        b.ctx.setBlendMode(.sourceIn)
        b.ctx.setFillColor(c.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        b.ctx.restoreGState()
        return b
    }
}

extension Gallery {
    /// Katman resmi
    static func layerImage(_ l: Layer) -> Bitmap {
        let c = UIColor(rgb: l.color)
        switch l.kind {
        case 0:
            return Renderer.textImage(Renderer.font(2, CGFloat(max(10, l.w / 3))), l.text.isEmpty ? "Yazı" : l.text, c)
        case 4:
            let b = Bitmap(max(4, l.w), max(4, l.h / 10 + 2))
            b.ctx.setFillColor(c.cgColor); b.ctx.fill(CGRect(x: 0, y: 0, width: b.w, height: b.h)); return b
        default:
            let b = Bitmap(max(8, l.w), max(8, l.h)), x = b.ctx
            let r = CGRect(x: 2, y: 2, width: CGFloat(b.w) - 4, height: CGFloat(b.h) - 4)
            x.setFillColor(c.cgColor); x.setStrokeColor(c.cgColor); x.setLineWidth(5)
            if l.kind == 1 { x.fillEllipse(in: r) }
            else if l.kind == 2 { x.strokeEllipse(in: r.insetBy(dx: 2, dy: 2)) }
            else { x.addPath(UIBezierPath(roundedRect: r, cornerRadius: 14).cgPath); x.fillPath() }
            return b
        }
    }

    /// Boş tuval: kullanıcının zemini, dijital ya da ibreli saat
    static func canvasFace(_ s: Design) -> Renderer.Layout {
        let cv = s.cv ?? CanvasSpec()
        if Renderer.isPhone(s.font) { Renderer.appleFonts = true }   // Gallery.layout sonunda geri kapatır
        let bg: Bitmap
        switch cv.bgMode {
        case 0: bg = Bitmap(W, H); bg.ctx.setFillColor(UIColor(rgb: cv.c1).cgColor); bg.ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
        case 2: bg = photoBg()
        default: bg = rows(cv.c1.map { Double($0) }, cv.c2.map { Double($0) })
        }
        var L = Renderer.Layout(bg: bg)
        if cv.analog {
            ticks(bg.ctx, 190, 16, 7, .white, UIColor(white: 1, alpha: 0.45), 5, 2)
            if s.date { Templates.date(&L, s, 2, CX, CY + 70, 20, center: true, dayColor: Renderer.ui(s)) }
            hands(&L, hour: baton(14, 104, 16, .white), hourLen: 104, minute: baton(10, 168, 20, .white), minuteLen: 168,
                  second: needle(184, 30, Renderer.ui(s), 2), secondLen: 184, cap: Renderer.ui(s))
        } else {
            // saat: yazı tipi, renk, boyut ve konum "Yazı tipi ve renk" sayfasından
            // boyut genişliği belirler: 90 → ekranın yarısı, 190 → tamamı. Böylece kaydırıcının her yeri etki eder
            let share = 0.5 + 0.5 * Double(max(90, min(190, s.size)) - 90) / 100
            let ck = Templates.clock(s, s.font, 170, Int(Double(W - 36) * share), 4, true)
            let row = H - 50, wxH = s.showWeather ? 74 : 0, dateH = s.date ? 40 : 0   // hava satırı: altında güncelleme saatine yer kalır
            func weather(_ y: Int) {   // y: satırın üstü
                guard s.showWeather else { return }
                let z: CGFloat = 30, nd = Renderer.digitSet(Renderer.font(Templates.smallFont(s), z), .white, .white), iz = Int(z * 1.35)
                let w = iz + 4 + 2 * nd.w + Int(z * 0.9)
                _ = weatherChip(&L, right: (W - w) / 2 + iz + 4 + 2 * nd.w, y: y, size: z, color: .white)
            }
            switch s.position {
            case 0:    // üstte: saat, tarih, hava
                putClock(&L, ck, 112)
                if s.date { date(&L, s, 112 + ck.dh + 14, Renderer.ui(s), size: 24) }
                weather(112 + ck.dh + 14 + dateH + 14)
            case 1:    // ortada: tarih, saat, hava
                let y = (H - ck.dh) / 2 - 12
                putClock(&L, ck, y)
                if s.date { date(&L, s, y - 46, Renderer.ui(s), size: 24) }
                weather(y + ck.dh + 18)
            default:   // altta: hava, tarih, saat
                let y = row - 36 - ck.dh
                putClock(&L, ck, y)
                if s.date { date(&L, s, y - 46, Renderer.ui(s), size: 24) }
                weather(y - 46 - wxH - 8)
            }
        }
        let first = L.items.count
        battery(&L, s, CX - 46, H - 50)
        // bağlantı simgesi alt satırda yuvarlak köşeye giriyordu: üst ortaya alınır, satır yeniden ortalanır
        let line = Array(L.items[first...]), rest = line.filter { !($0.kind == 5 && $0.type == Renderer.typeLink) }
        if !rest.isEmpty {
            for k in line where k.kind == 5 && k.type == Renderer.typeLink { k.x = CX - k.imgs[0].w / 2; k.y = 42 }
            var r = CGRect.null
            for it in rest { r = r.union(Renderer.box(it)) }
            let dx = CX - Int(r.midX)
            for it in rest { it.x += dx }
        }
        // duran resimler önce gelsin: zemine gömülür, saatin 15 canlı öğe sınırından yer yemez
        L.items = L.items.filter { $0.kind == 4 } + L.items.filter { $0.kind != 4 && $0.type == Weather.typeIcon } + L.items.filter { $0.kind != 4 && $0.type != Weather.typeIcon }
        return L
    }
}

// MARK: - Kayıtlı kadranlar

struct SavedFace: Codable, Identifiable { var id = UUID(); var name: String; var design: Design }

enum MyFaces {
    static var all: [SavedFace] {
        get { UserDefaults.standard.data(forKey: "myFaces").flatMap { try? JSONDecoder().decode([SavedFace].self, from: $0) } ?? [] }
        set { if let d = try? JSONEncoder().encode(newValue) { UserDefaults.standard.set(d, forKey: "myFaces") } }
    }
}

// MARK: - Düzenleyici sayfası

struct EditorView: View {
    @ObservedObject var m: Model
    @State var saveName = ""
    @State var saved = MyFaces.all
    let acc = Color(red: 0.49, green: 0.4, blue: 1)

    var cv: CanvasSpec { m.d.cv ?? CanvasSpec() }
    func setCv(_ f: (inout CanvasSpec) -> Void) { var c = cv; f(&c); m.d.cv = c }
    func colorBinding(_ get: @escaping () -> [Int], _ set: @escaping ([Int]) -> Void) -> Binding<Color> {
        Binding(get: { Color(UIColor(rgb: get())) }, set: { set(UIColor($0).rgb) })
    }
    func head(_ t: String) -> some View { Text(t).font(.system(size: 15, weight: .semibold)).padding(.top, 12) }
    func note(_ t: String) -> some View { Text(t).font(.footnote).foregroundColor(.gray) }
    var isCanvas: Bool { Gallery.name(m.d.template) == "Boş tuval" }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if let img = m.preview {
                        Image(uiImage: img).resizable().aspectRatio(410.0 / 502.0, contentMode: .fit)
                            .frame(height: 230).clipShape(RoundedRectangle(cornerRadius: 28)).frame(maxWidth: .infinity)
                    }
                    HStack {
                        Text("Parça sayısı: \(m.itemCount)").font(.footnote).foregroundColor(m.itemCount > 16 ? .red : .gray)
                        Spacer()
                        if m.itemCount > 16 { Text("Fazla: saat siyah kalabilir").font(.footnote).foregroundColor(.red) }
                    }
                    if !isCanvas {
                        Button("Boş tuvalle başla") {
                            if let t = Gallery.all.first(where: { $0.name == "Boş tuval" })?.template { m.d.template = t; if !Renderer.isPhone(m.d.font) { m.d.font = 6 } }
                        }.buttonStyle(Pill(fill: acc))
                        note("Eklediğin yazı ve şekil yalnız bu kadranda görünür, öbürlerine geçmez; zemin ve ibreli saat seçeneği yalnız Boş tuvalde.")
                    }

                    if isCanvas {
                        head("Zemin")
                        Picker("", selection: Binding(get: { cv.bgMode }, set: { v in setCv { $0.bgMode = v } })) {
                            Text("Düz").tag(0); Text("Degrade").tag(1); Text("Fotoğraf").tag(2)
                        }.pickerStyle(.segmented)
                        if cv.bgMode != 2 {
                            ColorPicker(cv.bgMode == 0 ? "Renk" : "Üst renk", selection: colorBinding({ cv.c1 }, { c in setCv { $0.c1 = c } }), supportsOpacity: false)
                        }
                        if cv.bgMode == 1 {
                            ColorPicker("Alt renk", selection: colorBinding({ cv.c2 }, { c in setCv { $0.c2 = c } }), supportsOpacity: false)
                        }
                        if cv.bgMode == 2 { note("Fotoğrafı \"Arka plan ve renk\" bölümünden seç.") }
                        head("Saat")
                        Picker("", selection: Binding(get: { cv.analog ? 1 : 0 }, set: { v in setCv { $0.analog = v == 1 } })) {
                            Text("Dijital").tag(0); Text("İbreli").tag(1)
                        }.pickerStyle(.segmented)
                    }

                    head("Yazı ve şekil ekle")
                    HStack(spacing: 8) {
                        ForEach(0..<Layer.kinds.count, id: \.self) { k in
                            Button(Layer.kinds[k]) {
                                setCv { c in
                                    let id = (c.layers.map { $0.id }.max() ?? 0) + 1
                                    var l = Layer(id: id, kind: k)
                                    l.owner = m.d.template
                                    if k == 0 { l.text = "Yazı"; l.w = 72 }
                                    if k == 4 { l.w = 200; l.h = 40 }
                                    c.layers.append(l)
                                }
                            }
                            .font(.caption).padding(.horizontal, 10).padding(.vertical, 8)
                            .background(Capsule().fill(Color.tone(0.16)))
                        }
                    }
                    ForEach(cv.layers(on: m.d.template)) { l in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(Layer.kinds[l.kind]).font(.subheadline.weight(.semibold))
                                Spacer()
                                ColorPicker("", selection: colorBinding({ l.color }, { c in setCv { cv in if let i = cv.layers.firstIndex(where: { $0.id == l.id }) { cv.layers[i].color = c } } }), supportsOpacity: false).labelsHidden()
                                Button { setCv { $0.layers.removeAll { $0.id == l.id } }; m.d.setOffset("L\(l.id)", (0, 0)) } label: {
                                    Image(systemName: "trash").foregroundColor(.red)
                                }
                            }
                            if l.kind == 0 {
                                TextField("Yazı", text: Binding(get: { l.text }, set: { t in setCv { cv in if let i = cv.layers.firstIndex(where: { $0.id == l.id }) { cv.layers[i].text = String(t.prefix(30)) } } }))
                                    .textFieldStyle(.roundedBorder)
                            }
                            HStack {
                                Text(l.kind == 0 ? "Boyut" : "Genişlik").font(.caption).frame(width: 60, alignment: .leading)
                                Slider(value: Binding(get: { Double(l.w) }, set: { v in setCv { cv in if let i = cv.layers.firstIndex(where: { $0.id == l.id }) { cv.layers[i].w = Int(v) } } }), in: l.kind == 0 ? 30...240 : 10...400).tint(acc)
                            }
                            if l.kind != 0 {
                                HStack {
                                    Text(l.kind == 4 ? "Kalınlık" : "Yükseklik").font(.caption).frame(width: 60, alignment: .leading)
                                    Slider(value: Binding(get: { Double(l.h) }, set: { v in setCv { cv in if let i = cv.layers.firstIndex(where: { $0.id == l.id }) { cv.layers[i].h = Int(v) } } }), in: 10...480).tint(acc)
                                }
                            }
                        }
                        .padding(10).background(RoundedRectangle(cornerRadius: 12).fill(Color.tone(0.1)))
                    }
                    note("Yeni eklenenler kadranın ortasında çıkar. Bu sayfayı kapatıp ana ekrandaki önizlemede parmağınla sürükleyerek yerleştir.")

                    head("Öğe renkleri")
                    let groups = m.groupRects.filter { !$0.0.hasPrefix("L") }
                    ForEach(groups, id: \.0) { g in
                        HStack {
                            Text(g.1)
                            Spacer()
                            if cv.tints[g.0] != nil {
                                Button("Varsayılan") { setCv { $0.tints[g.0] = nil } }.font(.caption)
                            }
                            ColorPicker("", selection: colorBinding({ cv.tints[g.0] ?? [255, 255, 255] }, { c in setCv { $0.tints[g.0] = c } }), supportsOpacity: false).labelsHidden()
                        }
                    }
                    note("Bir öğeye renk verirsen simgesi ve rakamları o renge boyanır.")

                    head("Benim kadranlarım")
                    HStack {
                        TextField("Kadran adı", text: $saveName).textFieldStyle(.roundedBorder)
                        Button("Kaydet") {
                            var a = MyFaces.all
                            a.insert(SavedFace(name: saveName.isEmpty ? "Kadranım \(a.count + 1)" : saveName, design: m.d), at: 0)
                            MyFaces.all = a; saved = a; saveName = ""
                        }.buttonStyle(.borderedProminent)
                    }
                    ForEach(saved) { f in
                        HStack {
                            Text(f.name)
                            Spacer()
                            Button("Aç") { m.d = f.design }.buttonStyle(.bordered)
                            Button { saved.removeAll { $0.id == f.id }; MyFaces.all = saved } label: { Image(systemName: "trash").foregroundColor(.red) }
                        }
                    }
                    if saved.isEmpty { note("Kaydettiğin kadranlar burada listelenir; \"Aç\" ile geri yükleyip saate gönderebilirsin.") }
                }
                .padding(18)
            }
            .background(Color.uiPage.ignoresSafeArea())
            .navigationTitle("Kendi kadranın").navigationBarTitleDisplayMode(.inline)
        }
    }
}
