import CoreLocation
import MapKit
import SwiftUI
import UserNotifications

/// Egzersiz kaydı: telefon konumuyla süre, mesafe, tempo ve rota. Saatte Telefonu bul'a basınca da başlar ve durur.
/// Yönetici: Ali Kıyak
struct Workout: Codable, Identifiable, Equatable {
    struct Point: Codable, Equatable { var lat: Double, lon: Double }
    var id = UUID().uuidString
    var type = 0
    var start = Date()
    var end: Date?
    var meters: Double = 0
    var points: [Point] = []
    /// Saatten gelen: ortalama ve en yüksek nabız için toplam, kalori (kcal), ekranın saatte açık olduğu
    var beats: Int?, beatSum: Int?, top: Int?, kcal: Double?, onWatch: Bool?
    /// Duraklatılan toplam süre ve sürmekte olan duraklatmanın başı
    var paused: Double?, pausedAt: Date?
    var average: Int? { guard let n = beats, let s = beatSum, n > 0 else { return nil }; return s / n }

    static let names = ["Yürüyüş", "Koşu", "Bisiklet", "Dağcılık", "Kuvvet", "Dövüş", "Badminton", "Yoga", "Golf", "Dans", "Diğer"]
    static let icons = ["figure.walk", "figure.run", "bicycle", "figure.hiking", "dumbbell.fill", "figure.martial.arts", "figure.badminton", "figure.yoga", "figure.golf", "figure.dance", "figure.mixed.cardio"]
    /// Yürüyerek ya da sürerek yapılanlarda mesafe ve rota da tutulur
    static func moves(_ t: Int) -> Bool { t < 4 || t == 8 }
    var moving: Bool { Workout.moves(type) }
    var sum: String { moving ? "\(Workout.clock(seconds())), \(km)" : Workout.clock(seconds()) }
    var name: String { Workout.names[max(0, min(Workout.names.count - 1, type))] }
    var icon: String { Workout.icons[max(0, min(Workout.icons.count - 1, type))] }
    func seconds(_ now: Date = Date()) -> Int { max(0, Int((pausedAt ?? end ?? now).timeIntervalSince(start) - (paused ?? 0))) }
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
        return "\(p / 60) dk \(p % 60) sn"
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

