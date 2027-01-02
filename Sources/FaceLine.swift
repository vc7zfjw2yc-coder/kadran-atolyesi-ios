import AppIntents
import CoreLocation
import SwiftUI
import UIKit

/// Kadrandaki ortak satır ("Hava güncellendi"nin yeri). Öncelik: cevapsız arama, Kestirmeler'den gelen yazı, arabanın yeri.
/// Hiçbiri yoksa hava yazısı görünür. Yönetici: Ali Kıyak
enum FaceLine {
    private static var ud: UserDefaults { .standard }

    static func current(_ s: Design) -> (text: String, color: UIColor)? {
        // araba kartında satır yok; yeni park yeri kadranı bir kez yeniletir
        if Gallery.name(s.template) == PicFace.car { return Car.last.map { ("Kart: \($0.place) \(Int($0.at.timeIntervalSince1970))", .white) } }
        if LiveText.quiet(s.template), !s.extra("missed") { return nil }
        // canlı cevapsız kadranda hazır bekler, bu satıra yazılmaz
        // Gökyüzü hava 4: cevapsız canlıdır; canlı olamadığında sayı değişince kadran boşuna yeniden gitmesin
        // yüklemesiz uyarıları olan kadranda cevapsız oradan çıkar: kadran bir de baştan yüklenmesin (29.12.2026)
        if s.showMissed, MissedCalls.count > 0, !HideTimer.wanted(s.template), !LiveText.missedOK(s), !([LiveSky.faceName] + PackFace.arcs).contains(Gallery.name(s.template) ?? "") { return (MissedCalls.text, UIColor(red: 1, green: 0.42, blue: 0.38, alpha: 1)) }
        if let n = note { return (n, UIColor(red: 1, green: 0.82, blue: 0.35, alpha: 1)) }
        if Car.onFaceOn, Car.fresh, let c = Car.text { return (c, UIColor(red: 0.5, green: 0.85, blue: 1, alpha: 1)) }
        if PayDay.line, let n = PayDay.left { return (n == 0 ? "Bugün maaş günü" : "Maaşa \(n) gün", UIColor(red: 0.45, green: 0.86, blue: 0.62, alpha: 1)) }
        return nil
    }
    /// Şu an yazması gereken satır; boş: hava yazısı
    static func key(_ s: Design) -> String { current(s)?.text ?? "" }
    /// Saate en son giden kadrandaki satır
    static var onFace: String {
        get { ud.string(forKey: "lineOnFace") ?? (ud.integer(forKey: "missedOnFace") > 0 ? "?" : "") }
        set { ud.set(newValue, forKey: "lineOnFace") }
    }

    // MARK: Kestirmeler'den gelen yazı
    static var note: String? {
        guard let t = ud.string(forKey: "lineNote"), !t.isEmpty else { return nil }
        if let u = ud.object(forKey: "lineNoteUntil") as? Date, u <= Date() { return nil }
        return t
    }
    static var noteUntil: Date? { ud.object(forKey: "lineNoteUntil") as? Date }
    static func setNote(_ t: String, minutes: Int) {
        let one = t.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
        ud.set(String(one.prefix(24)), forKey: "lineNote")
        if minutes > 0 { ud.set(Date().addingTimeInterval(Double(minutes) * 60), forKey: "lineNoteUntil") } else { ud.removeObject(forKey: "lineNoteUntil") }
        Model.keepLog("Kadran yazısı: \(String(one.prefix(24)))")
        Model.shared.missedChanged(delay: 0)
    }
    static func clearNote() {
        ud.removeObject(forKey: "lineNote"); ud.removeObject(forKey: "lineNoteUntil")
        Model.shared.missedChanged(delay: 0)
    }

    /// Dakikalık kontrol: yazının süresi dolduysa kadran yenilensin
    static func tick() {
        WatchDirect.tick()
        AutoFace.tick()
        DayPlan.tick()
        FaceSame.sunTick()
        NewFaceTick.tick()
        CityPic.tick()
        PackFace.tick(); ThemeShare.push()
        AlarmSound.tick()
        WxStamp.tick()
        LiveSky.cityTick()
        NightSwitch.tick()
        Modes.tick()
        WatchSaver.tick()
        WatchLight.tick()
        Quakes.tick()
        CalAlert.tick()
        SkyAuto.tick()
        RingFace.tick()
        HideTimer.back()
        StripAlert.tick()
        StripAlert.lowNotice()
        Glass.tick()
        LiveText.tick()
        let m = Model.shared
        guard key(m.d) != onFace, !UserDefaults.standard.bool(forKey: "facePending") else { return }
        m.missedChanged(delay: 0)
    }
}

