import SwiftUI
import MapKit
import UserNotifications
import Photos

// MARK: - Namaz vakitleri (Aladhan, Diyanet yöntemi). Design: Ali Kıyak

enum Prayer {
    static let names = ["İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı"]
    static let keys = ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
    static var ud: UserDefaults { .standard }
    static var notifyOn: Bool { get { ud.bool(forKey: "prNotify") } set { ud.set(newValue, forKey: "prNotify") } }

    static func dayKey(_ d: Date) -> String { let f = DateFormatter(); f.dateFormat = "dd-MM-yyyy"; return f.string(from: d) }

    /// Bugün ve yarın için vakitleri al (günde bir)
    static func fetch(_ done: @escaping () -> Void = {}) {
        guard ud.object(forKey: "lat") != nil else { done(); return }
        let lat = ud.double(forKey: "lat"), lon = ud.double(forKey: "lon")
        let days = [Date(), Date().addingTimeInterval(86400)]
        var out: [String: [String]] = (ud.dictionary(forKey: "prTimes") as? [String: [String]]) ?? [:]
        let g = DispatchGroup()
        for d in days {
            let k = dayKey(d)
            if out[k] != nil { continue }
            g.enter()
            let u = URL(string: "https://api.aladhan.com/v1/timings/\(k)?latitude=\(lat)&longitude=\(lon)&method=13")!
            URLSession.shared.dataTask(with: u) { data, _, _ in
                if let data = data, let j = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let dd = j["data"] as? [String: Any], let t = dd["timings"] as? [String: String] {
                    let arr = keys.map { String((t[$0] ?? "--:--").prefix(5)) }
                    DispatchQueue.main.async { out[k] = arr }
                }
                g.leave()
            }.resume()
        }
        g.notify(queue: .main) {
            let keep = Set(days.map { dayKey($0) })
            ud.set(out.filter { keep.contains($0.key) }, forKey: "prTimes")
            schedule()
            done()
        }
    }

    static func times(_ d: Date) -> [String]? { (ud.dictionary(forKey: "prTimes") as? [String: [String]])?[dayKey(d)] }

    static func date(_ hm: String, on d: Date) -> Date? {
        let p = hm.split(separator: ":"); guard p.count == 2, let h = Int(p[0]), let m = Int(p[1]) else { return nil }
        return Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: d)
    }

    /// "İkindi 14:52" (bir sonraki vakit)
    static func nextText() -> String {
        for d in [Date(), Date().addingTimeInterval(86400)] {
            guard let t = times(d) else { continue }
            for (i, hm) in t.enumerated() { if let x = date(hm, on: d), x > Date() { return "\(names[i]) \(hm)" } }
        }
        return "Vakitler için kadranı gönder"
    }

    static func schedule() {
        let c = UNUserNotificationCenter.current()
        c.getPendingNotificationRequests { reqs in
            c.removePendingNotificationRequests(withIdentifiers: reqs.map { $0.identifier }.filter { $0.hasPrefix("namaz-") })
            guard notifyOn else { return }
            for d in [Date(), Date().addingTimeInterval(86400)] {
                guard let t = times(d) else { continue }
                for (i, hm) in t.enumerated() where i != 1 {
                    guard let x = date(hm, on: d), x > Date() else { continue }
                    let n = UNMutableNotificationContent(); n.title = "\(names[i]) vakti"; n.body = "\(names[i]) vakti girdi (\(hm))."; n.sound = .default
                    c.add(UNNotificationRequest(identifier: "namaz-\(dayKey(d))-\(i)", content: n,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: x), repeats: false)))
                }
            }
        }
    }
}

// MARK: - Fatura hatırlatmaları

struct Bill: Codable, Identifiable, Equatable { var id = UUID(); var name: String; var day: Int }

