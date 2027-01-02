import SwiftUI
import UIKit

/// Uygulamanın ekranı PC penceresinde: telefon, uygulama açıkken görüntüyü şifreli yollar; PC'deki fare ve klavye uygulamaya dokunuş ve yazı
/// olarak işlenir. Yalnız bu uygulamanın kendi ekranı görünür, telefonun geri kalanı görünmez. Yönetici: Ali Kıyak
final class PcEkran {
    static let shared = PcEkran()
    /// Telefondan giden görüntü ve PC'den gelen hareket; ikisi de sunucuda saklanmaz
    static let ek = "/e", girisEk = "/f"
    private let ud = UserDefaults.standard
    private weak var hat: Mqtt?
    private var key: PanoAnahtar?
    private var seen = Date.distantPast, timer: Timer?, frame: UInt32 = 0, acked: UInt32 = 0, sentAt = Date.distantPast
    private var last = Data(), lastInput: [String: Int] = [:], asked = false, quick = Date.distantPast
    private let touch = Dokunus()
    private init() {}
    var izin: Bool { get { ud.bool(forKey: "pcEkranIzin") } set { ud.set(newValue, forKey: "pcEkranIzin") } }

    // MARK: PC'den gelen

    /// {o: oturum, n: sıra, a: gösterilen son görüntü, h: hareketler}
    func got(_ d: Data, _ m: Mqtt, _ k: PanoAnahtar) {
        guard let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any], let s = o["o"] as? String, let n = (o["n"] as? NSNumber)?.intValue, n > (lastInput[s] ?? 0) else { return }
        if lastInput.count > 6 { lastInput = [:] }
        lastInput[s] = n
        guard UIApplication.shared.applicationState == .active else { return }
        guard izin else { ask(); return }
        let first = Date().timeIntervalSince(seen) > 10
        // iki sunucudan hangisinden önce gelirse görüntü oradan gider
        hat = m; key = k; seen = Date()
        if first { last = Data(); frame = 0; acked = 0; start() }
        if let a = (o["a"] as? NSNumber)?.uint32Value { acked = max(acked, a) }
        for h in o["h"] as? [[Any]] ?? [] { act(h) }
    }
    private func ask() {
        guard !asked else { return }
        asked = true
        let s = UIAlertController(title: "Ekran PC'de açılsın mı?", message: "Kadran Atölyesi açıkken ekranı PC penceresinde görünür ve oradan kullanılır. Görüntü şifreli gider, yalnız bu uygulama görünür.", preferredStyle: .alert)
        s.addAction(UIAlertAction(title: "Hayır", style: .cancel))
        s.addAction(UIAlertAction(title: "Aç", style: .default) { _ in self.izin = true })
        var v = Dokunus.window?.rootViewController
        while let p = v?.presentedViewController, !p.isBeingDismissed { v = p }
        v?.present(s, animated: true)
    }
    private func act(_ h: [Any]) {
        func f(_ i: Int) -> CGFloat { i < h.count ? CGFloat((h[i] as? NSNumber)?.doubleValue ?? 0) : 0 }
        quick = Date()
        guard let w = Dokunus.window, let t = h.first as? String else { return }
        let p = CGPoint(x: f(1) * w.bounds.width, y: f(2) * w.bounds.height)
        switch t {
        case "b": touch.down(p)
        case "g": touch.move(p)
        case "s": touch.up(p)
        case "t": touch.tap(p)
        // tekerlek: parmakla kaydırma gibi
        case "k": touch.scroll(p, CGVector(dx: f(3) * w.bounds.width, dy: f(4) * w.bounds.height))
        case "y": if h.count > 1, let s = h[1] as? String { Dokunus.type(s) }
        default: break
        }
    }

    // MARK: görüntü

    private func start() {
        timer?.invalidate()
        UIApplication.shared.isIdleTimerDisabled = true
        let z = Timer(timeInterval: 0.12, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(z, forMode: .common)
        timer = z
    }
    private func stop() {
        timer?.invalidate(); timer = nil
        UIApplication.shared.isIdleTimerDisabled = false
    }
    private func tick() {
        guard Date().timeIntervalSince(seen) < 10, UIApplication.shared.applicationState == .active, let m = hat, m.bagli, let k = key else { stop(); return }
        let past = Date().timeIntervalSince(sentAt)
        // PC öncekini göstermeden yenisi gitmez, ağ yavaşsa görüntü birikmez; hareket yokken seyrek bakılır
        guard acked >= frame || past > 2, past > (Date().timeIntervalSince(quick) < 4 ? 0.1 : 0.9) else { return }
        guard let j = PcEkran.shot() else { return }
        // görüntü değişmediyse arada bir boş haber: PC telefonun orada olduğunu bilsin
        let same = j == last
        if same, past < 4 { return }
        last = j
        frame += 1
        var d = withUnsafeBytes(of: frame.bigEndian) { Data($0) }
        if !same { d.append(j) }
        sentAt = Date()
        if let c = k.kapat(d, PcEkran.ek) { m.yayinla(k.konu + PcEkran.ek, c, sakla: false) }
    }
    static func shot() -> Data? {
        guard let w = Dokunus.window else { return nil }
        let f = UIGraphicsImageRendererFormat(); f.scale = 1.6; f.opaque = true
        let all = Dokunus.windows
        return UIGraphicsImageRenderer(size: w.bounds.size, format: f).image { _ in
            for x in all { x.drawHierarchy(in: x.frame, afterScreenUpdates: false) }
        }.jpegData(compressionQuality: 0.55)
    }
}

