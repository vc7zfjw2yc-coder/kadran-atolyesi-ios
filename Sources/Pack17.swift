import CoreLocation
import CoreMotion
import SwiftUI
import UIKit

/// On yedinci paket (1.1.2027): Son yolculuk, Yürüyüş, Kartlı hava, Güneş yayı. Yönetici: Ali Kıyak
/// Bulut fotoğrafları Thomas Bresson (CC BY 3.0), Ay NASA
/// Fotoğraflı güneş yayı: ağaçlar ve deniz Gerry Johansson (CC BY 4.0), güneş Yowan christo (CC BY-SA 4.0), kumsal Owen Au (CC BY 3.0), gece nanamori (CC BY 3.0), ay John Champion (CC BY 2.0); kesildi, renkleri değişti

// MARK: - Son yol (yolculuk ya da yürüyüş)
struct TripCard: Codable, Equatable {
    var start = Date(), minutes = 0, km = 0.0, steps: Int?, from = "", to = "", pts: [[Int]] = []
    var id: String { "\(Int(start.timeIntervalSince1970))-\(Int(km * 10))-\(from)-\(to)" }
    var kmText: String { km >= 100 ? "\(Int(km.rounded()))" : String(format: km < 1 ? "%.2f" : "%.1f", km).replacingOccurrences(of: ".", with: ",") }
    var time: (String, String) { minutes < 100 ? ("\(max(1, minutes))", "dk") : (String(format: "%d:%02d", minutes / 60, minutes % 60), "sa") }
    /// Bir km'nin süresi: "12:49 dk/km"
    var pace: String {
        guard km > 0.05 else { return "" }
        let s = Int((Double(max(1, minutes)) * 60 / km).rounded())
        return s < 6000 ? String(format: "%d:%02d dk/km", s / 60, s % 60) : ""
    }
    private static var ud: UserDefaults { .standard }
    private static func load(_ k: String) -> TripCard? { ud.data(forKey: k).flatMap { try? JSONDecoder().decode(TripCard.self, from: $0) } }
    private static func save(_ k: String, _ c: TripCard?) { ud.set(c.flatMap { try? JSONEncoder().encode($0) }, forKey: k) }
    static var trip: TripCard? { get { load("sonYolculuk") } set { save("sonYolculuk", newValue) } }
    static var walk: TripCard? { get { load("sonYuruyus") } set { save("sonYuruyus", newValue) } }

    // MARK: Araçlarım'dan gelen yolculuk
    private static var asking = false
    static func pull() {
        guard !asking, let y = RotaKopru.oku(), y.km10 > 0, y.nokta.count > 1 else { return }
        let at = RotaKopru.zaman(y.basla)
        if let t = trip, abs(t.start.timeIntervalSince(at)) < 30, Int((t.km * 10).rounded()) == y.km10, !t.from.isEmpty || !t.to.isEmpty { return }
        // adı öğrenilemediyse saatte bir yeniden sorulur
        let tag = "\(y.basla)-\(y.km10)"
        if ud.string(forKey: "yolSoruldu") == tag, Date().timeIntervalSince(ud.object(forKey: "yolSorulduAn") as? Date ?? .distantPast) < 3600 { return }
        ud.set(tag, forKey: "yolSoruldu"); ud.set(Date(), forKey: "yolSorulduAn")
        asking = true
        Task { @MainActor in
            let a = await place(y.ilk), b = await place(y.son)
            asking = false
            var c = TripCard()
            c.start = at; c.minutes = y.dakika; c.km = Double(y.km10) / 10; c.from = a; c.to = b
            c.pts = y.nokta.map { [$0.0, $0.1] }
            guard c != trip else { return }
            trip = c
            Model.keepLog("Son yolculuk Araçlarım'dan alındı: \(c.kmText) km")
            PackFace.changed(PackFace.trip)
            pull()   // bu sırada yenisi geldiyse
        }
    }
    static func place(_ p: (Double, Double)) async -> String {
        let l = CLLocation(latitude: p.0, longitude: p.1)
        guard let k = try? await CLGeocoder().reverseGeocodeLocation(l, preferredLocale: Locale(identifier: "tr_TR")).first else { return "" }
        var s = k.subLocality ?? k.locality ?? k.subAdministrativeArea ?? ""
        for e in [" Mahallesi", " Mah.", " Mh."] { s = s.replacingOccurrences(of: e, with: "") }
        return s
    }
    static func listen() {
        pull()
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, _, _, _ in DispatchQueue.main.asyncAfter(deadline: .now() + 1) { TripCard.pull() } }, (RotaKopru.ad + "0") as CFString, nil, .deliverImmediately)
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in pull() }
        WalkTrack.shared.resume()
    }
}