enum Bills {
    static var all: [Bill] {
        get { (UserDefaults.standard.data(forKey: "bills")).flatMap { try? JSONDecoder().decode([Bill].self, from: $0) } ?? [] }
        set { if let d = try? JSONEncoder().encode(newValue) { UserDefaults.standard.set(d, forKey: "bills") }; schedule() }
    }
    /// Her ay: son günden bir gün önce ve son gün, saat 10:00
    static func schedule() {
        let c = UNUserNotificationCenter.current()
        c.getPendingNotificationRequests { reqs in
            c.removePendingNotificationRequests(withIdentifiers: reqs.map { $0.identifier }.filter { $0.hasPrefix("fatura-") })
            for b in all {
                for (k, day, txt) in [(0, max(1, b.day - 1), "yarın son gün"), (1, b.day, "bugün son gün")] {
                    let n = UNMutableNotificationContent(); n.title = "Fatura: \(b.name)"; n.body = "\(b.name) faturasının ödemesi \(txt)."; n.sound = .default
                    var dc = DateComponents(); dc.day = day; dc.hour = 10
                    c.add(UNNotificationRequest(identifier: "fatura-\(b.id)-\(k)", content: n, trigger: UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)))
                }
            }
        }
    }
}

// MARK: - Maç (TheSportsDB, ücretsiz deneme anahtarı)

enum Match {
    static var ud: UserDefaults { .standard }
    static var team: String { get { ud.string(forKey: "mTeam") ?? "" } set { ud.set(newValue, forKey: "mTeam"); ud.removeObject(forKey: "mTeamId") } }

    static func get(_ path: String, _ done: @escaping ([String: Any]?) -> Void) {
        let q = path.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? path
        guard let u = URL(string: "https://www.thesportsdb.com/api/v1/json/3/" + q) else { done(nil); return }
        URLSession.shared.dataTask(with: u) { d, _, _ in
            done(d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] })
        }.resume()
    }

    /// Günde bir: maç bugünse "Bugün 20:00 A – B", dün oynandıysa "Dün: A 2–1 B"
    static func check(_ send: @escaping (String, String) -> Void) {
        let t = team.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        guard ud.integer(forKey: "mDay") != day else { return }
        func withId(_ f: @escaping (String) -> Void) {
            if let id = ud.string(forKey: "mTeamId") { f(id); return }
            get("searchteams.php?t=\(t)") { j in
                if let teams = j?["teams"] as? [[String: Any]], let id = teams.first?["idTeam"] as? String { ud.set(id, forKey: "mTeamId"); f(id) }
            }
        }
        withId { id in
            let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"
            let today = df.string(from: Date()), yest = df.string(from: Date().addingTimeInterval(-86400))
            get("eventsnext.php?id=\(id)") { j in
                if let e = (j?["events"] as? [[String: Any]])?.first, (e["dateEvent"] as? String) == today {
                    ud.set(day, forKey: "mDay")
                    let tm = (e["strTime"] as? String).map { String($0.prefix(5)) } ?? ""
                    DispatchQueue.main.async { send("Maç günü", "Bugün \(tm) \(e["strHomeTeam"] as? String ?? "") – \(e["strAwayTeam"] as? String ?? "")") }
                    return
                }
                get("eventslast.php?id=\(id)") { j2 in
                    if let e = (j2?["results"] as? [[String: Any]])?.first, (e["dateEvent"] as? String) == yest {
                        ud.set(day, forKey: "mDay")
                        let h = e["intHomeScore"] as? String ?? "?", a = e["intAwayScore"] as? String ?? "?"
                        DispatchQueue.main.async { send("Maç sonucu", "\(e["strHomeTeam"] as? String ?? "") \(h)–\(a) \(e["strAwayTeam"] as? String ?? "")") }
                    }
                }
            }
        }
    }
}

// MARK: - İşe varış süresi

enum Commute {
    static var ud: UserDefaults { .standard }
    static var on: Bool { get { ud.bool(forKey: "cOn") } set { ud.set(newValue, forKey: "cOn") } }
    static var address: String { get { ud.string(forKey: "cAddr") ?? "" } set { ud.set(newValue, forKey: "cAddr") } }
    static var minute: Int { get { ud.object(forKey: "cMin") as? Int ?? 8 * 60 } set { ud.set(newValue, forKey: "cMin") } }

