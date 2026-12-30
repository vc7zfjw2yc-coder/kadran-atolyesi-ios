import ActivityKit
import SwiftUI
import WidgetKit

/// Yemek sayacı: ana ekran widget'ı ve kilit ekranı kartı. Design: Ali Kıyak
struct TimerEntry: TimelineEntry { let date: Date; let state: TimerCardState }

struct TimerProvider: TimelineProvider {
    /// Uygulamanın bıraktığı son sayaç; uygulama kapalıysa saklanan
    static func now() -> TimerCardState {
        let ud = UserDefaults.standard
        if let s = TimerLink.food.read() { ud.set(s, forKey: "timerCard") }
        return ud.string(forKey: "timerCard").flatMap { TimerCardState(packed: $0) } ?? TimerCardState()
    }
    func placeholder(in c: Context) -> TimerEntry { TimerEntry(date: Date(), state: TimerCardState()) }
    func getSnapshot(in c: Context, completion: @escaping (TimerEntry) -> Void) { completion(TimerEntry(date: Date(), state: Self.now())) }
    func getTimeline(in c: Context, completion: @escaping (Timeline<TimerEntry>) -> Void) {
        var s = Self.now()
        let now = Date()
        guard let a = s.start, let e = s.end, e.addingTimeInterval(60) > now else {
            s.start = nil; s.end = nil
            completion(Timeline(entries: [TimerEntry(date: now, state: s)], policy: .never)); return
        }
        // halka 60 adımda azalır, rakamları iOS kendi sayar
        var list = [TimerEntry(date: now, state: s)]
        let step = max(5, e.timeIntervalSince(a) / 60)
        var t = a.addingTimeInterval(step)
        while t < e { if t > now { list.append(TimerEntry(date: t, state: s)) }; t = t.addingTimeInterval(step) }
        if e > now { list.append(TimerEntry(date: e, state: s)) }
        var idle = s; idle.start = nil; idle.end = nil
        list.append(TimerEntry(date: e.addingTimeInterval(60), state: idle))
        completion(Timeline(entries: list, policy: .never))
    }
}

struct TimerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "YemekSayaci", provider: TimerProvider()) { e in
            TimerHomeView(s: e.state, now: e.date).containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Yemek sayacı")
        .description("Çalışan sayacın geri sayar. Design: Ali Kıyak")
        .supportedFamilies([.systemSmall])
    }
}

struct TimerListEntry: TimelineEntry { let date: Date; let list: [TimerCardState] }

struct TimerListProvider: TimelineProvider {
    static func now() -> [TimerCardState] {
        let ud = UserDefaults.standard
        return TimerLink.slots.enumerated().compactMap { i, l in
            if let s = l.read() { ud.set(s, forKey: "timerSlot\(i)") }
            return ud.string(forKey: "timerSlot\(i)").flatMap { TimerCardState(packed: $0) }
        }
    }
    /// Widget seçilirken görünen örnek
    static var sample: [TimerCardState] {
        [("Yemek", 10), ("Mola", 30), ("Çay", 15), ("Çamaşır", 90)].map { n, m in var s = TimerCardState(); s.name = n; s.step = n; s.minutes = m; return s }
    }
    func placeholder(in c: Context) -> TimerListEntry { TimerListEntry(date: Date(), list: Self.sample) }
    func getSnapshot(in c: Context, completion: @escaping (TimerListEntry) -> Void) {
        let l = Self.now(); completion(TimerListEntry(date: Date(), list: l.isEmpty && c.isPreview ? Self.sample : l))
    }
    func getTimeline(in c: Context, completion: @escaping (Timeline<TimerListEntry>) -> Void) {
        let l = Self.now(), now = Date()
        // çalışan her sayacın halkası 40 adımda azalır, "Bitti" bir dakika kalır
        var times: Set<Date> = []
        for s in l {
            guard let a = s.start, let e = s.end, e.addingTimeInterval(60) > now else { continue }
            let step = max(5, e.timeIntervalSince(a) / 40)
            var t = a.addingTimeInterval(step)
            while t < e { times.insert(t); t = t.addingTimeInterval(step) }
            times.insert(e); times.insert(e.addingTimeInterval(60))
        }
        completion(Timeline(entries: ([now] + times.filter { $0 > now }.sorted()).map { TimerListEntry(date: $0, list: l) }, policy: .never))
    }
}

struct TimerListWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Sayaclarim", provider: TimerListProvider()) { e in
            TimerListView(list: e.list, now: e.date).padding(12).containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Sayaçlarım")
        .description("Dört sayaç yan yana, dokununca başlar. Design: Ali Kıyak")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

struct TimerLive: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerCardAttributes.self) { ctx in
            TimerLockView(s: ctx.state, over: ctx.isStale || (ctx.state.end ?? .distantPast) <= Date())
                .activityBackgroundTint(.black).activitySystemActionForegroundColor(.white)
        } dynamicIsland: { ctx in
            let s = ctx.state, e = max(Date(), s.end ?? Date())
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Image(systemName: "timer").foregroundColor(TimerLook.violet) }
                DynamicIslandExpandedRegion(.trailing) { Text(timerInterval: Date()...e, countsDown: true).monospacedDigit().frame(width: 60) }
                DynamicIslandExpandedRegion(.bottom) { Text(s.name) }
            } compactLeading: { Image(systemName: "timer").foregroundColor(TimerLook.violet) } compactTrailing: {
                Text(timerInterval: Date()...e, countsDown: true).monospacedDigit().frame(width: 44)
            } minimal: { Image(systemName: "timer").foregroundColor(TimerLook.violet) }
        }
    }
}
