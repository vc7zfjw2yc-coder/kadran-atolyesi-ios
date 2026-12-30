import ActivityKit
import SwiftUI
import UIKit
import WidgetKit

/// Kadranlarım, Modlar, Vardiya. Yönetici: Ali Kıyak
struct ShelfEntry: TimelineEntry { let date: Date; let s: FaceShelf; let pics: [Int: UIImage] }

struct ShelfProvider: TimelineProvider {
    private static var dir: URL { FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0] }
    private static func file(_ i: Int) -> URL { dir.appendingPathComponent("raf-\(i).jpg") }
    static func now() -> FaceShelf {
        let ud = UserDefaults.standard
        if let s = TimerLink.shelf.read() { ud.set(s, forKey: "raf") }
        return ud.string(forKey: "raf").flatMap { FaceShelf(packed: $0) } ?? FaceShelf()
    }
    /// Resimler bir kez alınır, sürüm değişene kadar widget'ın yanında durur
    static func pics(_ s: FaceShelf) async -> (list: [Int: UIImage], ok: Bool) {
        let ud = UserDefaults.standard
        var ok = ud.string(forKey: "rafResim") == String(s.version) || s.faces.isEmpty
        if !ok, let got = await FaceDoor.fetch(s), got.count == s.faces.count {
            for (i, d) in got.enumerated() { try? d.write(to: file(i)) }
            ud.set(s.faces.map(\.id), forKey: "rafKim"); ud.set(String(s.version), forKey: "rafResim"); ok = true
        }
        var o: [Int: UIImage] = [:]
        for (i, id) in (ud.array(forKey: "rafKim") as? [Int] ?? []).enumerated() { if let im = UIImage(contentsOfFile: file(i).path) { o[id] = im } }
        return (o, ok)
    }
    func placeholder(in c: Context) -> ShelfEntry { ShelfEntry(date: Date(), s: FaceShelf(), pics: [:]) }
    func getSnapshot(in c: Context, completion: @escaping (ShelfEntry) -> Void) {
        let s = Self.now()
        Task { completion(ShelfEntry(date: Date(), s: s, pics: await Self.pics(s).list)) }
    }
    func getTimeline(in c: Context, completion: @escaping (Timeline<ShelfEntry>) -> Void) {
        let s = Self.now()
        Task {
            let p = await Self.pics(s)
            var l = [ShelfEntry(date: Date(), s: s, pics: p.list)]
            // uygulama yarıda kapanırsa "Gidiyor…" takılı kalmasın
            if s.sending >= 0 { var idle = s; idle.sending = -1; l.append(ShelfEntry(date: Date().addingTimeInterval(240), s: idle, pics: p.list)) }
            completion(Timeline(entries: l, policy: p.ok ? .never : .after(Date().addingTimeInterval(900))))
        }
    }
}
struct ShelfWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Kadranlarim", provider: ShelfProvider()) { e in
            ShelfView(s: e.s, pics: e.pics).padding(12).containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Kadranlarım")
        .description("Seçtiğin dört kadran. Dokununca saate yüklenir. Yönetici: Ali Kıyak")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

struct ModeEntry: TimelineEntry { let date: Date; let s: ModeState }
struct ModeProvider: TimelineProvider {
    static func now() -> ModeState {
        let ud = UserDefaults.standard
        if let s = TimerLink.modes.read() { ud.set(s, forKey: "modlar") }
        return ud.string(forKey: "modlar").flatMap { ModeState(packed: $0) } ?? ModeState()
    }
    func placeholder(in c: Context) -> ModeEntry { ModeEntry(date: Date(), s: ModeState()) }
    func getSnapshot(in c: Context, completion: @escaping (ModeEntry) -> Void) { completion(ModeEntry(date: Date(), s: Self.now())) }
    func getTimeline(in c: Context, completion: @escaping (Timeline<ModeEntry>) -> Void) {
        let s = Self.now(), now = Date()
        var l = [ModeEntry(date: now, s: s)]
        if !s.busy.isEmpty || !s.note.isEmpty { var idle = s; idle.busy = ""; idle.note = ""; l.append(ModeEntry(date: now.addingTimeInterval(60), s: idle)) }
        if let t = s.sleep, t > now.addingTimeInterval(61) { var idle = s; idle.sleep = nil; idle.busy = ""; idle.note = ""; l.append(ModeEntry(date: t, s: idle)) }
        completion(Timeline(entries: l, policy: .never))
    }
}
struct ModeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Modlar", provider: ModeProvider()) { e in
            ModesView(s: e.s, now: e.date).padding(12).containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Modlar")
        .description("Araba, İş ve Uyku. Kadran yüklenmez. Yönetici: Ali Kıyak")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

struct ShiftEntry: TimelineEntry { let date: Date; let list: [ShiftSpan] }
struct ShiftProvider: TimelineProvider {
    static func now() -> [ShiftSpan] {
        let ud = UserDefaults.standard
        if let s = TimerLink.shift.read() { ud.set(s, forKey: "vardiya") }
        return ud.string(forKey: "vardiya").map { ShiftSpan.unpack($0) } ?? []
    }
    func placeholder(in c: Context) -> ShiftEntry { ShiftEntry(date: Date(), list: []) }
    func getSnapshot(in c: Context, completion: @escaping (ShiftEntry) -> Void) {
        let l = Self.now(), now = Date()
        completion(ShiftEntry(date: now, list: l.isEmpty && c.isPreview ? [ShiftSpan(name: "Sabah", start: now.addingTimeInterval(-3600), end: now.addingTimeInterval(12000))] : l))
    }
    func getTimeline(in c: Context, completion: @escaping (Timeline<ShiftEntry>) -> Void) {
        let l = Self.now(), now = Date()
        var t: Set<Date> = [now]
        for s in l where s.end > now {
            if s.start > now { t.insert(s.start) }
            // kalan süre her dakika bir azalır
            var d = s.end
            while d > max(now, s.start), t.count < 700 { t.insert(d); d = d.addingTimeInterval(-60) }
            break
        }
        completion(Timeline(entries: t.sorted().map { ShiftEntry(date: $0, list: l) }, policy: t.count > 1 ? .atEnd : .never))
    }
}
struct ShiftWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Vardiya", provider: ShiftProvider()) { e in
            ShiftHomeView(list: e.list, now: e.date).containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Vardiya sayacı")
        .description("Çıkışa ne kadar kaldığını gösterir. Yönetici: Ali Kıyak")
        .supportedFamilies([.systemSmall])
    }
}
struct ShiftLive: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ShiftCardAttributes.self) { ctx in
            ShiftLockView(s: ctx.state, over: ctx.state.end <= Date()).activityBackgroundTint(.black).activitySystemActionForegroundColor(.white)
        } dynamicIsland: { ctx in
            let e = max(Date(), ctx.state.end)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Image(systemName: "briefcase.fill").foregroundColor(ShiftHomeView.orange) }
                DynamicIslandExpandedRegion(.trailing) { Text(timerInterval: Date()...e, countsDown: true).monospacedDigit().frame(width: 74) }
                DynamicIslandExpandedRegion(.bottom) { Text("Çıkışa kalan") }
            } compactLeading: { Image(systemName: "briefcase.fill").foregroundColor(ShiftHomeView.orange) } compactTrailing: {
                Text(timerInterval: Date()...e, countsDown: true).monospacedDigit().frame(width: 56)
            } minimal: { Image(systemName: "briefcase.fill").foregroundColor(ShiftHomeView.orange) }
        }
    }
}
