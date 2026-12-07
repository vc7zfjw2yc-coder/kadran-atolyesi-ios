import UIKit
import MapKit

/// Son bilinen konumun harita görüntüsü (MapKit), "Harita" kadranının arka planı için. Design: Ali Kıyak
enum MapSnap {
    static var url: URL { FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("harita.png") }

    static func fetch(_ done: @escaping (Bool) -> Void) {
        let d = UserDefaults.standard
        guard d.object(forKey: "lat") != nil else { DispatchQueue.main.async { done(false) }; return }
        let c = CLLocationCoordinate2D(latitude: d.double(forKey: "lat"), longitude: d.double(forKey: "lon"))
        let o = MKMapSnapshotter.Options()
        let span = Double(max(300, d.integer(forKey: "mapSpan") == 0 ? 600 : d.integer(forKey: "mapSpan")))
        o.region = MKCoordinateRegion(center: c, latitudinalMeters: span * 502 / 410, longitudinalMeters: span)
        o.size = CGSize(width: FaceBuilder.W, height: FaceBuilder.H)
        o.scale = 1
        o.traitCollection = UITraitCollection(userInterfaceStyle: .dark)
        o.pointOfInterestFilter = .includingAll
        o.showsBuildings = false
        MKMapSnapshotter(options: o).start(with: .main) { snap, _ in
            guard let img = snap?.image, let data = img.pngData() else { done(false); return }
            try? data.write(to: url)
            d.set(Date(), forKey: "mapAt"); d.set(c.latitude, forKey: "mapLat"); d.set(c.longitude, forKey: "mapLon")
            done(true)
        }
    }

    static func image() -> CGImage? { UIImage(contentsOfFile: url.path)?.cgImage }
}
