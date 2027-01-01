import SwiftUI
import UIKit
import WidgetKit

/// Araç panosu widget'ına bilgi verir. Yönetici: Ali Kıyak
enum CarBoard {
    private static var last = "", calm = "", shown = Date.distantPast
    static var state: CarCardState {
        var s = CarCardState()
        s.name = CarPanel.name.replacingOccurrences(of: "|", with: " ")
        // ay başı hesabını widget kendisi yapar
        if let d = CarCost.data { s.left = d.left; s.km = d.km; s.tl = d.tl; s.fills = d.fills; s.day = d.day }
        let g = CarDays.days; s.test = g[0]; s.cover = g[1]; s.casco = g[2]
        CarCare.pull()
        let c = CarCare.split(CarCare.saved)
        if c.day > 0 || c.km != nil { s.care = c.day; s.careKm = c.km } else { s.care = CarCare.hand }
        s.showCare = CarCare.on; s.liters = CarCare.liters
        return s
    }
    /// Yalnız km değiştiyse en çok 20 dakikada bir yenilenir: iOS bir widget'a günde sınırlı yenileme verir
    static func push() {
        let s = state, p = s.packed
        guard p != last else { return }
        last = p; TimerLink.car.write(p)
        var q = s; q.km = s.km < 0 ? -1 : 0; q.left = 0; q.careKm = nil; q.liters = s.liters == nil ? nil : 0
        guard q.packed != calm || Date().timeIntervalSince(shown) > 1200 else {
            let wait = 1205 - Date().timeIntervalSince(shown)
            if !late { late = true; DispatchQueue.main.asyncAfter(deadline: .now() + wait) { late = false; show() } }
            return
        }
        calm = q.packed; show()
    }
    private static var late = false
    private static func show() { shown = Date(); WidgetCenter.shared.reloadTimelines(ofKind: "AracPanosu") }
    static func listen() {
        push()
        for n in [GunKopru.ad, "com.alikiyak.aracbakim"] + YakitKopru.ad {
            CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, _, _, _ in DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { CarBoard.push() } }, n as CFString, nil, .deliverImmediately)
        }
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { push() } }
    }
}

/// Denetim: widget ekranda nasıl duruyor
struct CarBoardShot: View {
    private func card(_ s: CarCardState, _ wide: Bool) -> some View { CarHomeView(s: s, now: Date(), wide: wide).frame(width: wide ? 338 : 158, height: 158).background(RoundedRectangle(cornerRadius: 24).fill(CarLook.back)) }
    var body: some View {
        let a = CarCardState.sample
        var b = a; b.km = 12_345; b.tl = 104_857; b.fills = 31; b.test = a.day - 2; b.cover = a.day; b.careKm = 3260; b.liters = 3; b.left = 20; b.care = a.day + 300
        let c = CarCardState(packed: a.packed) ?? CarCardState()
        return VStack(spacing: 12) {
            card(c, true); card(b, true); card(CarCardState(), true)
            HStack(spacing: 22) { card(c, false); card(b, false) }
            Text(a.packed == c.packed ? "aynı \(b.packed.utf8.count)" : "FARKLI")
        }.frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(red: 0.3, green: 0.3, blue: 0.42))
    }
}
