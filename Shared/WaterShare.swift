import AppIntents
import Foundation
import SwiftUI

/// Su halkası widget'ı. Sayı uygulamada tutulur. Yönetici: Ali Kıyak
struct WaterCardState: Hashable {
    var ml = 0, goal = 2500, day = 0, sizes = [100, 250, 500]
    var packed: String { ([ml, goal, day] + sizes).map(String.init).joined(separator: "|") }
    init() {}
    init?(packed s: String) {
        let p = s.components(separatedBy: "|").compactMap { Int($0) }
        guard p.count == 6 else { return nil }
        ml = p[0]; goal = max(1, p[1]); day = p[2]; sizes = Array(p[3...])
    }
    static func dayNo(_ d: Date = Date()) -> Int { Calendar.current.ordinality(of: .day, in: .era, for: d) ?? 0 }
    static func liter(_ n: Int) -> String { let f = NumberFormatter(); f.locale = Locale(identifier: "tr_TR"); f.maximumFractionDigits = 2; return f.string(from: NSNumber(value: Double(n) / 1000)) ?? "0" }
    static func short(_ n: Int) -> String { n >= 1000 ? liter(n) + " L" : "\(n)" }
    /// 1…99 arası; hedef dolunca 100
    var percent: Int { ml >= goal ? 100 : ml <= 0 ? 0 : max(1, min(99, Int((Double(ml) / Double(goal) * 100).rounded()))) }
}
extension TimerLink { static let water = TimerLink("suhalka") }
enum WaterHook { static var add: ((Int) -> Void)? }

@available(iOS 17.0, *)
struct WaterAddIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Su ekle"
    static var isDiscoverable: Bool = false
    @Parameter(title: "ml") var ml: Int
    init() { ml = 250 }
    init(ml: Int) { self.ml = ml }
    @MainActor func perform() async throws -> some IntentResult { await ModeHook.ready(); WaterHook.add?(ml); try? await Task.sleep(nanoseconds: 700_000_000); return .result() }
}

struct WaterRing: View {
    var s: WaterCardState, size: CGFloat, line: CGFloat
    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.28), lineWidth: line)
            Circle().trim(from: 0, to: min(1, Double(s.ml) / Double(max(1, s.goal)))).stroke(Color.white, style: StrokeStyle(lineWidth: line, lineCap: .round)).rotationEffect(.degrees(-90))
            Text("%\(s.percent)").font(.system(size: size * 0.24, weight: .bold)).foregroundColor(.white)
        }.frame(width: size - line, height: size - line).frame(width: size, height: size)
    }
}
@available(iOS 17.0, *)
struct WaterHomeView: View {
    var s: WaterCardState
    var body: some View {
        VStack(spacing: 6) {
            WaterRing(s: s, size: 76, line: 11)
            Text("\(WaterCardState.liter(s.ml)) / \(WaterCardState.liter(s.goal)) L").font(.system(size: 13, weight: .semibold)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.7)
            HStack(spacing: 5) {
                ForEach(Array(s.sizes.enumerated()), id: \.offset) { _, n in
                    Button(intent: WaterAddIntent(ml: n)) { Text("+" + WaterCardState.short(n)).font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.6).foregroundColor(Color(red: 0.08, green: 0.34, blue: 0.77)).frame(maxWidth: .infinity).frame(height: 30).background(Capsule().fill(.white)) }.buttonStyle(.plain)
                }
            }
        }
    }
}
