import CoreLocation
import SwiftUI
import UIKit

/// Yön bul: Ali'nin gönderdiği görseldeki düzen. Üstte hedefin adı ve saat, ortada ok, altta mesafe. Kadran bir kez gönderilir;
/// okun resmini (tür 21) ve mesafeyi (tür 20, onar metre) küçük paket değiştirir, yükleme olmaz. Yönetici: Ali Kıyak
enum WayFace {
    static let name = "Yön bul", tag = "yon"
    /// 0 bekliyor, 1…8 yön (ileriden saat yönünde), 9 yaklaştın
    static let words = [("", "ileride"), ("sağ ", "önde"), ("", "sağda"), ("sağ ", "arkanda"), ("", "arkanda"), ("sol ", "arkanda"), ("", "solda"), ("sol ", "önde")]
    private static let cx: CGFloat = 205, cy: CGFloat = 226, R: CGFloat = 106, base = 402

    private static func arrow(_ c: CGContext, _ deg: CGFloat) {
        let a = deg * .pi / 180
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: cx + x * cos(a) - y * sin(a), y: cy + x * sin(a) + y * cos(a)) }
        c.setStrokeColor(UIColor.white.cgColor); c.setLineWidth(23); c.setLineCap(.round); c.setLineJoin(.round)
        c.move(to: p(0, 52)); c.addLine(to: p(0, -48)); c.move(to: p(-41, -9)); c.addLine(to: p(0, -50)); c.addLine(to: p(41, -9)); c.strokePath()
    }
    private static func spot(_ deg: CGFloat) -> CGPoint { let a = deg * .pi / 180; return CGPoint(x: cx + R * sin(a), y: cy - R * cos(a)) }

    static func layout(_ s: Design) -> Renderer.Layout {
        let W = Renderer.W, H = Renderer.H, t = Templates.now(), bg = Bitmap(W, H)
        bg.ctx.setFillColor(UIColor.black.cgColor); bg.ctx.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
        var L = Renderer.Layout(bg: bg)
        let gray = Draw.rgb(142, 142, 147), green = Draw.rgb(80, 184, 96), ink = UIColor.white

        // mesafe: "120 m". Sayı örtünün altında durur, yalnız yön gösterilirken açılan yerden görünür
        let nf = FaceLook.sys(ofSize: 50, weight: .regular), nd = Draw.Digits(nf, ink), nx = 48
        let num = nd.item(nx + 2 * nd.w, base, LiveText.typeMissed, Align.right, 12)
        num.tag = tag
        L.items.append(num)
        let hole = CGRect(x: nx, y: base - nd.up, width: 2 * nd.w, height: nd.h)

        let hf = FaceLook.sys(ofSize: 31, weight: .regular), hd = Draw.Digits(hf, ink), colon = 10, x0 = 362 - 4 * hd.w - colon
        var title = WayFinder.title, z: CGFloat = 31
        if title.isEmpty { title = "Hedef" }
        while z > 14, Renderer.advance(FaceLook.sys(ofSize: z, weight: .medium), title) > CGFloat(x0 - 62) { z -= 0.5 }
        let tf = FaceLook.sys(ofSize: z, weight: .medium), wf = FaceLook.sys(ofSize: 33, weight: .regular)

        let faces: [Bitmap] = (0..<10).map { (k: Int) -> Bitmap in
            let b = Bitmap(W, H), c = b.ctx
            c.setFillColor((k == 9 ? green : .black).cgColor); c.fillBox(CGRect(x: 0, y: 0, width: W, height: H))
            Renderer.drawText(b, title, tf, 48, 82, ink)
            Renderer.drawText(b, ":", hf, CGFloat(x0 + 2 * hd.w) + (CGFloat(colon) - Renderer.advance(hf, ":")) / 2, 81, ink)
            if k == 0 {
                c.setStrokeColor(Draw.rgb(74, 74, 78).cgColor); c.setLineWidth(16)
                c.strokeEllipse(in: CGRect(x: cx - R, y: cy - R, width: 2 * R, height: 2 * R))
                Gallery.symAny(b, ["location.north.fill"], 70, gray, cx: cx, cy: cy)
                Renderer.drawText(b, "Yön bekleniyor", FaceLook.sys(ofSize: 33, weight: .regular), 48, 402, ink)
                Renderer.drawText(b, "başlat ve yürü", FaceLook.sys(ofSize: 27, weight: .regular), 48, 442, gray)
            } else if k == 9 {
                Draw.dot(c, cx, cy, R - 6, R - 6, ink)
                c.setStrokeColor(Draw.rgb(47, 138, 67).cgColor); c.setLineWidth(21); c.setLineCap(.round); c.setLineJoin(.round)
                c.move(to: CGPoint(x: cx - 46, y: cy + 4)); c.addLine(to: CGPoint(x: cx - 13, y: cy + 38)); c.addLine(to: CGPoint(x: cx + 48, y: cy - 36)); c.strokePath()
                Renderer.drawText(b, "Yaklaştın", FaceLook.sys(ofSize: 42, weight: .regular), 48, 408, ink)
                Renderer.drawText(b, "çevrene bak", FaceLook.sys(ofSize: 27, weight: .regular), 48, 446, ink)
            } else {
                let i = k - 1, right = i <= 4, d = CGFloat(right ? i * 45 : (8 - i) * 45), to = CGFloat(i * 45)
                if i > 0 {
                    // tepeden hedefe giden yay; iki uçtaki noktalara değmez
                    let gap: CGFloat = 16, from = right ? gap : -gap, end = right ? d - gap : -(d - gap)
                    c.setStrokeColor(Draw.rgb(106, 106, 110).cgColor); c.setLineWidth(15); c.setLineCap(.round)
                    c.addArc(center: CGPoint(x: cx, y: cy), radius: R, startAngle: from * .pi / 180 - .pi / 2, endAngle: end * .pi / 180 - .pi / 2, clockwise: !right)
                    c.strokePath()
                    Draw.dot(c, cx, cy - R, 8, 8, Draw.rgb(90, 90, 94))
                }
                let p = spot(to)
                Draw.dot(c, p.x, p.y, 12, 12, ink)
                arrow(c, to)
                c.clear(hole)
                Renderer.drawText(b, "0", nf, hole.maxX + 1, CGFloat(base), ink)
                Renderer.drawText(b, "m", nf, hole.maxX + 1 + Renderer.advance(nf, "0 "), CGFloat(base), gray)
                Renderer.drawText(b, words[i].0, wf, 48, 447, gray)
                Renderer.drawText(b, words[i].1, wf, 48 + Renderer.advance(wf, words[i].0), 447, ink)
            }
            return b
        }
        // saat tam ekran canlı resim açamıyor: dört parça; ortada 2 nokta üst üste biner, genişlikler çift
        let pw = W / 2 + 1, ph = H / 2 + 1
        for (x, y) in [(0, 0), (W - pw, 0), (0, H - ph), (W - pw, H - ph)] {
            let r = CGRect(x: x, y: y, width: pw, height: ph)
            let it = Renderer.Item(6, faces.map { Gallery.crop($0, r) }, x, y, type: LiveText.typeCity, align: Align.left, dw: pw, dh: ph, sample: WayFinder.show ?? 2)
            it.tag = tag
            L.items.append(it)
        }
        L.items.append(hd.item(x0, 82, DataType.hour, Align.left, t.h, pad2: true))
        L.items.append(hd.item(x0 + 2 * hd.w + colon, 82, DataType.minute, Align.left, t.m, pad2: true))
        return L
    }
}

