import CallKit
import UIKit

/// Cevapsız aramalar: iPhone arayanın adını uygulamalara vermez, yalnız "arama geldi / açıldı / bitti" bilgisi gelir.
/// Açılmadan biten gelen arama cevapsız sayılır (reddedilen ve başka cihazda açılan da). Uygulama arka planda canlıyken çalışır.
/// Sayı kadranda "Hava güncellendi" satırının yerinde görünür, uygulama arka plandan açılınca sıfırlanır.
/// Design: Ali Kıyak
final class MissedCalls: NSObject, CXCallObserverDelegate {
    static let shared = MissedCalls()
    private let observer = CXCallObserver()
    private var connected = Set<UUID>()
    private var ended = Set<UUID>()
    private var started = false

    static var count: Int {
        get { UserDefaults.standard.integer(forKey: "missedCalls") }
        set { UserDefaults.standard.set(newValue, forKey: "missedCalls") }
    }
    /// Saatteki kadranda şu an yazan sayı
    static var onFace: Int {
        get { UserDefaults.standard.integer(forKey: "missedOnFace") }
        set { UserDefaults.standard.set(newValue, forKey: "missedOnFace") }
    }
    static var text: String { "\u{260E}\u{FE0E} \(count) cevapsız" }

    func start() {
        guard !started else { return }
        started = true
        observer.setDelegate(self, queue: .main)
        // yalnız arka plandan öne gelince (ya da ilk açılışta) çalışır; arama ekranı gelip gidince sıfırlanmaz
        NotificationCenter.default.addObserver(forName: UIScene.willEnterForegroundNotification, object: nil, queue: .main) { _ in
            guard MissedCalls.count > 0 || MissedCalls.onFace > 0 else { return }
            MissedCalls.count = 0
            Model.shared.missedChanged()
        }
    }

    func callObserver(_ o: CXCallObserver, callChanged call: CXCall) {
        if call.hasConnected { connected.insert(call.uuid) }
        guard call.hasEnded, ended.insert(call.uuid).inserted else { return }
        let answered = connected.remove(call.uuid) != nil
        guard !call.isOutgoing, !answered, Model.shared.d.showMissed else { return }
        MissedCalls.count += 1
        Model.keepLog("Cevapsız arama (\(MissedCalls.count)): kadran yenilenecek")
        Model.shared.missedChanged()
    }
}
