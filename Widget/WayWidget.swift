import ActivityKit
import SwiftUI
import WidgetKit

/// Arabam: park yerine yön gösteren widget ve kilit ekranı kartı. Yönetici: Ali Kıyak
struct WayEntry: TimelineEntry { let date: Date; let state: WayCardState }

struct WayProvider: TimelineProvider {
    static func now() -> WayCardState {
        let ud = UserDefaults.standard
        if let s = TimerLink.way.read() { ud.set(s, forKey: "wayCard") }
        return ud.string(forKey: "wayCard").flatMap { WayCardState(packed: $0) } ?? WayCardState()
    }
    func placeholder(in c: Context) -> WayEntry { WayEntry(date: Date(), state: WayCardState()) }
    func getSnapshot(in c: Context, completion: @escaping (WayEntry) -> Void) { completion(WayEntry(date: Date(), state: Self.now())) }
    func getTimeline(in c: Context, completion: @escaping (Timeline<WayEntry>) -> Void) {
        let s = Self.now()
        var list = [WayEntry(date: Date(), state: s)]
        // uygulama kapanırsa eski ok takılı kalmasın
        if s.on { var idle = s; idle.on = false; idle.dir = 0; idle.meters = 0; list.append(WayEntry(date: Date().addingTimeInterval(300), state: idle)) }
        completion(Timeline(entries: list, policy: .never))
    }
}

struct WayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ArabaYonu", provider: WayProvider()) { e in
            WayHomeView(s: e.state).containerBackground(e.state.on && e.state.dir == 9 ? WayLook.green : .black, for: .widget)
        }
        .configurationDisplayName("Arabam")
        .description("Park ettiğin yerin yönünü gösterir. Yönetici: Ali Kıyak")
        .supportedFamilies([.systemSmall])
    }
}

struct WayLive: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WayCardAttributes.self) { ctx in
            WayLockView(s: ctx.state).activityBackgroundTint(ctx.state.dir == 9 ? WayLook.green : .black).activitySystemActionForegroundColor(.white)
        } dynamicIsland: { ctx in
            let s = ctx.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { WayArrow(dir: s.dir, size: 34) }
                DynamicIslandExpandedRegion(.trailing) { Text(s.far) }
                DynamicIslandExpandedRegion(.bottom) { Text(s.dir == 9 ? "Yaklaştın" : s.word) }
            } compactLeading: { WayArrow(dir: s.dir, size: 20) } compactTrailing: { Text(s.far) } minimal: { WayArrow(dir: s.dir, size: 20) }
        }
    }
}