/// Uygulamanın kendi penceresine dokunuş. Uygulama dışına çıkamaz
final class Dokunus {
    static var windows: [UIWindow] {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var out: [UIWindow] = []
        for c in scenes { for w in c.windows where !w.isHidden && w.alpha > 0.01 && w.bounds.width > 100 { out.append(w) } }
        out.sort { $0.windowLevel.rawValue < $1.windowLevel.rawValue }
        return out
    }
    static var window: UIWindow? { windows.first { $0.isKeyWindow } ?? windows.last }
    private typealias Ev = UnsafeMutableRawPointer
    private typealias Hand = @convention(c) (CFAllocator?, UInt64, UInt32, UInt32, UInt32, UInt32, UInt32, Double, Double, Double, Double, Double, Bool, Bool, UInt32) -> Ev?
    private typealias Finger = @convention(c) (CFAllocator?, UInt64, UInt32, UInt32, UInt32, Double, Double, Double, Double, Double, Bool, Bool, UInt32) -> Ev?
    private typealias SetInt = @convention(c) (Ev, UInt32, Int) -> Void
    private typealias Sender = @convention(c) (Ev, UInt64) -> Void
    private typealias Append = @convention(c) (Ev, Ev, UInt32) -> Void
    private typealias Info = @convention(c) (Ev, UInt32, Bool, Bool, CFString?, Double, Float) -> Void
    private static let io = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW), bb = dlopen("/System/Library/PrivateFrameworks/BackBoardServices.framework/BackBoardServices", RTLD_NOW)
    private static func f<T>(_ h: UnsafeMutableRawPointer?, _ n: String, _ t: T.Type) -> T? { dlsym(h, n).map { unsafeBitCast($0, to: t) } }
    private static let hand = f(io, "IOHIDEventCreateDigitizerEvent", Hand.self), finger = f(io, "IOHIDEventCreateDigitizerFingerEvent", Finger.self), setInt = f(io, "IOHIDEventSetIntegerValue", SetInt.self)
    private static let sender = f(io, "IOHIDEventSetSenderID", Sender.self), append = f(io, "IOHIDEventAppendEvent", Append.self), info = f(bb, "BKSHIDEventSetDigitizerInfo", Info.self)
    static var hazir: String { "\(hand != nil)\(finger != nil)\(setInt != nil)\(sender != nil)\(append != nil)\(info != nil)\(UIApplication.shared.responds(to: NSSelectorFromString("_enqueueHIDEvent:")))" }

    private var on = false, at = CGPoint.zero, queue: [(CGPoint, Int, Double)] = [], running = false

    private func fire(_ p: CGPoint, _ phase: Int) {
        let sel = NSSelectorFromString("_enqueueHIDEvent:"), app = UIApplication.shared
        guard let w = Dokunus.window, let hand = Dokunus.hand, let finger = Dokunus.finger, let setInt = Dokunus.setInt, let append = Dokunus.append, let info = Dokunus.info, app.responds(to: sel),
              let id = (w.value(forKey: "_contextId") as? NSNumber)?.uint32Value else { return }
        let t = mach_absolute_time(), touching = phase != 2, mask: UInt32 = phase == 1 ? 4 : 3
        guard let e = hand(nil, t, 3, 0, 0, phase == 1 ? 4 : 2, 0, 0, 0, 0, 0, 0, false, touching, 0), let g = finger(nil, t, 1, 2, mask, Double(p.x), Double(p.y), 0, 0, 0, touching, touching, 0) else { return }
        setInt(e, 0xB0019, 1); setInt(g, 0xB0019, 1)
        Dokunus.sender?(e, 0x0000000123456789)
        append(e, g, 0)
        info(e, id, false, false, nil, 0, 0)
        app.perform(sel, with: Unmanaged<AnyObject>.fromOpaque(e).takeUnretainedValue())
        Unmanaged<AnyObject>.fromOpaque(g).release()
        Unmanaged<AnyObject>.fromOpaque(e).release()
    }
    private func add(_ p: CGPoint, _ phase: Int, _ wait: Double) { queue.append((p, phase, wait)); next() }
    private func next() {
        guard !running, !queue.isEmpty else { return }
        running = true
        let q = queue.removeFirst()
        DispatchQueue.main.asyncAfter(deadline: .now() + q.2) { self.fire(q.0, q.1); self.running = false; self.next() }
    }
    func down(_ p: CGPoint) { if on { up(at) }; on = true; at = p; add(p, 0, 0) }
    func move(_ p: CGPoint) { guard on else { return }; at = p; if let l = queue.last, l.1 == 1 { queue[queue.count - 1].0 = p } else { add(p, 1, 0.012) } }
    func up(_ p: CGPoint) { guard on else { return }; on = false; add(p, 2, 0.02) }
    func tap(_ p: CGPoint) { down(p); on = false; add(p, 2, 0.07) }
    func scroll(_ p: CGPoint, _ v: CGVector) {
        guard !on, queue.count < 40 else { return }
        add(p, 0, 0)
        for i in 1...9 { let k = CGFloat(i) / 9; add(CGPoint(x: p.x - v.dx * k, y: p.y - v.dy * k), 1, 0.014) }
        // parmak durup kalkar, liste fırlamaz
        add(CGPoint(x: p.x - v.dx, y: p.y - v.dy), 1, 0.05)
        add(CGPoint(x: p.x - v.dx, y: p.y - v.dy), 2, 0.02)
    }
    /// Seçili yazı kutusuna yazı; \u{8}: sil
    static func type(_ s: String) {
        guard let r = window.flatMap({ first($0) }) as? UIKeyInput else { return }
        for c in s { if c == "\u{8}" { r.deleteBackward() } else { r.insertText(String(c)) } }
    }
    private static func first(_ v: UIView) -> UIResponder? {
        if v.isFirstResponder { return v }
        for x in v.subviews { if let r = first(x) { return r } }
        return nil
    }
}
