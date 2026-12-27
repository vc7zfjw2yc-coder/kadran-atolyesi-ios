import CoreLocation
import MapKit
import SwiftUI
import UserNotifications

/// Egzersiz kaydı: telefon konumuyla süre, mesafe, tempo ve rota. Saatte Telefonu bul'a basınca da başlar ve durur.
/// Design: Ali Kıyak
struct Workout: Codable, Identifiable, Equatable {
    struct Point: Codable, Equatable { var lat: Double, lon: Double }
    var id = UUID().uuidString
    var type = 0
    var start = Date()
    var end: Date?
    var meters: Double = 0
    var points: [Point] = []

    static let names = ["Yürüyüş", "Koşu", "Bisiklet"]
    static let icons = ["figure.walk", "figure.run", "bicycle"]
    var name: String { Workout.names[max(0, min(2, type))] }
    var icon: String { Workout.icons[max(0, min(2, type))] }
    func seconds(_ now: Date = Date()) -> Int { max(0, Int((end ?? now).timeIntervalSince(start))) }
    static func clock(_ s: Int) -> String {
        s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%02d:%02d", s / 60, s % 60)
    }
    var km: String { String(format: "%.2f km", meters / 1000).replacingOccurrences(of: ".", with: ",") }
    /// Yürüyüş ve koşuda 1 km'nin süresi, bisiklette hız
    func pace(_ now: Date = Date()) -> String {
        let s = Double(seconds(now))
        guard meters >= 50, s > 0 else { return "—" }
        if type == 2 { return String(format: "%.1f km/sa", meters / s * 3.6).replacingOccurrences(of: ".", with: ",") }
        let p = Int(s / (meters / 1000))
        guard p < 6000 else { return "—" }
        return String(format: "%d:%02d /km", p / 60, p % 60)
    }
}

enum WorkoutLog {
    private static func file(_ n: String) -> URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(n) }
    private static func read<T: Decodable>(_ n: String, _ t: T.Type) -> T? { (try? Data(contentsOf: file(n))).flatMap { try? JSONDecoder().decode(t, from: $0) } }
    private static func write<T: Encodable>(_ n: String, _ v: T) { if let d = try? JSONEncoder().encode(v) { try? d.write(to: file(n), options: .atomic) } }
    static var all: [Workout] {
        get { read("egzersiz.json", [Workout].self) ?? [] }
        set { write("egzersiz.json", newValue) }
    }
    /// Süren kayıt: uygulama kapanıp açılırsa kaldığı yerden sürer
    static var live: Workout? {
        get { read("egzersiz-suren.json", Workout.self) }
        set { if let v = newValue { write("egzersiz-suren.json", v) } else { try? FileManager.default.removeItem(at: file("egzersiz-suren.json")) } }
    }
}

