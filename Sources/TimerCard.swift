import ActivityKit
import SwiftUI
import UIKit
import WidgetKit

/// Çalışan sayacı kilit ekranı kartına ve ana ekran widget'ına yansıtır. Yönetici: Ali Kıyak
enum TimerCard {
    private static var ud: UserDefaults { .standard }
    static var on: Bool { get { ud.object(forKey: "timCard") as? Bool ?? true } set { ud.set(newValue, forKey: "timCard"); last = ""; sync() } }
    private static var last = "", lastHome = "", lastList: [String] = [], closed = Set<String>()

    static func setUp() {
        TimerHook.go = { start, paired in
            let p = pair()
            if start { if let id = p?.id { Timers.start(id) } }
            else if let t = paired ? Timers.running.first(where: { $0.id == p?.id }) : Timers.running.first { Timers.stop(t.id) }
            sync()
        }
        AppleWx.share()
        TimerHook.pick = { key, start in
            if let t = Timers.list.first(where: { short($0) == key }) { if start { Timers.start(t.id) } else { Timers.stop(t.id) } }
            sync()
        }
        // kadranın yazısı ya da adımı değiştiyse uygulamaya girip çıkınca yenilensin
        for n in [UIApplication.didBecomeActiveNotification, UIApplication.willResignActiveNotification] { NotificationCenter.default.addObserver(forName: n, object: nil, queue: .main) { _ in sync() } }
        sync()
    }
    /// Adı kadranda hep yazacak Yemek sayacı
    static var food: MyTimer? { Timers.list.first { $0.id == ud.string(forKey: "timPair") } ?? Timers.list.first { $0.name.lowercased(with: Locale(identifier: "tr_TR")).contains("yemek") } }
    /// Widget'a bağlı sayaç: seçilen, yoksa adında "yemek" geçen, o da yoksa listenin ilki
    static func pair() -> MyTimer? {
        food ?? Timers.list.first
    }
    /// t: gösterilecek sayaç; çalışıyorsa bitişiyle
    private static func state(_ t: MyTimer?, more: Int) -> TimerCardState {
        var s = TimerCardState()
        guard let t = t else { return s }
        s.name = String(t.name.prefix(24)); s.minutes = t.minutes
        // Yemek sayacı kadranına ayrı bir ad yazıldıysa (Makarna gibi) bağlı sayaçta o görünür
        if t.id == pair()?.id, Gallery.name(Model.shared.d.template) == StepFace.name, let w = Model.shared.d.stepText?.trimmingCharacters(in: .whitespaces), !w.isEmpty { s.name = String(w.prefix(24)) }
        if let e = t.end { s.end = e; s.start = min(e.addingTimeInterval(-Double(t.minutes * 60)), Date()); s.more = more }
        return s
    }
    private static func short(_ t: MyTimer) -> String { String(t.id.prefix(8)) }
    /// Sayaçlarım widget'ının dört yeri: çalışanlar hep görünür, kalan yer listenin sırasıyla dolar; sığmayanlar arkasından gelir (Tek sayaç seçimi için)
    private static func slots() -> [String] {
        let all = Timers.list, run = all.filter { $0.end != nil }, show = Set((run + all.filter { $0.end == nil }).prefix(4).map(\.id))
        return (all.filter { show.contains($0.id) } + all.filter { !show.contains($0.id) }).prefix(TimerLink.slots.count).map { t in
            var s = TimerCardState()
            s.name = String((t.name.isEmpty ? "Sayaç" : t.name).prefix(14)); s.step = short(t); s.minutes = t.minutes
            if let e = t.end { s.end = e; s.start = min(e.addingTimeInterval(-Double(t.minutes * 60)), Date()) }
            return s.packed
        }
    }
    /// Sayaç listesi her değişince çağrılır; aynı durumsa bir şey yapmaz. Model kurulurken de çağrılabildiği için sıraya konur
    static func changed() { DispatchQueue.main.async { sync() } }
    static func sync() {
        let run = Timers.running, home = state(pair(), more: 0), s = state(run.first, more: run.count - 1)
        // widget yalnız bağlı sayacı gösterir
        if home.packed != lastHome {
            lastHome = home.packed
            TimerLink.food.write(home.packed)
            WidgetCenter.shared.reloadTimelines(ofKind: "YemekSayaci")
        }
        let four = slots()
        if four != lastList {
            lastList = four
            for (i, l) in TimerLink.slots.enumerated() { l.write(i < four.count ? four[i] : "") }
            for k in ["Sayaclarim", "TekSayac"] { WidgetCenter.shared.reloadTimelines(ofKind: k) }
        }
        guard s.packed != last else { return }
        last = s.packed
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
    private var four: [TimerCardState] {
        [("Yemek", 2, 1.7), ("Mola", 29, 18.0), ("Çay", 15, 0.0), ("Çamaşır", 90, 89.5)].map { (n: String, m: Int, left: Double) in
            var x = TimerCardState(); x.name = n; x.step = n; x.minutes = m
            if left > 0 { x.end = now.addingTimeInterval(left * 60); x.start = x.end!.addingTimeInterval(-Double(m * 60)) }
            return x
        }
    }
    private func home(_ x: TimerCardState, _ t: Date) -> some View { TimerHomeView(s: x, now: t).padding(14).frame(width: 158, height: 158).background(RoundedRectangle(cornerRadius: 24).fill(.black)) }
    private func way(_ d: Int, _ on: Bool) -> WayCardState { var x = WayCardState(); x.place = "Misket"; x.ready = true; x.on = on; x.dir = d; x.meters = on ? 120 : 0; return x }
    private func car(_ d: Int, _ on: Bool) -> some View { WayHomeView(s: way(d, on)).padding(14).frame(width: 150, height: 150).background(RoundedRectangle(cornerRadius: 24).fill(d == 9 ? WayLook.green : .black)) }
    var body: some View {
        VStack(spacing: 10) {
            TimerListView(list: four, now: now).padding(12).frame(width: 338, height: 158).background(RoundedRectangle(cornerRadius: 24).fill(.black))
            TimerLockView(s: { var x = s(true); x.name = "Yemek"; x.more = 1; return x }(), over: false).background(RoundedRectangle(cornerRadius: 22).fill(.black))
            HStack(spacing: 8) { car(0, false); car(2, true) }
            HStack(spacing: 8) { TimerHomeView(s: four[1], now: now, key: "Mola").padding(14).frame(width: 158, height: 158).background(RoundedRectangle(cornerRadius: 24).fill(.black)); car(9, true) }
            WayLockView(s: way(2, true)).background(RoundedRectangle(cornerRadius: 22).fill(.black))
        }.padding(14).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.gray)
    }
}
