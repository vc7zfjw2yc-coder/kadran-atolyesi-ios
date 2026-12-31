import SwiftUI
import WidgetKit

struct HomeEntry: TimelineEntry { let date: Date; let state: HomeCardState }
struct HomeProvider: TimelineProvider {
    static func now() -> HomeCardState {
        let ud = UserDefaults.standard
        if let s = TimerLink.home.read() { ud.set(s, forKey: "evyolu") }
        return ud.string(forKey: "evyolu").flatMap { HomeCardState(packed: $0) } ?? HomeCardState()
    }
    func placeholder(in c: Context) -> HomeEntry { HomeEntry(date: Date(), state: HomeCardState()) }
    func getSnapshot(in c: Context, completion: @escaping (HomeEntry) -> Void) { completion(HomeEntry(date: Date(), state: Self.now())) }
    func getTimeline(in c: Context, completion: @escaping (Timeline<HomeEntry>) -> Void) {
        let s = Self.now()
        var l = [HomeEntry(date: Date(), state: s)], idle = s
        idle.on = false; idle.busy = false; idle.at = nil; idle.note = ""
        // uygulama kapanırsa eski saat takılı kalmasın; "ev uzak değil" gibi yazılar da bir dakikada gider
        if s.on, let t = s.at { l.append(HomeEntry(date: max(Date(), t).addingTimeInterval(1200), state: idle)) }
        else if s.busy || !s.note.isEmpty { l.append(HomeEntry(date: Date().addingTimeInterval(90), state: idle)) }
        completion(Timeline(entries: l, policy: .never))
    }
}
/// Yönetici: Ali Kıyak
struct HomeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "EveVaris", provider: HomeProvider()) { e in
            HomeHomeView(s: e.state).containerBackground(for: .widget) { LinearGradient(colors: [Color(red: 0.05, green: 0.36, blue: 0.40), Color(red: 0.02, green: 0.15, blue: 0.19)], startPoint: .top, endPoint: .bottom) }
        }
        .configurationDisplayName("Eve varış")
        .description("Basınca saatte eve kaç dakika kaldığı yazar. Yönetici: Ali Kıyak")
        .supportedFamilies([.systemSmall])
    }
}
