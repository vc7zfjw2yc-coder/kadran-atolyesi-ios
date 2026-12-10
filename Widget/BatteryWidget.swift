import WidgetKit
import SwiftUI

/// Saatin pili: uygulama saatten pili okuyunca ortak klasöre yazar, widget buradan gösterir.
/// Ortak klasöre (App Group) izin yoksa "Uygulamayı aç" yazar. Design: Ali Kıyak
enum Shared {
    static let group = "group.com.alikiyak.kadranatolyesi"
    static var d: UserDefaults? { UserDefaults(suiteName: group) }
}

struct BatEntry: TimelineEntry {
    let date: Date
    let level: Int?      // nil: hiç okunmadı ya da ortak klasör yok
    let at: Date?
    let name: String
}

struct BatProvider: TimelineProvider {
    static func read() -> BatEntry {
        let d = Shared.d
        let v = d?.object(forKey: "watchBat") as? Int
        return BatEntry(date: Date(), level: v, at: d?.object(forKey: "watchBatAt") as? Date, name: d?.string(forKey: "watchName") ?? "Saat")
    }
    func placeholder(in context: Context) -> BatEntry { BatEntry(date: Date(), level: 76, at: Date(), name: "Ks Pro") }
    func getSnapshot(in context: Context, completion: @escaping (BatEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : BatProvider.read())
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<BatEntry>) -> Void) {
        completion(Timeline(entries: [BatProvider.read()], policy: .after(Date().addingTimeInterval(15 * 60))))
    }
}

struct BatView: View {
    @Environment(\.widgetFamily) var family
    let e: BatEntry
    var color: Color {
        guard let v = e.level else { return .gray }
        return v < 20 ? .red : (v < 40 ? .orange : Color(red: 0.3, green: 0.9, blue: 0.45))
    }
    var symbol: String {
        guard let v = e.level else { return "battery.0" }
        return v >= 88 ? "battery.100" : v >= 63 ? "battery.75" : v >= 38 ? "battery.50" : v >= 13 ? "battery.25" : "battery.0"
    }
    var ago: String {
        guard let t = e.at else { return "" }
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = Calendar.current.isDateInToday(t) ? "HH:mm" : "d MMM HH:mm"
        return f.string(from: t)
    }
    var pct: String { e.level.map { "%\($0)" } ?? "—" }

    var body: some View {
        switch family {
        case .accessoryInline:
            Label("Saat \(pct)", systemImage: symbol)
        case .accessoryCircular:
            Gauge(value: Double(e.level ?? 0), in: 0...100) {
                Image(systemName: "applewatch")
            } currentValueLabel: { Text(e.level.map { "\($0)" } ?? "—") }
            .gaugeStyle(.accessoryCircular)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Label(e.name, systemImage: "applewatch").font(.headline).lineLimit(1)
                Text(pct).font(.system(size: 22, weight: .semibold))
                if !ago.isEmpty { Text(ago).font(.caption2) }
            }
        default:
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "applewatch").font(.title3)
                    Spacer()
                    Image(systemName: symbol).font(.title3).foregroundColor(color)
                }
                Spacer(minLength: 0)
                Text(pct).font(.system(size: 40, weight: .semibold, design: .rounded)).foregroundColor(.white)
                if e.level == nil {
                    Text("Uygulamayı aç, saat pilini okusun").font(.caption2).foregroundColor(.gray).lineLimit(2)
                } else {
                    Text(e.name).font(.caption.weight(.semibold)).foregroundColor(.white).lineLimit(1)
                    Label(ago, systemImage: "clock").font(.system(size: 10, weight: .medium)).foregroundColor(.gray)
                }
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.15))
                        Capsule().fill(color).frame(width: g.size.width * CGFloat(e.level ?? 0) / 100)
                    }
                }.frame(height: 6)
            }
        }
    }
}

struct BatteryWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SaatPili", provider: BatProvider()) { e in
            if #available(iOS 17.0, *) {
                BatView(e: e).containerBackground(for: .widget) { Color(white: 0.08) }
            } else {
                BatView(e: e).padding().background(Color(white: 0.08))
            }
        }
        .configurationDisplayName("Saat pili")
        .description("Kieslect saatinin pili (uygulamanın en son okuduğu). Design: Ali Kıyak")
        .supportedFamilies([.systemSmall, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
