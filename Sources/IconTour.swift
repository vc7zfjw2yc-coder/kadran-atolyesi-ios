import SwiftUI

/// Saatin bildirim merkezindeki hazır simgeleri bulma denemesi: aynı mesaj farklı uygulama numaralarıyla gider,
/// saatte her numaranın yanında hangi simgenin çıktığına bakılır. Yönetici: Ali Kıyak
extension Model {
    func iconTour(_ codes: [UInt8], done: @escaping (Bool, String) -> Void) {
        guard let id = deviceId else { done(false, "Önce saati seç."); return }
        busy = true
        up.noticeCodes = codes
        up.upload(id: id, file: nil, faceId: 0, notice: ("Numara", "Simge denemesi")) { ok, t in
            self.up.noticeCodes = nil
            self.busy = false
            let r = self.up.noticeRefused.map { String($0) }.joined(separator: ", ")
            let range = "\(codes.first ?? 0)–\(codes.last ?? 0)"
            let out = ok ? "\(range) gönderildi. Saatte bildirim merkezine bak." + (r.isEmpty ? "" : " Saat şunları onaylamadı: " + r) : "\(range) gitmedi: " + t
            Model.keepLog("Simge denemesi: " + out)
            done(ok, out)
        }
    }
}

struct IconTourRow: View {
    @ObservedObject var m: Model
    @AppStorage("iconTourPage") private var page = 0
    @State private var msg = ""
    private let size = 6, pages = 6

    var body: some View {
        let first = page * size, last = first + size - 1
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button { page = max(0, page - 1) } label: { Image(systemName: "chevron.left") }.disabled(page == 0 || m.busy)
                Spacer()
                Text("Sayfa \(page + 1) / \(pages):  numara \(first)–\(last)").font(.subheadline.weight(.semibold))
                Spacer()
                Button { page = min(pages - 1, page + 1) } label: { Image(systemName: "chevron.right") }.disabled(page == pages - 1 || m.busy)
            }
            .buttonStyle(.borderless)
            Button("Bu 6 numarayı saate gönder") {
                msg = "Gönderiliyor, yaklaşık 20 saniye…"
                m.iconTour((first...last).map { UInt8($0) }) { _, t in msg = t }
            }
            .buttonStyle(Pill(fill: Color(red: 0.48, green: 0.36, blue: 1))).disabled(m.busy)
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
            Text("Saate \"Numara 0\", \"Numara 1\"… diye 6 mesaj düşer. Saatte bildirim merkezini aç, simgelerin göründüğü listenin fotoğrafını çek, sonra sağ okla öteki sayfaya geç.")
                .font(.footnote).foregroundColor(.gray)
        }
    }
}
