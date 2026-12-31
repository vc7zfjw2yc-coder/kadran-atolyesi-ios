import SwiftUI
import WidgetKit

struct WaterEntry: TimelineEntry { let date: Date; let state: WaterCardState }
struct WaterProvider: TimelineProvider {
    static func now() -> WaterCardState {
        let ud = UserDefaults.standard
        if let s = TimerLink.water.read() { ud.set(s, forKey: "suhalka") }
        return ud.string(forKey: "suhalka").flatMap { WaterCardState(packed: $0) } ?? WaterCardState()
    }
    private static func at(_ d: Date) -> WaterCardState { var s = now(); let n = WaterCardState.dayNo(d); if s.day != n { s.ml = 0; s.day = n }; return s }
    func placeholder(in c: Context) -> WaterEntry { WaterEntry(date: Date(), state: WaterCardState()) }
    func getSnapshot(in c: Context, completion: @escaping (WaterEntry) -> Void) { completion(WaterEntry(date: Date(), state: Self.at(Date()))) }
    func getTimeline(in c: Context, completion: @escaping (Timeline<WaterEntry>) -> Void) {
        let mid = Calendar.current.startOfDay(for: Date()).addingTimeInterval(86400 + 5)
        completion(Timeline(entries: [WaterEntry(date: Date(), state: Self.at(Date())), WaterEntry(date: mid, state: Self.at(mid))], policy: .atEnd))
    }
}
/// Yönetici: Ali Kıyak
struct WaterWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SuHalkasi", provider: WaterProvider()) { e in
            WaterHomeView(s: e.state).containerBackground(for: .widget) { LinearGradient(colors: [Color(red: 0.11, green: 0.41, blue: 0.88), Color(red: 0.06, green: 0.28, blue: 0.66)], startPoint: .top, endPoint: .bottom) }
        }
        .configurationDisplayName("Su halkası")
        .description("İçtiğin suyu ekle, saatteki halka da dolsun. Yönetici: Ali Kıyak")
        .supportedFamilies([.systemSmall])
    }
}