    func toggle() { if on { stop("saatteki tuş") } else { start() } }
    func start() {
        guard live == nil else { return }
        let w = Workout(type: WorkoutTracker.type)
        live = w; WorkoutLog.live = w; note = ""
        run()
        bpm = 0; WatchSport.open(w.type)
        Model.keepLog("Egzersiz kaydı başladı: " + w.name)
        // saatte egzersiz ekranı açılacaksa bildirim gönderilmez: geri sayımın üstüne çıkar
        if !WatchSport.pending { started() }
    }
    func started() { if let w = live { tell("\(w.name) kaydı başladı", "Telefondan ya da başlattığın tuşla durdurabilirsin.") } }
    func pause(_ on: Bool) {
        guard var w = live, on != (w.pausedAt != nil) else { return }
        if on { w.pausedAt = Date() } else { w.paused = (w.paused ?? 0) + Date().timeIntervalSince(w.pausedAt ?? Date()); w.pausedAt = nil; last = nil }
        live = w; WorkoutLog.live = w
    }
    func stop(_ why: String = "telefon") {
        guard var w = live else { return }
        WatchSport.log("bitti: " + why + ", \(w.seconds()) sn")
        w.end = max(Date(), w.start)
        WatchSport.close(); bpm = 0
        halt(); live = nil; WorkoutLog.live = nil
        guard w.seconds() >= 20 else { note = "20 saniyeden kısa olduğu için kaydedilmedi."; tell("Egzersiz durdu", note); return }
        var a = WorkoutLog.all; a.insert(w, at: 0); WorkoutLog.all = a
        note = w.moving && w.points.count < 2 ? "Süre kaydedildi, konum gelmediği için rota yok." : "Kaydedildi."
        Model.keepLog("Egzersiz kaydı bitti: \(w.name), \(w.sum)")
        tell("\(w.name) kaydedildi", w.sum)
    }
    /// Uygulama yeniden açıldı
    func resume() {
        guard live == nil, let w = WorkoutLog.live else { return }
        live = w
        if w.onWatch == true { WatchSport.resume() }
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
    /// Saatte geri sayım (3, 2, 1) var: süre onunla aynı anda başlasın
    func watchOpened() {
        guard var w = live else { return }
        w.start = Date().addingTimeInterval(4.4); w.onWatch = true
        live = w; WorkoutLog.live = w
    }
    @Published private(set) var bpm = 0
    func watch(_ r: WatchSport.Live) {
        guard var w = live else { return }
        bpm = r.bpm
        if r.bpm > 0 { w.beats = (w.beats ?? 0) + 1; w.beatSum = (w.beatSum ?? 0) + r.bpm; w.top = max(w.top ?? 0, r.bpm) }
        if r.cal > 0 { w.kcal = Double(r.cal) / 1000 }
        live = w
    }
    private func halt() { timer?.cancel(); timer = nil; lm.stopUpdatingLocation() }
    private func tick() {
        now = Date()
        guard let w = live else { return }
        if now.timeIntervalSince(w.start) > WorkoutTracker.most { stop(); return }
        WatchSport.beat(w)
        if now.timeIntervalSince(saved) > 15 { saved = now; WorkoutLog.live = w }
    }
    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) { for l in locs { add(l) } }
    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}

    func add(_ l: CLLocation) {
        guard var w = live, w.moving, w.pausedAt == nil, l.horizontalAccuracy > 0, l.horizontalAccuracy < 30, l.timestamp >= w.start.addingTimeInterval(-2) else { return }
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
    var bpm: Int? = nil
    private func cell(_ t: String, _ v: String) -> some View {
        VStack(spacing: 2) {
            Text(v).font(.system(size: 21, weight: .semibold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
            Text(t).font(.system(size: 13)).foregroundColor(.gray)
        }.frame(maxWidth: .infinity)
    }
    var body: some View {
        VStack(spacing: 12) {
        if bpm != nil || w.average != nil || w.kcal != nil {
            HStack(spacing: 6) {
                if let b = bpm { cell("Nabız", b > 0 ? "\(b)" : "—") } else { cell("Ortalama nabız", w.average.map { "\($0)" } ?? "—"); cell("En yüksek", w.top.map { "\($0)" } ?? "—") }
                cell("Kalori", w.kcal.map { "\(Int($0)) kcal" } ?? "—")
            }
        }
        HStack(spacing: 6) {
            cell("Süre", Workout.clock(w.seconds(now)))
            if w.moving { cell("Mesafe", w.km); cell(w.type == 2 ? "Hız" : "1 km süresi", w.pace(now)) }
        }
        }
    }
}

struct WorkoutPage: View {
    @ObservedObject private var t = WorkoutTracker.shared
    @AppStorage("egzType") private var type = 0
    @AppStorage("egzWatch") private var watch = true
    @State private var copied = false
    @AppStorage("findAct") private var find = WatchFind.ring
    init() {}

    private func box<V: View>(@ViewBuilder _ v: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 10, content: v).padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
    }
    @ViewBuilder private var top: some View {
        if let w = t.live {
            box {
                Label(w.name + (w.pausedAt == nil ? " sürüyor" : " saatte duraklatıldı"), systemImage: w.icon).font(.system(size: 17, weight: .semibold))
                Numbers(w: w, now: t.now, bpm: w.onWatch == true ? t.bpm : nil)
            }
            if !w.moving { EmptyView() } else if w.points.isEmpty {
                Text("Konum bekleniyor. Açık havada birkaç saniye sürebilir.").font(.footnote).foregroundColor(.orange)
            } else {
                RouteMap(points: w.points, follow: true).frame(height: 230).clipShape(RoundedRectangle(cornerRadius: 20))
            }
            if w.onWatch == true { Button(t.now < WatchSport.probeEnd ? "Saatin fotoğrafını çek" : "Deneme: saatteki yerleri bul") { WatchSport.probe() }.buttonStyle(Pill()) }
            if w.pausedAt != nil { Button("Devam et") { WatchSport.hold = Date().addingTimeInterval(10); t.pause(false) }.buttonStyle(Pill()) }
            Button("Durdur ve kaydet") { t.stop() }.buttonStyle(Pill(fill: Color(red: 0.75, green: 0.22, blue: 0.25)))
        } else {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(Workout.names.indices, id: \.self) { i in
                    Button { type = i } label: {
                        VStack(spacing: 5) {
                            Image(systemName: Workout.icons[i]).font(.system(size: 22, weight: .medium)).frame(height: 26)
                            Text(Workout.names[i]).font(.system(size: 14, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8)
                        }.foregroundColor(type == i ? .white : .uiInk).frame(maxWidth: .infinity).frame(height: 68)
                        .background(RoundedRectangle(cornerRadius: 16).fill(type == i ? ContentView.violet : ContentView.cardFill))
                    }.buttonStyle(.plain)
                }
            }
            if watch, SportFinder.code(type) == nil {
                Text("\(Workout.names[max(0, min(Workout.names.count - 1, type))]) şimdilik yalnız telefonda sayılır. Saatte de açılsın diye alttaki \"Saatteki sporlar\"dan numarasını bul.").font(.footnote).foregroundColor(.orange)
            }
            Button("Başlat") { copied = false; t.start() }.buttonStyle(Pill(fill: ContentView.violet))
        }
    }
    private func row(_ w: Workout) -> some View {
        HStack(spacing: 12) {
            Image(systemName: w.icon).font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
                .frame(width: 34, height: 34).background(RoundedRectangle(cornerRadius: 9).fill(ContentView.violet))
            VStack(alignment: .leading, spacing: 1) {
                Text(w.moving ? "\(w.name), \(w.km)" : w.name).font(.system(size: 17, weight: .medium)).foregroundColor(.uiInk)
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
            if !t.on { box {
                Toggle("Saatte de açılsın", isOn: $watch).tint(ContentView.violet)
                NavigationLink { SportFinderPage() } label: {
                    HStack { Text("Saatteki sporlar").foregroundColor(.uiInk); Spacer(); Text("\(Workout.names.indices.filter { SportFinder.code($0) != nil }.count)/\(Workout.names.count)").foregroundColor(.gray); Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(.gray) }.frame(minHeight: 34).contentShape(Rectangle())
                }.buttonStyle(.plain)
                Text("Saatin egzersiz ekranı açılır, nabız ve kalori kayda eklenir. Saatten bitirirsen kayıt da biter.").font(.footnote).foregroundColor(.gray)
            } }
            if !t.on, !WatchSport.trace.isEmpty {
                Button(copied ? "Kopyalandı" : "Son egzersizin saat kaydını kopyala") { UIPasteboard.general.string = WatchSport.trace.joined(separator: "\n"); copied = true }.buttonStyle(Pill())
            }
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
    @State private var share = false
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if w.points.count > 1 { RouteMap(points: w.points).frame(height: 360).clipShape(RoundedRectangle(cornerRadius: 20)) }
                Numbers(w: w, now: Date()).padding(14).background(RoundedRectangle(cornerRadius: 20).fill(ContentView.cardFill))
                Button { share = true } label: { Label("Paylaş", systemImage: "square.and.arrow.up") }.buttonStyle(Pill(fill: ContentView.violet))
                Button("Kaydı sil") { ask = true }.buttonStyle(Pill(fill: Color(red: 0.75, green: 0.22, blue: 0.25)))
            }.padding(18)
        }
        .background(Color.uiPage.ignoresSafeArea())
        .navigationTitle(w.name + ", " + WorkoutPage.day(w.start)).navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $share) { WorkoutSharePage(w: w) }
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
        var yg = w; yg.type = 7; yg.points = []; lines.append("EGZ|spor|\(yg.name)|\(yg.sum)|simge=\(Workout.icons.filter { UIImage(systemName: $0) == nil })|adet=\(Workout.names.count == Workout.icons.count)|sıradaki=\(SportFinder.next(4, used: [1, 2, 5, 6]))")
        // özet: iki ay, hedef, en iyi gün, önceki dönem
        let c0 = Calendar.current, d0 = c0.date(from: DateComponents(year: 2026, month: 12, day: 28))!
        let rec: [DayRec] = [(0, 5000), (1, 8000), (27, 9000), (28, 3000)].map { var r = DayRec(day: c0.date(byAdding: .day, value: -$0.0, to: d0)!); r.steps = $0.1; r.km = 1.5; r.hours = (0..<24).map { h in h == 8 ? 400 : 0 }; r.meters = (0..<24).map { h in h == 8 ? 280 : 0 }; return r }
        let dg = (0..<3).map { Digest.make($0, 0, rec, [], goal: 7000, now: d0.addingTimeInterval(50000)) }, pm = Digest.make(1, 1, rec, [], goal: 7000, now: d0)
        lines.append("EGZ|özet|gün=\(dg[0].steps)|ay=\(dg[1].steps),\(dg[1].average),\(dg[1].reached),\(dg[1].best?.steps ?? 0)|yıl=\(dg[2].steps)|önceki ay=\(pm.steps)|saat 8=\(dg[1].hours[8].steps),\(dg[1].hours[8].km)|saat 9=\(dg[1].hours[9].steps)")
        // duraklatma süreden düşer
        var pz = w; pz.end = nil; pz.start = Date().addingTimeInterval(-100); pz.paused = 30; pz.pausedAt = Date().addingTimeInterval(-20)
        lines.append("EGZ|duraklatma 50=\(pz.seconds())")
        lines.append("EGZ|saat durumu|" + [(2, 5), (3, 5), (2, 60), (3, 60), (5, 60), (1, 3)].map { "\(WatchSport.react($0.0, sec: $0.1, paused: false))" }.joined(separator: ",") + "|\(WatchSport.react(5, sec: 60, paused: true))")
        UserDefaults.standard.removeObject(forKey: "findAct")
        // KIE OS kaydındaki baytlarla karşılaştır
        func hx(_ a: [UInt8]) -> String { a.map { String(format: "%02x", $0) }.joined() }
        lines.append("EGZ|başlat=\(hx(WatchSport.startPacket(2)) == "01010100010207020100")|bitir=\(hx(WatchSport.statePacket(2)) == "010102")")
        lines.append("EGZ|saniye=\(hx(WatchSport.tick(64)) == "020400000000030400000000050400000000060400000000040440000000")")
        // KIE OS kaydındaki ölçümler: nabız 70…67, SpO2 98, stres 25
        func bytes(_ s: String) -> [UInt8] { var o: [UInt8] = [], k = s.startIndex; while k < s.endIndex { let e = s.index(k, offsetBy: 2); o.append(UInt8(s[k..<e], radix: 16)!); k = e }; return o }
        HealthLog.mergeBody(["01001f6d316b46", "02006a6d316b77", "07006f6d316b82", "0b00fa6d316b43"].map(bytes), ["01002e6d316b000000006200", "02004c6d316b000019000000"].map(bytes))
        // ayarlar: kayıttaki yanıtlar (stres, SpO2, bilek açık; parlaklık 60; 45 sn; 60 dk; 130/50)
        lines.append("EGZ|ayar|\(WatchPrefs.parse([0x07: [0x3c], 0x25: [0x2d, 0], 0x5c: [0x3c], 0x5d: [0x82, 0x32, 1], 0x90: bytes("f8d32020")]))")
        alarms(&lines, bytes)
        lines.append("EGZ|hazır kadran=\(BuiltinFaces.packet(3) == bytes("ffffffffff03ffff"))")
        // parlaklığa göre pil: örnek kayıtta gündüz %60 saatte 1, %100 saatte 1,4; gece ikisi de 0,4
        let oldLog = UserDefaults.standard.data(forKey: "batteryLog"), oldMarks = LightUse.all()
        LightUse.sample()
        for n in [false, true] {
            let r = LightUse.rows(BatteryLog.all(), LightUse.all(), [], night: n, from: 1320, to: 420)
            lines.append("EGZ|parlaklık|gece=\(n)|" + r.map { "\($0.light):\(Int($0.hours))sa,\(LightUse.text($0.perHour))" }.joined(separator: " ") + "|" + LightUse.result(r, night: n))
        }
        UserDefaults.standard.set(oldLog, forKey: "batteryLog"); LightUse.save(oldMarks)
        lines.append("EGZ|ayar ilk|\(WatchPrefs.parse([0x90: bytes("f8930000")]))")
        // hareket kayıtları: KIE OS ekranında toplam 55 adım, 0,02 km, 10 kalori, 1 dakika
        let raw54 = ["0100046e316b000000008813000000000000000000000600000000000000d0745300", "01003f71316b37000000e80300001d00000001000000000028000000000001000000", "01002373316b00000000a00f00000000000000000000000028000000000001000000"].map(bytes)
        HealthLog.merge(raw54, [])
        let mv = HealthLog.steps.filter { raw54.map { HealthLog.le32($0, 2) }.contains(Int($0.t.timeIntervalSince1970)) }
        lines.append("EGZ|hareket|adım=\(mv.reduce(0) { $0 + $1.steps })|kcal=\(mv.reduce(0.0) { $0 + $1.kcal })|km=\(mv.reduce(0.0) { $0 + $1.km })|dk=\(mv.reduce(0.0) { $0 + $1.minutes })")
        lines.append("EGZ|nabız|\(HealthLog.heartCard)")
        lines.append("EGZ|spo2|\(HealthLog.oxygenCard)|stres|\(HealthLog.stressCard)")
        let raw = "0001020101050204906d316b0304000000000404b80b00000504000000000604310000000701720804000000000904000000"
        var by: [UInt8] = [], k = raw.startIndex
        while k < raw.endIndex { let e = raw.index(k, offsetBy: 2); by.append(UInt8(raw[k..<e], radix: 16)!); k = e }
        lines.append("EGZ|canlı|\(WatchSport.parse(by))")
        WorkoutLog.all = WorkoutLog.all.map { var x = $0; x.beats = 10; x.beatSum = 1120; x.top = 130; x.kcal = 71.4; return x }
    }
}
