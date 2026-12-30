import UIKit
import MapKit

/// Son bilinen konumun harita görüntüsü (MapKit), "Harita" kadranının arka planı için. Yönetici: Ali Kıyak
enum MapSnap {
    static var url: URL { FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("harita.png") }

    static func fetch(_ done: @escaping (Bool) -> Void) {
        let d = UserDefaults.standard
        guard d.object(forKey: "lat") != nil else { DispatchQueue.main.async { done(false) }; return }
        let c = CLLocationCoordinate2D(latitude: d.double(forKey: "lat"), longitude: d.double(forKey: "lon"))
        let o = MKMapSnapshotter.Options()
        let span = Double(max(300, d.integer(forKey: "mapSpan") == 0 ? 900 : d.integer(forKey: "mapSpan")))
        o.region = MKCoordinateRegion(center: c, latitudinalMeters: span * 502 / 410, longitudinalMeters: span)
        o.size = CGSize(width: FaceBuilder.W, height: FaceBuilder.H)
        o.scale = 1
        o.traitCollection = UITraitCollection(userInterfaceStyle: .dark)
        o.pointOfInterestFilter = .includingAll
        o.showsBuildings = false
        // Harita Pro: altta yazan cadde adı
        CLGeocoder().reverseGeocodeLocation(CLLocation(latitude: c.latitude, longitude: c.longitude), preferredLocale: Locale(identifier: "tr_TR")) { pl, _ in
            if let p = pl?.first { d.set(p.thoroughfare ?? p.name ?? "", forKey: "mapStreet") }
            snapshot(o, c, done)
        }
    }

    private static func snapshot(_ o: MKMapSnapshotter.Options, _ c: CLLocationCoordinate2D, _ done: @escaping (Bool) -> Void) {
        let d = UserDefaults.standard
        MKMapSnapshotter(options: o).start(with: .main) { snap, _ in
            guard let img = snap?.image, let data = img.pngData() else { done(false); return }
            try? data.write(to: url)
            d.set(Date(), forKey: "mapAt"); d.set(c.latitude, forKey: "mapLat"); d.set(c.longitude, forKey: "mapLon")
            done(true)
        }
    }

    static func image() -> CGImage? { UIImage(contentsOfFile: url.path)?.cgImage }
}
