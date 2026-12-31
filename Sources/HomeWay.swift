import CoreLocation
import MapKit
import SwiftUI
import UIKit
import WidgetKit

/// Eve varış: yola çıkınca kalan dakika ve varış saati saatte görünür, eve gelince önceki kadran döner. Yönetici: Ali Kıyak
final class HomeWay: NSObject, ObservableObject, CLLocationManagerDelegate {
    struct Spot: Codable, Equatable { var name: String, lat: Double, lon: Double; var loc: CLLocation { CLLocation(latitude: lat, longitude: lon) } }
    /// road: 0 açık, 1 biraz yoğun, 2 yoğun, -1 bilinmiyor · base: kadrana konan ilk varış saati
    struct Trip: Codable, Equatable { var start: Date, arrive: Date, base: Date, km: Int, road: Int, back: Int?, auto: Bool }
    static let shared = HomeWay(), tag = "evyolu", step = 300.0
    static var testNow: Date?
    private static var ud: UserDefaults { .standard }
    private static func read<T: Decodable>(_ k: String) -> T? { ud.data(forKey: k).flatMap { try? JSONDecoder().decode(T.self, from: $0) } }
    private static func save<T: Encodable>(_ v: T?, _ k: String) { if let v = v { ud.set(try? JSONEncoder().encode(v), forKey: k) } else { ud.removeObject(forKey: k) } }
    static var home: Spot? { get { read("evYeri") } set { save(newValue, "evYeri"); shared.push() } }
    static var work: Spot? { get { read("isYeri") } set { save(newValue, "isYeri"); ud.removeObject(forKey: "isGiris"); shared.watch() } }
    static var auto: Bool { get { ud.bool(forKey: "evKendi") } set { ud.set(newValue, forKey: "evKendi"); shared.watch() } }
    static var back: Bool { get { ud.object(forKey: "evDon") as? Bool ?? true } set { ud.set(newValue, forKey: "evDon") } }
    static var trip: Trip? { get { read("evYol") } set { save(newValue, "evYol") } }

    @Published private(set) var busy = false
    @Published private(set) var note = ""
    private let lm = CLLocationManager()
    private var timer: Timer?, loc: CLLocation?, asked = Date.distantPast, asking = false, minute = Date.distantPast, sent = -1, last = "", lastAt = Date.distantPast

    // MARK: kadrandaki iki sayı
    /// Varış saati beşer dakikalık on yazıdan biri
    static func slot(_ t: Trip) -> Int { Int((t.arrive.timeIntervalSince(t.base) / step).rounded()) }
    static func round5(_ d: Date) -> Date { Date(timeIntervalSince1970: (d.timeIntervalSince1970 / step).rounded() * step) }
    static func left(_ t: Trip, _ now: Date = testNow ?? Date()) -> Int { min(99, max(0, Int(ceil(t.arrive.timeIntervalSince(now) / 60)))) }
    static var value: (Int, Int) { trip.map { (min(9, max(0, slot($0))), left($0)) } ?? (0, 0) }
    static var key: String { trip.map { "y\(Int($0.base.timeIntervalSince1970))-\($0.road)-\($0.km)" } ?? "bos" + (home?.name ?? "") }
    static var template: Int? { Gallery.all.first { $0.name == PackFace.home }?.template }

    // MARK: başlat, bitir
    static func setUp() {
        HomeHook.go = { $0 ? shared.go(auto: false) : shared.end("durduruldu") }
        shared.lm.delegate = shared
        shared.watch()
        if let t = trip { if Date().timeIntervalSince(t.start) > 3 * 3600 { shared.end("çok uzadı") } else { shared.follow() } }
        shared.push()
    }
    private func say(_ t: String) { busy = false; note = t; push(); DispatchQueue.main.asyncAfter(deadline: .now() + 60) { if self.note == t { self.note = ""; self.push() } } }
    func go(auto: Bool) {
        guard Self.trip == nil, !busy else { return }
        guard let h = Self.home else { say("Önce ev yerini seç"); return }
        busy = true; note = ""; push()
        if lm.authorizationStatus == .notDetermined { lm.requestWhenInUseAuthorization() }
        var bt = UIBackgroundTaskIdentifier.invalid
        func done() { if bt != .invalid { UIApplication.shared.endBackgroundTask(bt); bt = .invalid } }
        bt = UIApplication.shared.beginBackgroundTask { done() }
        Task { @MainActor in
            defer { done() }
            guard let l = await SpotFinder.shared.find() ?? KeepAwake.lastLoc else { say("Konum alınamadı"); return }
            guard l.distance(from: h.loc) > 400 else { say("Zaten evdesin"); return }
            guard let e = await Self.ask(l, h) else { say("Yol hesaplanamadı"); return }
            let night = Calendar.current.nextDate(after: Date(), matching: DateComponents(hour: 3, minute: 30), matchingPolicy: .nextTime)
            let free = await Self.ask(l, h, at: night)
            busy = false
            guard Self.trip == nil, let face = Self.template else { return }
            let k = free.map { e.sec / max(60, $0.sec) } ?? 0, arrive = Date().addingTimeInterval(e.sec), now = Model.shared.d.template
            Self.trip = Trip(start: Date(), arrive: arrive, base: Self.round5(arrive).addingTimeInterval(-2 * Self.step), km: max(1, Int((e.km).rounded())), road: free == nil ? -1 : k > 1.4 ? 2 : k > 1.18 ? 1 : 0, back: now == face ? nil : now, auto: auto)
            loc = l; asked = Date(); sent = -1
            Model.keepLog("Eve varış başladı\(auto ? " (iş yerinden çıkınca)" : ""): \(Int(e.sec / 60)) dakika")
            follow(); push()
            Modes.show(face)
        }
    }
    func end(_ why: String) {
        guard let t = Self.trip else { return }
        Self.trip = nil
        timer?.invalidate(); timer = nil; lm.stopUpdatingLocation()
        Model.keepLog("Eve varış bitti: \(why)")
        push()
        let m = Model.shared
        if let b = t.back, let f = Self.template { FaceTurn.replace(f, b) }
        if Self.back, let b = t.back, m.d.template == Self.template, Gallery.name(b) != nil { Modes.show(b) } else { PackFace.changed(PackFace.home) }
    }
    static func ask(_ from: CLLocation, _ h: Spot, at: Date? = nil) async -> (sec: Double, km: Double)? {
        let r = MKDirections.Request()
        r.source = MKMapItem(placemark: MKPlacemark(coordinate: from.coordinate)); r.destination = MKMapItem(placemark: MKPlacemark(coordinate: h.loc.coordinate))
        r.transportType = .automobile; r.departureDate = at ?? Date()
        guard let e = try? await MKDirections(request: r).calculateETA() else { return nil }
        return (e.expectedTravelTime, e.distance / 1000)
    }

