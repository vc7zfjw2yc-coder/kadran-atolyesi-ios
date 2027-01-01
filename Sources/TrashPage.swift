import SwiftUI

/// Silinen kadranlar: resimleriyle durur, seçilenler galerideki yerine döner
struct TrashPage: View {
    let done: () -> Void
    @StateObject private var cache = ThumbCache()
    @State private var faces: [Gallery.T] = FaceHide.trashFaces
    @State private var chosen: Set<Int> = []
    @State private var query = ""
    @Environment(\.dismiss) private var dismiss
    private let cols = [GridItem](repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: 3)
    private let acc = ContentView.violet

    private func title(_ f: Gallery.T) -> String { FaceNumber.label(f.template) + f.name }
    private var shown: [Gallery.T] {
        if query.isEmpty { return faces }
        return faces.filter { title($0).localizedCaseInsensitiveContains(query) }
    }
    private var note: String {
        guard let n = FaceHide.nextDays() else { return "Geri almak istediklerine dokun." }
        let when = n == 0 ? "bugün" : "\(n) gün sonra"
        return "Geri almak istediklerine dokun. Kalanlar \(when) silinmeye başlar."
    }
    private func tap(_ t: Int) { if chosen.contains(t) { chosen.remove(t) } else { chosen.insert(t) } }
    private func takeBack() {
        FaceHide.restore(chosen)
        chosen = []
        withAnimation { faces = FaceHide.trashFaces }
        done()
        if faces.isEmpty { dismiss() }
    }
    private func card(_ f: Gallery.T) -> some View {
        let on = chosen.contains(f.template)
        return Button { tap(f.template) } label: {
            VStack(spacing: 6) {
                FaceThumb(cache: cache, t: f.template, design: Model.shared.d, w: 100)
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(on ? acc : Color.clear, lineWidth: 3))
                    .overlay(alignment: .bottomTrailing) {
                        if on { Image(systemName: "checkmark.circle.fill").font(.system(size: 24)).symbolRenderingMode(.palette).foregroundStyle(.white, acc).padding(5) }
                    }
                Text(title(f)).font(.caption).foregroundColor(.uiInk).multilineTextAlignment(.center).lineLimit(2)
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(note).font(.footnote).foregroundColor(.secondary)
                LazyVGrid(columns: cols, spacing: 16) { ForEach(shown) { f in card(f) } }
            }
            .padding(16)
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Numara ya da ad")
        .safeAreaInset(edge: .bottom) {
            if !chosen.isEmpty {
                Button { takeBack() } label: {
                    Text("\(chosen.count) kadranı geri al").font(.headline).foregroundColor(.white)
                        .frame(maxWidth: .infinity).frame(height: 50).background(Capsule().fill(acc))
                }
                .buttonStyle(.plain).padding(.horizontal, 16).padding(.bottom, 8)
            }
        }
        .onAppear { chosen = Set(faces.prefix(2).map { $0.template }) }
        .navigationTitle("Silinen kadranlar").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(chosen.isEmpty ? "Hepsini seç" : "Seçimi bırak") {
                    if chosen.isEmpty { chosen = Set(shown.map { $0.template }) } else { chosen = [] }
                }
                .tint(acc)
            }
        }
    }
}

/// Denetim resmi
struct TrashShot: View {
    init() {
        let some: [Int] = GalleryGroup.newest.map { $0.template }
        FaceHide.list = some
        FaceHide.erase()
    }
    var body: some View { NavigationView { TrashPage(done: {}) }.navigationViewStyle(.stack) }
}
