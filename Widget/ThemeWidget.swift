import SwiftUI
import UIKit
import WidgetKit

struct ThemeEntry: TimelineEntry { let date: Date; let theme: Int; let alarm: String; let data: ThemeData }
struct ThemeProvider: TimelineProvider {
    private static func pick() -> (Int, String) {
        let ud = UserDefaults.standard
        if let s = ThemeCard.link.read(), !s.isEmpty { ud.set(s, forKey: "tema") }
        let p = (ud.string(forKey: "tema") ?? "3|Yok").components(separatedBy: "|")
        return (p.first.flatMap { Int($0) } ?? 3, p.count > 1 ? p[1] : "Yok")
    }
    private static func power() async -> Int? {
        await MainActor.run { UIDevice.current.isBatteryMonitoringEnabled = true; let l = UIDevice.current.batteryLevel; return l < 0 ? nil : Int((l * 100).rounded()) }
    }
    func placeholder(in c: Context) -> ThemeEntry { ThemeEntry(date: Date(), theme: 3, alarm: "07:55", data: .sample) }
    func getSnapshot(in c: Context, completion: @escaping (ThemeEntry) -> Void) {
        let p = Self.pick()
        completion(ThemeEntry(date: Date(), theme: p.0, alarm: p.1, data: .sample))
    }
    func getTimeline(in c: Context, completion: @escaping (Timeline<ThemeEntry>) -> Void) {
        Task {
            let w = await Provider.load(), b = await Self.power(), p = Self.pick(), now = Date()
            var d = ThemeData()
            d.city = w.city; d.temp = w.temp; d.hi = w.hi; d.lo = w.lo; d.icon = ThemeData.icon(w.code, w.day); d.word = Wx.name(w.code); d.battery = b; d.at = now; d.ok = w.ok
            d.days = w.days.map { ($0.name, ThemeData.icon($0.code, true), $0.hi) }
            // gece yarısı tarih değişsin
            let next = min(now.addingTimeInterval(w.ok ? 1800 : 600), Calendar.current.startOfDay(for: now.addingTimeInterval(86400)).addingTimeInterval(1))
            completion(Timeline(entries: [ThemeEntry(date: now, theme: p.0, alarm: p.1, data: d)], policy: .after(next)))
        }
    }
}
/// Ortak temanın ana ekran widget'ı; Ortak tema sayfasında seçilen temaya kendisi geçer. Yönetici: Ali Kıyak
struct ThemeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "OrtakTema", provider: ThemeProvider()) { e in
            ThemeCard(theme: e.theme, alarm: e.alarm, data: e.data).containerBackground(for: .widget) { Color.black }
        }
        .configurationDisplayName("Ortak tema")
        .description("Saatteki temanın aynısı: saat, tarih ve hava. Yönetici: Ali Kıyak")
        .supportedFamilies([.systemLarge])
        .contentMarginsDisabled()
    }
}