// MARK: - Yürüyüş kaydı
/// Başlat ile Bitir arasında telefonun konumu yolu çizer, adımı iPhone'un adım sayacı verir
final class WalkTrack: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = WalkTrack()
    private let lm = CLLocationManager(), ped = CMPedometer()
    private var ud: UserDefaults { .standard }
    private var last: CLLocation?
    @Published private(set) var meters = 0.0
    @Published private(set) var steps: Int?
    @Published private(set) var denied = false
    @Published var note = ""
    var on: Bool { ud.object(forKey: "yuruBas") != nil }
    var start: Date { ud.object(forKey: "yuruBas") as? Date ?? Date() }
    private(set) var pts: [Double] = []

    override init() {
        super.init()
        lm.delegate = self
        lm.desiredAccuracy = kCLLocationAccuracyBest; lm.distanceFilter = 5
        lm.activityType = .fitness; lm.pausesLocationUpdatesAutomatically = false
    }
    func begin() {
        guard !on else { return }
        meters = 0; steps = nil; last = nil; pts = []; note = ""
        ud.set(Date(), forKey: "yuruBas"); ud.set(0.0, forKey: "yuruM"); ud.set([Double](), forKey: "yuruYol"); ud.set(Date(), forKey: "yuruSon")
        if lm.authorizationStatus == .notDetermined { lm.requestWhenInUseAuthorization() }
        run()
        objectWillChange.send()
        Model.keepLog("Yürüyüş başladı")
    }
    /// Uygulama yeniden açıldıysa yarım kalan yürüyüş sürer
    func resume() {
        guard on else { return }
        meters = ud.double(forKey: "yuruM"); pts = ud.array(forKey: "yuruYol") as? [Double] ?? []
        if pts.count > 1 { last = CLLocation(latitude: pts[pts.count - 2], longitude: pts[pts.count - 1]) }
        run()
    }
    private func run() {
        lm.allowsBackgroundLocationUpdates = true
        lm.showsBackgroundLocationIndicator = true
        lm.startUpdatingLocation()
        if CMPedometer.isStepCountingAvailable() {
            ped.startUpdates(from: start) { [weak self] d, _ in
                guard let n = d?.numberOfSteps.intValue else { return }
                DispatchQueue.main.async { self?.steps = n }
            }
        }
    }
    private func halt() {
        lm.stopUpdatingLocation(); lm.allowsBackgroundLocationUpdates = false
        ped.stopUpdates()
        for k in ["yuruBas", "yuruM", "yuruYol", "yuruSon"] { ud.removeObject(forKey: k) }
        last = nil
        objectWillChange.send()
    }
    func cancel() { halt(); note = "" }
    /// end: unutulduysa son hareketin anı
    func finish(_ end: Date = Date()) {
        guard on else { return }
        let from = start, m = meters, route = pts
        guard m >= 50, route.count >= 4 else { halt(); note = "Yol çok kısa, kaydedilmedi."; return }
        var c = TripCard()
        c.start = from; c.minutes = max(1, Int((end.timeIntervalSince(from) / 60).rounded())); c.km = (m / 10).rounded() / 100; c.steps = steps
        let line: [(Double, Double)] = stride(from: 0, to: route.count - 1, by: 2).map { (route[$0], route[$0 + 1]) }
        c.pts = RotaKopru.cizgi(line).map { [$0.0, $0.1] }
        func done(_ n: Int?) {
            var k = c; k.steps = n ?? c.steps
            TripCard.walk = k
            note = "Yürüyüş kaydedildi."
            Model.keepLog("Yürüyüş bitti: \(k.kmText) km, \(k.minutes) dk")
            PackFace.changed(PackFace.walk)
            objectWillChange.send()
        }
        if CMPedometer.isStepCountingAvailable(), CMPedometer.authorizationStatus() == .authorized {
            ped.queryPedometerData(from: from, to: end) { d, _ in let n = d?.numberOfSteps.intValue; DispatchQueue.main.async { done(n) } }
        } else { done(nil) }
        halt()
    }
    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        guard on else { return }
        for l in locs where l.horizontalAccuracy > 0 && l.horizontalAccuracy < 30 && l.timestamp > start.addingTimeInterval(-5) {
            guard let p = last else { last = l; pts += [l.coordinate.latitude, l.coordinate.longitude]; continue }
            let d = l.distance(from: p), s = l.timestamp.timeIntervalSince(p.timestamp)
            // dururken oynayan konum sayılmaz; 15 km/sa üstü yürüyüş değildir
            guard d >= max(8, l.horizontalAccuracy * 0.6), s > 0, d / s < 4.2 else { continue }
            meters += d; last = l
            pts += [l.coordinate.latitude, l.coordinate.longitude]
            ud.set(meters, forKey: "yuruM"); ud.set(pts, forKey: "yuruYol"); ud.set(Date(), forKey: "yuruSon")
        }
        // unutuldu: 30 dakikadır yürünmüyor
        if let t = ud.object(forKey: "yuruSon") as? Date, Date().timeIntervalSince(t) > 1800 { finish(t) }
    }
    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}
    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) { denied = m.authorizationStatus == .denied || m.authorizationStatus == .restricted }
}

