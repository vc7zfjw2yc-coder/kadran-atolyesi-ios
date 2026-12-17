import SwiftUI

/// Saatte bir ayar değiştirilince saatin kendiliğinden gönderdiği mesajları gösterir. Yalnız dinler, saate bir şey yazmaz.
/// Zil ve titreşim ayarının komutunu bulmak için. Design: Ali Kıyak
struct WatchListenRow: View {
    @ObservedObject var m: Model
    @State private var on = false
    @State private var lines: [String] = []

    private func stop() { if on { on = false; m.up.onEvent = nil } }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(on ? "Dinlemeyi bitir" : "Saati dinle") {
                if on { stop(); return }
                lines = []; on = true
                if let id = m.deviceId { m.up.keep(id: id) }
                let f = DateFormatter(); f.dateFormat = "HH:mm:ss"
                m.up.onEvent = { b in
                    lines.append(f.string(from: Date()) + "  " + b.map { String(format: "%02x", $0) }.joined())
                    if lines.count > 40 { lines.removeFirst() }
                }
            }.buttonStyle(Pill(fill: on ? .orange : Color(white: 0.25))).disabled(m.busy)
            if on { Text("Dinleniyor. Şimdi saatte Titreşim'i aç, 5 saniye bekle, kapat. Sonra aynısını Zil ile yap.").font(.footnote).foregroundColor(.orange) }
            if on && lines.isEmpty { Text("Henüz bir şey gelmedi").font(.footnote).foregroundColor(.gray) }
            if !lines.isEmpty { Text(lines.joined(separator: "\n")).font(.caption.monospaced()).foregroundColor(.white).textSelection(.enabled) }
        }
        .onDisappear { stop() }
    }
}
