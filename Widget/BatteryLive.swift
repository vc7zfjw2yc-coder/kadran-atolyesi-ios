import ActivityKit
import WidgetKit
import SwiftUI

/// Kilit ekranında saat pili. Yönetici: Ali Kıyak
struct BatteryLive: Widget {
    static func color(_ v: Int) -> Color { v < 20 ? .red : (v < 40 ? .orange : Color(red: 0.3, green: 0.9, blue: 0.45)) }
    static func symbol(_ v: Int) -> String { v >= 88 ? "battery.100" : v >= 63 ? "battery.75" : v >= 38 ? "battery.50" : v >= 13 ? "battery.25" : "battery.0" }
    static func hm(_ d: Date) -> String { let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "HH:mm"; return f.string(from: d) }

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WatchBatteryAttributes.self) { ctx in
            let s = ctx.state
            HStack(spacing: 14) {
                Image(systemName: "applewatch").font(.system(size: 26)).foregroundColor(.white)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(ctx.attributes.name).font(.subheadline.weight(.semibold)).foregroundColor(.white)
                        Spacer()
                        Text("%\(s.level)").font(.system(size: 24, weight: .bold, design: .rounded)).foregroundColor(BatteryLive.color(s.level))
                        Image(systemName: s.charging ? "battery.100.bolt" : BatteryLive.symbol(s.level)).foregroundColor(BatteryLive.color(s.level))
                    }
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.18))
                            Capsule().fill(BatteryLive.color(s.level)).frame(width: g.size.width * CGFloat(s.level) / 100)
                        }
                    }.frame(height: 7)
                    Text("Son okuma \(BatteryLive.hm(s.at))").font(.caption2).foregroundColor(.gray)
                }
            }
            .padding(16)
            .activityBackgroundTint(Color(white: 0.08))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { ctx in
            let s = ctx.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Image(systemName: "applewatch") }
                DynamicIslandExpandedRegion(.trailing) { Text("%\(s.level)").foregroundColor(BatteryLive.color(s.level)) }
                DynamicIslandExpandedRegion(.bottom) { Text("Son okuma \(BatteryLive.hm(s.at))").font(.caption2) }
            } compactLeading: {
                Image(systemName: "applewatch")
            } compactTrailing: {
                Text("\(s.level)").foregroundColor(BatteryLive.color(s.level))
            } minimal: {
                Text("\(s.level)").foregroundColor(BatteryLive.color(s.level))
            }
        }
    }
}