final class WorkoutTracker: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = WorkoutTracker()
    @Published private(set) var now = Date()
    @Published private(set) var live: Workout?
    @Published var note = ""
    private let lm = CLLocationManager()
    private var timer: DispatchSourceTimer?
    private var last: CLLocation?
    private var saved = Date.distantPast
    /// Unutulan kayıt bu sürede kendiliğinden durur
    private static let most: TimeInterval = 8 * 3600

    static var type: Int { get { UserDefaults.standard.integer(forKey: "egzType") } set { UserDefaults.standard.set(newValue, forKey: "egzType") } }
    var on: Bool { live != nil }

    func toggle() { if on { stop() } else { start() } }
    func start() {
        guard live == nil else { return }
        let w = Workout(type: WorkoutTracker.type)
        live = w; WorkoutLog.live = w; note = ""
        run()
        Model.keepLog("Egzersiz kaydı başladı: " + w.name)
        tell("\(w.name) kaydı başladı", "Durdurmak için saatte yeniden Telefonu bul'a bas.")
    }
    func stop() {
        guard var w = live else { return }
        w.end = Date()
        halt(); live = nil; WorkoutLog.live = nil
        guard w.seconds() >= 20 else { note = "20 saniyeden kısa olduğu için kaydedilmedi."; tell("Egzersiz durdu", note); return }
        var a = WorkoutLog.all; a.insert(w, at: 0); WorkoutLog.all = a
        note = w.points.count < 2 ? "Süre kaydedildi, konum gelmediği için rota yok." : "Kaydedildi."
        Model.keepLog("Egzersiz kaydı bitti: \(w.name), \(w.km)")
        tell("\(w.name) kaydedildi", "\(Workout.clock(w.seconds())), \(w.km)")
    }
    /// Uygulama yeniden açıldı
    func resume() {
        guard live == nil, let w = WorkoutLog.live else { return }
        live = w
        if Date().timeIntervalSince(w.start) > WorkoutTracker.most { stop() } else { run() }
    }
    private func run() {
        last = nil; saved = Date(); now = Date()
        lm.delegate = self
        if lm.authorizationStatus == .notDetermined { lm.requestWhenInUseAuthorization() }
        lm.desiredAccuracy = kCLLocationAccuracyBest
        lm.distanceFilter = kCLDistanceFilterNone
        lm.activityType = .fitness
        lm.pausesLocationUpdatesAutomatically = false
        lm.allowsBackgroundLocationUpdates = true
        lm.startUpdatingLocation()
        let t = DispatchSource.makeTimerSource(queue: .main)
        t.schedule(deadline: .now() + 1, repeating: 1)
        t.setEventHandler { [weak self] in self?.tick() }
        t.resume(); timer = t
    }
    private func halt() { timer?.cancel(); timer = nil; lm.stopUpdatingLocation() }
    private func tick() {
        now = Date()
        guard let w = live else { return }
        if now.timeIntervalSince(w.start) > WorkoutTracker.most { stop(); return }
        if now.timeIntervalSince(saved) > 15 { saved = now; WorkoutLog.live = w }
    }
    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) { for l in locs { add(l) } }
    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}

    func add(_ l: CLLocation) {
        guard var w = live, l.horizontalAccuracy > 0, l.horizontalAccuracy < 30, l.timestamp >= w.start.addingTimeInterval(-2) else { return }
        let p = Workout.Point(lat: l.coordinate.latitude, lon: l.coordinate.longitude)
        guard let q = last else {
            last = l; w.points.append(p); live = w
            return
        }
        let d = l.distance(from: q), s = l.timestamp.timeIntervalSince(q.timestamp)
        // dururken oynayan konum sayılmaz; 90 km/s üstü sıçrama atılır
        guard s > 0, d >= max(5, l.horizontalAccuracy * 0.4) else { return }
        guard d / s < 25 else { if s > 30 { last = l }; return }
        w.meters += d; w.points.append(p); last = l; live = w
    }
    /// Sessiz bildirim: saate de düşer, saatten başlatınca kaydın başladığı anlaşılır
    private func tell(_ title: String, _ body: String) {
        let c = UNUserNotificationCenter.current()
        c.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            guard ok else { return }
            let n = UNMutableNotificationContent()
            n.title = title; n.body = body
            c.add(UNNotificationRequest(identifier: "egzersiz", content: n, trigger: nil))
        }
    }
}

/// Rota haritası
private struct RouteMap: UIViewRepresentable {
    let points: [Workout.Point]
    var follow = false
    func makeCoordinator() -> C { C() }
    func makeUIView(context: Context) -> MKMapView {
        let v = MKMapView()
        v.delegate = context.coordinator; v.showsUserLocation = follow; v.isRotateEnabled = false; v.isPitchEnabled = false
        return v
    }
    func updateUIView(_ v: MKMapView, context: Context) {
        guard context.coordinator.count != points.count else { return }
        context.coordinator.count = points.count
        v.removeOverlays(v.overlays); v.removeAnnotations(v.annotations.filter { !($0 is MKUserLocation) })
        let a = points.map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lon) }
        guard let first = a.first, let end = a.last else { return }
        let line = MKPolyline(coordinates: a, count: a.count)
        v.addOverlay(line)
        let s = MKPointAnnotation(); s.coordinate = first; s.title = "Başlangıç"; v.addAnnotation(s)
        if !follow, a.count > 1 { let e = MKPointAnnotation(); e.coordinate = end; e.title = "Bitiş"; v.addAnnotation(e) }
        var r = line.boundingMapRect
        let least = 300 * MKMapPointsPerMeterAtLatitude(first.latitude)
        r = r.insetBy(dx: min(0, (r.width - least) / 2), dy: min(0, (r.height - least) / 2))
        v.setVisibleMapRect(r, edgePadding: UIEdgeInsets(top: 45, left: 35, bottom: 35, right: 35), animated: false)
    }
    final class C: NSObject, MKMapViewDelegate {
        var count = -1
        func mapView(_ m: MKMapView, rendererFor o: MKOverlay) -> MKOverlayRenderer {
            let r = MKPolylineRenderer(overlay: o)
            r.strokeColor = UIColor(red: 0.48, green: 0.36, blue: 1, alpha: 1); r.lineWidth = 5; r.lineCap = .round; r.lineJoin = .round
            return r
        }
    }
}