    static func check(_ send: @escaping (String, String) -> Void) {
        guard on, !address.isEmpty, ud.object(forKey: "lat") != nil else { return }
        let cal = Calendar.current, now = Date()
        let m = cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)
        let day = cal.ordinality(of: .day, in: .era, for: now) ?? 0
        guard m >= minute, m <= minute + 45, ud.integer(forKey: "cmDay") != day, !cal.isDateInWeekend(now) else { return }
        ud.set(day, forKey: "cmDay")
        CLGeocoder().geocodeAddressString(address) { pl, _ in
            guard let dst = pl?.first?.location?.coordinate else { return }
            let r = MKDirections.Request()
            r.source = MKMapItem(placemark: MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: ud.double(forKey: "lat"), longitude: ud.double(forKey: "lon"))))
            r.destination = MKMapItem(placemark: MKPlacemark(coordinate: dst))
            r.transportType = .automobile
            r.departureDate = Date()
            MKDirections(request: r).calculateETA { eta, _ in
                guard let e = eta else { return }
                let mins = Int(e.expectedTravelTime / 60)
                DispatchQueue.main.async { send("İşe varış", "Şimdi çıkarsan yaklaşık \(mins) dakikada varırsın (\(Int(e.distance / 1000)) km).") }
            }
        }
    }
}

// MARK: - Model eklemeleri

extension Model {
    /// Uzun mesajı saate parça parça gönder (alışveriş listesi)
    func sendLong(_ title: String, _ text: String) {
        var chunks: [String] = [], cur = ""
        for line in text.split(separator: "\n").map(String.init) where !line.trimmingCharacters(in: .whitespaces).isEmpty {
            let l = "• " + line.trimmingCharacters(in: .whitespaces)
            if (cur + "\n" + l).utf8.count > 150 && !cur.isEmpty { chunks.append(cur); cur = l } else { cur = cur.isEmpty ? l : cur + "\n" + l }
        }
        if !cur.isEmpty { chunks.append(cur) }
        guard let id = deviceId, !chunks.isEmpty else { return }
        busy = true; statusColor = Color(white: 0.6); status = "Liste gönderiliyor…"
        func go(_ i: Int) {
            up.upload(id: id, file: nil, faceId: 0, notice: (chunks.count > 1 ? "\(title) \(i + 1)/\(chunks.count)" : title, chunks[i])) { ok, _ in
                if ok && i + 1 < chunks.count { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { go(i + 1) } }
                else {
                    self.busy = false
                    self.status = ok ? "Liste saate gönderildi." : "Liste gönderilemedi."
                    self.statusColor = ok ? Color(red: 0.49, green: 0.88, blue: 0.65) : Color(red: 1, green: 0.54, blue: 0.5)
                }
            }
        }
        go(0)
    }

    /// Günlük işler: namaz vakitleri, maç, işe varış
    func dailyTick() {
        if d.showPrayer || Prayer.notifyOn { if Prayer.times(Date()) == nil { Prayer.fetch { self.render() } } }
        Match.check { t, b in self.sendNotice(t, b, quiet: true) }
        Commute.check { t, b in self.sendNotice(t, b, quiet: true) }
    }
}

// MARK: - Uzaktan kamera

struct CameraPicker: UIViewControllerRepresentable {
    let holder: CameraHolder
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = .camera
        p.delegate = context.coordinator
        holder.picker = p
        return p
    }
    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coord { Coord(holder) }
    final class Coord: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let h: CameraHolder
        init(_ h: CameraHolder) { self.h = h }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage {
                PHPhotoLibrary.requestAuthorization(for: .addOnly) { st in
                    if st == .authorized || st == .limited { UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil) }
                }
                DispatchQueue.main.async { self.h.count += 1 }
            }
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { DispatchQueue.main.async { self.h.close?() } }
    }
}

