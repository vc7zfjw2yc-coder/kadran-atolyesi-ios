import SwiftUI
import WidgetKit

struct CarEntry: TimelineEntry { let date: Date; let state: CarCardState }
struct CarProvider: TimelineProvider {
    static func now() -> CarCardState {
        let ud = UserDefaults.standard
        if let s = TimerLink.car.read() { ud.set(s, forKey: "aracpano") }
        return ud.string(forKey: "aracpano").flatMap { CarCardState(packed: $0) } ?? CarCardState()
    }
    func placeholder(in c: Context) -> CarEntry { CarEntry(date: Date(), state: .sample) }
    func getSnapshot(in c: Context, completion: @escaping (CarEntry) -> Void) { let s = Self.now(); completion(CarEntry(date: Date(), state: c.isPreview && s.km < 0 ? .sample : s)) }
    func getTimeline(in c: Context, completion: @escaping (Timeline<CarEntry>) -> Void) {
        Task {
            let s = Self.now()
            await CarLook.pull(s)
            completion(Self.line(s))
        }
    }
    /// Kalan günler her gece kendiliğinden azalır
    private static func line(_ s: CarCardState) -> Timeline<CarEntry> {
        let cal = Calendar.current, z = cal.startOfDay(for: Date())
        let nights = (1...7).compactMap { cal.date(byAdding: .day, value: $0, to: z) }.map { CarEntry(date: $0.addingTimeInterval(5), state: s) }
        return Timeline(entries: [CarEntry(date: Date(), state: s)] + nights, policy: .atEnd)
    }
}
struct CarEntryView: View {
    @Environment(\.widgetFamily) private var family
    var e: CarEntry
    var body: some View { CarHomeView(s: e.state, now: e.date, wide: family == .systemMedium).containerBackground(CarLook.back, for: .widget) }
}
/// Yönetici: Ali Kıyak
struct CarWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AracPanosu", provider: CarProvider()) { e in CarEntryView(e: e) }
            .configurationDisplayName("Araç panosu")
            .description("Kalan yol, bu ayın masrafı, muayene, sigorta ve bakım. Yönetici: Ali Kıyak")
            .supportedFamilies([.systemMedium, .systemSmall])
            .contentMarginsDisabled()
    }
}
