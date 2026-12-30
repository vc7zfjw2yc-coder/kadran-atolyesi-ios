import ActivityKit
import SwiftUI
import UIKit
import WidgetKit

/// Çalışan sayacı kilit ekranı kartına ve ana ekran widget'ına yansıtır. Design: Ali Kıyak
enum TimerCard {
    private static var ud: UserDefaults { .standard }
    static var on: Bool { get { ud.object(forKey: "timCard") as? Bool ?? true } set { ud.set(newValue, forKey: "timCard"); last = ""; sync() } }
    private static var last = "", closed = Set<String>()

    static func setUp() {
        TimerHook.go = { start in
            if start { if let id = pick()?.id { Timers.start(id) } } else if let t = Timers.running.first { Timers.stop(t.id) }
            sync()
        }
        // kadranın yazısı ya da adımı değiştiyse uygulamaya girip çıkınca yenilensin
        for n in [UIApplication.didBecomeActiveNotification, UIApplication.willResignActiveNotification] { NotificationCenter.default.addObserver(forName: n, object: nil, queue: .main) { _ in sync() } }
        sync()
    }
    /// Widget'taki Başlat: en son başlatılan sayaç, yoksa listenin ilki
    private static func pick() -> MyTimer? {
        let a = Timers.list
        return a.first { $0.id == ud.string(forKey: "timLast") } ?? a.first
    }
    static func state() -> TimerCardState {
        var s = TimerCardState()
        let run = Timers.running
        guard let t = run.first ?? pick() else { return s }
        s.name = String(t.name.prefix(24)); s.minutes = t.minutes
        // Yemek sayacı kadranı seçiliyse onun yazısı ve adımı
        let d = Model.shared.d
        if Gallery.name(d.template) == StepFace.name {
            let w = (d.stepText ?? StepFace.first).trimmingCharacters(in: .whitespaces)
            if !w.isEmpty { s.name = String(w.prefix(24)) }
        }
        if let e = run.first?.end { s.end = e; s.start = min(e.addingTimeInterval(-Double(t.minutes * 60)), Date()); s.more = run.count - 1 }
        return s
    }
    /// Sayaç listesi her değişince çağrılır; aynı durumsa bir şey yapmaz. Model kurulurken de çağrılabildiği için sıraya konur
    static func changed(_ a: [MyTimer], _ old: [MyTimer]) {
        if let n = a.first(where: { t in t.end != nil && old.first { $0.id == t.id }?.end == nil }) { ud.set(n.id, forKey: "timLast") }
        DispatchQueue.main.async { sync() }
    }
    static func sync() {
        let s = state()
        guard s.packed != last else { return }
        last = s.packed
        TimerLink.write(s.packed)
        WidgetCenter.shared.reloadTimelines(ofKind: "YemekSayaci")
        let live = Activity<TimerCardAttributes>.activities.filter { $0.activityState == .active || $0.activityState == .stale }.filter { !closed.contains($0.id) }
        guard on, let e = s.end else {
            for a in live {
                closed.insert(a.id)
                // kendi bittiyse "Bitti" 2 dakika kalsın, durdurulduysa hemen kalksın
                let end = a.content.state.end ?? Date(), over = end <= Date().addingTimeInterval(2)
                Task { await a.end(ActivityContent(state: a.content.state, staleDate: Date()), dismissalPolicy: over ? .after(Date().addingTimeInterval(120)) : .immediate) }
            }
            return
        }
        let c = ActivityContent(state: s, staleDate: e)
        if let a = live.first { Task { await a.update(c) } }
        else if ActivityAuthorizationInfo().areActivitiesEnabled {
            do { _ = try Activity.request(attributes: TimerCardAttributes(), content: c) } catch { Model.keepLog("Kilit ekranı sayacı açılmadı: \(error.localizedDescription)") }
        }
    }
}

/// Denetim: telefondaki kart ve widget'ın görünüşü (-sayfa telefon)
@available(iOS 17.0, *)
struct TimerCheckView: View {
    private let now = Date()
    private func s(_ q: Bool) -> TimerCardState { var x = TimerCardState(); x.name = "Patates sote"; x.minutes = 5; if q { x.start = now.addingTimeInterval(-100); x.end = now.addingTimeInterval(200) }; return x }
    private func home(_ x: TimerCardState, _ t: Date) -> some View { TimerHomeView(s: x, now: t).padding(14).frame(width: 158, height: 158).background(RoundedRectangle(cornerRadius: 24).fill(.black)) }
    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 18) { home(s(false), now); home(s(true), now) }
            home(s(true), now.addingTimeInterval(300))
            TimerLockView(s: s(true), over: false).background(RoundedRectangle(cornerRadius: 22).fill(.black))
            TimerLockView(s: s(true), over: true).background(RoundedRectangle(cornerRadius: 22).fill(.black))
        }.padding(14).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.gray)
    }
}