// MARK: - Sayfalar
struct TripSummary: View {
    let c: TripCard, walk: Bool
    private func cell(_ v: String, _ u: String, _ t: String) -> some View {
        VStack(spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 3) { Text(v).font(.system(size: 22, weight: .semibold)).monospacedDigit(); if !u.isEmpty { Text(u).font(.footnote) } }
            Text(t).font(.footnote).foregroundColor(.gray)
        }.frame(maxWidth: .infinity)
    }
    var body: some View {
        VStack(spacing: 12) {
            TripLine(pts: c.pts).stroke(Color(red: 0.3, green: 0.76, blue: 0.45), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)).frame(height: 150).padding(.top, 6)
            HStack {
                cell(c.kmText, "km", "Mesafe"); cell(c.time.0, c.time.1, "Süre")
                if walk { cell(c.steps.map { CarCardState.num($0) } ?? "—", "", "Adım") } else { cell("\(Int((c.km * 60 / Double(max(1, c.minutes))).rounded()))", "km/sa", "Ortalama hız") }
            }
            Text(c.start.formatted(.dateTime.locale(Locale(identifier: "tr_TR")).weekday(.abbreviated).day().month(.abbreviated).hour().minute())).font(.footnote).foregroundColor(.gray)
        }.padding(.vertical, 4)
    }
}
struct TripLine: Shape {
    let pts: [[Int]]
    func path(in r: CGRect) -> Path {
        var p = Path()
        let q = PackFace.place(pts, r)
        guard q.count > 1 else { return p }
        p.move(to: q[0]); for x in q.dropFirst() { p.addLine(to: x) }
        return p
    }
}
struct TripPage: View {
    private let c = TripCard.trip
    var body: some View {
        Form {
            if let c = c { Section("Son yolculuk") { TripSummary(c: c, walk: false) } }
            Section { } footer: { Text(c == nil ? "Araçlarım'ın yeni sürümünü kur. Bir yolculuk bitince yolu buraya kendiliğinden gelir." : "Yolculuk bitince Araçlarım'dan kendiliğinden gelir, kadran bir kez yüklenir. Yarım km'den kısa yollar gelmez.") }
        }
    }
}
struct WalkPage: View {
    @ObservedObject private var w = WalkTrack.shared
    @State private var ask = false
    var body: some View {
        Form {
            if w.on {
                Section {
                    TimelineView(.periodic(from: .now, by: 1)) { t in
                        let s = max(0, Int(t.date.timeIntervalSince(w.start)))
                        VStack(spacing: 6) {
                            Text(s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%02d:%02d", s / 60, s % 60)).font(.system(size: 44, weight: .semibold)).monospacedDigit()
                            Text(String(format: "%.2f km", w.meters / 1000).replacingOccurrences(of: ".", with: ",") + (w.steps.map { " · \($0) adım" } ?? "")).foregroundColor(.gray)
                        }.frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    Button { w.finish() } label: { Text("Bitir").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6) }.buttonStyle(.borderedProminent).tint(.red)
                    Button("Kaydetmeden vazgeç") { ask = true }.frame(maxWidth: .infinity)
                        .confirmationDialog("Bu yürüyüş silinsin mi?", isPresented: $ask, titleVisibility: .visible) { Button("Sil", role: .destructive) { w.cancel() }; Button("Devam et", role: .cancel) {} }
                } footer: { Text("Telefonu cebine koyup yürü, uygulama arkada çalışır. Uygulamayı yukarı kaydırıp kapatma.") }
            } else {
                Section {
                    Button { w.begin() } label: { Text("Başlat").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6) }.buttonStyle(.borderedProminent).tint(Color(red: 0.16, green: 0.66, blue: 0.53))
                } footer: {
                    if w.denied { Text("Konum izni kapalı. iPhone Ayarlar › Kadran Atölyesi › Konum'dan aç.").foregroundColor(.orange) }
                    else { Text(w.note.isEmpty ? "Yürüdüğün yolu çizer. Bitir'e basınca Yürüyüş kadranı saatteyse bir kez yüklenir. 30 dakika durursan kendisi biter." : w.note) }
                }
            }
            if let c = TripCard.walk { Section("Son yürüyüş") { TripSummary(c: c, walk: true) } }
        }
    }
}

