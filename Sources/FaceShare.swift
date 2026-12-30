import SwiftUI
import UniformTypeIdentifiers

/// Kadran dosyası (.kadran): seçili kadran, yalnız o kadranın yazı, arka plan ve eklenen simgeleri, varsa fotoğrafı ve şeridin yeri.
/// Gelen dosya Yedekle ve paylaş sayfasından seçilir, önce resmi görünür, onaylanınca seçilir.
/// Info.plist'e dosya türü yazılmıyor: eklenince Sideloadly kurulumu "Missing bundle ID" verdi (29.12.2026). Yönetici: Ali Kıyak
struct FacePack: Codable, Identifiable {
    var id = UUID()
    var name: String, design: Design
    var photo: Data?, ground: Data?, place: [Int]?
    private enum CodingKeys: String, CodingKey { case name, design, photo, ground, place }

    static let limit = 12_000_000
    static func make(_ m: Model) -> FacePack {
        var d = m.d
        let k = String(d.template)
        // öbür kadranların ayarları dosyaya girmez
        d.looks = d.looks?[k].map { [k: $0] }; d.extras = d.extras?[k].map { [k: $0] }
        // kadranda görünmeyen özel yazılar gitmez
        if !d.showNote && !d.extra("note") { d.noteText = nil }
        if !d.showShift { d.shiftCycle = nil; d.shiftStart = nil }
        let own = d.style == Renderer.stylePhoto && Renderer.bare(d.template) == false || Gallery.usesPhoto(d.template)
        let photo = own ? m.photo?.jpegData(compressionQuality: 0.85) : nil
        let ground = d.look.bg == FaceLook.photo ? try? Data(contentsOf: FaceLook.url(d.template)) : nil
        return FacePack(name: Gallery.name(d.template) ?? "Kadran", design: d, photo: photo, ground: ground, place: HideStrip.place(d.template).map { [$0.x, $0.y] })
    }
    static func write(_ m: Model) -> URL {
        let p = make(m), safe = p.name.components(separatedBy: CharacterSet(charactersIn: "/:\\?%*|\"<>")).joined(separator: " ")
        let u = FileManager.default.temporaryDirectory.appendingPathComponent(safe + ".kadran")
        if let d = try? JSONEncoder().encode(p) { try? d.write(to: u) }
        return u
    }
    /// .kadran dosyası ya da eski .json yedeği
    static func read(_ u: URL) -> FacePack? {
        let ok = u.startAccessingSecurityScopedResource()
        defer { if ok { u.stopAccessingSecurityScopedResource() } }
        guard let d = try? Data(contentsOf: u), d.count < limit else { return nil }
        if let p = try? JSONDecoder().decode(FacePack.self, from: d) { return Gallery.name(p.design.template) == nil ? nil : p }
        guard let x = try? JSONDecoder().decode(Design.self, from: d) else { return nil }
        return FacePack(name: Gallery.name(x.template) ?? "Kendi kadranın", design: x)
    }
    /// Kendi kadranların öbür ayarları kalır, yalnız gelen kadranınki değişir
    func apply(_ m: Model) {
        FacePack.keep(m)
        var d = design
        let k = String(d.template), look = d.looks?[k], extra = d.extras?[k]
        d.looks = m.d.looks; d.extras = m.d.extras
        if let l = look { var a = d.looks ?? [:]; a[k] = l; d.looks = a } else { d.looks?[k] = nil }
        if let e = extra { var a = d.extras ?? [:]; a[k] = e; d.extras = a } else { d.extras?[k] = nil }
        if let g = ground { try? g.write(to: FaceLook.url(d.template)) }
        if let p = photo, let im = UIImage(data: p) { m.photo = im }
        if let p = place, p.count == 2 { HideStrip.setPlace(d.template, (p[0], p[1])) }
        m.d = d
    }
    private static let back = "shareBack"
    static var hasBack: Bool { UserDefaults.standard.data(forKey: back) != nil }
    private static func keep(_ m: Model) { UserDefaults.standard.set(try? JSONEncoder().encode(m.d), forKey: back) }
    static func undo(_ m: Model) {
        guard let d = UserDefaults.standard.data(forKey: back), let x = try? JSONDecoder().decode(Design.self, from: d) else { return }
        m.d = x; UserDefaults.standard.removeObject(forKey: back)
    }
}

/// Gelen kadranın önizlemesi
struct FacePackSheet: View {
    @ObservedObject var m: Model
    let pack: FacePack
    @State private var pic: UIImage?
    @Environment(\.dismiss) private var dismiss
    init(m: Model, pack: FacePack) { self.m = m; self.pack = pack }
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 18) {
                    ZStack { Color.black; if let p = pic { Image(uiImage: p).resizable() } else { ProgressView().tint(.white) } }
                        .frame(width: 230, height: 230 * 502 / 410).clipShape(RoundedRectangle(cornerRadius: 50)).padding(.top, 10)
                    Text(FaceNumber.label(pack.design.template) + pack.name).font(.title3.weight(.semibold))
                    if pack.ground != nil { Text("Arka plan fotoğrafı kabul edince eklenir.").font(.footnote).foregroundColor(.gray) }
                    Button("Bu kadranı kullan") { pack.apply(m); dismiss() }.buttonStyle(Pill(fill: ContentView.violet))
                    Button("Vazgeç") { dismiss() }.buttonStyle(Pill())
                    Text("Saatine gitmez, yalnız uygulamada seçilir. Beğenirsen Kadran sekmesinde Saate gönder'e bas. Eski kadranına Yedekle ve paylaş sayfasından dönebilirsin.")
                        .font(.footnote).foregroundColor(.gray).multilineTextAlignment(.center)
                }.padding(18).frame(maxWidth: .infinity)
            }
            .background(Color.uiPage.ignoresSafeArea()).navigationTitle("Gelen kadran").navigationBarTitleDisplayMode(.inline)
        }.navigationViewStyle(.stack)
        .onAppear {
            let d = pack.design, ph = pack.photo.flatMap { UIImage(data: $0) }
            DispatchQueue.global(qos: .userInitiated).async {
                let im = UIImage(cgImage: Renderer.compose(Renderer.layout(d, photo: ph)).cgImage)
                DispatchQueue.main.async { pic = im }
            }
        }
    }
}
