import CoreLocation
import SwiftUI
import UserNotifications

/// Yakındaki depremler: AFAD'ın açık listesi birkaç dakikada bir okunur, seçilen büyüklük ve uzaklıktaysa saate ve telefona haber verilir.
/// Erken uyarı değildir: deprem olduktan ve AFAD yayımladıktan sonra gelir. Yönetici: Ali Kıyak
struct Quake: Codable, Identifiable, Equatable {
    var id: String, place: String, lat: Double, lon: Double, mag: Double, at: Date
}

enum Quakes {
    private static var ud: UserDefaults { .standard }
    static let note = "deprem"
    static var on: Bool { ud.bool(forKey: "qOn") }
    static var minMag: Double { ud.object(forKey: "qMag") as? Double ?? 4 }
    /// Kilometre; 0: Türkiye'nin tamamı ve çevresi
    static var radius: Int { ud.object(forKey: "qKm") as? Int ?? 300 }
    static var list: [Quake] {
        get { ud.data(forKey: "qList").flatMap { try? JSONDecoder().decode([Quake].self, from: $0) } ?? [] }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "qList") }
    }
    private static var seen: [String] { get { ud.stringArray(forKey: "qSeen") ?? [] } set { ud.set(Array(newValue.suffix(200)), forKey: "qSeen") } }
    private static var working = false

    private static let clock: DateFormatter = {
        let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC"); f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return f
    }()
    /// AFAD yanıtı: sayılar yazı olarak, saatler UTC gelir
    static func parse(_ d: Data) -> [Quake]? {
        guard let a = (try? JSONSerialization.jsonObject(with: d)) as? [[String: Any]] else { return nil }
        func num(_ v: Any?) -> Double? { (v as? Double) ?? (v as? String).flatMap { Double($0) } }
        return a.compactMap { e in
            guard let id = e["eventID"].map({ "\($0)" }), let la = num(e["latitude"]), let lo = num(e["longitude"]), let m = num(e["magnitude"]),
                  let s = e["date"] as? String, let t = clock.date(from: String(s.prefix(19))) else { return nil }
            return Quake(id: id, place: e["location"] as? String ?? "", lat: la, lon: lo, mag: m, at: t)
        }.sorted { $0.at > $1.at }
    }
    static var here: CLLocation? {
        let la = ud.double(forKey: "lat"), lo = ud.double(forKey: "lon")
        return la == 0 && lo == 0 ? nil : CLLocation(latitude: la, longitude: lo)
    }
    static func far(_ q: Quake, _ from: CLLocation?) -> Int? { from.map { Int($0.distance(from: CLLocation(latitude: q.lat, longitude: q.lon)) / 1000) } }
    /// Haber verilecekler: son 90 dakikada, seçilen büyüklükte ve uzaklıkta, daha önce bildirilmemiş
    static func fresh(_ a: [Quake], _ seen: [String], _ from: CLLocation?, mag: Double, km: Int, now: Date = Date()) -> [Quake] {
        a.filter { q in
            guard now.timeIntervalSince(q.at) < 5400, q.mag >= mag, !seen.contains(q.id) else { return false }
            return km == 0 || (far(q, from).map { $0 <= km } ?? true)
        }.sorted { $0.mag > $1.mag }
    }
    static func size(_ m: Double) -> String { String(format: "%.1f", m).replacingOccurrences(of: ".", with: ",") }
    static func text(_ a: [Quake], _ from: CLLocation?) -> (String, String)? {
        guard let q = a.first else { return nil }
        var b = q.place
        if let d = far(q, from) { b += ", \(d) km uzakta" }
        b += ", saat " + HealthUI.hm(q.at) + "."
        if a.count > 1 { b += " \(a.count - 1) deprem daha var." }
        return ("Deprem " + size(q.mag), b)
    }

    static func load(_ done: ((Bool) -> Void)? = nil) {
        guard !working else { return }
        working = true
        let now = Date()
        var c = URLComponents(string: "https://deprem.afad.gov.tr/apiv2/event/filter")!
        c.queryItems = [URLQueryItem(name: "start", value: clock.string(from: now.addingTimeInterval(-86400))), URLQueryItem(name: "end", value: clock.string(from: now.addingTimeInterval(600))),
                        URLQueryItem(name: "minmag", value: "3"), URLQueryItem(name: "orderby", value: "timedesc")]
        var r = URLRequest(url: c.url!, timeoutInterval: 20)
        r.setValue("KadranAtolyesi/1.0 (iOS)", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: r) { d, _, _ in
            let a = d.flatMap { parse($0) }
            DispatchQueue.main.async {
                working = false
                guard let a = a else { done?(false); return }
                list = a; ud.set(Date(), forKey: "qAt")
                if on { tell(a) }
                done?(true)
            }
        }.resume()
    }
    private static func tell(_ a: [Quake]) {
        // ilk açılışta eskiler için haber verilmez
        if ud.object(forKey: "qSeen") == nil { seen = a.map { $0.id }; return }
        let new = fresh(a, seen, here, mag: minMag, km: radius)
        guard let t = text(new, here) else { return }
        seen = seen + new.map { $0.id }
        Model.keepLog("Deprem haberi: \(t.0), \(new[0].place)")
        if WatchDirect.covers(note) { Smart.notify(note, t.0, t.1, at: nil) } else {
            let n = UNMutableNotificationContent(); n.title = t.0; n.body = t.1; n.sound = .default
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: note, content: n, trigger: nil))
        }
    }
    /// Dakikalık kontrol; liste üç dakikada bir okunur
    static func tick() {
        guard on, Date().timeIntervalSince(ud.object(forKey: "qTry") as? Date ?? .distantPast) >= 175 else { return }
        ud.set(Date(), forKey: "qTry")
        load()
    }
}

