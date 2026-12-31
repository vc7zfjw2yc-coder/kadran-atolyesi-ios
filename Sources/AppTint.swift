import SwiftUI
import UIKit

/// Düğmelerin ve alt sekmelerin rengi: Ali seçer (Ayarlar › Görünüm). Seçilmediyse eskisi gibi mor. Yönetici: Ali Kıyak
enum AppTint {
    static let key = "uygRenk", list = ["F07A13", "E5484D", "E93D82", "7A5CFF", "2F7BF6", "12A594", "30A46C", "8B8D98"]
    static func color(_ h: String) -> Color { let v = Int(h, radix: 16) ?? 0xF07A13; return Color(red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255) }
    static func hex(_ c: Color) -> String? {
        var a: CGFloat = 0, b: CGFloat = 0, d: CGFloat = 0
        guard UIColor(c).getRed(&a, green: &b, blue: &d, alpha: nil) else { return nil }
        func n(_ x: CGFloat) -> Int { Int((min(1, max(0, x)) * 255).rounded()) }
        return String(format: "%02X%02X%02X", n(a), n(b), n(d))
    }
    static var own: Color? { let h = UserDefaults.standard.string(forKey: key) ?? ""; return h.isEmpty ? nil : color(h) }
    static var now: Color { own ?? Color(red: 0.48, green: 0.36, blue: 1) }
}
struct TintRows: View {
    @AppStorage(AppTint.key) private var tone = ""
    init() {}
    var body: some View {
        Section {
            HStack(spacing: 0) {
                ForEach(AppTint.list, id: \.self) { h in
                    Button { tone = h } label: { Circle().fill(AppTint.color(h)).frame(width: 27, height: 27).padding(4).overlay(Circle().strokeBorder(tone == h ? Color.uiInk : Color.clear, lineWidth: 2)).contentShape(Rectangle()) }.buttonStyle(.plain)
                    Spacer(minLength: 0)
                }
                ColorPicker("", selection: Binding(get: { AppTint.now }, set: { if let h = AppTint.hex($0) { tone = h } }), supportsOpacity: false).labelsHidden()
            }
            if !tone.isEmpty { Button("Eski renge dön") { tone = "" }.tint(AppTint.now) }
        } header: { Text("Düğmelerin rengi") } footer: { Text("Saate gönder düğmesi, alttaki sekmeler ve sayfalardaki düğmeler bu renk olur. Galerinin rengi ayrıdır.") }
    }
}
