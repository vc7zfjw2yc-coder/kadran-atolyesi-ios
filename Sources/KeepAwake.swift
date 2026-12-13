import CoreLocation
import UIKit

/// "Hava durumunu arka planda canlı tut": düşük hassasiyetli sürekli konum ile uygulama arka planda çalışmaya devam eder,
/// böylece iOS'un ne zaman izin vereceğini beklemeden 30 dakikada bir saate hava gönderilir. Pil biraz daha harcar.
/// Design: Ali Kıyak
final class KeepAwake: NSObject, CLLocationManagerDelegate {
    static let shared = KeepAwake()
    private let lm = CLLocationManager()
    private var timer: DispatchSourceTimer?
    static var on: Bool { UserDefaults.standard.bool(forKey: "keepAwake") }

    override init() {
        super.init()
        lm.delegate = self
        lm.desiredAccuracy = kCLLocationAccuracyThreeKilometers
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
        lm.showsBackgroundLocationIndicator = false
        lm.startUpdatingLocation()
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
        lm.allowsBackgroundLocationUpdates = false
        timer?.cancel(); timer = nil
    }

    /// Model.autoSync kendi içinde 30 dakika kuralına bakar
    static func tick() {
        guard on else { return }
        UserDefaults.standard.set(Date(), forKey: "keepTick")
        var bg: UIBackgroundTaskIdentifier = .invalid
        bg = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(bg); bg = .invalid }
        Model.shared.autoSync()
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { if bg != .invalid { UIApplication.shared.endBackgroundTask(bg); bg = .invalid } }
    }

    static var lastLoc: CLLocation?
    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) { UserDefaults.standard.set(Date(), forKey: "keepLoc"); if let l = locs.last { KeepAwake.lastLoc = l } }
    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}
    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        if KeepAwake.on, m.authorizationStatus == .authorizedWhenInUse { m.requestAlwaysAuthorization() }
    }
}
