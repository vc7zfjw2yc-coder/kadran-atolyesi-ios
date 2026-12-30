import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// Yemek sayacı: ana ekran widget'ı ve kilit ekranı kartı. Yönetici: Ali Kıyak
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
        .description("Çalışan sayacın geri sayar. Yönetici: Ali Kıyak")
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
        let l = Array(Self.now().prefix(4)); completion(TimerListEntry(date: Date(), list: l.isEmpty && c.isPreview ? Self.sample : l))
    }
    func getTimeline(in c: Context, completion: @escaping (Timeline<TimerListEntry>) -> Void) {
        completion(Self.line(Array(Self.now().prefix(4))))
    }
    static func line(_ l: [TimerCardState]) -> Timeline<TimerListEntry> {
        let now = Date()
        // çalışan her sayacın halkası 40 adımda azalır, "Bitti" bir dakika kalır
        var times: Set<Date> = []
        for s in l {
            guard let a = s.start, let e = s.end, e.addingTimeInterval(60) > now else { continue }
            let step = max(5, e.timeIntervalSince(a) / 40)
            var t = a.addingTimeInterval(step)
            while t < e { times.insert(t); t = t.addingTimeInterval(step) }
            times.insert(e); times.insert(e.addingTimeInterval(60))
        }
        return Timeline(entries: ([now] + times.filter { $0 > now }.sorted()).map { TimerListEntry(date: $0, list: l) }, policy: .never)
    }
}

struct TimerListWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Sayaclarim", provider: TimerListProvider()) { e in
            TimerListView(list: e.list, now: e.date).padding(12).containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Sayaçlarım")
        .description("Dört sayaç yan yana, dokununca başlar. Yönetici: Ali Kıyak")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

/// Tek sayaç: karta basılı tutup hangi sayacı göstereceği seçilir
struct TimerNames: DynamicOptionsProvider {
    func results() async throws -> [String] { TimerListProvider.now().map(\.name) }
}
struct TimerPickConfig: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Tek sayaç"
    static var description = IntentDescription("Kartta hangi sayaç görünsün")
    @Parameter(title: "Sayaç", optionsProvider: TimerNames()) var name: String?
}
struct TimerOneProvider: AppIntentTimelineProvider {
    /// Seçilen sayaç; seçilmediyse Yemek'ten başka ilk sayaç (Yemek'in kendi kartı var)
    private func pick(_ c: TimerPickConfig) -> [TimerCardState] {
        let l = TimerListProvider.now()
        let s = l.first { $0.name == c.name } ?? l.first { !$0.name.lowercased(with: Locale(identifier: "tr_TR")).contains("yemek") } ?? l.first
        return s.map { [$0] } ?? []
    }
    func placeholder(in c: Context) -> TimerListEntry { TimerListEntry(date: Date(), list: [TimerListProvider.sample[1]]) }
    func snapshot(for i: TimerPickConfig, in c: Context) async -> TimerListEntry {
        let l = pick(i); return TimerListEntry(date: Date(), list: l.isEmpty && c.isPreview ? [TimerListProvider.sample[1]] : l)
    }
    func timeline(for i: TimerPickConfig, in c: Context) async -> Timeline<TimerListEntry> { TimerListProvider.line(pick(i)) }
}
struct TimerOneWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "TekSayac", intent: TimerPickConfig.self, provider: TimerOneProvider()) { e in
            Group {
                if let s = e.list.first { TimerHomeView(s: s, now: e.date, key: s.step) }
                else { Text("Uygulamayı bir kez aç, sayaçların buraya gelir.").font(.system(size: 13)).foregroundColor(TimerLook.gray).multilineTextAlignment(.center) }
            }.containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Tek sayaç")
        .description("Mola, Çay ya da başka bir sayaç. Basılı tutup Düzenle'den seç. Yönetici: Ali Kıyak")
        .supportedFamilies([.systemSmall])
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
