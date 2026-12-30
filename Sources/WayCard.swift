import ActivityKit
import CoreLocation
import UIKit
import WidgetKit

/// Arabanın yönünü telefondaki kart ve widget'a yansıtır. Design: Ali Kıyak
enum WayCard {
    private static var ud: UserDefaults { .standard }
    private static var last = "", lastHome = "", homeAt = Date.distantPast, lastDir = -1, cardAt = Date.distantPast, closed = Set<String>()

    static func setUp() {
        WayHook.go = { start in
            if start { if let c = WayFinder.car { if !WayFinder.onWatch { WayFinder.title = c.name }; WayFinder.shared.start(c) } } else { WayFinder.shared.stop() }
        }
        for n in [UIApplication.didBecomeActiveNotification, UIApplication.willResignActiveNotification] { NotificationCenter.default.addObserver(forName: n, object: nil, queue: .main) { _ in refresh() } }
        if let c = WayFinder.car, ud.string(forKey: "wayCarPlace") == nil { named(c.lat, c.lon) }
        refresh()
    }
    /// Park yerinin semt adı
    static func named(_ la: Double, _ lo: Double) {
        refresh()
        Task { @MainActor in
            let l = CLLocation(latitude: la, longitude: lo)
            guard let p = try? await CLGeocoder().reverseGeocodeLocation(l, preferredLocale: Locale(identifier: "tr_TR")).first else { return }
            let s = await SemtFinder.place(p, l).semt
            ud.set(s.isEmpty ? (p.subLocality ?? p.subAdministrativeArea ?? "") : s, forKey: "wayCarPlace")
            refresh()
        }
    }
    static func refresh() { if WayFinder.shared.target == nil { sync(nil, "") } }

    /// Yön sürerken her saniye çağrılır; yalnız değişince ve ölçülü yenilenir
    static func sync(_ target: WayFinder.Place?, _ text: String) {
        var s = WayCardState()
        s.ready = WayFinder.car != nil; s.place = String((ud.string(forKey: "wayCarPlace") ?? "").prefix(24))
        if let t = target { s.name = t.name; s.on = true; s.dir = WayFinder.state; s.meters = WayFinder.meters }
        let now = Date(), turned = s.dir != lastDir || !s.on
        // widget: iOS sık yenilemeyi kısar. Yön değişince ya da 15 saniyede bir
        if s.packed != lastHome, turned && now.timeIntervalSince(homeAt) > 4 || now.timeIntervalSince(homeAt) > 15 || !s.on {
            lastHome = s.packed; homeAt = now
            TimerLink.way.write(s.packed)
            WidgetCenter.shared.reloadTimelines(ofKind: "ArabaYonu")
        }
        let live = Activity<WayCardAttributes>.activities.filter { $0.activityState == .active || $0.activityState == .stale }.filter { !closed.contains($0.id) }
        guard s.on else {
            for a in live { closed.insert(a.id); Task { await a.end(nil, dismissalPolicy: .immediate) } }
            last = ""; lastDir = -1
            return
        }
        guard s.packed != last, turned || now.timeIntervalSince(cardAt) > 3 else { return }
        last = s.packed; lastDir = s.dir; cardAt = now
        let c = ActivityContent(state: s, staleDate: now.addingTimeInterval(300))
        if let a = live.first { Task { await a.update(c) } }
        else if ActivityAuthorizationInfo().areActivitiesEnabled {
            do { _ = try Activity.request(attributes: WayCardAttributes(), content: c) } catch { Model.keepLog("Yön kartı açılmadı: \(error.localizedDescription)") }
        }
    }
}
