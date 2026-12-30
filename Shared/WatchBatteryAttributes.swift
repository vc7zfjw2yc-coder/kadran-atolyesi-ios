import ActivityKit
import Foundation

/// Kilit ekranındaki canlı saat pili (Canlı Etkinlik). Uygulama ve widget birlikte kullanır. Yönetici: Ali Kıyak
struct WatchBatteryAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var level: Int
        var at: Date
        var charging: Bool
    }
    var name: String
}
