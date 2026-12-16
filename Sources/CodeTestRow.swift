import SwiftUI

/// Simge sırası denemesinin düğmeleri. Design: Ali Kıyak
struct CodeTestRow: View {
    @ObservedObject var m: Model

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Güncelleme saati denemesi").foregroundColor(.white)
            Button("1. Deneme kadranını gönder") { m.codeTestFace() }.disabled(m.busy)
            Button("2. Kodları sırayla gönder (videoya çek)") { m.codeTestRun() }.disabled(m.busy || !m.codeTest)
            Button("3. Bitir, kendi kadranımı geri yükle") { m.codeTestEnd() }.disabled(!m.codeTest)
            if !m.codeTestNow.isEmpty { Text(m.codeTestNow).font(.footnote).foregroundColor(.orange) }
            Text("Saatin ekranı video boyunca açık kalsın, kararırsa dokun. Uygulama da ekranda açık dursun.").font(.footnote).foregroundColor(.gray)
        }
    }
}