struct QuakePage: View {
    let acc: Color
    @AppStorage("qOn") private var on = false
    @AppStorage("qMag") private var mag = 4.0
    @AppStorage("qKm") private var km = 300
    @State private var list = Quakes.list
    @State private var note = ""
    init(acc: Color) { self.acc = acc }
    private func color(_ m: Double) -> Color { m >= 5 ? .red : m >= 4 ? .orange : .gray }
    private func row(_ q: Quake) -> some View {
        HStack(spacing: 14) {
            Text(Quakes.size(q.mag)).font(.title3.weight(.bold)).foregroundColor(color(q.mag)).frame(width: 44, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(q.place).foregroundColor(.uiInk)
                Text(HealthUI.hm(q.at) + (Quakes.far(q, Quakes.here).map { ", \($0) km uzakta" } ?? "")).font(.subheadline).foregroundColor(.gray)
            }
        }.padding(.vertical, 2)
    }
    var body: some View {
        Form {
            Section {
                Toggle("Deprem olunca haber ver", isOn: $on).tint(acc)
                if on {
                    Picker("En az büyüklük", selection: $mag) { ForEach([3.0, 3.5, 4.0, 4.5, 5.0], id: \.self) { Text(Quakes.size($0)).tag($0) } }
                    Picker("Uzaklık", selection: $km) { Text("100 km").tag(100); Text("200 km").tag(200); Text("300 km").tag(300); Text("500 km").tag(500); Text("Hepsi").tag(0) }
                }
            } footer: { Text("Erken uyarı değildir. Haber, deprem olduktan ve AFAD listesine girdikten sonra gelir; birkaç dakika, bazen daha uzun sürer. \"Arka planda canlı tut\" ve internet açık olmalı.") }
            Section {
                if list.isEmpty { Text(note.isEmpty ? "Son 24 saatte 3,0 üstü deprem yok." : note).foregroundColor(.gray) }
                ForEach(list.prefix(30)) { q in row(q) }
            } header: { Text("Son 24 saat, 3,0 ve üstü") } footer: { Text("Kaynak: AFAD") }
        }
        .onChange(of: on) { v in if v { Smart.ask(); UserDefaults.standard.removeObject(forKey: "qSeen"); Quakes.load() } }
        .onAppear {
            guard !CommandLine.arguments.contains("-sayfa") || list.isEmpty else { return }
            note = "Liste alınıyor…"
            Quakes.load { ok in list = Quakes.list; note = ok ? "" : "Liste alınamadı, internet bağlantına bak." }
        }
    }
}
