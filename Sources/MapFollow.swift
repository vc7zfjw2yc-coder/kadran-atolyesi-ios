import CoreLocation

/// "Harita beni takip etsin": konum belirgin şekilde değişince (yaklaşık 500 m) haber verir; uygulama kapalıyken de iOS uyandırır. Yönetici: Ali Kıyak
final class MapFollow: NSObject, CLLocationManagerDelegate {
    private let lm = CLLocationManager()
    var onMove: ((CLLocation) -> Void)?

    override init() {
        super.init()
        lm.delegate = self
        lm.pausesLocationUpdatesAutomatically = true
    }

    func start() {
        switch lm.authorizationStatus {
        case .notDetermined, .authorizedWhenInUse: lm.requestAlwaysAuthorization()
        default: break
        }
        lm.startMonitoringSignificantLocationChanges()
    }

    func stop() { lm.stopMonitoringSignificantLocationChanges() }

    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        if m.authorizationStatus == .authorizedWhenInUse { m.requestAlwaysAuthorization() }
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        guard let l = locs.last else { return }
        onMove?(l)
    }

    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}
}
