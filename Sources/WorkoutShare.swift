import MapKit
import SwiftUI

/// Egzersiz kaydını resim yapıp paylaşma: haritalı ya da haritasız. Yönetici: Ali Kıyak
enum WorkoutCard {
    static let W: CGFloat = 1080, mapH: CGFloat = 760
    static func stats(_ w: Workout) -> [(String, String)] {
        var a = [("Süre", Workout.clock(w.seconds()))]
        if w.moving { a.append(("Mesafe", w.km)); a.append((w.type == 2 ? "Hız" : "1 km süresi", w.pace())) }
        if let v = w.average { a.append(("Ortalama nabız", "\(v)")) }
        if let v = w.top { a.append(("En yüksek nabız", "\(v)")) }
        if let v = w.kcal { a.append(("Kalori", "\(Int(v)) kcal")) }
        return a
    }
    /// Harita ve üstünde rota
    static func map(_ w: Workout, _ done: @escaping (UIImage?) -> Void) {
        let a = w.points.map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lon) }
        guard a.count > 1 else { done(nil); return }
        let o = MKMapSnapshotter.Options(), size = CGSize(width: W / 2, height: mapH / 2)
        var r = MKPolyline(coordinates: a, count: a.count).boundingMapRect
        let least = 300 * MKMapPointsPerMeterAtLatitude(a[0].latitude)
        r = r.insetBy(dx: min(0, (r.width - least) / 2), dy: min(0, (r.height - least) / 2))
        r = r.insetBy(dx: -r.width * 0.15, dy: -r.height * 0.15)
        o.mapRect = r; o.size = size
        o.traitCollection = UITraitCollection(traitsFrom: [UITraitCollection(userInterfaceStyle: .light), UITraitCollection(displayScale: 2)])
        MKMapSnapshotter(options: o).start(with: .main) { s, _ in
            guard let s = s else { done(nil); return }
            let f = UIGraphicsImageRendererFormat(); f.scale = 2
            done(UIGraphicsImageRenderer(size: size, format: f).image { x in
                s.image.draw(at: .zero)
                let p = UIBezierPath()
                for (i, c) in a.enumerated() { let q = s.point(for: c); if i == 0 { p.move(to: q) } else { p.addLine(to: q) } }
                p.lineWidth = 5; p.lineCapStyle = .round; p.lineJoinStyle = .round
                UIColor(red: 0.93, green: 0.42, blue: 0.04, alpha: 1).setStroke(); p.stroke()
                for (c, col) in [(a[0], UIColor(red: 0.2, green: 0.72, blue: 0.36, alpha: 1)), (a[a.count - 1], UIColor(red: 0.9, green: 0.2, blue: 0.2, alpha: 1))] {
                    let q = s.point(for: c), b = UIBezierPath(ovalIn: CGRect(x: q.x - 7, y: q.y - 7, width: 14, height: 14))
                    col.setFill(); b.fill(); UIColor.white.setStroke(); b.lineWidth = 2.5; b.stroke()
                }
            })
        }
    }
    static func image(_ w: Workout, map: UIImage?) -> UIImage {
        let a = stats(w), rows = (a.count + 2) / 3, top: CGFloat = map == nil ? 0 : mapH, H = top + 190 + CGFloat(rows) * 170 + 90
        let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: W, height: H), format: f).image { x in
            UIColor.white.setFill(); x.fill(CGRect(x: 0, y: 0, width: W, height: H))
            map?.draw(in: CGRect(x: 0, y: 0, width: W, height: mapH))
            func text(_ t: String, _ z: CGFloat, _ wt: UIFont.Weight, _ c: UIColor, _ r: CGRect, _ al: NSTextAlignment = .center) {
                let p = NSMutableParagraphStyle(); p.alignment = al
                var s = z
                while s > 20, (t as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: s, weight: wt)]).width > r.width { s -= 2 }
                (t as NSString).draw(in: r, withAttributes: [.font: UIFont.systemFont(ofSize: s, weight: wt), .foregroundColor: c, .paragraphStyle: p])
            }
            let ink = UIColor(white: 0.1, alpha: 1), gray = UIColor(white: 0.42, alpha: 1), orange = UIColor(red: 0.8, green: 0.33, blue: 0, alpha: 1)
            if let im = UIImage(systemName: w.icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 62, weight: .semibold))?.withTintColor(orange, renderingMode: .alwaysOriginal) {
                im.draw(at: CGPoint(x: 116 - im.size.width / 2, y: top + 102 - im.size.height / 2))
            }
            text(w.name, 62, .bold, ink, CGRect(x: 190, y: top + 40, width: W - 250, height: 80), .left)
            text(WorkoutPage.day(w.start), 38, .regular, gray, CGRect(x: 190, y: top + 116, width: W - 250, height: 52), .left)
            for (i, s) in a.enumerated() {
                let r = i / 3, n = r == rows - 1 ? a.count - r * 3 : 3, cw = (W - 80) / CGFloat(n), X = 40 + cw * CGFloat(i - r * 3), y = top + 200 + CGFloat(r) * 170
                text(s.1, 66, .semibold, ink, CGRect(x: X + 10, y: y, width: cw - 20, height: 84))
                text(s.0, 34, .regular, gray, CGRect(x: X + 10, y: y + 84, width: cw - 20, height: 46))
            }
            text("Kadran Atölyesi · Yönetici: Ali Kıyak", 28, .regular, gray, CGRect(x: 40, y: H - 66, width: W - 80, height: 40))
        }
    }
}