/// Hedefin yönünü ve uzaklığını telefonun konumundan hesaplar, saate küçük paketle yollar
final class WayFinder: NSObject, ObservableObject, CLLocationManagerDelegate {
    struct Place: Codable, Identifiable, Equatable { var id = UUID().uuidString; var name: String; var lat: Double; var lon: Double }
    static let shared = WayFinder()
    static var show: Int?      // denetim: hangi resim
    private static var ud: UserDefaults { .standard }
    static var places: [Place] {
        get { ud.data(forKey: "wayPlaces").flatMap { try? JSONDecoder().decode([Place].self, from: $0) } ?? [] }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "wayPlaces") }
    }
    static var title: String { get { ud.string(forKey: "wayTitle") ?? "Arabam" } set { ud.set(newValue, forKey: "wayTitle") } }
    /// Arabanın yeri: buradaki kayıt ya da Araçlarım'dan gelen, hangisi yeniyse
    static var car: Place? {
        pull()
        let a = ud.dictionary(forKey: "wayCar"), t = a?["t"] as? Date
        if let a = a, let t = t, let la = a["lat"] as? Double, let lo = a["lon"] as? Double, t >= (Car.at ?? .distantPast) { return Place(id: "araba", name: "Arabam", lat: la, lon: lo) }
        guard Car.at != nil, ud.object(forKey: "carLat") != nil else { return nil }
        return Place(id: "araba", name: "Arabam", lat: ud.double(forKey: "carLat"), lon: ud.double(forKey: "carLon"))
    }
    /// Araçlarım'ın kendiliğinden bıraktığı park yeri; yeniyse saklanır
    static func pull() {
        guard let p = ParkKopru.oku(), ud.string(forKey: "wayCarNo") != String(p.sayi) else { return }
        ud.set(String(p.sayi), forKey: "wayCarNo")
        ud.set(Date(), forKey: "parkAn")   // Araç panosu ve Yakıt kadranı yeni km ile bir kez yüklenir
        ud.set(["t": Date(), "lat": p.lat, "lon": p.lon], forKey: "wayCar")
        ud.removeObject(forKey: "wayCarPlace")
        Model.keepLog("Arabanın yeri Araçlarım'dan alındı")
        WayCard.named(p.lat, p.lon)
    }
    /// Araçlarım yer kaydedince haber gelir (uygulama arkada açıksa)
    static func listen() {
        pull()
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, _, _, _ in DispatchQueue.main.async { WayFinder.pull() } }, ParkKopru.ad as CFString, nil, .deliverImmediately)
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in pull() }
    }
    /// Araçlarım › Fatura Takip › Park: kadranatolyesi://yon?d=base64({t,lat,lon}). Yeri saklar, kadran saatteyse hemen başlar
    static func receive(_ url: URL) -> Bool {
        guard url.scheme == "kadranatolyesi", url.host == "yon",
              let q = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "d" })?.value,
              let data = Data(base64Encoded: q.replacingOccurrences(of: " ", with: "+")),
              let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let la = (o["lat"] as? NSNumber)?.doubleValue, let lo = (o["lon"] as? NSNumber)?.doubleValue,
              abs(la) <= 90, abs(lo) <= 180, let t = (o["t"] as? NSNumber)?.doubleValue else { return false }
        ud.set(["t": Date(timeIntervalSince1970: t / 1000), "lat": la, "lon": lo], forKey: "wayCar")
        ud.removeObject(forKey: "wayCarPlace"); WayCard.named(la, lo)
        if !onWatch { title = "Arabam" }
        // uygulama yeni açıldıysa saat bağlantısı kurulsun
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { shared.start(Place(id: "araba", name: "Arabam", lat: la, lon: lo)) }
        return true
    }
    /// Pakete konacak iki sayı
    static var state = 0, tens = 0, meters = 0
    /// Seçili kadranın içinde dört yön: 0 yok, 1 ileri, 2 sağ, 3 arka, 4 sol
    static var quad = 0
    /// Kadranın içindeki tek resimlik yön (30.12.2026): canlı sayının onlar hanesi uzaklık (yüz metre), birler hanesi ok
    /// (0 yön yok, 1 ileri, 2 sağ, 3 arka, 4 sol, 9 yaklaştın). Araba sürmüyorsa nil
    static var packed: Int? {
        guard shared.target != nil, meters > 0 else { return nil }
        return min(9, max(1, (meters + 99) / 100)) * 10 + (state == 9 ? 9 : quad)
    }
    /// Denetim: örnek sayı
    static var sample: Int?
    /// Ok seçili kadranın içinde değilse Yön bul kadranı geçici gidip gelsin mi. Ok her türlü saate gelsin (Ali, 30.12.2026)
    static let mayLoad = true
    /// Yön bul kadranı saatte geçici duruyor: bitince seçili kadran geri gelir. O sırada başka kadran gönderilmez
    static private(set) var temp: Bool { get { ud.bool(forKey: "wayTemp") } set { ud.set(newValue, forKey: "wayTemp") } }
    /// Uygulama yön sürerken kapandıysa kadranı geri getir
    static func recover() { if temp, shared.target == nil { shared.release() } }
    static var onStrip: Bool { HideTimer.ready && LiveText.onFace.slots.contains(StripAlert.yon.key) }
    static var onWatch: Bool { LiveText.onFace.way }

    @Published private(set) var target: Place?
    @Published private(set) var text = ""
    /// Tam ekran sayfa açıkken: hedefin telefona göre açısı, pusula döndükçe yenilenir
    @Published private(set) var rel: Double?
    var watching = false { didSet { lm.headingFilter = watching ? 2 : 5; if !watching { rel = nil } else { aim() } } }
    private func aim() {
        guard watching, let p = target, let l = loc else { if rel != nil { rel = nil }; return }
        guard let w = (compass.flatMap { Date().timeIntervalSince($0.at) < 10 ? $0.deg : nil }) ?? (course.flatMap { Date().timeIntervalSince($0.at) < 6 ? $0.deg : nil }) else { return }
        let a = l.coordinate.latitude * .pi / 180, b = p.lat * .pi / 180, dl = (p.lon - l.coordinate.longitude) * .pi / 180
        let r = angle(atan2(sin(dl) * cos(b), cos(a) * sin(b) - sin(a) * cos(b) * cos(dl)) * 180 / .pi - w)
        if rel == nil || abs(angle(r - rel!)) >= 2 { rel = r }
    }
    private let lm = CLLocationManager()
    private var timer: Timer?
    private var tries = 0, backUntil: Date?
    @Published private(set) var loading = false
    private var sent = -1, lastTry = Date.distantPast, began = Date.distantPast, closeAt: Date?
    private var loc: CLLocation?, course: (deg: Double, at: Date)?, compass: (deg: Double, at: Date)?

    func start(_ p: Place) {
        WayFull.fresh = true
        target = p; loc = nil; course = nil; compass = nil; closeAt = nil; sent = -1; began = Date(); tries = 0; backUntil = nil
        if !Self.onWatch { Self.title = p.name }
        // yeni durdurulup yeniden başlatıldı, Yön bul kadranı hâlâ saatte: geri getirme beklemesin
        else if FaceAlert.restoring, !Model.shared.busy { Self.ud.set(false, forKey: "faRestore"); Self.temp = true }
        Self.state = 0; Self.tens = 0; Self.quad = 0; Self.meters = 0; text = "Konum aranıyor…"
        lm.delegate = self
        if lm.authorizationStatus == .notDetermined { lm.requestWhenInUseAuthorization() }
        lm.desiredAccuracy = kCLLocationAccuracyBest; lm.distanceFilter = kCLDistanceFilterNone; lm.activityType = .fitness
        lm.pausesLocationUpdatesAutomatically = false; lm.allowsBackgroundLocationUpdates = true
        lm.startUpdatingLocation(); lm.headingFilter = 5; lm.startUpdatingHeading()
        if let id = Model.shared.deviceId { Model.shared.up.keep(id: id) }
        timer?.invalidate(); timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        Model.keepLog("Yön bul başladı: " + p.name)
    }
    /// Kadranı "Yön bekleniyor"a döndürür; paket gidene kadar en çok 1 dakika dener
    func stop() {
        guard target != nil else { return }
        target = nil; text = ""; Self.state = 0; Self.tens = 0; Self.quad = 0; closeAt = Date().addingTimeInterval(60)
        Model.keepLog("Yön bul durdu")
        tick()
    }
    /// Kadranı geçici olarak yolla. Saat meşgulse ya da uzaktaysa en çok 3 kez denenir; olmazsa yön yalnız telefonda sürer
    private func borrow() {
        let m = Model.shared
        guard tries < 3, !loading, !Coach.active, !WatchSport.active, !FaceAlert.blocking, !FaceAlert.restoring, !m.busy, !m.up.busy, Date().timeIntervalSince(lastTry) > 8,
              let id = m.deviceId, let wx = Self.ud.data(forKey: "lastWx"), let t = Gallery.all.first(where: { $0.name == WayFace.name })?.template else { return }
        tries += 1; lastTry = Date(); loading = true; Self.temp = true
        m.busy = true; m.progress = 0; m.up.keep(id: id)
        Model.keepLog("Yön bul kadranı geçici gönderiliyor")
        DispatchQueue.global(qos: .userInitiated).async {
            var d = Design(); d.template = t
            let data = Renderer.buildFile(d, photo: nil)
            DispatchQueue.main.async {
                let st = LiveText.State(way: true)
                m.up.upload(id: id, file: data, faceId: FaceBuilder.crc16(data), weather: LiveText.patch([UInt8](wx), st)) { [weak self] ok, msg in
                    m.busy = false
                    guard let self = self else { return }
                    self.loading = false
                    if ok {
                        LiveText.onFace = st; WxStamp.onFace = false; self.sent = -1
                        Self.ud.removeObject(forKey: "faceTpl")
                        Model.keepLog("Yön bul kadranı saatte")
                        if self.target == nil { self.release() }   // yüklenirken Durdur'a basıldı
                    } else {
                        Self.temp = false
                        Model.keepLog("Yön bul kadranı gitmedi: " + msg)
                        // yarıda kaldıysa saat hazır kadrana düşmüştür: kendi kadranı geri gelsin
                        if m.progress > 0 { self.tries = 3; Self.temp = true; self.release() } else if self.target == nil { self.close() }
                    }
                }
            }
        }
    }
    /// Seçili kadranı geri getir; gelene kadar uygulama uyumasın diye konum açık kalır
    private func release() {
        guard Self.temp else { return }
        Self.temp = false
        Self.ud.set(true, forKey: "faRestore"); Self.ud.set(Date(), forKey: "faReleased")
        for k in [0.5, 63, 128, 200] { DispatchQueue.main.asyncAfter(deadline: .now() + k) { if FaceAlert.restoring, !Self.temp, !Coach.active { Model.shared.autoSync() } } }
        backUntil = Date().addingTimeInterval(240)
        if timer == nil { timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.tick() } }
    }
    private func close() {
        if Self.temp, !loading { release() }
        closeAt = nil
        if backUntil != nil || loading { return }   // kadran geri gelince tick kapatır
        timer?.invalidate(); timer = nil; closeAt = nil
        lm.stopUpdatingLocation(); lm.stopUpdatingHeading()
    }
    private func angle(_ a: Double) -> Double { let x = a.truncatingRemainder(dividingBy: 360); return x > 180 ? x - 360 : x < -180 ? x + 360 : x }

    private func measure(_ p: Place) {
        if Date().timeIntervalSince(began) > 3600 { stop(); return }
        guard let l = loc else { return }
        if Date().timeIntervalSince(l.timestamp) > 20 { text = "Konum gelmiyor, açık bir yere çık."; return }
        let d = l.distance(from: CLLocation(latitude: p.lat, longitude: p.lon))
        Self.meters = d >= 1000 ? Int(d / 100) * 100 : max(5, Int((d / 5).rounded()) * 5)
        if Self.state == 9 { if d < 35 { return } } else if d <= 15, l.horizontalAccuracy <= 25 {
            Self.state = 9; Self.tens = 0; text = "Yaklaştın, çevrene bak."
            closeWhenNear = Date().addingTimeInterval(120); Model.shared.buzzWatch()
            return
        }
        Self.tens = max(1, min(99, Int((d / 10).rounded())))
        let far = d >= 1000 ? String(format: "%.1f km", d / 1000).replacingOccurrences(of: ".", with: ",") : "\(Int(d)) m"
        // yürürken GPS'in gidiş yönü; yürümüyorsa ve uygulama açıksa telefonun pusulası; ikisi de yoksa son yön kalır.
        // Widget'tan başlatılınca uygulama arkadadır: ilk adıma kadar pusula orada da kullanılır, ok hemen çıksın (30.12.2026, saatte)
        var way: Double?
        if let c = course, Date().timeIntervalSince(c.at) < 6 { way = c.deg }
        else if UIApplication.shared.applicationState == .active || course == nil, let c = compass, Date().timeIntervalSince(c.at) < (course == nil ? 60 : 6) { way = c.deg }
        if let w = way {
            let a = l.coordinate.latitude * .pi / 180, b = p.lat * .pi / 180, dl = (p.lon - l.coordinate.longitude) * .pi / 180
            let to = atan2(sin(dl) * cos(b), cos(a) * sin(b) - sin(a) * cos(b) * cos(dl)) * 180 / .pi
            let rel = angle(to - w)
            // sınırda ok gidip gelmesin: 45 derecelik dilimden biraz taşana kadar aynı kalır
            let now = Self.state
            if !(1...8).contains(now) || abs(angle(rel - Double(now - 1) * 45)) > 29 { Self.state = (Int((rel / 45).rounded()) + 8) % 8 + 1 }
            if Self.quad == 0 || abs(angle(rel - Double(Self.quad - 1) * 90)) > 53 { Self.quad = (Int((rel / 90).rounded()) + 4) % 4 + 1 }
        } else if Self.state == 9 { Self.state = 0 }
        text = (1...8).contains(Self.state) ? far + " · " + WayFace.words[Self.state - 1].0 + WayFace.words[Self.state - 1].1 : far + " · yön için biraz yürü"
    }
    private var closeWhenNear: Date?

    private func tick() {
        if let p = target { measure(p) }
        if target != nil, Self.state == 9, let c = closeWhenNear, Date() > c { stop(); return }
        WayCard.sync(target, text)
        if target == nil, let b = backUntil {
            if !FaceAlert.restoring && !Model.shared.busy || Date() > b { backUntil = nil; close() }
            return
        }
        if target != nil, !Self.onWatch, !Self.onStrip { if Self.mayLoad { borrow() }; return }
        // geçici kadranda "Yön bekleniyor" paketi beklenmez, kadran hemen geri gelir
        if target == nil, Self.temp { close(); return }
        let v = Self.state * 100 + Self.tens, m = Model.shared
        // seçili kadranın içindeyse uyarı gibi gider
        if Self.onStrip, !Self.onWatch {
            if let c = closeAt, StripAlert.settled || Date() > c { close(); return }
            if Date().timeIntervalSince(lastTry) > 3, !StripAlert.settled { lastTry = Date(); StripAlert.tick() }
            return
        }
        if let c = closeAt, sent == v || Date() > c || !Self.onWatch { close(); return }
        guard Self.onWatch, sent != v, !Coach.active, !m.busy, !m.up.busy, Date().timeIntervalSince(lastTry) > 3, let id = m.deviceId, let wx = Self.ud.data(forKey: "lastWx") else { return }
        lastTry = Date(); m.busy = true; m.up.keep(id: id)
        m.up.upload(id: id, file: nil, faceId: 0, weather: WxStamp.outgoing([UInt8](wx), at: Self.ud.object(forKey: "xAt") as? Date ?? Date())) { [weak self] ok, t in
            m.busy = false
            if ok { self?.sent = v } else { Model.keepLog("Yön gitmedi: " + t) }
        }
    }
    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        for l in locs where l.horizontalAccuracy > 0 && l.horizontalAccuracy < 60 {
            loc = l
            if l.speed > 0.6, l.course >= 0 { course = (l.course, Date()) }
        }
        aim()
    }
    func locationManager(_ m: CLLocationManager, didUpdateHeading h: CLHeading) {
        guard h.headingAccuracy >= 0 else { return }
        compass = (h.trueHeading >= 0 ? h.trueHeading : h.magneticHeading, Date())
        aim()
    }
    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}
}

