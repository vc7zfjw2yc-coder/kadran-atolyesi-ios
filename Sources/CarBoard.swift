import SwiftUI
import UIKit
import WidgetKit

/// Araç panosu widget'ına bilgi verir. Yönetici: Ali Kıyak
enum CarBoard {
    private static var last = "", calm = "", shown = Date.distantPast
    static var state: CarCardState {
        var s = CarCardState()
        let plate = CarPanel.plate
        s.name = (plate.isEmpty ? CarPanel.name : "#" + plate).replacingOccurrences(of: "|", with: " ")
        // ay başı hesabını widget kendisi yapar
        if let d = CarCost.data { s.left = d.left; s.km = d.km; s.tl = d.tl; s.fills = d.fills; s.day = d.day }
        let g = CarDays.days; s.test = g[0]; s.cover = g[1]; s.casco = g[2]
        CarCare.pull()
        let c = CarCare.split(CarCare.saved)
        if c.day > 0 || c.km != nil { s.care = c.day; s.careKm = c.km } else { s.care = CarCare.hand }
        s.showCare = CarCare.on; s.liters = CarCare.liters
        if CarPanel.own != nil { s.pic = CarPanel.rev; s.port = port }
        return s
    }
    /// Yalnız km değiştiyse en çok 20 dakikada bir yenilenir: iOS bir widget'a günde sınırlı yenileme verir
    static func push() { send(); sendPicture() }

    // MARK: araba resmi: 45 saniyelik kapıdan bir kez widget'a geçer
    private static let door = FaceDoor()
    private static var port = 0, tried = (rev: -1, at: Date.distantPast)
    private static func sendPicture() {
        let rev = CarPanel.rev, ud = UserDefaults.standard
        guard let im = CarPanel.own, rev > 0, ud.integer(forKey: "aracResimGitti") != rev else { return }
        guard tried.rev != rev || Date().timeIntervalSince(tried.at) > 600 else { return }
        tried = (rev, Date())
        let k: CGFloat = min(1, 380 / max(im.size.width, im.size.height))
        let z = CGSize(width: im.size.width * k, height: im.size.height * k), f = UIGraphicsImageRendererFormat.default()
        f.scale = 1; f.opaque = false
        let d = UIGraphicsImageRenderer(size: z, format: f).pngData { _ in im.draw(in: CGRect(origin: .zero, size: z)) }
        door.served = { v in DispatchQueue.main.async { ud.set(Int(v), forKey: "aracResimGitti") } }
        door.open(UInt32(rev), [d]) { p in
            DispatchQueue.main.async {
                guard p > 0 else { return }
                port = Int(p); send()
                DispatchQueue.main.asyncAfter(deadline: .now() + 45) {
                    guard port == Int(p), tried.rev == rev else { return }
                    door.close(); port = 0
                    // kapı kapandı: widget yenilenmeden yazı düzeltilir
                    let s = state; last = s.packed; calm = quiet(s); TimerLink.car.write(last)
                }
            }
        }
    }
    private static func quiet(_ s: CarCardState) -> String {
        var q = s
        q.km = s.km < 0 ? -1 : 0; q.left = 0; q.careKm = nil; q.liters = s.liters == nil ? nil : 0
        return q.packed
    }
    private static func send() {
        let s = state, p = s.packed
        guard p != last else { return }
        last = p; TimerLink.car.write(p)
        let q = quiet(s)
        guard q != calm || Date().timeIntervalSince(shown) > 1200 else {
            let wait = 1205 - Date().timeIntervalSince(shown)
            if !late { late = true; DispatchQueue.main.asyncAfter(deadline: .now() + wait) { late = false; show() } }
            return
        }
        calm = q; show()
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
        var a = CarCardState.sample; a.name = "#06 ABC 123"
        var b = a; b.name = "#34 WWW 8888"; b.km = 12_345; b.tl = 104_857; b.fills = 31; b.test = a.day - 2; b.cover = a.day; b.careKm = 3260; b.liters = 3; b.left = 20; b.care = a.day + 300
        let c = CarCardState(packed: a.packed) ?? CarCardState()
        return VStack(spacing: 12) {
            card(c, true); card(b, true); card(CarCardState(), true)
            HStack(spacing: 22) { card(c, false); card(b, false) }
            Text(a.packed == c.packed ? "aynı \(b.packed.utf8.count)" : "FARKLI")
        }.frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(red: 0.3, green: 0.3, blue: 0.42))
    }
}
