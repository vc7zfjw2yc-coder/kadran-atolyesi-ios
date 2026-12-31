import SwiftUI
import UIKit

/// Yön bul, telefonda tam ekran: saatteki okla aynı anda açılır. Doğru yöne dönünce yeşil olur, yaklaşınca işaret çıkar. Yönetici: Ali Kıyak
struct WayFull: View {
    @ObservedObject private var way = WayFinder.shared
    @Environment(\.dismiss) private var dismiss
    let sample: (Double?, Int, Bool)?
    @State private var turn = 0.0
    init(sample: (Double?, Int, Bool)? = nil) { self.sample = sample }
    static var on: Bool { get { UserDefaults.standard.object(forKey: "yonTam") as? Bool ?? true } set { UserDefaults.standard.set(newValue, forKey: "yonTam") } }
    /// Yön yeni başladı, tam ekran henüz gösterilmedi (widget'tan başlatılıp uygulama açılınca bir kez açılır)
    static var fresh = false
    private var near: Bool { sample?.2 ?? (WayFinder.state == 9) }
    private var rel: Double? { sample != nil ? sample!.0 : way.rel }
    private var meters: Int { sample?.1 ?? WayFinder.meters }
    var body: some View {
        let good = near || rel.map { abs($0) < 22 } ?? false
        ZStack(alignment: .topLeading) {
            (good ? Color(red: 0.25, green: 0.62, blue: 0.33) : Color(red: 0.09, green: 0.09, blue: 0.11)).ignoresSafeArea().animation(.easeInOut(duration: 0.4), value: good)
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) { Text("Aranan").font(.system(size: 17, weight: .medium)).opacity(0.75); Text(way.target?.name ?? "Arabam").font(.system(size: 29, weight: .semibold)).lineLimit(1) }
                    Spacer()
                    Button { dismiss() } label: { Image(systemName: "xmark").font(.system(size: 18, weight: .semibold)).frame(width: 46, height: 46).background(Circle().fill(Color.white.opacity(0.18))) }.accessibilityLabel("Kapat")
                }
                Spacer()
                HStack { Spacer(); dial; Spacer() }
                Spacer()
                Text(near ? "Yaklaştın" : meters > 0 ? (meters >= 1000 ? String(format: "%.1f km", Double(meters) / 1000).replacingOccurrences(of: ".", with: ",") : "\(meters) m") : "Konum aranıyor").font(.system(size: near || meters <= 0 ? 44 : 60, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6)
                Text(near ? "çevrene bak" : rel.map { WayCardState.words[(Int(($0 / 45).rounded()) + 8) % 8] } ?? (meters > 0 ? "yön için biraz yürü" : "açık bir yere çık")).font(.system(size: 28, weight: .medium)).opacity(0.8)
                Button { way.stop(); dismiss() } label: { Text("Durdur").font(.system(size: 19, weight: .semibold)).frame(maxWidth: .infinity).frame(height: 56).background(Capsule().fill(Color.white.opacity(0.16))) }.padding(.top, 26)
            }.foregroundColor(.white).padding(26)
        }
        .onAppear { WayFull.fresh = false; UIApplication.shared.isIdleTimerDisabled = true; way.watching = true; turn = rel ?? 0 }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false; way.watching = false }
        // en kısa yoldan dönsün: 350 dereceden 10 dereceye geriye doğru dolanmasın
        .onChange(of: rel) { r in if let r = r { let d = (r - turn).remainder(dividingBy: 360); withAnimation(.easeOut(duration: 0.25)) { turn += d } } }
        .onChange(of: near) { n in if n { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
        .onChange(of: way.target == nil) { gone in if gone, sample == nil { dismiss() } }
    }
    @ViewBuilder private var dial: some View {
        if near {
            Image(systemName: "checkmark").font(.system(size: 104, weight: .bold)).foregroundColor(Color(red: 0.18, green: 0.54, blue: 0.26)).frame(width: 226, height: 226).background(Circle().fill(.white))
        } else if rel == nil {
            Image(systemName: "location.north.fill").font(.system(size: 96)).opacity(0.45).frame(width: 260, height: 260)
        } else {
            ZStack {
                Circle().stroke(Color.white.opacity(0.22), lineWidth: 7)
                Image(systemName: "arrow.up").font(.system(size: 132, weight: .heavy))
                Circle().fill(.white).frame(width: 30, height: 30).offset(y: -130)
            }.frame(width: 260, height: 260).rotationEffect(.degrees(turn))
        }
    }
}
