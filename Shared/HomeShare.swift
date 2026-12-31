import AppIntents
import Foundation
import SwiftUI

/// Eve varış widget'ı: basınca yol başlar, varınca biter. Yönetici: Ali Kıyak
struct HomeCardState: Hashable {
    var ready = false, on = false, busy = false
    var at: Date?          // varış
    var note = ""
    var packed: String { "\(ready ? 1 : 0)|\(on ? 1 : 0)|\(busy ? 1 : 0)|\(at.map { String(Int($0.timeIntervalSince1970)) } ?? "")|\(note.replacingOccurrences(of: "|", with: " "))" }
    init() {}
    init?(packed s: String) {
        let p = s.components(separatedBy: "|")
        guard p.count == 5 else { return nil }
        ready = p[0] == "1"; on = p[1] == "1"; busy = p[2] == "1"; at = Double(p[3]).map { Date(timeIntervalSince1970: $0) }; note = p[4]
    }
}
extension TimerLink { static let home = TimerLink("evyolu") }
enum HomeHook { static var go: ((Bool) -> Void)? }

@available(iOS 17.0, *)
struct HomeGoIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Eve varış"
    static var isDiscoverable: Bool = false
    @Parameter(title: "Başlat") var start: Bool
    init() { start = true }
    init(start: Bool) { self.start = start }
    @MainActor func perform() async throws -> some IntentResult { await ModeHook.ready(); HomeHook.go?(start); try? await Task.sleep(nanoseconds: 1_500_000_000); return .result() }
}

@available(iOS 17.0, *)
struct HomeHomeView: View {
    var s: HomeCardState
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) { Image(systemName: "house.fill").font(.system(size: 15)); Text("Eve varış").font(.system(size: 15, weight: .semibold)) }.foregroundColor(.white)
            Spacer(minLength: 0)
            if s.on, let t = s.at {
                Text(TimerLook.hm(t)).font(.system(size: 32, weight: .semibold)).foregroundColor(.white)
                Text("gibi evdesin").font(.system(size: 13)).foregroundColor(.white.opacity(0.8))
            } else {
                Text(s.busy ? "Yol hesaplanıyor…" : !s.note.isEmpty ? s.note : s.ready ? "Yola çıkınca bas" : "Önce uygulamada ev yerini seç").font(.system(size: 14)).foregroundColor(.white.opacity(0.85)).lineLimit(3).minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
            if s.on { Button(intent: HomeGoIntent(start: false)) { label("Durdur") }.buttonStyle(.plain) }
            else if s.ready, !s.busy { Button(intent: HomeGoIntent(start: true)) { label("Eve gidiyorum") }.buttonStyle(.plain) }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private func label(_ t: String) -> some View {
        Text(t).font(.system(size: 13, weight: .semibold)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity).frame(height: 30).background(Capsule().fill(Color.white.opacity(0.22)))
    }
}
