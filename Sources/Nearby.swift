import CoreLocation
import Foundation

/// Çevredeki semt ve ilçe adları: kadrana önceden konur ki oraya gidince kadran yüklenmesin.
/// iPhone'un adres servisi sık sorguya izin vermediği için yavaş yavaş sorulur, sonuç saklanır. Yönetici: Ali Kıyak
enum Nearby {
    private static var ud: UserDefaults { .standard }
    private static var running = false
    static var names: [String] { ud.integer(forKey: "nearMode") == ud.integer(forKey: "cityMode") ? ud.stringArray(forKey: "nearNames") ?? [] : [] }

    /// Ana iş parçacığından çağrılır
    static func refresh() {
        guard LiveText.on, !running, ud.object(forKey: "lat") != nil else { return }
        let here = CLLocation(latitude: ud.double(forKey: "lat"), longitude: ud.double(forKey: "lon"))
        let mode = ud.integer(forKey: "cityMode")
        if ud.object(forKey: "nearLat") != nil, ud.integer(forKey: "nearMode") == mode, !names.isEmpty,
           here.distance(from: CLLocation(latitude: ud.double(forKey: "nearLat"), longitude: ud.double(forKey: "nearLon"))) < 1500 { return }
        if let t = ud.object(forKey: "nearTry") as? Date, Date().timeIntervalSince(t) < 600 { return }
        ud.set(Date(), forKey: "nearTry")
        running = true
        Task { @MainActor in
            defer { running = false }
            var found: [String] = []
            // önce 1,2 km çevredeki semtler, sonra 5 km çevredeki ilçeler
            let spots: [(Double, Double)] = [(1.2, 0), (1.2, 90), (1.2, 180), (1.2, 270), (5, 45), (5, 135), (5, 225), (5, 315)]
            for (km, deg) in spots {
                let a = deg * Double.pi / 180
                let lat = here.coordinate.latitude + km * cos(a) / 111.0
                let lon = here.coordinate.longitude + km * sin(a) / (111.0 * cos(here.coordinate.latitude * Double.pi / 180))
                if let p = try? await CLGeocoder().reverseGeocodeLocation(CLLocation(latitude: lat, longitude: lon), preferredLocale: Locale(identifier: "tr_TR")).first {
                    let n = WeatherFetcher.placeName(p)
                    if n != "Konum", !found.contains(n) { found.append(n) }
                }
                try? await Task.sleep(nanoseconds: 1_500_000_000)
            }
            guard !found.isEmpty else { return }
            ud.set(found, forKey: "nearNames"); ud.set(mode, forKey: "nearMode")
            ud.set(here.coordinate.latitude, forKey: "nearLat"); ud.set(here.coordinate.longitude, forKey: "nearLon")
            Model.keepLog("Çevredeki yerler öğrenildi: " + found.joined(separator: " · "))
        }
    }
}
