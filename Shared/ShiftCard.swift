import ActivityKit
import SwiftUI

/// Kilit ekranındaki vardiya kartı. Yönetici: Ali Kıyak
struct ShiftCardAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable { var name: String, start: Date, end: Date }
    var kind = 0
}

struct ShiftLockView: View {
    var s: ShiftCardAttributes.ContentState, over: Bool
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "briefcase.fill").font(.system(size: 26)).foregroundColor(ShiftHomeView.orange).frame(width: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(over ? "Vardiya bitti" : "Çıkışa").font(.system(size: 15, weight: .semibold)).foregroundColor(ShiftHomeView.orange)
                if !over { Text(timerInterval: min(s.start, s.end.addingTimeInterval(-1))...s.end, countsDown: true).font(.system(size: 30, weight: .medium)).monospacedDigit().foregroundColor(.white) }
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 3) {
                Text(s.name).font(.system(size: 15)).foregroundColor(.white).lineLimit(1)
                Text("Bitiş " + TimerLook.hm(s.end)).font(.system(size: 13)).foregroundColor(TimerLook.gray)
            }
        }.padding(16)
    }
}