final class CameraHolder: ObservableObject {
    weak var picker: UIImagePickerController?
    @Published var count = 0
    @Published var last = ""
    var close: (() -> Void)?
    func shoot() { picker?.takePicture() }
}

struct RemoteCameraView: View {
    @ObservedObject var m: Model
    @StateObject var h = CameraHolder()
    @Environment(\.dismiss) var dismiss
    var body: some View {
        ZStack(alignment: .top) {
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                CameraPicker(holder: h).ignoresSafeArea()
            } else { Text("Kamera kullanılamıyor").foregroundColor(.white) }
            VStack(spacing: 4) {
                Text("Saatte Kamera uygulamasını açıp deklanşöre bas").font(.footnote.weight(.semibold))
                Text(h.count > 0 ? "\(h.count) fotoğraf çekildi, galeriye kaydedildi" : (h.last.isEmpty ? "Saatten sinyal bekleniyor…" : "Son sinyal: \(h.last)"))
                    .font(.caption)
            }
            .padding(8).background(Capsule().fill(Color.black.opacity(0.6))).foregroundColor(.white).padding(.top, 50)
        }
        .onAppear {
            h.close = { dismiss() }
            m.up.onEvent = { b in
                h.last = b.prefix(8).map { String(format: "%02x", $0) }.joined()
                h.shoot()
            }
        }
        .onDisappear { m.up.onEvent = nil }
    }
}

// MARK: - Ayar sayfası: günlük hayat

struct DailyView: View {
    @ObservedObject var m: Model
    @State var list = UserDefaults.standard.string(forKey: "shopList") ?? ""
    @State var bills = Bills.all
    @State var billName = ""
    @State var billDay = 15
    @State var team = Match.team
    @State var commuteOn = Commute.on
    @State var addr = Commute.address
    @State var cTime = Calendar.current.date(bySettingHour: Commute.minute / 60, minute: Commute.minute % 60, second: 0, of: Date())!
    @State var prNotify = Prayer.notifyOn
    @State var showCam = false
    let acc = Color(red: 0.49, green: 0.4, blue: 1)
    func head(_ t: String) -> some View { Text(t).font(.system(size: 15, weight: .semibold)).padding(.top, 12) }
    func note(_ t: String) -> some View { Text(t).font(.footnote).foregroundColor(.gray) }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    head("Uzaktan kamera")
                    Button { showCam = true } label: { Label("Kamerayı aç", systemImage: "camera.fill") }.buttonStyle(Pill(fill: acc))
                    note("Saatte Kamera / Uzaktan çekim uygulamasını açıp dokununca telefon fotoğraf çeker ve galeriye kaydeder. Saat bu sinyali göndermezse ekranın üstünde bir şey görünmez; o zaman haber ver.")

                    head("Alışveriş listesi")
                    TextEditor(text: $list).frame(height: 120).padding(6).background(RoundedRectangle(cornerRadius: 12).fill(Color(white: 0.12)))
                        .onChange(of: list) { UserDefaults.standard.set($0, forKey: "shopList") }
                    Button("Listeyi saate gönder") { m.sendLong("Alışveriş", list) }.buttonStyle(Pill(fill: acc)).disabled(m.busy || list.isEmpty)
                    note("Her satır bir madde. Uzun listeler birkaç mesaja bölünür.")

                    head("Namaz vakitleri")
                    Toggle("Kadranda bir sonraki vakit", isOn: Binding(get: { m.d.showPrayer }, set: { v in m.d.showPrayer = v; if v { Prayer.fetch { m.render() } } })).tint(acc)
                    Toggle("Vakit girince bildirim", isOn: $prNotify).tint(acc)
                        .onChange(of: prNotify) { v in Prayer.notifyOn = v; if v { Smart.ask(); Prayer.fetch() } else { Prayer.schedule() } }
                    note("Diyanet hesaplamasıyla, konumuna göre. \(Prayer.nextText()). Kadrandaki vakit kadran her yenilendiğinde güncellenir.")

