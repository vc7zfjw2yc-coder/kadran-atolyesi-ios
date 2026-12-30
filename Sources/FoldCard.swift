import SwiftUI

/// Saat pili sayfasının açılır kapanır kartı: kapalıyken başlık ve tek satır özet. Açık kalan kart hatırlanır. Yönetici: Ali Kıyak
struct FoldCard<V: View>: View {
    let icon: String, title: String, note: String
    @AppStorage private var open: Bool
    private let content: () -> V
    init(_ icon: String, _ title: String, _ note: String, key: String, start: Bool = false, @ViewBuilder content: @escaping () -> V) {
        self.icon = icon; self.title = title; self.note = note; self.content = content
        _open = AppStorage(wrappedValue: start, "pilKart." + key)
    }
    private var shown: Bool { open || CommandLine.arguments.contains("parlaklik") || CommandLine.arguments.contains("egri") || CommandLine.arguments.contains("olcum") }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { withAnimation(.easeOut(duration: 0.18)) { open.toggle() } } label: {
                HStack(spacing: 12) {
                    Image(systemName: icon).foregroundColor(Color(red: 0.49, green: 0.4, blue: 1)).frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.headline).foregroundColor(.uiInk)
                        if !note.isEmpty { Text(note).font(.subheadline).foregroundColor(.gray) }
                    }.multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 6)
                    Image(systemName: "chevron.down").font(.system(size: 14, weight: .semibold)).foregroundColor(.gray).rotationEffect(.degrees(shown ? 180 : 0))
                }.padding(14).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityHint(shown ? "Kapatır" : "Açar")
            if shown { content() }
        }
        .frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 18).fill(Color.tone(0.11)))
    }
}