/// Arabanın park edildiği yer
enum Car {
    private static var ud: UserDefaults { .standard }
    static var onFaceOn: Bool { get { ud.object(forKey: "carFace") as? Bool ?? true } set { ud.set(newValue, forKey: "carFace") } }
    /// Yazı park ettikten sonra kaç dakika kadranda kalsın (0: arabaya binene kadar). Yer uygulamada kayıtlı kalır.
    static var faceMinutes: Int { get { ud.object(forKey: "carFaceMin") as? Int ?? 30 } set { ud.set(newValue, forKey: "carFaceMin") } }
    static var fresh: Bool {
        guard let t = at, !ud.bool(forKey: "carQuiet") else { return false }
        return faceMinutes == 0 || Date().timeIntervalSince(t) < Double(faceMinutes) * 60
    }
    static var at: Date? { ud.object(forKey: "carAt") as? Date }
    static var place: String { ud.string(forKey: "carPlace") ?? "" }
    /// Son park yeri: arabaya binince silinmez (Araba kartı kadranı). Yalnız mahalle adı yazılır
    static var last: (place: String, at: Date)? {
        guard let t = ud.object(forKey: "carLastAt") as? Date ?? at else { return nil }
        let p = (ud.string(forKey: "carLastPlace") ?? place).components(separatedBy: ",").last?.trimmingCharacters(in: .whitespaces) ?? ""
        return (p.isEmpty ? "Park edildi" : p, t)
    }
    static var text: String? {
        guard let t = at else { return nil }
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        return "Araba: " + (place.isEmpty ? "" : String(place.prefix(12)) + " ") + f.string(from: t)
    }
    static var mapURL: URL? {
        guard at != nil else { return nil }
        return URL(string: String(format: "https://maps.apple.com/?ll=%.6f,%.6f&q=Araba", locale: Locale(identifier: "en_US_POSIX"), ud.double(forKey: "carLat"), ud.double(forKey: "carLon")))
    }

    @MainActor static func park(quiet: Bool = false) async -> Bool {
        var loc = await SpotFinder.shared.find()
        if loc == nil, let l = KeepAwake.lastLoc, Date().timeIntervalSince(l.timestamp) < 180 { loc = l }
        guard let l = loc else { Model.keepLog("Araba: konum alınamadı"); return false }
        let p = try? await CLGeocoder().reverseGeocodeLocation(l, preferredLocale: Locale(identifier: "tr_TR")).first
        var semt = ""
        if let p = p { semt = await SemtFinder.place(p, l).semt }
        ud.set(l.coordinate.latitude, forKey: "carLat"); ud.set(l.coordinate.longitude, forKey: "carLon")
        ud.set(Int(l.horizontalAccuracy), forKey: "carAcc")
        ud.set(semt.isEmpty ? (p?.subAdministrativeArea ?? p?.locality ?? "") : semt, forKey: "carPlace")
        ud.set(Date(), forKey: "carAt")
        ud.set(quiet, forKey: "carQuiet")   // Modlar widget'ından: yer kaydolur ama kadrana yazılmaz, yükleme çıkmaz
        ud.set(place, forKey: "carLastPlace"); ud.set(at, forKey: "carLastAt")
        Model.keepLog("Araba yeri kaydedildi: \(place) (±\(Int(l.horizontalAccuracy)) m)")
        if !quiet { Model.shared.missedChanged(delay: 0) }
        return true
    }
    @MainActor static func clear() {
        guard at != nil else { return }
        if ud.object(forKey: "carLastAt") == nil { ud.set(place, forKey: "carLastPlace"); ud.set(at, forKey: "carLastAt") }   // eski kayıt da kalsın
        for k in ["carAt", "carLat", "carLon", "carPlace", "carAcc"] { ud.removeObject(forKey: k) }
        Model.keepLog("Araba yeri silindi")
        Model.shared.missedChanged(delay: 0)
    }
}

/// Tek seferlik tam konum: 30 m'den iyi gelince ya da 12 saniyede eldeki en iyisiyle biter
@MainActor
final class SpotFinder: NSObject, CLLocationManagerDelegate {
    static let shared = SpotFinder()
    private let lm = CLLocationManager()
    private var best: CLLocation?
    private var waiting: [CheckedContinuation<CLLocation?, Never>] = []

    func find() async -> CLLocation? {
        await withCheckedContinuation { (c: CheckedContinuation<CLLocation?, Never>) in
            waiting.append(c)
            guard waiting.count == 1 else { return }
            best = nil
            lm.delegate = self
            lm.desiredAccuracy = kCLLocationAccuracyBest
            if lm.authorizationStatus == .authorizedAlways { lm.allowsBackgroundLocationUpdates = true }
            lm.startUpdatingLocation()
            DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [weak self] in self?.finish() }
        }
    }
    private func finish() {
        guard !waiting.isEmpty else { return }
        lm.stopUpdatingLocation()
        let w = waiting; waiting = []
        w.forEach { $0.resume(returning: best) }
    }
    private func got(_ locs: [CLLocation]) {
        for l in locs where l.horizontalAccuracy > 0 && Date().timeIntervalSince(l.timestamp) < 15 {
            if best == nil || l.horizontalAccuracy <= best!.horizontalAccuracy { best = l }
        }
        if let b = best, b.horizontalAccuracy <= 30 { finish() }
    }
    nonisolated func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        Task { @MainActor in self.got(locs) }
    }
    nonisolated func locationManager(_ m: CLLocationManager, didFailWithError error: Error) {}
}