private struct Numbers: View {
    let w: Workout, now: Date
    private func cell(_ t: String, _ v: String) -> some View {
        VStack(spacing: 2) {
            Text(v).font(.system(size: 21, weight: .semibold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
            Text(t).font(.system(size: 13)).foregroundColor(.gray)
        }.frame(maxWidth: .infinity)
    }
    var body: some View {
        HStack(spacing: 6) {
            cell("Süre", Workout.clock(w.seconds(now)))
            cell("Mesafe", w.km)
            cell(w.type == 2 ? "Hız" : "Tempo", w.pace(now))
        }
    }
}

struct WorkoutPage: View {
    @ObservedObject private var t = WorkoutTracker.shared
    @AppStorage("egzType") private var type = 0
    @AppStorage("findAct") private var find = WatchFind.ring
    init() {}

    private func box<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 10, content: v).padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
    }
    @ViewBuilder private var top: some View {
        if let w = t.live {
            box {
                Label(w.name + " sürüyor", systemImage: w.icon).font(.system(size: 17, weight: .semibold))
                Numbers(w: w, now: t.now)
            }
            if w.points.isEmpty {
                Text("Konum bekleniyor. Açık havada birkaç saniye sürebilir.").font(.footnote).foregroundColor(.orange)
            } else {
                RouteMap(points: w.points, follow: true).frame(height: 230).clipShape(RoundedRectangle(cornerRadius: 20))
            }
            Button("Durdur ve kaydet") { t.stop() }.buttonStyle(Pill(fill: Color(red: 0.75, green: 0.22, blue: 0.25)))
        } else {
            Picker("Tür", selection: $type) { ForEach(0..<3, id: \.self) { Text(Workout.names[$0]).tag($0) } }.pickerStyle(.segmented)
            Button("Başlat") { t.start() }.buttonStyle(Pill(fill: ContentView.violet))
        }
    }
    private func row(_ w: Workout) -> some View {
        HStack(spacing: 12) {
            Image(systemName: w.icon).font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
                .frame(width: 34, height: 34).background(RoundedRectangle(cornerRadius: 9).fill(ContentView.violet))
            VStack(alignment: .leading, spacing: 1) {
                Text("\(w.name), \(w.km)").font(.system(size: 17, weight: .medium)).foregroundColor(.uiInk)
                Text(WorkoutPage.day(w.start) + ", " + Workout.clock(w.seconds())).font(.system(size: 14)).foregroundColor(.gray)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(.gray)
        }
        .padding(.horizontal, 14).frame(height: 62).contentShape(Rectangle())
    }
    static func day(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "d MMMM HH:mm"
        return f.string(from: d)
    }
    var body: some View {
        let all = WorkoutLog.all
        VStack(alignment: .leading, spacing: 12) {
            top
            if !t.note.isEmpty { Text(t.note).font(.footnote).foregroundColor(.orange) }
            box {
                Toggle("Saatte Telefonu bul'a basınca başlasın ve dursun", isOn: Binding(get: { find == WatchFind.workout }, set: { find = $0 ? WatchFind.workout : WatchFind.ring })).tint(ContentView.violet)
                Text("Açıkken Telefonu bul telefonu çaldırmaz ve sayaç başlatmaz.").font(.footnote).foregroundColor(.gray)
            }
            if !all.isEmpty {
                Text("Kayıtlar").font(.system(size: 14, weight: .semibold)).foregroundColor(.gray).padding(.leading, 6)
                VStack(spacing: 0) {
                    ForEach(all) { w in
                        if w.id != all.first?.id { Rectangle().fill(Color.tone(0.24)).frame(height: 0.7).padding(.leading, 60) }
                        NavigationLink { WorkoutDetail(w: w) } label: { row(w) }.buttonStyle(.plain)
                    }
                }
                .background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
            }
            Text("Mesafeyi telefonun konumu ölçer, telefon yanında olmalı. Uygulamayı yukarı kaydırıp kapatırsan kayıt durur, yeniden açınca sürer. Kayıtlar yalnız bu telefonda kalır.").font(.footnote).foregroundColor(.gray)
        }
    }
}

struct WorkoutDetail: View {
    let w: Workout
    @Environment(\.dismiss) private var dismiss
    @State private var ask = false
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if w.points.count > 1 { RouteMap(points: w.points).frame(height: 360).clipShape(RoundedRectangle(cornerRadius: 20)) }
                Numbers(w: w, now: Date()).padding(14).background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
                Button("Kaydı sil") { ask = true }.buttonStyle(Pill(fill: Color(red: 0.75, green: 0.22, blue: 0.25)))
            }.padding(18)
        }
        .background(Color.uiPage.ignoresSafeArea())
        .navigationTitle(w.name + ", " + WorkoutPage.day(w.start)).navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Bu kayıt silinsin mi?", isPresented: $ask, titleVisibility: .visible) {
            Button("Sil", role: .destructive) { WorkoutLog.all = WorkoutLog.all.filter { $0.id != w.id }; WorkoutTracker.shared.note = "Kayıt silindi."; dismiss() }
        }
    }
}

