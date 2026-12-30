import SwiftUI

/// Ne nerede: bütün sayfalar ve düğmeler, aranabilir. Dokununca o sayfa açılır. İçerik: Resources/ne-nerede.json. Yönetici: Ali Kıyak
struct Guide: Decodable {
    struct Item: Decodable, Hashable { let n: String, d: String }
    struct Page: Decodable, Hashable { let tab: String, name: String, go: String, what: String, items: [Item] }
    struct Quick: Decodable, Hashable { let q: String, a: String }
    let pages: [Page], quick: [Quick]
    static let all: Guide = {
        guard let u = Bundle.main.url(forResource: "ne-nerede", withExtension: "json"), let d = try? Data(contentsOf: u), let g = try? JSONDecoder().decode(Guide.self, from: d) else { return Guide(pages: [], quick: []) }
        return g
    }()
    static func plain(_ s: String) -> String { s.replacingOccurrences(of: " YENİ", with: "") }
    /// Türkçe harfler fark etmesin: "saglik" yazınca "Sağlık" bulunur
    static func key(_ s: String) -> String {
        s.lowercased(with: Locale(identifier: "tr_TR")).replacingOccurrences(of: "ı", with: "i").folding(options: [.diacriticInsensitive], locale: Locale(identifier: "en_US"))
    }
    func find(_ q: String) -> [Page] {
        let k = Guide.key(q.trimmingCharacters(in: .whitespaces))
        guard !k.isEmpty else { return pages }
        return pages.compactMap { p in
            if Guide.key(p.name).contains(k) { return p }
            let hit = p.items.filter { Guide.key($0.n + " " + $0.d).contains(k) }
            if hit.isEmpty { return Guide.key(p.what).contains(k) ? p : nil }
            return Page(tab: p.tab, name: p.name, go: p.go, what: p.what, items: hit)
        }
    }
}

struct HelpPage: View {
    let open: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var q = ""
    init(open: @escaping (String) -> Void) { self.open = open }

    private func row(_ p: Guide.Page) -> some View {
        Section {
            Button { dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { open(p.go) } } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(p.tab + " ›").font(.footnote).foregroundColor(.gray)
                        Text(p.name).font(.headline).foregroundColor(.uiInk)
                        Text(Guide.plain(p.what)).font(.subheadline).foregroundColor(.gray)
                    }
                    Spacer(minLength: 8)
                    Text("Aç").font(.subheadline.weight(.semibold)).foregroundColor(ContentView.violet)
                }
            }
            ForEach(p.items, id: \.self) { i in
                VStack(alignment: .leading, spacing: 2) {
                    Text(i.n).font(.subheadline.weight(.medium))
                    Text(Guide.plain(i.d)).font(.footnote).foregroundColor(.gray)
                }
            }
        }
    }
    var body: some View {
        let list = Guide.all.find(q)
        NavigationView {
            List {
                if list.isEmpty { Text("Bulunamadı. Başka bir kelime dene.").foregroundColor(.gray) }
                ForEach(list, id: \.self) { p in row(p) }
            }
            .searchable(text: $q, placement: .navigationBarDrawer(displayMode: .always), prompt: "Örn. parlaklık, alarm, uyku")
            .navigationTitle("Ne nerede").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Bitti") { dismiss() } }
        }.navigationViewStyle(.stack)
    }
}
