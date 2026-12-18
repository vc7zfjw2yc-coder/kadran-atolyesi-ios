import CallKit
import UIKit

/// Cevapsız aramalar: iPhone arayanın adını uygulamalara vermez, yalnız "arama geldi / açıldı / bitti" bilgisi gelir.
/// Açılmadan biten gelen arama cevapsız sayılır (reddedilen ve başka cihazda açılan da). Uygulama arka planda canlıyken çalışır.
/// Sayı kadranda "Hava güncellendi" satırının yerinde görünür, uygulama açılınca, arama yapınca ya da "Cevapsızı sıfırla" kestirmesiyle sıfırlanır.
/// Design: Ali Kıyak
final class MissedCalls: NSObject, CXCallObserverDelegate {
    static let shared = MissedCalls()
    private let observer = CXCallObserver()
    private var connected = Set<UUID>()
    private var ended = Set<UUID>()
    private var started = false
    private var ringing = Set<UUID>()
    /// Arama çalarken saati "Saati bul" komutuyla titret (saatte titreşim kapalı olsa da)
    static var buzzOn: Bool { get { UserDefaults.standard.object(forKey: "callBuzz") as? Bool ?? true } set { UserDefaults.standard.set(newValue, forKey: "callBuzz") } }

    private func buzzLoop(_ id: UUID, _ n: Int) {
        guard ringing.contains(id), n < 8 else { ringing.remove(id); return }
        Model.shared.buzzWatch(log: n < 3) { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) { self.buzzLoop(id, n + 1) }
        }
    }

    static var count: Int {
        get { UserDefaults.standard.integer(forKey: "missedCalls") }
        set { UserDefaults.standard.set(newValue, forKey: "missedCalls") }
    }
    static var text: String { "\u{260E}\u{FE0E} \(count) cevapsız" }

    func start() {
        guard !started else { return }
        started = true
        observer.setDelegate(self, queue: .main)
        // yalnız arka plandan öne gelince (ya da ilk açılışta) çalışır; arama ekranı gelip gidince sıfırlanmaz
        NotificationCenter.default.addObserver(forName: UIScene.willEnterForegroundNotification, object: nil, queue: .main) { _ in
            AppBadge.clear(nil, "uygulama açıldı")
            MissedCalls.clear("uygulama açıldı")
        }
    }

    /// Cevapsızlara bakıldı: sayıyı sıfırla, kadranı beklemeden gönder
    static func clear(_ why: String) {
        if count > 0 { Model.keepLog("Cevapsız sıfırlandı (\(why))") }
        count = 0
        Model.shared.missedChanged(delay: 0)
    }

    func callObserver(_ o: CXCallObserver, callChanged call: CXCall) {
        // telefondan birini aradın: cevapsızlara bakılmış sayılır
        if call.isOutgoing, !call.hasEnded { MissedCalls.clear("arama yaptın") }
        if call.hasConnected { connected.insert(call.uuid) }
        if call.hasConnected || call.hasEnded || call.isOutgoing { ringing.remove(call.uuid) }
        else if MissedCalls.buzzOn, ringing.insert(call.uuid).inserted {
            Model.keepLog("Arama geliyor: saat titretiliyor")
            buzzLoop(call.uuid, 0)
        }
        guard call.hasEnded, ended.insert(call.uuid).inserted else { return }
        let answered = connected.remove(call.uuid) != nil
        guard !call.isOutgoing, !answered, Model.shared.d.showMissed else { return }
        MissedCalls.count += 1
        Model.keepLog("Cevapsız arama (\(MissedCalls.count)): kadran yenilenecek")
        Model.shared.missedChanged()
    }
}