// MARK: - Kadranlar
extension PackFace {
    /// Noktaları kutuya ortalar
    static func place(_ pts: [[Int]], _ r: CGRect) -> [CGPoint] {
        let p = pts.filter { $0.count == 2 }
        guard p.count > 1 else { return [] }
        let xs = p.map { CGFloat($0[0]) }, ys = p.map { CGFloat($0[1]) }
        let w = max(1, xs.max()! - xs.min()!), h = max(1, ys.max()! - ys.min()!), k = min(r.width / w, r.height / h)
        let ox = r.midX - w * k / 2 - xs.min()! * k, oy = r.midY - h * k / 2 - ys.min()! * k
        return p.map { CGPoint(x: ox + CGFloat($0[0]) * k, y: oy + CGFloat($0[1]) * k) }
    }
    static func routeFace(_ c: TripCard?, _ walk: Bool) -> Renderer.Layout {
        let bg = ground([Draw.rgb(27, 29, 32), Draw.rgb(5, 5, 6), Draw.rgb(4, 4, 5)], [0, 0.6, 1]), g = bg.ctx
        let gray = Draw.rgb(163, 167, 173), t = Templates.now()
        var L = Renderer.Layout(bg: bg)
        Renderer.drawText(bg, walk ? "Yürüyüş" : "Yolculuk", sys(27, .semibold), 42, 70, Draw.rgb(90, 169, 238))
        // saat, sağa dayalı
        let f = sys(34, .semibold), d = Draw.Digits(f, white), gap = 10, x0 = 368 - 4 * d.w - gap
        L.items.append(d.item(x0, 70, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(d.item(x0 + 2 * d.w + gap, 70, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.2, 0.74] as [CGFloat] { Draw.dot(g, CGFloat(x0 + 2 * d.w) + CGFloat(gap) / 2, 70 - f.capHeight * q, 2.2, 2.2, white) }
        mid(bg, walk ? "Son yürüyüş" : "Son yolculuk", sys(32, .semibold), 205, 128, white)
        guard let c = c else {
            let a = walk ? ["Araçlar › Yürüyüş'ten", "Başlat'a bas"] : ["İlk yolculuğun bitince", "yolu burada çizilir"]
            for (i, s) in a.enumerated() { mid(bg, s, sys(22, .regular), 205, 240 + CGFloat(i) * 32, gray) }
            return L
        }
        let df = DateFormatter(); df.locale = Locale(identifier: "tr_TR"); df.dateFormat = "EEE dd MMM HH:mm"
        mid(bg, df.string(from: c.start), sys(21, .regular), 205, 160, gray)
        let speed = "\(Int((c.km * 60 / Double(max(1, c.minutes))).rounded()))"
        var rows: [(String, String, String)] = [(c.kmText, "km", "Mesafe"), (c.time.0, c.time.1, "Süre")]
        rows.append(walk ? (c.steps.map { CarCardState.num($0) } ?? "—", "", "Adım") : (speed, "km/sa", "Ortalama hız"))
        for (i, r) in rows.enumerated() {
            let y = 218 + CGFloat(i) * 78, big = sys(42, .medium)
            Renderer.drawText(bg, r.0, big, 42, y, white)
            if !r.1.isEmpty { Renderer.drawText(bg, r.1, sys(21, .medium), 42 + Renderer.advance(big, r.0) + 5, y, white) }
            Renderer.drawText(bg, r.2, sys(19, .regular), 42, y + 24, gray)
        }
        // yol çizgisi; bayrak için üstte yer bırakılır
        let q = place(c.pts, CGRect(x: 208, y: 216, width: 150, height: 170))
        if let a = q.first, let b = q.last, q.count > 1 {
            let p = UIBezierPath(); p.move(to: a); for x in q.dropFirst() { p.addLine(to: x) }
            g.saveGState(); g.setLineWidth(5); g.setLineJoin(.round); g.setLineCap(.round); g.setStrokeColor(Draw.rgb(76, 194, 116).cgColor); g.strokePart(p); g.restoreGState()
            func knot(_ k: CGPoint) { Draw.dot(g, k.x, k.y, 7.5, 7.5, white); Draw.dot(g, k.x, k.y, 4.2, 4.2, Draw.rgb(17, 17, 17)) }
            knot(a)
            box(bg, CGRect(x: b.x - 1.2, y: b.y - 30, width: 2.4, height: 30), 0, white)
            for i in 0..<4 { for j in 0..<3 { box(bg, CGRect(x: b.x + 1 + CGFloat(i) * 4.5, y: b.y - 30 + CGFloat(j) * 4.5, width: 4.5, height: 4.5), 0, (i + j) % 2 == 0 ? white : Draw.rgb(51, 51, 51)) } }
            knot(b)
        }
        box(bg, CGRect(x: 42, y: 418, width: 326, height: 1.5), 0, UIColor(white: 1, alpha: 0.15))
        var low = walk ? c.pace : [c.from, c.to].filter { !$0.isEmpty }.joined(separator: " → ")
        if !walk, c.from == c.to { low = c.from }
        let z = fit(low, 20, .medium, 290, least: 14)
        mid(bg, z.1, z.0, 205, 455, gray)
        return L
    }

    // MARK: Kartlı hava: resim, derece ve semt saatte kendisi değişir
    static func sheetFace() -> Renderer.Layout {
        let bg = ground([Draw.rgb(198, 198, 198), Draw.rgb(159, 159, 159)], [0, 1]), c = bg.ctx
        // kartın gölgesi
        for k in stride(from: 9, through: 1, by: -1) { box(bg, CGRect(x: -40, y: 152 + CGFloat(k), width: 302 + CGFloat(k) * 1.6, height: 300 + CGFloat(k) * 1.7), CGFloat(k) * 2, UIColor(white: 0, alpha: 0.05)) }
        c.setFillColor(Draw.rgb(28, 28, 29).cgColor); c.fillBox(CGRect(x: 0, y: 152, width: 262, height: 300))
        var L = Renderer.Layout(bg: bg)
        let ink = FaceLook.ground() == nil ? Draw.rgb(74, 74, 74) : white, t = Templates.now(), gray = Draw.rgb(141, 141, 144)
        let f = sys(64, .light), d = Draw.Digits(f, ink), gap = 17, x0 = 372 - 4 * d.w - gap
        L.items.append(d.item(x0, 122, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(d.item(x0 + 2 * d.w + gap, 122, DataType.minute, Align.left, t.m, pad2: true))
        for q in [0.08, 0.68] as [CGFloat] { Draw.dot(c, CGFloat(x0 + 2 * d.w) + CGFloat(gap) / 2, 122 - f.capHeight * q, 3, 3, ink) }
        Draw.city(&L, { sys($0, .regular) }, 28, 36, 200, white, maxW: 200, left: true)
        Renderer.drawText(bg, CityPic.province, sys(18, .regular), 37, 228, gray)
        // gün: "Cum 01 Oca"
        let sf = sys(19, .regular), sd = Draw.Digits(sf, gray), sp = Int(ceil(Renderer.advance(sf, " "))) + 1
        let days: [String] = Gallery.trDaysFull.map { ["Çarşamba": "Çar", "Perşembe": "Per", "Pazartesi": "Pzt", "Cumartesi": "Cmt"][$0] ?? String($0.prefix(3)) }
        let wd = Draw.words(days, sf, gray, align: 1), mo = Draw.words(Gallery.monthsTitle.map { String($0.prefix(3)) }, sf, gray, align: -1)
        let edge: Int = 36 + Int(ceil(days.map { Renderer.advance(sf, $0) }.max() ?? 34))
        L.items.append(Renderer.Item(5, wd.imgs, edge - wd.w + 2, 424 - wd.up, type: DataType.weekday, sample: t.dow))
        L.items.append(sd.item(edge + sp, 424, DataType.day, Align.left, t.day, pad2: true))
        L.items.append(Renderer.Item(5, mo.imgs, edge + 2 * sp + 2 * sd.w - 2, 424 - mo.up, type: DataType.month, sample: t.month))
        // derece
        let tf = sys(46, .bold), light = Draw.rgb(211, 211, 216), td = Draw.Digits(tf, light), deg = Int(ceil(Renderer.advance(tf, "°"))), r = 246 - deg
        let it = td.item(r, 426, Weather.typeTemp, Align.right, UserDefaults.standard.object(forKey: "cTemp") as? Int ?? 21)
        it.tag = "sabit_hava"
        L.items.append(it)
        Renderer.drawText(bg, "°", tf, CGFloat(r), 426, light)
        // hava resmi kartın dışına taşar
        L.items.append(Renderer.Item(5, GlassWx.live.map { PicFace.pic("kh_" + $0) }, 92, 200, type: Weather.typeIcon, sample: WxStamp.nowSlot))
        return L
    }
}

/// Güneş yayı: güneş gün içinde 7 adım, gece ay 3 adım yürür. Gökyüzü ve güneşin yeri, hava paketindeki tek basamaklı sayıyla
/// (LiveSky'daki yol) değişir, yükleme istemez. En yüksek ve en düşük derece çizilidir, günde bir yenilenir
enum SunArc {
    private static var ud: UserDefaults { .standard }
    static var onWatch: Bool { Gallery.name(ud.object(forKey: "faceTpl") as? Int ?? -1).map { PackFace.arcs.contains($0) } ?? false }
    /// Derecenin yeri: yüklemeden beri en çok basamak. 9 ile 10 arasında gidip gelirken yeniden yüklenmesin
    static var cells: Int { max(Glass.cellsNow, ud.integer(forKey: "yayBasamak")) }
    static func loaded() { ud.set(Glass.cellsNow, forKey: "yayBasamak") }

    private static func mins(_ k: String) -> Int? {
        guard let t = (ud.stringArray(forKey: k) ?? []).first else { return nil }
        let p = t.split(separator: ":").compactMap { Int($0) }
        return p.count == 2 ? p[0] * 60 + p[1] : nil
    }
    static func index(_ now: Date = PackFace.now) -> Int {
        let c = Calendar.current, m = c.component(.hour, from: now) * 60 + c.component(.minute, from: now)
        return step(m, mins("xRise") ?? 420, mins("xSet") ?? 1110)
    }
    /// 0-6 gündüz, 7-9 gece
    static func step(_ m: Int, _ rise: Int, _ set: Int) -> Int {
        guard set > rise else { return m >= 420 && m < 1110 ? 3 : 8 }
        if m >= rise, m < set { return min(6, (m - rise) * 7 / (set - rise)) }
        let night = 1440 - (set - rise), past = (m - set + 1440) % 1440
        return 7 + min(2, past * 3 / max(1, night))
    }
    private static func sky(_ i: Int) -> Bitmap {
        let b = Bitmap(Renderer.W, Renderer.H), c = b.ctx, night = i > 6
        let u: CGFloat = night ? (CGFloat(i - 7) + 0.5) / 3 : (CGFloat(i) + 0.5) / 7
        let k: CGFloat = night ? 0 : pow(sin(.pi * u), 0.7)
        // satır satır düz renk: hazır geçiş noktaları karıştırıyor, kadran saate sığmıyordu (1,2 MB)
        let jog: [CGFloat] = [-4, 0, -2, 2, -3, 1, -1, 3]
        func row(_ y: Int, _ x0: CGFloat, _ x1: CGFloat, _ col: UIColor) { c.setFillColor(col.cgColor); c.fillBox(CGRect(x: x0, y: CGFloat(y), width: x1 - x0, height: 1)) }
        func mix(_ a: (CGFloat, CGFloat, CGFloat), _ b: (CGFloat, CGFloat, CGFloat)) -> [CGFloat] { [a.0 + (b.0 - a.0) * k, a.1 + (b.1 - a.1) * k, a.2 + (b.2 - a.2) * k] }
        let top = mix((12, 16, 40), (22, 92, 178)), low = mix((38, 44, 84), (84, 158, 236))
        for y in 0..<Renderer.H {
            let f = CGFloat(y) / CGFloat(Renderer.H - 1), j = jog[y % 8]
            let p: [CGFloat] = (0..<3).map { q in
                let v: CGFloat = top[q] + (low[q] - top[q]) * f
                return max(0, min(255, (v + (q == 1 ? j / 2 : j)).rounded()))
            }
            row(y, 0, CGFloat(Renderer.W), Draw.rgb(p[0], p[1], p[2]))
        }
        // yay, aşağı doğru söner
        let o = CGPoint(x: 205, y: 430), r: CGFloat = 170
        c.saveGState()
        c.addEllipse(in: CGRect(x: o.x - r - 13, y: o.y - r - 13, width: 2 * r + 26, height: 2 * r + 26))
        c.addEllipse(in: CGRect(x: o.x - r + 13, y: o.y - r + 13, width: 2 * r - 26, height: 2 * r - 26))
        c.clip(using: .evenOdd)
        c.clip(to: CGRect(x: 0, y: 240, width: 410, height: 156))
        for y in 244..<394 {
            let f: CGFloat = max(0, min(1, (CGFloat(y) - 250) / 145))
            row(y, 0, CGFloat(Renderer.W), UIColor(white: 1, alpha: 0.46 * (1 - f)))
        }
        c.restoreGState()
        // güneş ya da ay, kenarı yumuşak
        let a: CGFloat = .pi * (1 - (0.17 + 0.66 * u)), x = o.x + r * cos(a), y = o.y - r * sin(a)
        let col = night ? Draw.rgb(230, 228, 234) : k > 0.6 ? Draw.rgb(255, 194, 26) : Draw.rgb(244, 182, 74)
        for z in [30, 27, 24, 21] as [CGFloat] { Draw.dot(c, x, y, z, z, col.withAlphaComponent(0.2)) }
        Draw.dot(c, x, y, 18, 18, col)
        return b
    }
    static func face(pics: String? = nil) -> Renderer.Layout {
        let photo = pics != nil
        let white = UIColor.white, n = index(), W = Renderer.W, H = Renderer.H, t = Templates.now()
        let cf = PackFace.fit(ud.string(forKey: "xCity") ?? "", 26, .medium, 170, least: 15), tf = PackFace.sys(70, .light), td = Draw.Digits(tf, white)
        let right = 40 + cells * td.w, lf = PackFace.sys(20, .regular)
        func deg(_ k: String) -> String { (ud.object(forKey: k) as? Int).map { "\($0)°" } ?? "--" }
        let range = "Y:" + deg("dHi") + " D:" + deg("dLo")
        // fotoğraflı: gündüz ağaçlar ve deniz, sabah ve akşam kumsal, gece ağaçlar; güneş ve ay da fotoğraf (Resources/Cizim/yayf_*)
        let full: [Bitmap] = (0..<10).map { pics != nil ? PicFace.pic("\(pics ?? "")\($0)") : sky($0) }
        let bg = Bitmap(W, H); bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        var L = Renderer.Layout(bg: bg)
        let tw = W / 2, th = H / 2
        // fotoğrafta güneş yalnız orta şeritte gezer: üst ve alt parçalar aynı kalır, bir kez yazılır
        let parts: [(Int, Int, Int, Int)] = photo ? [(0, 0, tw, 190), (tw, 0, tw, 190), (0, 190, tw, 230), (tw, 190, tw, 230), (0, 420, W, 82)] : [(0, 0, tw, th), (tw, 0, tw, th), (0, th, tw, th), (tw, th, tw, th)]
        for (x, y, pw, ph) in parts {
            let r = CGRect(x: x, y: y, width: pw, height: ph)
            let it = Renderer.Item(6, full.map { Gallery.crop($0, r) }, x, y, type: LiveText.typeCity, align: Align.left, dw: pw, dh: ph, sample: n)
            it.tag = LiveSky.tag
            L.items.append(it)
        }
        // değişmeyen yazılar gökyüzünün üstünde tek saydam resim: semt, derece işareti, en yüksek ve en düşük
        let over = Bitmap(340, 116)
        Renderer.drawText(over, cf.1, cf.0, 44 - 36, 76 - 46, white)
        Renderer.drawText(over, "°", tf, CGFloat(right) - 36, 142 - 46, white)
        PackFace.right(over, range, lf, 368 - 36, 142 - 46, white)
        let ov = Renderer.Item(4, [over], 36, 46); ov.tag = LiveSky.overlayTag
        L.items.append(ov)
        // hava simgesi ve yazısı
        let wf = PackFace.sys(21, .medium), w = Int(ceil(GlassWx.words.values.map { Renderer.advance(wf, $0) }.max() ?? 150)) + 6, sun = Draw.rgb(255, 210, 31)
        let icons: [String: ([String], UIColor)] = ["gunes": (["sun.max.fill"], sun), "ay": (["moon.stars.fill", "moon.fill"], white), "bulut": (["cloud.fill"], white), "parcali": (["cloud.sun.fill"], white), "parcaliay": (["cloud.moon.fill"], white),
            "yagmur": (["cloud.rain.fill"], white), "kar": (["cloud.snow.fill"], white), "firtina": (["cloud.bolt.fill"], white), "sis": (["cloud.fog.fill"], white)]
        var both: [String: Bitmap] = [:]
        for (k, s) in GlassWx.words {
            if photo { let b = Bitmap(w, 30); PackFace.right(b, s, wf, CGFloat(w) - 2, 22, white); both[k] = b; continue }
            let b = Bitmap(w, 72), ic = icons[k] ?? (["cloud.fill"], white)
            Gallery.symAny(b, ic.0, 30, ic.1, cx: CGFloat(w) - 20, cy: 20)
            PackFace.right(b, s, wf, CGFloat(w) - 2, 62, white)
            both[k] = b
        }
        L.items.append(Renderer.Item(5, GlassWx.live.compactMap { both[$0] }, 370 - w, photo ? 90 : 50, type: Weather.typeIcon, sample: WxStamp.nowSlot))
        let it = td.item(right, 142, Weather.typeTemp, Align.right, ud.object(forKey: "cTemp") as? Int ?? 21)
        it.tag = "sabit_hava"
        L.items.append(it)
        // saat ve gün. Noktalar canlı zeminin üstünde kalsın diye ayrı küçük resim
        let hf = PackFace.sys(76, .semibold), hd = Draw.Digits(hf, white), gap = 20, x0 = 205 - (4 * hd.w + gap) / 2
        L.items.append(hd.item(x0, 392, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(hd.item(x0 + 2 * hd.w + gap, 392, DataType.minute, Align.left, t.m, pad2: true))
        let dots = Bitmap(gap, 60)
        for q in [0.2, 0.74] as [CGFloat] { Draw.dot(dots.ctx, CGFloat(gap) / 2, 58 - hf.capHeight * q, 4.7, 4.7, white) }
        let di = Renderer.Item(4, [dots], x0 + 2 * hd.w, 334); di.tag = LiveSky.overlayTag
        L.items.append(di)
        PackFace.day(&L, 21, 428, true, Draw.rgb(223, 231, 245), .medium, first: true)
        return L
    }
}

extension FaceCheck {
    static func pack17(_ lines: inout [String], _ one: (String, String, UIImage?, Look1) -> Void) {
        let ud = UserDefaults.standard, c = Calendar.current
        ud.set("Mamak", forKey: "xCity"); ud.set("Ankara", forKey: "cityIl"); ud.set(["08:06"], forKey: "xRise"); ud.set(["17:32"], forKey: "xSet"); ud.set(6, forKey: "dHi"); ud.set(-2, forKey: "dLo")
        pcSaat(&lines); pcIs(&lines)
        // köprü: 300 noktalı yol
        let raw: [(Double, Double)] = (0..<300).map { i in let a = Double(i) / 300 * 5.2; return (39.93 + 0.021 * sin(a) + 0.002 * sin(a * 9), 32.94 + 0.03 * cos(a) + 0.002 * cos(a * 7)) }
        var y = RotaKopru.Yol(); y.basla = RotaKopru.dakikaNo(Date().timeIntervalSince1970); y.dakika = 24; y.km10 = 123; y.ilk = (39.93, 32.97); y.son = (39.92, 32.95); y.nokta = RotaKopru.cizgi(raw)
        let k = RotaKopru.coz(RotaKopru.sayilar(y)); var bad = RotaKopru.sayilar(y); bad[5] ^= 1 << 57
        lines.append("ROTA|köşe \(y.nokta.count)|aynı \(k == y)|bozuk \(RotaKopru.coz(bad) == nil)|yer \(k?.ilk.0 ?? 0),\(k?.ilk.1 ?? 0)")
        RotaKopru.yaz(y); lines.append("ROTACANLI|\(RotaKopru.oku() == y)")
        TripCard.trip = nil; TripCard.walk = nil
        for n in [PackFace.trip, PackFace.walk] { one(n, "bos", nil, Look1()) }
        var t = TripCard(); t.start = c.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 17, minute: 40))!; t.minutes = 24; t.km = 12.3; t.from = "Kayaş"; t.to = "Kızılay"; t.pts = y.nokta.map { [$0.0, $0.1] }
        TripCard.trip = t
        var w = t; w.km = 3.2; w.minutes = 41; w.steps = 4610
        w.pts = [[20, 8], [10, 18], [14, 34], [6, 48], [8, 74], [20, 90], [52, 94], [70, 92], [62, 76], [44, 62], [46, 44], [66, 48], [76, 54], [80, 82], [90, 74], [96, 46], [88, 32], [72, 24]]
        TripCard.walk = w
        for n in [PackFace.trip, PackFace.walk] { one(n, "a", nil, Look1()) }
        t.km = 448.6; t.minutes = 334; t.from = "Küçük Kayaş Tepesi"; t.to = "Gümüşhacıköy Merkez"; t.pts = [[0, 60], [30, 50], [127, 70]]; TripCard.trip = t
        w.km = 0.85; w.minutes = 9; w.steps = nil; w.pts = [[40, 0], [44, 50], [40, 127]]; TripCard.walk = w
        for n in [PackFace.trip, PackFace.walk] { one(n, "b-uzun", nil, Look1()) }
        func set(_ code: Int, _ temp: Int, _ day: Bool) { ud.set(code, forKey: "cCode"); ud.set(temp, forKey: "cTemp"); ud.set(day, forKey: "cDay") }
        for (code, temp, tag) in [(2, 5, "a-parcali"), (0, 24, "b-gunes"), (61, 7, "c-yagmur"), (73, -12, "d-kar"), (95, 18, "e-firtina"), (45, 2, "f-sis"), (3, 9, "g-bulut")] { set(code, temp, true); one(PackFace.sheet, tag, nil, Look1()) }
        for (h, temp, tag) in [(8, 5, "a-sabah"), (12, 24, "b-ogle"), (16, -12, "c-aksam"), (22, 2, "d-gece"), (3, -5, "e-sabaha")] {
            PackFace.testNow = c.date(bySettingHour: h, minute: 40, second: 0, of: Date())
            ud.removeObject(forKey: "yayBasamak"); set(h > 17 || h < 8 ? 0 : 2, temp, h > 8 && h < 17); for n in [PackFace.arc, PackFace.arcPhoto] { one(n, tag, nil, Look1()) }
        }
        PackFace.testNow = nil
        lines.append("YAY|" + [0, 485, 486, 560, 800, 1051, 1052, 1100, 1300].map { "\($0 / 60):\(String(format: "%02d", $0 % 60))=\(SunArc.step($0, 486, 1052))" }.joined(separator: " "))
        lines.append("NUMARA|" + (PackFace.whirl.suffix(1) + PackFace.late).map { n in "\(n) \(Gallery.all.first { $0.name == n }?.template ?? -1)" }.joined(separator: ", "))
        lines.append("YER|" + PackFace.late.map { n in Gallery.all.first { $0.name == n }.map { "\(n): \(GalleryGroup.place($0))" } ?? "-" }.joined(separator: ", "))
        ud.removeObject(forKey: "cityIl")
    }
}