/// Araçlar › Yön bul
struct WayPage: View {
    @ObservedObject var m: Model
    @ObservedObject private var way = WayFinder.shared
    @Environment(\.dismiss) private var dismiss
    @State private var places = WayFinder.places
    @State private var name = ""
    @State private var saving = false
    @State private var note = ""
    @State private var full = false
    @State private var big = WayFull.on

    private var car: WayFinder.Place? { WayFinder.car }
    private func line(_ p: WayFinder.Place, _ icon: String) -> some View {
        Button {
            note = WayFinder.onWatch && WayFinder.title != p.name ? "Saatte \"\(WayFinder.title)\" yazar, ok \(p.name) yönünü gösterir." : ""
            way.start(p)
            if WayFull.on { full = true }
        } label: {
            HStack { Image(systemName: icon).frame(width: 28).foregroundColor(ContentView.violet); Text(p.name); Spacer(); Text("Başlat").foregroundColor(ContentView.violet) }.contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    var body: some View {
        NavigationView {
            Form {
                if let t = way.target {
                    Section { Text(way.text).font(.system(size: 20, weight: .semibold)); Button("Tam ekran aç") { full = true }.tint(ContentView.violet); Button("Durdur", role: .destructive) { way.stop() } } header: { Text(t.name) }
                }
                Section {
                    if let c = car { line(c, "car.fill") } else { Text("Arabanın yeri kayıtlı değil.").foregroundColor(.gray) }
                    Button(saving ? "Konum alınıyor…" : "Arabam burada") { saving = true; Task { let ok = await Car.park(); saving = false; note = ok ? "Arabanın yeri kaydedildi." : "Konum alınamadı, açık bir yerde yeniden dene." } }.disabled(saving)
                    ForEach(places) { p in line(p, "mappin.circle.fill") }.onDelete { i in places.remove(atOffsets: i); WayFinder.places = places }
                    if !note.isEmpty { Text(note).font(.footnote).foregroundColor(.orange) }
                } header: { Text("Nereye") } footer: { Text("Arabanın yeri Araçlarım'dan kendiliğinden gelir. Kaydettiğin yeri silmek için sola kaydır.") }
                Section {
                    TextField("Adı, örneğin Ev", text: Binding(get: { name }, set: { name = String($0.prefix(14)) }))
                    Button(saving ? "Konum alınıyor…" : "Bulunduğum yeri kaydet") {
                        saving = true
                        Task {
                            let l = await SpotFinder.shared.find(); saving = false
                            guard let l = l else { note = "Konum alınamadı, açık bir yerde yeniden dene."; return }
                            places.append(.init(name: name.trimmingCharacters(in: .whitespaces), lat: l.coordinate.latitude, lon: l.coordinate.longitude))
                            WayFinder.places = places; name = ""; note = "Kaydedildi."
                        }
                    }.disabled(saving || name.trimmingCharacters(in: .whitespaces).isEmpty)
                } header: { Text("Yeni yer") }
                Section { Toggle("Telefonda tam ekran aç", isOn: Binding(get: { big }, set: { big = $0; WayFull.on = $0 })).tint(ContentView.violet) } footer: { Text("Kapalıyken yön yalnız saatte ve kilit ekranındaki kartta görünür.") }
                Section {
                    if way.loading { Label("Ok saate yükleniyor…", systemImage: "arrow.up.circle").foregroundColor(.orange) }
                    else if WayFinder.onStrip || WayFinder.onWatch { Label("Ok saatte hazır, yükleme olmaz.", systemImage: "checkmark.circle.fill").foregroundColor(.green) }
                    else if FaceFit.arrow(m.d.template) { Text("Ok yüklemesiz gelsin diye kadranını bir kez Saate gönder. Göndermezsen başlatınca yüklenir.").foregroundColor(.orange) }
                    else { Text("Seçili kadranda oka yer yok: başlatınca ok ekranı saate yüklenir, bitince kadranın geri gelir. Yüklemesiz istersen galeride \"Sayaç ve araba oku\" yazan bir kadran seç.").foregroundColor(.orange) }
                } header: { Text("Saat") } footer: { Text("Yaklaşınca saat haber verir ve 2 dakika sonra kendisi biter. Yön yürürken doğrudur. Kapalı otoparkta çalışmaz.") }
            }
            .navigationTitle("Yön bul").navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(isPresented: $full) { WayFull() }
            .onAppear { if way.target != nil, WayFull.on { full = true } }
            .onChange(of: way.target) { t in if t != nil, WayFull.on, UIApplication.shared.applicationState == .active { full = true } }
            .toolbar { Button("Bitti") { dismiss() } }
        }.navigationViewStyle(.stack)
    }
}
