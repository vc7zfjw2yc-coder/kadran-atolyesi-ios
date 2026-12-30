import CoreLocation
import UIKit

/// "Hava durumunu arka planda canlı tut": düşük hassasiyetli sürekli konum ile uygulama arka planda çalışmaya devam eder,
/// böylece iOS'un ne zaman izin vereceğini beklemeden 30 dakikada bir saate hava gönderilir. Pil biraz daha harcar.
/// Yönetici: Ali Kıyak
final class KeepAwake: NSObject, CLLocationManagerDelegate {
    static let shared = KeepAwake()
    private let lm = CLLocationManager()
    private var timer: DispatchSourceTimer?
    private var session: AnyObject?   // iOS 17+: CLBackgroundActivitySession (arka planda konumu ve uygulamayı canlı tutar)
    static var on: Bool { UserDefaults.standard.bool(forKey: "keepAwake") }

    override init() {
        super.init()
        lm.delegate = self
        // dururken konum hiç gelmiyordu (250 m filtresi) ve iPhone uygulamayı birkaç dakikada durduruyordu:
        // her konum güncellemesini al ki uygulama arka planda canlı kalsın
        // pil: 10 m hassasiyet sürekli GPS açık tutuyordu (günde pilin %40'ı). Semt için 100 m yeterli; iPhone çoğunlukla Wi-Fi/baz istasyonu kullanır
        lm.desiredAccuracy = kCLLocationAccuracyHundredMeters
        lm.distanceFilter = kCLDistanceFilterNone
        lm.pausesLocationUpdatesAutomatically = false
        lm.activityType = .other
    }

    func set(_ v: Bool) {
        UserDefaults.standard.set(v, forKey: "keepAwake")
        v ? start() : stop()
    }

    func start() {
        if lm.authorizationStatus == .notDetermined || lm.authorizationStatus == .authorizedWhenInUse { lm.requestAlwaysAuthorization() }
        lm.allowsBackgroundLocationUpdates = true
        lm.showsBackgroundLocationIndicator = false  // mavi baloncuk yok (arka planda yalnız küçük hava paketi gittiği için gerek kalmadı)
        lm.startUpdatingLocation()
        // iPhone uygulamayı kapatırsa belirgin konum değişikliğinde yeniden başlatsın
        if CLLocationManager.significantLocationChangeMonitoringAvailable() { lm.startMonitoringSignificantLocationChanges() }
        if #available(iOS 17.0, *), session == nil { session = CLBackgroundActivitySession() }
        if timer == nil {
            let t = DispatchSource.makeTimerSource(queue: .main)
            t.schedule(deadline: .now() + 30, repeating: 60)
            t.setEventHandler { KeepAwake.tick() }
            t.resume()
            timer = t
        }
    }

    func stop() {
        lm.stopUpdatingLocation()
        lm.stopMonitoringSignificantLocationChanges()
        if #available(iOS 17.0, *) { (session as? CLBackgroundActivitySession)?.invalidate() }
        session = nil
        lm.allowsBackgroundLocationUpdates = false
        timer?.cancel(); timer = nil
    }

    /// Model.autoSync kendi içinde 30 dakika kuralına bakar
    static func tick() {
        guard on else { return }
        let ud = UserDefaults.standard
        // kontrol dakikada bir olmalı; 2,5 dakikadan uzun ara verdiyse iPhone uygulamayı o arada durdurmuş demektir
        if let last = ud.object(forKey: "keepTick") as? Date, Date().timeIntervalSince(last) > 150 {
            let f = DateFormatter(); f.dateFormat = "HH:mm"
            ud.set(f.string(from: last) + " – " + f.string(from: Date()) + " arası iPhone uygulamayı durdurdu (\(Int(Date().timeIntervalSince(last) / 60)) dk)", forKey: "keepGap")
        }
        ud.set(Date(), forKey: "keepTick")
        var bg: UIBackgroundTaskIdentifier = .invalid
        bg = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(bg); bg = .invalid }
        FaceLine.tick()
        if !FaceAlert.timeTick() { Model.shared.autoSync() }
        // hava ya da kadran gidiyorsa araya girmesin
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { ChargeClock.tick() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { if bg != .invalid { UIApplication.shared.endBackgroundTask(bg); bg = .invalid } }
    }

    /// Arka planda çalışmayı etkileyen iPhone ayarları
    static func diag() -> String {
        let m = shared.lm
        let auth: String
        switch m.authorizationStatus {
        case .authorizedAlways: auth = "Her Zaman"
        case .authorizedWhenInUse: auth = "Uygulamayı Kullanırken (Her Zaman olmalı)"
        case .denied: auth = "Kapalı"
        case .restricted: auth = "Kısıtlı"
        default: auth = "Sorulmadı"
        }
        let prec = m.accuracyAuthorization == .fullAccuracy ? "açık" : "kapalı"
        let low = ProcessInfo.processInfo.isLowPowerModeEnabled ? "açık (arka planı durdurur)" : "kapalı"
        let bgr = UIApplication.shared.backgroundRefreshStatus == .available ? "açık" : "kapalı"
        return "Konum izni: \(auth) · Tam konum: \(prec) · Düşük güç modu: \(low) · Arka planda yenileme: \(bgr)"
    }
    static func diagOK() -> Bool {
        shared.lm.authorizationStatus == .authorizedAlways && !ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    static var lastLoc: CLLocation?
    var onMove: ((CLLocation) -> Void)?
    private var lastMoveLoc: CLLocation?
    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        UserDefaults.standard.set(Date(), forKey: "keepLoc")
        guard let l = locs.last else { return }
        KeepAwake.lastLoc = l
        // semt değişti mi: 300 m'den fazla gidildiyse "Konum değişince kadranı hemen güncelle" ile aynı kontrolü yap
        guard l.horizontalAccuracy > 0, l.horizontalAccuracy < 500 else { return }
        if let p = lastMoveLoc, l.distance(from: p) < 300 { return }
        lastMoveLoc = l
        onMove?(l)
    }
    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}
    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        if KeepAwake.on, m.authorizationStatus == .authorizedWhenInUse { m.requestAlwaysAuthorization() }
    }
}