    // MARK: yolda
    private func follow() {
        lm.desiredAccuracy = kCLLocationAccuracyHundredMeters; lm.distanceFilter = 50; lm.activityType = .automotiveNavigation
        lm.pausesLocationUpdatesAutomatically = false
        if lm.authorizationStatus == .authorizedAlways || UIApplication.shared.applicationState == .active { lm.allowsBackgroundLocationUpdates = true }
        lm.startUpdatingLocation()
        timer?.invalidate(); timer = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in self?.tick() }
    }
    private func tick() {
        guard var t = Self.trip, let h = Self.home else { timer?.invalidate(); timer = nil; return }
        let now = Date(), m = Model.shared
        if now.timeIntervalSince(t.start) > 3 * 3600 { end("üç saat geçti"); return }
        if let l = loc, l.horizontalAccuracy > 0, l.horizontalAccuracy < 200, now.timeIntervalSince(l.timestamp) < 120, l.distance(from: h.loc) < 200 { end("eve gelindi"); return }
        // yol üç dakikada bir yeniden hesaplanır
        if let l = loc, !asking, now.timeIntervalSince(asked) > 180 {
            asking = true; asked = now
            Task { @MainActor in
                let e = await Self.ask(l, h); asking = false
                if let e = e, var n = Self.trip { n.arrive = Date().addingTimeInterval(e.sec); Self.trip = n; push() }
            }
        }
        // varış saati kadrandaki on yazının dışına çıktı: kadran bir kez yenilenir
        if !(0...9).contains(Self.slot(t)) { t.base = Self.round5(t.arrive).addingTimeInterval(-2 * Self.step); Self.trip = t; PackFace.changed(PackFace.home) }
        // "Her zaman çalış" kapalıysa bekleyen yüklemeye buradan bakılır
        if !KeepAwake.on, now.timeIntervalSince(minute) > 60 { minute = now; m.autoSync() }
        guard LiveText.onFace.home, !m.busy, !Coach.active else { return }
        // son çeyrek saatte her dakika, önce iki dakikada bir: saatin pili boşuna gitmesin
        let v = Self.value, k = v.0 * 100 + v.1
        guard k != sent, sent < 0 || v.1 <= 15 || abs(v.1 - sent % 100) >= 2 || v.0 != sent / 100 else { return }
        sent = k; m.sendLive()
    }
    func locationManager(_ m: CLLocationManager, didUpdateLocations l: [CLLocation]) { if let x = l.last { loc = x; if let h = Self.home, x.horizontalAccuracy < 200, x.distance(from: h.loc) < 200 { tick() } } }
    func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}

    // MARK: iş yerinden çıkınca
    static let zone = "is-yeri", least = 6 * 3600.0
    private func watch() {
        for r in lm.monitoredRegions where r.identifier == Self.zone { lm.stopMonitoring(for: r) }
        guard Self.auto, let w = Self.work, CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else { return }
        if lm.authorizationStatus != .authorizedAlways { lm.requestAlwaysAuthorization() }
        let r = CLCircularRegion(center: w.loc.coordinate, radius: 200, identifier: Self.zone)
        r.notifyOnEntry = true; r.notifyOnExit = true
        lm.startMonitoring(for: r)
    }
    static var allowed: Bool { shared.lm.authorizationStatus == .authorizedAlways }
    func locationManager(_ m: CLLocationManager, didEnterRegion r: CLRegion) { if r.identifier == Self.zone, Self.ud.object(forKey: "isGiris") == nil { Self.ud.set(Date(), forKey: "isGiris") } }
    func locationManager(_ m: CLLocationManager, didExitRegion r: CLRegion) {
        guard r.identifier == Self.zone, Self.auto else { return }
        // öğle arası ya da kısa çıkışta başlamasın. İçeride kaç saat durduğu bilinmiyorsa (yeni açıldı) başlatılır
        if let t = Self.ud.object(forKey: "isGiris") as? Date, Date().timeIntervalSince(t) < Self.least { Model.keepLog("İş yerinden kısa çıkış, Eve varış başlamadı"); return }
        Self.ud.removeObject(forKey: "isGiris")
        go(auto: true)
    }

    // MARK: widget
    func push() {
        var s = HomeCardState(); s.ready = Self.home != nil; s.busy = busy; s.note = String(note.prefix(40))
        if let t = Self.trip { s.on = true; s.at = Self.round5(t.arrive) }
        guard s.packed != last else { return }
        last = s.packed; TimerLink.home.write(s.packed); WidgetCenter.shared.reloadTimelines(ofKind: "EveVaris")
    }
}
