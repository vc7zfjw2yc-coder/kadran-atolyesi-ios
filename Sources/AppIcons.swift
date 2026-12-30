import SwiftUI
import PhotosUI

/// Uygulama simgesi: hazır simgelerden biçim ve renk seçilir ya da kendi fotoğrafından simge yapılır. Yönetici: Ali Kıyak
enum AppIcons {
    static let shapes = ["Dijital", "Analog", "İkisi birlikte", "İki saat", "Halka"]
    static let colors: [(String, UInt32, UInt32)] = [
        ("Mor", 0x8B6BFF, 0x2A1A6B), ("Turuncu", 0xFF9A3D, 0xC2410C), ("Kırmızı", 0xFF5A5F, 0x7A0F23), ("Mavi", 0x3FA2FF, 0x0B2F7A),
        ("Yeşil", 0x3DCB7F, 0x0B4A33), ("Lacivert", 0x2C4A86, 0x0A1430), ("Gri", 0x5B6270, 0x1A1D24), ("Turkuaz", 0x1FA7A0, 0x0B3A5C),
        ("Pembe", 0xFF7FB0, 0x9C2A63), ("Siyah", 0x2A2C33, 0x050506), ("Beyaz", 0xFFFFFF, 0xD3D8E2),
    ]
    static func image(_ s: Int, _ c: Int) -> UIImage? { Bundle.main.url(forResource: "simge\(s)-\(c)", withExtension: "jpg").flatMap { UIImage(contentsOfFile: $0.path) } }
    /// Şu anki simge: (biçim, renk); ilk simgedeyse nil
    static var now: (Int, Int)? {
        guard let n = UIApplication.shared.alternateIconName, n.hasPrefix("Simge") else { return nil }
        let p = n.dropFirst(5).split(separator: "-").compactMap { Int($0) }
        return p.count == 2 ? (p[0], p[1]) : nil
    }
    static var summary: String { now.map { shapes[min($0.0, shapes.count - 1)] + " · " + colors[min($0.1, colors.count - 1)].0 } ?? "İkisi birlikte · Turuncu" }
}

struct AppIconPage: View {
    let acc: Color
    @State private var shape = AppIcons.now?.0 ?? 2
    @State private var color = AppIcons.now?.1 ?? 1
    @State private var used = UIApplication.shared.alternateIconName
    @State private var note = ""
    @State private var bad = false
    @State private var item: PhotosPickerItem?
    @State private var photo: UIImage?
    @State private var saved = ""

    var body: some View {
        Form {
            Section {
                VStack(spacing: 14) {
                    icon(shape, color, 128)
                    HStack(spacing: 8) {
                        ForEach(AppIcons.shapes.indices, id: \.self) { i in
                            Button { shape = i; note = "" } label: {
                                icon(i, color, 54).padding(3).overlay(RoundedRectangle(cornerRadius: 16).stroke(shape == i ? acc : Color.clear, lineWidth: 3))
                            }.buttonStyle(.plain).accessibilityLabel(AppIcons.shapes[i])
                        }
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 10) {
                        ForEach(AppIcons.colors.indices, id: \.self) { i in
                            let k = AppIcons.colors[i]
                            Button { color = i; note = "" } label: {
                                Circle().fill(LinearGradient(colors: [Color(uiColor: TallFace.color(k.1)), Color(uiColor: TallFace.color(k.2))], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 34, height: 34).overlay(Circle().stroke(Color.gray.opacity(0.4), lineWidth: 1))
                                    .padding(3).overlay(Circle().stroke(color == i ? acc : Color.clear, lineWidth: 3))
                            }.buttonStyle(.plain).accessibilityLabel(k.0)
                        }
                    }
                }.frame(maxWidth: .infinity).padding(.vertical, 8)
                Button("Bu simgeyi kullan") { use(want) }.disabled(used == want)
            } header: { Text("Hazır simgeler") } footer: {
                Text(note.isEmpty ? AppIcons.shapes[shape] + " · " + AppIcons.colors[color].0 : note).foregroundColor(bad ? .red : .gray)
            }
            Section {
                if let p = photo {
                    Image(uiImage: p).resizable().scaledToFill().frame(width: 128, height: 128).clipShape(RoundedRectangle(cornerRadius: 29)).frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                PhotosPicker(selection: $item, matching: .images) { Label(photo == nil ? "Fotoğraf seç" : "Başka fotoğraf seç", systemImage: "photo") }
                if let p = photo {
                    Button("1. Simgeyi Fotoğraflar'a kaydet") { UIImageWriteToSavedPhotosAlbum(p, nil, nil, nil); saved = "Kaydedildi. Şimdi 2. adıma geç." }
                    Button("2. Kısayollar'ı aç") { if let u = URL(string: "shortcuts://create-shortcut") { UIApplication.shared.open(u) } }
                }
            } header: { Text("Kendi simgen") } footer: {
                Text(saved + (saved.isEmpty ? "" : "\n") + "iPhone, uygulamanın kendi simgesine fotoğraf koymaya izin vermiyor. Kısayolla olur: \"Uygulama Aç\" işlemini ekle, Kadran Atölyesi'ni seç. Üstteki addan \"Ana Ekrana Ekle\"ye bas, simgeye dokunup kaydettiğin fotoğrafı seç. Sonra eski simgeyi Ana Ekrandan kaldır, uygulamayı silme.")
            }
        }
        .onChange(of: item) { v in
            Task {
                if let data = try? await v?.loadTransferable(type: Data.self), let im = UIImage(data: data) { let q = square(im); await MainActor.run { photo = q; saved = "" } }
            }
        }
    }
    /// Uygulamanın ana simgesi "İkisi birlikte · Turuncu": onun için ad verilmez
    private var want: String? { shape == 2 && color == 1 ? nil : "Simge\(shape)-\(color)" }
    private func icon(_ s: Int, _ c: Int, _ w: CGFloat) -> some View {
        Image(uiImage: AppIcons.image(s, c) ?? UIImage()).resizable().frame(width: w, height: w).clipShape(RoundedRectangle(cornerRadius: w * 0.225, style: .continuous))
    }
    private func use(_ n: String?) {
        UIApplication.shared.setAlternateIconName(n) { e in
            DispatchQueue.main.async {
                bad = e != nil
                note = e == nil ? "Simge değişti." : "Simge değişmedi: " + (e?.localizedDescription ?? "")
                used = UIApplication.shared.alternateIconName
            }
        }
    }
    /// Ortadan kare, 1024 piksel
    private func square(_ im: UIImage) -> UIImage {
        let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: 1024, height: 1024), format: f).image { _ in
            let k = 1024 / max(1, min(im.size.width, im.size.height)), w = im.size.width * k, h = im.size.height * k
            im.draw(in: CGRect(x: (1024 - w) / 2, y: (1024 - h) / 2, width: w, height: h))
        }
    }
}