extension FaceCheck {
    /// (-egzersiz): Telefonu bul ile başlat, sahte yol, durdur; kayıt sayfa görüntüsü için kalır
    static func workout(_ lines: inout [String]) {
        WorkoutLog.all = []; WorkoutLog.live = nil
        UserDefaults.standard.set(WatchFind.workout, forKey: "findAct"); WorkoutTracker.type = 0
        let t = WorkoutTracker.shared
        WatchFind.got(true); lines.append("EGZ|başladı=\(t.on)")
        let t0 = Date()
        func at(_ i: Int, _ lat: Double, _ lon: Double, _ acc: Double = 8) -> CLLocation {
            CLLocation(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon), altitude: 0, horizontalAccuracy: acc, verticalAccuracy: 5, timestamp: t0.addingTimeInterval(Double(i) * 7))
        }
        // 120 adım × 10 m kuzeydoğu, arada dönüş
        var la = 39.9300, lo = 32.9200
        for i in 0..<120 {
            t.add(at(i, la, lo))
            if i < 60 { la += 10 / 111_195.0 } else { lo += 10 / (111_195.0 * cos(la * .pi / 180)) }
        }
        lines.append("EGZ|beklenen ~1190 m|ölçülen=\(Int(t.live?.meters ?? 0))|nokta=\(t.live?.points.count ?? 0)")
        let m0 = t.live?.meters ?? 0
        for i in 120..<140 { t.add(at(i, la + Double(i % 2) * 0.00002, lo)) }   // dururken 2 m oynama
        t.add(at(141, la + 0.05, lo)); t.add(at(142, la, lo, 80))                 // sıçrama ve kötü konum
        lines.append("EGZ|dururken eklenen=\(Int((t.live?.meters ?? 0) - m0))")
        lines.append("EGZ|kısa kayıt:"); t.stop(); lines.append("EGZ|kayıt=\(WorkoutLog.all.count)|\(t.note)")
        // gerçek uzunlukta kayıt
        var w = Workout(type: 0); w.start = Date().addingTimeInterval(-900); w.end = Date(); w.meters = 1190
        var a = 39.9300, o = 32.9200
        for i in 0..<120 { w.points.append(Workout.Point(lat: a, lon: o)); if i < 60 { a += 0.00009 } else { o += 0.000117 } }
        WorkoutLog.all = [w]
        lines.append("EGZ|\(w.name)|\(Workout.clock(w.seconds()))|\(w.km)|\(w.pace())|okunan=\(WorkoutLog.all.first == w)")
        var b = w; b.type = 2; lines.append("EGZ|bisiklet hız|\(b.pace())")
        UserDefaults.standard.removeObject(forKey: "findAct")
    }
}