                    head("Vardiya")
                    Toggle("Kadranda bugünkü ve yarınki vardiya", isOn: $m.d.showShift).tint(acc)
                    if ShiftSync.text() != nil {
                        note("Araçlarım › Vardiya Takvimi'nden geliyor: \(m.d.shiftText). Vardiyanı değiştirince orada \"⌚ Saate\" düğmesine bas.")
                    } else {
                        note("Araçlarım'daki Vardiya Takvimi'nde \"⌚ Saate\" düğmesine basarsan vardiyan, fazla mesai ve izinlerin oradan gelir. Basmazsan aşağıdaki döngü kullanılır.")
                    }
                    if m.d.showShift && ShiftSync.text() == nil {
                        TextField("Döngü: Sabah,Sabah,Akşam,Akşam,Gece,Gece,İzin,İzin", text: Binding(get: { m.d.shiftCycle ?? "" }, set: { m.d.shiftCycle = $0 }))
                            .textFieldStyle(.roundedBorder)
                        DatePicker("Döngünün ilk günü", selection: Binding(get: { Date(timeIntervalSince1970: m.d.shiftStart ?? Date().timeIntervalSince1970) }, set: { m.d.shiftStart = $0.timeIntervalSince1970 }), displayedComponents: .date)
                        note("Kadranda: \(m.d.shiftText)")
                    }

                    head("Fatura hatırlatmaları")
                    ForEach(bills) { b in
                        HStack { Text(b.name); Spacer(); Text("Her ayın \(b.day)'i").foregroundColor(.gray)
                            Button { bills.removeAll { $0 == b }; Bills.all = bills } label: { Image(systemName: "xmark.circle.fill").foregroundColor(.gray) } }
                    }
                    HStack {
                        TextField("Örn. Doğalgaz", text: $billName).textFieldStyle(.roundedBorder)
                        Stepper("\(billDay)", value: $billDay, in: 1...28).frame(width: 120)
                    }
                    Button("Ekle") { guard !billName.isEmpty else { return }; bills.append(Bill(name: billName, day: billDay)); Bills.all = bills; billName = ""; Smart.ask() }
                        .buttonStyle(Pill())
                    note("Son ödeme gününden bir gün önce ve o gün saat 10:00'da hatırlatır (saate de düşer).")

                    head("Maç")
                    TextField("Takım adı (İngilizce, örn. Galatasaray)", text: $team).textFieldStyle(.roundedBorder)
                        .onSubmit { Match.team = team }
                    note("Maç günü sabah \"Bugün 20:00 …\" ve ertesi gün skor saate gelir. Canlı skor değil.")

                    head("İşe varış süresi")
                    Toggle("Sabah işe kaç dakikada varırım", isOn: $commuteOn).tint(acc).onChange(of: commuteOn) { Commute.on = $0 }
                    if commuteOn {
                        TextField("İş adresi", text: $addr).textFieldStyle(.roundedBorder).onSubmit { Commute.address = addr }
                        DatePicker("Saat", selection: $cTime, displayedComponents: .hourAndMinute)
                            .onChange(of: cTime) { d in let c = Calendar.current.dateComponents([.hour, .minute], from: d); Commute.minute = (c.hour ?? 8) * 60 + (c.minute ?? 0) }
                        note("Hafta içi o saatte trafiğe göre süreyi saate mesaj olarak gönderir (uygulama arka planda bağlıyken).")
                    }

                    head("Müzik kontrolü")
                    note("Bu saatin müzik tuşları iPhone'da sadece saat telefona arama/ses için de bağlıysa (Ayarlar › Bluetooth'ta \"Ks Pro\" bağlı) çalışır; uygulamadan kontrol edilemiyor.")
                }
                .padding(18)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Günlük hayat").navigationBarTitleDisplayMode(.inline)
            .onDisappear { Match.team = team; Commute.address = addr }
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: $showCam) { RemoteCameraView(m: m) }
    }
}
