import CoreLocation
import MapKit
import SwiftUI
import UserNotifications

/// Bir yere gelince ya da ayrılınca hatırlatma. Yeri iOS'un kendisi izler: uygulama kapalıyken de çalışır, pil yemez. Yönetici: Ali Kıyak
enum PlaceNotes {
    struct Note: Codable, Identifiable, Equatable {
        var id = String(UUID().uuidString.prefix(8)), place = "", text = "", lat = 0.0, lon = 0.0
        var leave = false, once = false, on = true
        var title: String { place + (leave ? " · ayrılınca" : " · gelince") }
    }
    static let most = 15, radius = 150.0
    private static var ud: UserDefaults { .standard }
    static var list: [Note] {
        get { ud.data(forKey: "placeNotes").flatMap { try? JSONDecoder().decode([Note].self, from: $0) } ?? [] }
        set { ud.set(try? JSONEncoder().encode(newValue), forKey: "placeNotes"); plan() }
    }
    static func plan() {
        if CommandLine.arguments.contains("-sayfa") { return }   // denetim: izin penceresi çıkmasın
        let c = UNUserNotificationCenter.current(), l = list
        c.getPendingNotificationRequests { r in
            c.removePendingNotificationRequests(withIdentifiers: r.map(\.identifier).filter { $0.hasPrefix("yer-") })
            guard l.contains(where: \.on) else { return }
            c.requestAuthorization(options: [.alert, .sound]) { ok, _ in
                guard ok else { return }
                for n in l where n.on {
                    let q = UNMutableNotificationContent()
                    q.title = n.text; q.body = n.place + (n.leave ? ": ayrıldın" : ": geldin"); q.sound = .default
                    let z = CLCircularRegion(center: CLLocationCoordinate2D(latitude: n.lat, longitude: n.lon), radius: radius, identifier: "yer-" + n.id)
                    z.notifyOnEntry = !n.leave; z.notifyOnExit = n.leave
                    c.add(UNNotificationRequest(identifier: "yer-" + n.id, content: q, trigger: UNLocationNotificationTrigger(region: z, repeats: !n.once))) { e in
                        if let e = e { Model.keepLog("Yer hatırlatması kurulamadı: \(e.localizedDescription)") }
                    }
                }
            }
        }
    }
}

struct PlaceNotesPage: View {
    @State private var list = PlaceNotes.list
    @State private var new = false
    init() {}
    var body: some View {
        Form {
            if !list.isEmpty {
                Section {
                    ForEach($list) { $n in
                        Toggle(isOn: Binding(get: { n.on }, set: { n.on = $0; PlaceNotes.list = list })) {
                            VStack(alignment: .leading, spacing: 2) { Text(n.text); Text(n.title + (n.once ? " · bir kez" : "")).font(.subheadline).foregroundColor(.gray) }
                        }.tint(ContentView.violet)
                    }.onDelete { i in list.remove(atOffsets: i); PlaceNotes.list = list }
                } footer: { Text("Silmek için sola kaydır.") }
            }
            Section {
                NavigationLink(isActive: $new) { PlaceNoteEdit { n in list.append(n); PlaceNotes.list = list; new = false } } label: { Label("Yeni hatırlatma", systemImage: "plus.circle.fill").foregroundColor(ContentView.violet) }
                    .disabled(list.count >= PlaceNotes.most)
            } footer: { Text("Telefona ve saate gelir, uygulama kapalıyken de çalışır. Yere yaklaşık 150 metre kala haber verir, birkaç dakika gecikebilir.") }
        }
    }
}

struct PlaceNoteEdit: View {
    let done: (PlaceNotes.Note) -> Void
    @State private var n = PlaceNotes.Note()
    @State private var search = ""
    @State private var found: [MKMapItem] = []
    @State private var working = false
    @State private var msg = ""
    init(done: @escaping (PlaceNotes.Note) -> Void) { self.done = done }
    private var has: Bool { n.lat != 0 || n.lon != 0 }
    private func set(_ name: String, _ c: CLLocationCoordinate2D) {
        n.lat = c.latitude; n.lon = c.longitude; found = []; msg = ""
        if n.place.trimmingCharacters(in: .whitespaces).isEmpty { n.place = String(name.prefix(20)) }
    }
    private func look() {
        let q = MKLocalSearch.Request(); q.naturalLanguageQuery = search; working = true
        if let l = UserDefaults.standard.object(forKey: "carLat") as? Double, let o = UserDefaults.standard.object(forKey: "carLon") as? Double { q.region = MKCoordinateRegion(center: .init(latitude: l, longitude: o), latitudinalMeters: 60000, longitudinalMeters: 60000) }
        MKLocalSearch(request: q).start { r, _ in working = false; found = Array((r?.mapItems ?? []).prefix(6)); msg = found.isEmpty ? "Bulunamadı, ilçe adını da yaz." : "" }
    }
    var body: some View {
        Form {
            Section { TextField("Örneğin İlacı al", text: Binding(get: { n.text }, set: { n.text = String($0.prefix(40)) })) } header: { Text("Ne hatırlatsın") }
            Section {
                TextField("Yerin adı, örneğin Ev", text: Binding(get: { n.place }, set: { n.place = String($0.prefix(20)) }))
                Button(working ? "Aranıyor…" : "Şu an buradayım") {
                    working = true
                    Task { let l = await SpotFinder.shared.find(); working = false; if let l = l { set("Burası", l.coordinate) } else { msg = "Konum alınamadı, açık bir yerde yeniden dene." } }
                }.disabled(working)
                HStack {
                    TextField("ya da adresini yaz", text: $search).onSubmit { if !search.isEmpty { look() } }
                    Button("Ara") { look() }.disabled(search.isEmpty || working)
                }
                ForEach(found, id: \.self) { i in
                    Button { set(i.name ?? search, i.placemark.coordinate) } label: { VStack(alignment: .leading) { Text(i.name ?? ""); Text(i.placemark.title ?? "").font(.footnote).foregroundColor(.gray) } }.buttonStyle(.plain)
                }
                ForEach(WayFinder.places) { p in Button("\(p.name) (Yön bul'dan)") { set(p.name, .init(latitude: p.lat, longitude: p.lon)) } }
                if has { Label("Yer seçildi", systemImage: "checkmark.circle.fill").foregroundColor(.green) }
                if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
            } header: { Text("Nerede") }
            Section {
                Picker("Ne zaman", selection: $n.leave) { Text("Gelince").tag(false); Text("Ayrılınca").tag(true) }.pickerStyle(.segmented)
                Toggle("Yalnız bir kez", isOn: $n.once).tint(ContentView.violet)
            }
            Section { Button("Kaydet") { if n.place.trimmingCharacters(in: .whitespaces).isEmpty { n.place = "Burası" }; done(n) }.disabled(!has || n.text.trimmingCharacters(in: .whitespaces).isEmpty) }
        }.navigationTitle("Yeni hatırlatma").navigationBarTitleDisplayMode(.inline)
    }
}
