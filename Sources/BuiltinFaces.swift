import SwiftUI

/// Saatin içindeki beş hazır kadrana yükleme yapmadan geçer.
/// KIE OS kaydı (27.12.2026 23:40): 05 71, sekiz bayt; altıncısı kadranın sırası (5: yüklenen kadran, 28.12.2026'da saatte denendi), ff olanlar değişmez. Yönetici: Ali Kıyak
enum BuiltinFaces {
    static let names = ["Renkli şeritler", "Kırmızı ve gri rakam", "Turuncu", "Mavi gece", "Mor çiçek"]
    static let colors: [Color] = [Color(red: 0.95, green: 0.6, blue: 0.15), Color(red: 0.88, green: 0.2, blue: 0.15), Color(red: 1, green: 0.55, blue: 0.1), Color(red: 0.12, green: 0.22, blue: 0.7), Color(red: 0.5, green: 0.15, blue: 0.85)]
    static func packet(_ i: Int) -> [UInt8] { [0xff, 0xff, 0xff, 0xff, 0xff, UInt8(i), 0xff, 0xff] }
    static func use(_ i: Int, _ done: @escaping (Bool, String) -> Void) {
        guard !Coach.active, !WatchSport.active, !FaceAlert.active else { done(false, "Saatte geçici bir ekran duruyor, bitince yeniden dene."); return }
        var good = false
        WatchAlarms.talk({ t in good = t.ask(0x05, 0x71, packet(i)) != nil }) { ok, why in
            done(ok && good, ok ? (good ? "Saatte açıldı." : "Saat yanıt vermedi, yeniden dene.") : why)
        }
    }
}

struct BuiltinFacesPage: View {
    let acc: Color
    @State private var note = ""
    @State private var wait = false
    init(acc: Color) { self.acc = acc }
    private func go(_ i: Int) {
        wait = true; note = "Saate gönderiliyor…"
        BuiltinFaces.use(i) { _, t in wait = false; note = t }
    }
    var body: some View {
        Form {
            Section {
                ForEach(BuiltinFaces.names.indices, id: \.self) { i in
                    Button { go(i) } label: {
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 8).fill(BuiltinFaces.colors[i]).frame(width: 28, height: 34)
                            Text(BuiltinFaces.names[i]).foregroundColor(.uiInk)
                        }
                    }
                }
            } footer: { Text("Yükleme yapılmaz, kadran hemen değişir. Kadran Atölyesi'nin kadranı yenilenince saat ona geri döner.") }
            Section { Button("Kendi kadranıma dön") { go(5) } } footer: { Text("Son yüklediğin kadran yükleme yapılmadan geri açılır.") }
            if !note.isEmpty { Section { Text(note).foregroundColor(.orange) } }
        }.disabled(wait)
    }
}
