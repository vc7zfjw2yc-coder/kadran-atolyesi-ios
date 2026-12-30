import ActivityKit
import AppIntents
import Foundation
import SwiftUI

/// Telefonda görünen araba yönü. Yönetici: Ali Kıyak
struct WayCardState: Codable, Hashable {
    var name = "Arabam", place = ""     // place: park edilen semt
    var ready = false                   // arabanın yeri kayıtlı mı
    var on = false
    var dir = 0                         // 0 bekliyor, 1…8 ileriden saat yönünde, 9 yaklaştın
    var meters = 0
    static let words = ["ileride", "sağ önde", "sağda", "sağ arkanda", "arkanda", "sol arkanda", "solda", "sol önde"]
    var word: String { (1...8).contains(dir) ? Self.words[dir - 1] : "yürümeye başla" }
    var far: String { meters <= 0 ? "--" : meters >= 1000 ? String(format: "%.1f km", Double(meters) / 1000).replacingOccurrences(of: ".", with: ",") : "\(meters) m" }
    var packed: String { [name, place].map { $0.replacingOccurrences(of: "|", with: " ") }.joined(separator: "|") + "|\(ready ? 1 : 0)|\(on ? 1 : 0)|\(dir)|\(meters)" }
    init() {}
    init?(packed s: String) {
        let p = s.components(separatedBy: "|")
        guard p.count == 6 else { return nil }
        name = p[0]; place = p[1]; ready = p[2] == "1"; on = p[3] == "1"; dir = Int(p[4]) ?? 0; meters = Int(p[5]) ?? 0
    }
}

struct WayCardAttributes: ActivityAttributes {
    typealias ContentState = WayCardState
    var kind = 0
}

enum WayHook { static var go: ((Bool) -> Void)? }

@available(iOS 17.0, *)
struct WayStartIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Arabanın yönünü göster"
    static var isDiscoverable: Bool = false
    init() {}
    @MainActor func perform() async throws -> some IntentResult { WayHook.go?(true); try? await Task.sleep(nanoseconds: 700_000_000); return .result() }
}
@available(iOS 17.0, *)
struct WayStopIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Yönü durdur"
    static var isDiscoverable: Bool = false
    init() {}
    @MainActor func perform() async throws -> some IntentResult { WayHook.go?(false); try? await Task.sleep(nanoseconds: 700_000_000); return .result() }
}

enum WayLook {
    static let green = Color(red: 80 / 255, green: 184 / 255, blue: 96 / 255), dark = Color(red: 47 / 255, green: 138 / 255, blue: 67 / 255)
}

struct WayArrow: View {
    var dir: Int, size: CGFloat
    var body: some View {
        if dir == 9 {
            Image(systemName: "checkmark").font(.system(size: size * 0.55, weight: .bold)).foregroundColor(WayLook.dark).frame(width: size, height: size).background(Circle().fill(.white))
        } else if dir == 0 {
            Image(systemName: "location.north.fill").font(.system(size: size * 0.6)).foregroundColor(TimerLook.gray).frame(width: size, height: size)
        } else {
            Image(systemName: "arrow.up").font(.system(size: size * 0.8, weight: .bold)).foregroundColor(.white).rotationEffect(.degrees(Double(dir - 1) * 45)).frame(width: size, height: size)
        }
    }
}

@available(iOS 17.0, *)
struct WayHomeView: View {
    var s: WayCardState
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(s.name).font(.system(size: 15, weight: .semibold)).foregroundColor(.white).lineLimit(1)
            Spacer(minLength: 0)
            if !s.on {
                Image(systemName: "car.fill").font(.system(size: 26)).foregroundColor(.white)
                Text(s.ready ? (s.place.isEmpty ? "Park yeri kayıtlı" : s.place) : "Park yeri yok").font(.system(size: 13)).foregroundColor(TimerLook.gray).lineLimit(2).minimumScaleFactor(0.8)
            } else if s.dir == 9 {
                HStack(spacing: 8) { WayArrow(dir: 9, size: 34); VStack(alignment: .leading, spacing: 1) { Text("Yaklaştın").font(.system(size: 16, weight: .semibold)); Text("çevrene bak").font(.system(size: 12)) }.foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.7) }
            } else {
                HStack(spacing: 8) { WayArrow(dir: s.dir, size: 38); VStack(alignment: .leading, spacing: 1) { Text(s.far).font(.system(size: 21, weight: .medium)).foregroundColor(.white); Text(s.word).font(.system(size: 12)).foregroundColor(TimerLook.gray) }.lineLimit(1).minimumScaleFactor(0.6) }
            }
            Spacer(minLength: 0)
            if s.on { Button(intent: WayStopIntent()) { label("Durdur") }.buttonStyle(.plain) }
            else if s.ready { Button(intent: WayStartIntent()) { label("Yönü göster") }.buttonStyle(.plain) }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private func label(_ t: String) -> some View {
        Text(t).font(.system(size: 12, weight: .semibold)).foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 26).background(Capsule().fill(Color.white.opacity(0.2)))
    }
}

struct WayLockView: View {
    var s: WayCardState
    var body: some View {
        HStack(spacing: 16) {
            WayArrow(dir: s.dir, size: 58)
            VStack(alignment: .leading, spacing: 3) {
                Text(s.dir == 9 ? "Yaklaştın" : s.far).font(.system(size: 25, weight: .semibold)).foregroundColor(.white)
                Text(s.name + " · " + (s.dir == 9 ? "çevrene bak" : s.word)).font(.system(size: 14)).foregroundColor(s.dir == 9 ? .white : TimerLook.gray)
            }.lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            if #available(iOS 17.0, *) {
                Button(intent: WayStopIntent()) { Text("Durdur").font(.system(size: 14, weight: .semibold)).foregroundColor(.white).padding(.horizontal, 14).frame(height: 36).background(Capsule().fill(Color.white.opacity(0.2))) }.buttonStyle(.plain)
            }
        }.padding(16)
    }
}