// MARK: - Kestirmeler eylemleri

struct FaceNoteIntent: AppIntent {
    static var title: LocalizedStringResource = "Kadrana yazı yaz"
    static var description = IntentDescription("Saatteki kadrana kısa bir yazı yazar (en fazla 24 harf). Süre dolunca kendiliğinden silinir.")
    static var openAppWhenRun = false

    @Parameter(title: "Yazı")
    var text: String
    @Parameter(title: "Kaç dakika kalsın (0: silene kadar)", default: 60)
    var minutes: Int

    static var parameterSummary: some ParameterSummary {
        Summary("Kadrana \(\.$text) yaz, \(\.$minutes) dakika kalsın")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        FaceLine.setNote(text, minutes: minutes)
        return .result()
    }
}

struct ClearFaceNoteIntent: AppIntent {
    static var title: LocalizedStringResource = "Kadran yazısını sil"
    static var description = IntentDescription("\"Kadrana yazı yaz\" ile yazılan yazıyı kaldırır.")
    static var openAppWhenRun = false

    @MainActor
    func perform() async throws -> some IntentResult {
        FaceLine.clearNote()
        return .result()
    }
}

struct CarParkedIntent: AppIntent {
    static var title: LocalizedStringResource = "Arabayı park ettim"
    static var description = IntentDescription("Bulunduğun yeri arabanın yeri olarak kaydeder ve kadrana yazar. Araba Bluetooth'u kopunca çalışan otomasyonda kullan.")
    static var openAppWhenRun = false

    @MainActor
    func perform() async throws -> some IntentResult {
        _ = await Car.park()
        return .result()
    }
}

struct CarStartedIntent: AppIntent {
    static var title: LocalizedStringResource = "Arabaya bindim"
    static var description = IntentDescription("Kadrandaki araba yazısını kaldırır. Araba Bluetooth'una bağlanınca çalışan otomasyonda kullan.")
    static var openAppWhenRun = false

    @MainActor
    func perform() async throws -> some IntentResult {
        Car.clear()
        return .result()
    }
}

// MARK: - Ayarlar
/// Kadrana 1 saatlik yazı
struct NoteRows: View {
    let acc: Color
    @State private var text = ""
    @State private var rev = 0
    init(acc: Color) { self.acc = acc }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TextField("Örn. Anahtarı al", text: $text).textFieldStyle(.roundedBorder)
                Button("Yaz") {
                    FaceLine.setNote(text, minutes: 60); text = ""; rev += 1
                }.disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            if let n = FaceLine.note {
                HStack {
                    Text("Şu an: \(n)").font(.footnote).foregroundColor(acc)
                    Spacer()
                    Button("Sil") { FaceLine.clearNote(); rev += 1 }.font(.footnote)
                }
            }
            Text("\"Hava güncellendi\" satırının yerinde 1 saat durur, en fazla 24 harf. Kestirmeler'de \"Kadrana yazı yaz\" eylemiyle otomasyondan da yazdırabilirsin.").font(.footnote).foregroundColor(.gray)
        }
        .tint(acc).id(rev)
    }
}

/// "Arabanın yeri" satırının altındakiler
struct CarRows: View {
    let acc: Color
    let face: Bool
    @State private var carMin = Car.faceMinutes
    @State private var working = false
    @State private var msg = ""
    @State private var rev = 0
    @Environment(\.openURL) private var openURL
    init(acc: Color, face: Bool) { self.acc = acc; self.face = face }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if face {
                Text("Kadranda kalma süresi").font(.footnote).foregroundColor(.gray)
                Picker("Kadranda kalma süresi", selection: Binding(get: { carMin }, set: { v in
                    carMin = v; Car.faceMinutes = v; Model.shared.missedChanged(delay: 0)
                })) {
                    Text("30 dk").tag(30); Text("1 saat").tag(60); Text("3 saat").tag(180); Text("Binene kadar").tag(0)
                }.pickerStyle(.segmented)
            }
            if let t = Car.text {
                Text(t).font(.footnote).foregroundColor(acc)
                HStack {
                    if let u = Car.mapURL { Button("Haritada aç") { openURL(u) } }
                    Spacer()
                    Button("Sil") { Car.clear(); rev += 1 }
                }.font(.footnote)
            }
            Button(working ? "Konum alınıyor…" : "Arabayı buraya park ettim") {
                working = true; msg = ""
                Task { @MainActor in
                    let ok = await Car.park()
                    working = false; msg = ok ? "" : "Konum alınamadı, biraz sonra tekrar dene."
                    rev += 1
                }
            }.disabled(working).font(.footnote)
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
        }
        .tint(acc).id(rev)
    }
}