struct WorkoutSharePage: View {
    let w: Workout
    @Environment(\.dismiss) private var dismiss
    @State private var withMap = true
    @State private var map: UIImage?
    @State private var pic: UIImage?
    @State private var url: URL?
    @State private var note = ""
    init(w: Workout) { self.w = w }
    private var route: Bool { w.points.count > 1 }

    private func draw() {
        let im = WorkoutCard.image(w, map: withMap ? map : nil)
        pic = im
        let u = FileManager.default.temporaryDirectory.appendingPathComponent(withMap && map != nil ? "Egzersiz haritali.png" : "Egzersiz.png")
        do { try im.pngData()?.write(to: u, options: .atomic); url = u } catch { url = nil; note = "Resim hazırlanamadı, yeniden dene." }
    }
    private func load() {
        guard route else { withMap = false; draw(); return }
        note = "Harita hazırlanıyor…"
        WorkoutCard.map(w) { im in
            map = im
            note = im == nil ? "Harita alınamadı. İnternet yoksa haritasız paylaşabilirsin." : ""
            if im == nil { withMap = false }
            draw()
        }
    }
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    if let p = pic { Image(uiImage: p).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 18)).accessibilityLabel("Paylaşılacak resim") } else { ProgressView().frame(height: 300) }
                    if route, map != nil {
                        VStack(alignment: .leading, spacing: 6) {
                            Toggle("Haritayı ekle", isOn: $withMap).tint(ContentView.violet)
                            Text("Harita nereden başladığını gösterir. Evinden çıktıysan kapatabilirsin.").font(.footnote).foregroundColor(.gray)
                        }.padding(14).background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
                    }
                    if !note.isEmpty { Text(note).font(.footnote).foregroundColor(.gray) }
                    if let u = url { ShareLink(item: u) { Label("Paylaş", systemImage: "square.and.arrow.up") }.buttonStyle(Pill(fill: ContentView.violet)) }
                }.padding(18)
            }
            .background(Color.uiPage.ignoresSafeArea())
            .navigationTitle("Kaydı paylaş").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Bitti") { dismiss() } }
        }.navigationViewStyle(.stack)
        .onAppear { if pic == nil { load() } }
        .onChange(of: withMap) { _ in if pic != nil { draw() } }
    }
}
