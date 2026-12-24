import Foundation
import CoreLocation

/// iPhone haritası semt vermediğinde mahalle adını OpenStreetMap'ten (Nominatim) bulur.
/// Yalnız enlem ve boylam gider. Aynı yer (250 m) yeniden sorulmaz, sorular en az 15 saniye aralıklıdır.
@MainActor
enum SemtFinder {
    private static var ud: UserDefaults { .standard }
    private static var asked = Date.distantPast

    /// Yer adı: iPhone semti biliyorsa o; bilmiyorsa OpenStreetMap. sure: false → ikinci harita yanıt vermedi (ad yalnız ilçe olabilir)
    static func place(_ p: CLPlacemark, _ l: CLLocation) async -> (city: String, semt: String, sure: Bool) {
        let own = WeatherFetcher.semtName(p)
        let ilce = p.subAdministrativeArea ?? p.locality ?? p.administrativeArea ?? "Konum"
        guard own.isEmpty, ilce != "Konum" else { return (WeatherFetcher.placeName(p), own, true) }
        guard let found = await ask(l) else { return (ilce, "", false) }
        let semt = found == ilce ? "" : found
        switch ud.integer(forKey: "cityMode") {
        case 1: return (semt.isEmpty ? ilce : semt, semt, true)
        case 2: return (semt.isEmpty ? ilce : "\(ilce), \(semt)", semt, true)
        default: return (ilce, semt, true)
        }
    }

    /// Mahalle adı; haritada yoksa boş, yanıt gelmezse nil
    private static func ask(_ l: CLLocation) async -> String? {
        if let name = ud.string(forKey: "osmSemt"),
           l.distance(from: CLLocation(latitude: ud.double(forKey: "osmLat"), longitude: ud.double(forKey: "osmLon"))) < 250 { return name }
        guard Date().timeIntervalSince(asked) >= 15 else { return nil }
        asked = Date()
        let s = String(format: "https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=%.5f&lon=%.5f&zoom=16&addressdetails=1&accept-language=tr",
                       locale: Locale(identifier: "en_US_POSIX"), l.coordinate.latitude, l.coordinate.longitude)
        guard let u = URL(string: s) else { return nil }
        var r = URLRequest(url: u, timeoutInterval: 8)
        r.setValue("KadranAtolyesi/1.0 (iOS; github.com/vc7zfjw2yc-coder/kadran-atolyesi-ios)", forHTTPHeaderField: "User-Agent")
        guard let (data, resp) = try? await URLSession.shared.data(for: r), (resp as? HTTPURLResponse)?.statusCode == 200,
              let j = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any], let a = j["address"] as? [String: Any] else {
            Model.keepLog("Semt: OpenStreetMap yanıt vermedi")
            return nil
        }
        var name = ""
        for k in ["suburb", "neighbourhood", "quarter", "village"] {
            if let v = a[k] as? String, !v.isEmpty { name = v; break }
        }
        for suf in [" Mahallesi", " Mah.", " Mh."] where name.hasSuffix(suf) { name = String(name.dropLast(suf.count)) }
        ud.set(name, forKey: "osmSemt")
        ud.set(l.coordinate.latitude, forKey: "osmLat"); ud.set(l.coordinate.longitude, forKey: "osmLon")
        Model.keepLog(name.isEmpty ? "Semt: iPhone'da da OpenStreetMap'te de yok" : "Semt OpenStreetMap'ten: \(name)")
        return name
    }
}
